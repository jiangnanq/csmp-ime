package com.jiangnanq.csmp.engine

import java.nio.ByteBuffer

/** 和合本经文与读音索引 */
class Bible(source: ByteBuffer, syllableNames: List<String>) {
    class Verse(val index: Int, val book: Int, val chapter: Int, val first: Int, val last: Int)

    private val head: ByteArray
    private val weight: ShortArray
    private val textOffset: IntArray
    private val hanOffset: IntArray
    private val text: CharArray
    private val han: CharArray          // 去掉标点的汉字
    private val syllable: ShortArray    // 与 han 逐字对应的读音
    private val bookStart: IntArray     // 每卷第一条的下标
    private val firstLetter = CharArray(syllableNames.size) { syllableNames[it].firstOrNull() ?: ' ' }

    init {
        val f = BinFile(source)
        head = f.bytes(0)
        weight = f.shorts(1)
        textOffset = f.ints(2)
        hanOffset = f.ints(3)
        text = f.chars(4)
        han = f.chars(5)
        syllable = f.shorts(6)
        val starts = ArrayList<Int>()
        for (i in weight.indices) if (byte(i * 4) > starts.size) starts.add(i)
        starts.add(weight.size)
        bookStart = starts.toIntArray()
    }

    private fun byte(i: Int) = head[i].toInt() and 0xFF
    private fun weight(v: Int) = weight[v].toInt() and 0xFFFF
    fun verse(i: Int) = Verse(i, byte(i * 4), byte(i * 4 + 1), byte(i * 4 + 2), byte(i * 4 + 3))
    fun text(i: Int) = String(text, textOffset[i], textOffset[i + 1] - textOffset[i])
    private fun hanString(at: Int, n: Int) = String(han, at, n)

    fun chapterCount(book: Int) = verse(bookStart[book] - 1).chapter
    fun chapter(book: Int, chapter: Int): List<Verse> =
        (bookStart[book - 1] until bookStart[book]).map(::verse).filter { it.chapter == chapter }

    // ---- 关键字

    /** 同一读音的一个词（如 男人 / 南人）及含有它的经文 */
    class Group internal constructor(val word: String, internal val rank: Int) {
        val verses = ArrayList<Int>()
        internal val seen = HashSet<Int>()
        internal var hits = 0
        internal var clean = 0
        internal val before = HashMap<Char, Int>()
        internal val after = HashMap<Char, Int>()
        /** 不跨标点的出现次数；若前后几乎总是同一个字（迦南人），说明只是长词的一部分，降权 */
        internal val score: Int get() {
            val m = maxOf(before.values.maxOrNull() ?: 0, after.values.maxOrNull() ?: 0)
            return if (hits >= 3 && m * 2 >= hits) clean - m else clean
        }
    }

    /** 经文原文（不计「神」前的空格）里是否连着出现 w */
    private fun containsUnbroken(v: Int, w: String): Boolean {
        val end = textOffset[v + 1]
        for (s in textOffset[v] until end) {
            if (text[s] != w[0]) continue
            var i = s
            var k = 0
            while (i < end && k < w.length) {
                if (text[i] == w[k]) k++ else if (text[i] != SPACE) break
                i++
            }
            if (k == w.length) return true
        }
        return false
    }

    /** found 返回 false 表示这一节不用再找 */
    private inline fun scan(n: Int, match: (Int) -> Boolean, found: (verse: Int, at: Int) -> Boolean) {
        var v = 0
        var hits = 0
        var i = 0
        val total = han.size - n
        while (i <= total) {
            if (match(i)) {
                while (hanOffset[v + 1] <= i) v++
                if (i + n <= hanOffset[v + 1]) {
                    if (!found(v, i)) { i = hanOffset[v + 1]; continue }
                    if (++hits >= MAX_HITS) return
                }
            }
            i++
        }
    }

    /**
     * 先按读音找（不受同音字转换错误影响），再按汉字找，纯首字母时按首字母找。
     * 结果按实际的词分组，常用的在前；同一组内引用次数多的在前。
     */
    fun search(codes: List<IntArray>, phrases: List<String>, initials: String?): List<Group> {
        val groups = LinkedHashMap<String, Group>()
        fun add(w: String, v: Int, at: Int, n: Int) {
            val g = groups.getOrPut(w) { Group(w, groups.size) }
            g.hits++
            if (containsUnbroken(v, w)) g.clean++
            if (at >= 0) {
                if (at > hanOffset[v]) g.before.merge(han[at - 1], 1, Int::plus)
                if (at + n < hanOffset[v + 1]) g.after.merge(han[at + n], 1, Int::plus)
            }
            if (g.seen.add(v)) g.verses.add(v)
        }
        for (c in codes) {
            val n = c.size
            val key = ShortArray(n) { c[it].toShort() }
            scan(n, { i -> syllable[i] == key[0] && (1 until n).all { syllable[i + it] == key[it] } }) { v, i ->
                add(hanString(i, n), v, i, n); true
            }
        }
        for (p in phrases) {
            if (p in groups) continue
            val n = p.length
            scan(n, { i -> han[i] == p[0] && (1 until n).all { han[i + it] == p[it] } }) { v, _ -> add(p, v, -1, n); false }
        }
        if (initials != null) {
            val n = initials.length
            scan(n, { i -> letter(i) == initials[0] && (1 until n).all { letter(i + it) == initials[it] } }) { v, i ->
                add(hanString(i, n), v, i, n); true
            }
        }
        val order = groups.values.map { it to it.score }
            .sortedWith(compareByDescending<Pair<Group, Int>> { it.second }.thenBy { it.first.rank }).map { it.first }
        for (g in order) g.verses.sortWith(compareByDescending<Int> { weight(it) }.thenBy { it })
        return order
    }
    private fun letter(i: Int) = firstLetter[syllable[i].toInt() and 0xFFFF]

    // ---- 格式

    /** 候选格式，顺序同电脑版 csmp_common.yaml 的 bible/formats */
    enum class Format(val title: String) {
        TEXT_REF("经文（出处）"), REF_TEXT("出处 经文"), TEXT("只要经文"), REF("只要出处")
    }

    fun render(f: Format, vs: List<Verse>, keepShenSpace: Boolean): String {
        val a = vs.first()
        val z = vs.last()
        fun label(v: Verse) = if (v.first == v.last) "${v.first}" else "${v.first}-${v.last}"
        fun clean(v: Verse) = text(v.index).let { if (keepShenSpace) it else it.replace("\u3000", "") }
        val ref = "${Book.all[a.book - 1].name} ${a.chapter}:" + if (vs.size > 1) "${a.first}-${z.last}" else label(a)
        return when (f) {
            Format.TEXT_REF -> vs.joinToString("", transform = ::clean) + "（$ref）"
            Format.REF_TEXT ->
                if (vs.size == 1) "$ref ${clean(a)}"
                else "$ref " + vs.joinToString("") { v ->
                    label(v).map { if (it.isDigit()) "⁰¹²³⁴⁵⁶⁷⁸⁹"[it - '0'] else it }.joinToString("") + clean(v)
                }
            Format.TEXT -> vs.joinToString("", transform = ::clean)
            Format.REF -> ref
        }
    }

    private companion object { const val MAX_HITS = 5000; const val SPACE = '\u3000' }
}
