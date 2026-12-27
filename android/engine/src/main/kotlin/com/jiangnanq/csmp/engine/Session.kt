package com.jiangnanq.csmp.engine

/** text：显示并上屏的文字（已按简繁开关转换）；highlight：关键字在 text 里的位置 */
class Candidate(val text: String, val kind: Kind, val comment: String = "", val highlight: List<IntRange> = emptyList()) {
    sealed interface Kind {
        class Pinyin(val word: Word) : Kind     // 拼音候选
        data object Plain : Kind                // 日期时间
        data object Verse : Kind                // 经文
        class BookHint(val book: Int) : Kind    // 书卷提示，选中后接着打章节
    }
}

data class Options(
    val scheme: String = "quanpin",
    val traditional: Boolean = false,
    val keepShenSpace: Boolean = false,
    val format: Int = 0,                        // 默认经文格式
)

/** 一次输入的状态：按键进来，候选和上屏文字出去。不依赖安卓，可在电脑上测试。 */
class Session(val engine: Engine, options: Options = Options()) {
    enum class Mode { PINYIN, REFERENCE, KEYWORD }

    var options = options
        set(v) { if (v != field) { field = v; engine.setScheme(v.scheme); refresh() } }
    /** 密码框、无痕输入：不记学习记录 */
    var learning = true

    var mode = Mode.PINYIN; private set
    var input = ""; private set
    var preedit = ""; private set
    var candidates: List<Candidate> = emptyList(); private set
    /** 关键字模式：同音的词；引用模式下为空 */
    var words: List<String> = emptyList(); private set
    var wordIndex = 0; private set
    /** 引用模式：当前格式（按「书卷+章」记，换了章节回到默认） */
    var format = options.format; private set
    var hasLocation = false; private set
    private var formatKey = ""
    private class Confirmed(val word: Word, val raw: String)
    private val confirmed = ArrayList<Confirmed>()
    private var groups: List<Bible.Group> = emptyList()
    private val resolved = HashMap<String, List<Int>>()
    private val out = ArrayList<Candidate>()

    init { engine.setScheme(options.scheme) }

    val isComposing get() = mode != Mode.PINYIN || input.isNotEmpty() || confirmed.isNotEmpty()

    // ---- 输入

    /** 切换经文模式；已经打了的拼音会带过去（shenaishiren 后点「搜经文」） */
    fun setMode(m: Mode) {
        mode = m
        confirmed.clear()
        if (m != Mode.REFERENCE) input = input.filterNot { it.isDigit() || it == ':' || it == '-' }
        wordIndex = 0
        refresh()
    }

    /** 返回 false 表示这个键不属于当前输入，由键盘直接上屏 */
    fun type(c: Char): Boolean {
        val letter = c in 'a'..'z' || c == ';' && ';' in engine.alphabet
        when (mode) {
            Mode.PINYIN -> if (!(letter && !(c == ';' && input.isEmpty()) || c == '\'' && input.isNotEmpty())) return false
            Mode.KEYWORD -> if (!letter) return false
            Mode.REFERENCE -> {     // 只支持 书卷 + 章[:节[-节]]，与电脑版相同
                val k = if (c == '.' || c == '：') ':' else c
                if (!(letter || !c.isLetter()) || !REFERENCE_PREFIX.matches(input + k)) return false
                input += k
                refresh()
                return true
            }
        }
        input += c
        wordIndex = 0
        refresh()
        return true
    }

    /** 返回 false 表示没有可删的，由键盘去删文本 */
    fun backspace(): Boolean {
        if (!isComposing) return false
        if (input.isNotEmpty()) input = input.dropLast(1)
        else if (confirmed.isNotEmpty()) input = confirmed.removeAt(confirmed.size - 1).raw
        else mode = Mode.PINYIN
        wordIndex = 0
        refresh()
        return true
    }

    fun reset() {
        mode = Mode.PINYIN
        input = ""
        confirmed.clear()
        wordIndex = 0
        refresh()
    }

    // ---- 选择

    /** 选第 i 个候选；返回要上屏的文字，null 表示输入还没完 */
    fun select(i: Int): String? {
        val c = candidates.getOrNull(i) ?: return null
        when (val k = c.kind) {
            Candidate.Kind.Plain, Candidate.Kind.Verse -> { reset(); return c.text }
            is Candidate.Kind.BookHint -> { input = Book.all[k.book - 1].english[0]; refresh(); return null }
            is Candidate.Kind.Pinyin -> {
                confirmed.add(Confirmed(k.word, input.substring(0, k.word.end)))
                input = input.substring(k.word.end)
                if (input.isNotEmpty()) { refresh(); return null }
                return finish()
            }
        }
    }

    private fun confirmedText() = confirmed.joinToString("") { it.word.text }

    private fun finish(): String {
        val text = confirmedText()
        if (learning) {
            val code = confirmed.flatMap { it.word.code.asList() }.toIntArray()
            if (confirmed.size > 1) confirmed.forEach { engine.user.learn(it.word.text, it.word.code) }
            if (code.size <= 8) engine.user.learn(text, code)
        }
        reset()
        return convert(text)
    }

    /** 空格：上屏第一个候选；没有候选时原样上屏 */
    fun commitFirst(): String {
        while (isComposing) {
            val first = candidates.firstOrNull() ?: return commitRaw()
            if (first.kind is Candidate.Kind.BookHint) { reset(); return first.text }
            select(0)?.let { return it }
        }
        return ""
    }

    /** 回车：拼音原样上屏；经文模式上屏第一个候选（同电脑版） */
    fun commitReturn(): String = if (mode != Mode.PINYIN && candidates.isNotEmpty()) commitFirst() else commitRaw()

    private fun commitRaw(): String {
        val s = convert(confirmedText()) + input
        reset()
        return s
    }

    fun chooseWord(i: Int) {
        if (i !in groups.indices) return
        wordIndex = i
        out.clear()
        listVerses()
        candidates = out.toList()
    }

    fun setFormat(i: Int) { format = i; refresh() }

    // ---- 候选

    private fun convert(s: String) = if (options.traditional) engine.traditional.convert(s) else s

    private fun refresh() {
        out.clear()
        words = emptyList()
        groups = emptyList()
        hasLocation = false
        preedit = ""
        when (mode) {
            Mode.PINYIN -> refreshPinyin()
            Mode.REFERENCE -> refreshReference()
            Mode.KEYWORD -> refreshKeyword()
        }
        candidates = out.toList()
    }

    private fun refreshPinyin() {
        if (input.isEmpty()) return
        val d = engine.main
        val found = d.candidates(input)
        preedit = convert(confirmedText()) + d.segmented(input, found.firstOrNull())
        if (confirmed.isEmpty()) DateCommands.candidates(input).mapTo(out) { Candidate(it, Candidate.Kind.Plain) }
        found.mapTo(out) { Candidate(convert(it.text), Candidate.Kind.Pinyin(it)) }
    }

    /** 引用：先认固定写法，再把按键当拼音转成汉字对照书名 */
    private fun resolve(letters: String): List<Int> {
        Book.aliases[letters]?.let { return it }
        return resolved.getOrPut(engine.scheme + ":" + letters) {
            for (d in listOf(engine.keyword, engine.main)) {
                d.candidates(letters, 20).filter { it.end == letters.length }.take(3)
                    .firstNotNullOfOrNull { Book.names[it.text] }?.let { return@getOrPut it }
            }
            emptyList()
        }
    }

    private fun refreshReference() {
        preedit = input
        val letters = LETTERS.find(input)?.value ?: return
        val rest = input.substring(letters.length)
        val exact = resolve(letters).sorted()
        val more = Book.aliases.filterKeys { it.startsWith(letters) }.values.flatten().toSortedSet() - exact.toSet()
        var list = (exact + more).take(9)
        val top = list.firstOrNull() ?: return
        val bible = engine.bible
        preedit = convert(Book.all[top - 1].name)
        if (rest.isEmpty()) {
            list.mapTo(out) { b ->
                val n = bible.chapterCount(b)
                Candidate(convert(Book.all[b - 1].name), Candidate.Kind.BookHint(b), if (n > 1) "共${n}章" else "只有一章")
            }
            return
        }
        preedit += " $rest"
        if (exact.isEmpty()) list = listOf(top)
        val c = rest.split(':', '-').firstNotNullOfOrNull { it.toIntOrNull() } ?: return
        var from: Int? = null
        var to: Int? = null
        if (':' in rest) {
            val p = rest.substringAfter(':').split('-')
            from = p[0].toIntOrNull()
            to = p.getOrNull(1)?.toIntOrNull()
        } else if ('-' in rest) {
            to = rest.substringAfter('-').toIntOrNull()     // 一章的书卷：5-7 是节
        }
        val key = letters + c
        if (key != formatKey) { formatKey = key; format = options.format }
        val all = Bible.Format.entries
        for (b in list) {
            var ch = c
            var a = from
            if (bible.chapterCount(b) == 1 && a == null && (ch > 1 || to != null)) { a = ch; ch = 1 }
            val verses = bible.chapter(b, ch)
            if (verses.isEmpty()) continue
            val title = convert(Book.all[b - 1].name) + " " + rest  // 标题跟第一条结果走（shi23 是诗篇，士师记没有 23 章）
            if (a != null) {
                val end = maxOf(a, to ?: a)
                val hit = verses.filter { it.last >= a && it.first <= end }
                if (hit.isEmpty()) continue
                if (out.isEmpty()) preedit = title
                for (k in all.indices) addVerse(bible.render(all[(format + k) % all.size], hit, options.keepShenSpace))
            } else {
                if (out.isEmpty()) preedit = "$title（共${verses.last().last}节）"
                for (v in verses) addVerse(bible.render(all[format], listOf(v), options.keepShenSpace))
            }
        }
        hasLocation = out.isNotEmpty()
    }

    private fun addVerse(simplified: String, word: String? = null) {
        val marks = ArrayList<IntRange>()
        if (word != null) {
            var i = simplified.indexOf(word)
            while (i >= 0) { marks.add(i until i + word.length); i = simplified.indexOf(word, i + word.length) }
        }
        out.add(Candidate(convert(simplified), Candidate.Kind.Verse, highlight = marks))
    }

    private fun refreshKeyword() {
        preedit = input
        if (input.isEmpty()) return
        val phrases = ArrayList<String>()
        val codes = ArrayList<IntArray>()
        var byInitials = false
        for (d in listOf(engine.keyword, engine.main)) {
            val isBible = d === engine.keyword
            for (w in d.candidates(input, 60).filter { it.end == input.length && it.text.codePointCount(0, it.text.length) >= 2 }.take(2)) {
                if (w.text !in phrases) phrases.add(w.text)
                if (!isBible && w.allSingleKeys && w.code.size >= 3) byInitials = true
                else if ((isBible || !w.abbreviated) && codes.none { it.contentEquals(w.code) }) codes.add(w.code)
            }
        }
        preedit = engine.main.segmented(input, engine.main.candidates(input, 1).firstOrNull())
        if (phrases.isEmpty()) return
        groups = engine.bible.search(codes, phrases, if (byInitials && input.length >= 3) input else null)
        words = groups.map { convert(it.word) }
        listVerses()
    }

    /** 当前词的经文在前，其余同音词接在后面 */
    private fun listVerses() {
        if (groups.isEmpty()) return
        wordIndex = minOf(wordIndex, groups.size - 1)
        val seen = HashSet<Int>()
        val f = Bible.Format.entries.getOrElse(options.format) { Bible.Format.TEXT_REF }
        for (g in listOf(groups[wordIndex]) + groups.filterIndexed { i, _ -> i != wordIndex }) for (v in g.verses) {
            if (!seen.add(v)) continue
            if (out.size >= MAX_RESULTS) return
            addVerse(engine.bible.render(f, listOf(engine.bible.verse(v)), options.keepShenSpace), g.word)
        }
    }

    private companion object {
        const val MAX_RESULTS = 50      // 同电脑版 bible/max_results
        val REFERENCE_PREFIX = Regex("[0-9]?[a-z;]*([0-9]+(:[0-9]*)?(-[0-9]*)?)?")
        val LETTERS = Regex("^[0-9]?[a-z;]+")
    }
}
