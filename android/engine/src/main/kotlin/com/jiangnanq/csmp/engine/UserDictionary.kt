package com.jiangnanq.csmp.engine

import java.io.File
import java.util.Locale
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.min

/**
 * 学习记录：选过的词下次排前面，分几次选成的词会记成新词。
 * 只存在 App 自己的目录里，不会离开手机。file 为 null 时只在内存里记（测试用）。
 */
class UserDictionary(private val file: File?, private val names: List<String>) {
    class Match(val text: String, val code: IntArray, val weight: Double)
    private class Item(val text: String, val code: IntArray, var count: Double, var tick: Int)

    private val items = HashMap<Int, ArrayList<Item>>()     // 按首音节分组
    private var tick = 0
    private var dirty = false

    init { load() }

    private fun load() {
        val s = try { file?.takeIf { it.exists() }?.readText() } catch (_: java.io.IOException) { null } ?: return
        val ids = HashMap<String, Int>()
        names.forEachIndexed { i, n -> ids.putIfAbsent(n, i) }
        for (line in s.lineSequence()) {
            val p = line.split('\t')
            if (p.size != 4) continue
            val count = p[2].toDoubleOrNull() ?: continue
            val t = p[3].toIntOrNull() ?: continue
            val code = p[1].split(' ').map { ids[it] ?: -1 }.toIntArray()
            if (code.any { it < 0 }) continue
            items.getOrPut(code[0]) { ArrayList() }.add(Item(p[0], code, count, t))
            tick = maxOf(tick, t)
        }
    }

    /** 越常用、越近用过的分越高 */
    private fun score(i: Item) = i.count * exp((i.tick - tick) / 400.0)

    fun learn(text: String, code: IntArray) {
        if (code.isEmpty() || code.size > 12 || text.isEmpty()) return
        tick++
        dirty = true
        val list = items.getOrPut(code[0]) { ArrayList() }
        val old = list.firstOrNull { it.text == text && it.code.contentEquals(code) }
        if (old != null) { old.count = score(old) + 1; old.tick = tick } else list.add(Item(text, code, 1.0, tick))
    }

    fun clear() { items.clear(); tick = 0; dirty = true; save() }

    fun matches(g: Graph, start: Int): Map<Int, List<Match>> {
        if (items.isEmpty()) return emptyMap()
        fun end(code: IntArray, k: Int, pos: Int): Int {
            if (k == code.size) return pos
            var best = -1
            for (e in g.edges[pos]) if (e.spellings.any { it.syllable == code[k] }) best = maxOf(best, end(code, k + 1, e.end))
            return best
        }
        val found = HashMap<Int, ArrayList<Pair<Double, Item>>>()
        for (h in g.edges[start].flatMapTo(HashSet()) { e -> e.spellings.map { it.syllable } }) {
            for (i in items[h] ?: continue) {
                val e = end(i.code, 0, start)
                if (e >= 0) found.getOrPut(e) { ArrayList() }.add(score(i) to i)
            }
        }
        return found.mapValues { (_, l) ->
            l.sortWith(compareByDescending<Pair<Double, Item>> { it.first }.thenByDescending { it.second.tick })
            // 与词库词频（ln，常用词约 10–17）放在同一尺度上比较
            l.map { (s, i) -> Match(i.text, i.code, min(18.0, 11 + ln(1 + s) * 2) + i.code.size) }
        }
    }

    fun save() {
        if (!dirty || file == null) return
        dirty = false
        var all: List<Item> = items.values.flatten()
        if (all.size > CAPACITY) {
            all = all.sortedByDescending(::score).take(CAPACITY * 4 / 5)
            items.clear()
            for (i in all) items.getOrPut(i.code[0]) { ArrayList() }.add(i)
        }
        val s = all.joinToString("\n") { i ->
            "${i.text}\t${i.code.joinToString(" ") { names[it] }}\t${String.format(Locale.ROOT, "%.3f", i.count)}\t${i.tick}"
        }
        try {   // 先写临时文件再改名，中途被系统结束也不会丢掉旧记录
            val tmp = File(file.path + ".tmp")
            tmp.writeText(s)
            if (!tmp.renameTo(file)) dirty = true
        } catch (_: java.io.IOException) { dirty = true }
    }

    private companion object { const val CAPACITY = 6000 }
}
