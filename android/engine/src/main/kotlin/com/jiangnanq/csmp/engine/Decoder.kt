package com.jiangnanq.csmp.engine

import java.util.TreeMap
import kotlin.math.max

/** 一个拼音候选 */
class Word(
    val text: String,
    val end: Int,                           // 用掉了多少个按键
    val code: IntArray,                     // 音节编号
    val abbreviated: Boolean = false,       // 含简拼
    val allSingleKeys: Boolean = false,     // 每个音节都只打了一个键（纯首字母）
)

/**
 * 拼音 → 汉字。思路同 Rime 的 script_translator：
 * 候选按长度从长到短、同长按词频；没有能盖住整串输入的词时，用词频连出整句放第一位。
 */
class Decoder(val lexicon: Lexicon, private val speller: Speller, private val user: UserDictionary?) {
    private class Chunk(val node: Int, val end: Int, val credibility: Double, val code: IntArray, val kind: Int, val allSingle: Boolean)

    private companion object {
        /** 每多一个词的代价：Rime 的词典把词频除以 1e8，造句时每个词再乘 1e-8 */
        const val WORD_PENALTY = -2 * 18.420680743952367
        const val NODE_BUDGET = 60_000
    }

    /** 从 start 起能查到的所有词，按结束位置分组 */
    private fun lookup(g: Graph, start: Int): TreeMap<Int, ArrayList<Chunk>> {
        val out = TreeMap<Int, ArrayList<Chunk>>()
        var budget = NODE_BUDGET
        val code = IntArray(g.end + 1)
        fun walk(node: Int, depth: Int, pos: Int, cred: Double, kind: Int, single: Boolean) {
            val from = lexicon.childStart(node)
            val to = lexicon.childStart(node + 1)
            if (from == to) return
            for (e in g.edges[pos]) for (s in e.spellings) {
                if (budget <= 0) return
                val c = lexicon.find(s.syllable, from, to)
                if (c < 0) continue
                budget--
                code[depth] = s.syllable
                val k = max(kind, s.kind)
                val cr = cred + s.credibility
                val sg = single && e.end - pos == 1
                if (lexicon.hasEntries(c)) {
                    out.getOrPut(e.end) { ArrayList() }.add(Chunk(c, e.end, cr, code.copyOf(depth + 1), k, sg))
                }
                walk(c, depth + 1, e.end, cr, k, sg)
            }
        }
        walk(0, 0, start, 0.0, Kind.NORMAL, true)
        return out
    }

    private class Ranked(val weight: Double, val entry: Int, val chunk: Chunk)

    /** limit：最多给出多少个候选 */
    fun candidates(input: String, limit: Int = 300): List<Word> {
        if (input.isEmpty()) return emptyList()
        val g = speller.graph(input)
        if (g.end == 0) return emptyList()
        val first = lookup(g, 0)
        val userFirst = user?.matches(g, 0) ?: emptyMap()
        val out = ArrayList<Word>()
        val seen = HashSet<String>()
        fun add(w: Word) { if (out.size < limit && seen.add(w.text)) out.add(w) }

        val ends = (first.keys + userFirst.keys).sortedDescending()
        if (ends.firstOrNull() != g.end) sentence(g, first, userFirst)?.let(::add)
        for (end in ends) {
            userFirst[end]?.forEach { add(Word(it.text, end, it.code)) }
            val chunks = first[end] ?: continue
            val list = ArrayList<Ranked>()
            for (c in chunks) {
                val from = lexicon.entryStart(c.node)
                for (e in from until minOf(lexicon.entryStart(c.node + 1), from + limit)) {
                    list.add(Ranked(lexicon.weight(e) + c.credibility, e, c))
                }
            }
            list.sortWith { a, b -> if (a.weight != b.weight) b.weight.compareTo(a.weight) else a.entry.compareTo(b.entry) }
            for (x in list) {
                if (out.size >= limit) break
                add(Word(lexicon.string(x.entry), end, x.chunk.code, x.chunk.kind >= Kind.ABBREVIATION, x.chunk.allSingle))
            }
            if (end == g.end) completions(chunks).forEach(::add)
            if (out.size >= limit) break
        }
        return out
    }

    /** 四个音节以上时联想更长的词（中华人民 → 中华人民共和国） */
    private fun completions(chunks: List<Chunk>): List<Word> {
        class Found(val weight: Double, val entry: Int, val end: Int, val code: IntArray)
        val found = ArrayList<Found>()
        for (c in chunks) {
            if (c.code.size < 4 || c.kind >= Kind.ABBREVIATION) continue
            val queue = ArrayList<Pair<Int, IntArray>>()
            queue.add(c.node to c.code)
            var i = 0
            while (i < queue.size && queue.size < 500) {
                val (node, prefix) = queue[i++]
                for (k in lexicon.childStart(node) until lexicon.childStart(node + 1)) {
                    val code = prefix + lexicon.syllable(k)
                    queue.add(k to code)
                    if (lexicon.hasEntries(k)) {
                        val e = lexicon.entryStart(k)
                        found.add(Found(lexicon.weight(e), e, c.end, code))
                    }
                }
            }
        }
        return found.sortedByDescending { it.weight }.take(20)
            .map { Word(lexicon.string(it.entry), it.end, it.code, abbreviated = true) }
    }

    private class Step(val score: Double, val from: Int, val text: String, val code: IntArray, val kind: Int, val single: Boolean)

    private fun sentence(g: Graph, first: Map<Int, List<Chunk>>, userFirst: Map<Int, List<UserDictionary.Match>>): Word? {
        val best = arrayOfNulls<Step>(g.end + 1)
        best[0] = Step(0.0, -1, "", IntArray(0), Kind.NORMAL, true)
        for (i in 0 until g.end) {
            val here = best[i] ?: continue
            if (g.edges[i].isEmpty()) continue
            for ((end, chunks) in if (i == 0) first else lookup(g, i)) {
                var top = Double.NEGATIVE_INFINITY
                var at: Chunk? = null
                for (c in chunks) {
                    val w = lexicon.weight(lexicon.entryStart(c.node)) + c.credibility
                    if (w > top) { top = w; at = c }
                }
                val c = at ?: continue
                val score = here.score + top + WORD_PENALTY
                if (score > (best[end]?.score ?: Double.NEGATIVE_INFINITY)) {
                    best[end] = Step(score, i, lexicon.string(lexicon.entryStart(c.node)), c.code, c.kind, c.allSingle)
                }
            }
            for ((end, us) in if (i == 0) userFirst else user?.matches(g, i) ?: emptyMap()) {
                val u = us.firstOrNull() ?: continue
                val score = here.score + u.weight + WORD_PENALTY
                if (score > (best[end]?.score ?: Double.NEGATIVE_INFINITY)) {
                    best[end] = Step(score, i, u.text, u.code, Kind.NORMAL, false)
                }
            }
        }
        if (best[g.end] == null) return null
        val steps = ArrayList<Step>()
        var p = g.end
        while (p > 0) { val s = best[p]!!; steps.add(s); p = s.from }
        steps.reverse()
        return Word(steps.joinToString("") { it.text }, g.end, steps.flatMap { it.code.asList() }.toIntArray(),
            steps.any { it.kind >= Kind.ABBREVIATION }, steps.all { it.single })
    }

    /** 输入框里显示的切分：nihao → ni hao。按第一个候选的读音切，剩下的取代价最小的走法 */
    fun segmented(input: String, word: Word? = null): String {
        val g = speller.graph(input)
        val cuts = ArrayList<Int>()
        fun follow(k: Int, pos: Int): Boolean {
            val code = word!!.code
            if (k == code.size) return pos == word.end
            for (e in g.edges[pos]) {
                if (e.spellings.none { it.syllable == code[k] }) continue
                cuts.add(e.end)
                if (follow(k + 1, e.end)) return true
                cuts.removeAt(cuts.size - 1)
            }
            return false
        }
        if (word != null) follow(0, 0)
        val start = cuts.lastOrNull() ?: 0
        class Best(val cost: Double, val count: Int, val from: Int)
        val best = arrayOfNulls<Best>(g.end + 1)
        best[start] = Best(0.0, 0, start)
        for (i in start until g.end) {
            val b = best[i] ?: continue
            for (e in g.edges[i]) {
                val cost = b.cost - e.spellings.maxOf { it.credibility }
                val o = best[e.end]
                if (o != null && (o.cost < cost || o.cost == cost && o.count <= b.count + 1)) continue
                best[e.end] = Best(cost, b.count + 1, i)
            }
        }
        val tail = ArrayList<Int>()
        var p = g.end
        while (p > start) { val b = best[p] ?: break; tail.add(p); p = b.from }
        val parts = ArrayList<String>()
        var from = 0
        for (c in cuts + tail.reversed()) { parts.add(input.substring(from, c).replace("'", "")); from = c }
        if (from < input.length) parts.add(input.substring(from))
        return parts.joinToString(" ")
    }
}
