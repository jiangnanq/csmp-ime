package com.jiangnanq.csmp.engine

import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min

/** 拼写类型，数字越小越可信 */
object Kind { const val NORMAL = 0; const val ABBREVIATION = 2; const val COMPLETION = 3 }

class Spelling(val syllable: Int, val kind: Int, val credibility: Double)
class Edge(val end: Int, val spellings: List<Spelling>)
class Graph(val edges: Array<List<Edge>>, val end: Int)

/** spelling.txt 的内容，各方案共用 */
class SpellingTable(text: String) {
    class Scheme(val alphabet: String, val lines: List<String>)
    var names: List<String> = emptyList(); private set
    val schemes = HashMap<String, Scheme>()

    init {
        var name = ""
        var alphabet = ""
        var lines = ArrayList<String>()
        for (line in text.lineSequence()) {
            when {
                line.isEmpty() -> {}
                line.startsWith("S\t") -> names = line.substring(2).split(' ')
                line.startsWith("P\t") -> {
                    if (name.isNotEmpty()) schemes[name] = Scheme(alphabet, lines)
                    val p = line.split('\t')
                    name = p[1]; alphabet = p[2]; lines = ArrayList()
                }
                else -> lines.add(line)
            }
        }
        schemes[name] = Scheme(alphabet, lines)
    }
}

/** 拼音方案：按键拼写 → 音节。规则在生成数据时已展开。 */
class Speller(source: SpellingTable, scheme: String) {
    val alphabet: String
    private val table = HashMap<Long, List<Spelling>>()
    private var maxLength = 0

    init {
        val s = source.schemes[scheme] ?: source.schemes.getValue("quanpin")
        alphabet = s.alphabet
        for (line in s.lines) {
            val (key, list) = line.split('\t')
            maxLength = max(maxLength, key.length)
            table[key(key, 0, key.length)] = list.split(',').map {
                val f = it.split(':')
                Spelling(f[0].toInt(), f[1].toInt(), f[2].toDouble())
            }
        }
    }

    private fun key(s: String, from: Int, to: Int): Long {
        var k = 0L
        for (i in from until to) k = (k shl 8) or s[i].code.toLong()
        return k
    }

    /**
     * 音节切分图，算法同 Rime 的 Syllabifier：
     * 只保留能走到最远处的边；有正常拼写的走法时，丢掉同一段的简拼走法。
     */
    fun graph(input: String): Graph {
        val n = input.length
        val edges = Array<List<Edge>>(n + 1) { emptyList() }
        val vertex = IntArray(n + 1) { -1 }
        vertex[0] = Kind.NORMAL
        var farthest = 0
        for (i in 0 until n) {
            if (vertex[i] < 0) continue
            val here = ArrayList<Edge>()
            for (len in 1..min(maxLength, n - i)) {
                val sp = table[key(input, i, i + len)] ?: continue
                var end = i + len
                while (end < n && input[end] == '\'') end++
                here.add(Edge(end, sp))
                val kind = max(vertex[i], sp.minOf { it.kind })
                vertex[end] = min(if (vertex[end] < 0) Kind.COMPLETION else vertex[end], kind)
                farthest = max(farthest, end)
            }
            edges[i] = here
        }
        if (farthest < n) {     // 末尾没打完的音节
            val count = n - farthest
            val found = java.util.TreeMap<Int, Double>()
            if (count < 8) {
                val tail = key(input, farthest, n)
                for ((k, sp) in table) {
                    var length = 0
                    var x = k
                    while (x > 0) { length++; x = x shr 8 }
                    if (length > count && k shr (8 * (length - count)) == tail) {
                        for (s in sp) if (s.kind == Kind.NORMAL) found[s.syllable] = s.credibility + ln(0.5)
                    }
                }
            }
            if (found.isNotEmpty()) {
                edges[farthest] = edges[farthest] + Edge(n, found.map { Spelling(it.key, Kind.COMPLETION, it.value) })
                vertex[n] = Kind.COMPLETION
                farthest = n
            }
        }
        val good = BooleanArray(n + 1)
        good[farthest] = true
        val last = vertex[farthest]
        for (i in farthest - 1 downTo 0) {
            if (vertex[i] < 0) continue
            val kept = edges[i].filter { good[it.end] }
                .map { e -> Edge(e.end, e.spellings.filter { it.kind <= last }) }
                .filter { it.spellings.isNotEmpty() }
            if (vertex[i] > last || kept.isEmpty()) edges[i] = emptyList() else { edges[i] = kept; good[i] = true }
        }
        return Graph(edges, farthest)
    }
}
