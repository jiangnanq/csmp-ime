package com.jiangnanq.csmp.engine

import java.io.File
import java.util.Calendar
import java.util.GregorianCalendar

/** 数据文件与各部件的入口；词典只在用到时打开。 */
class Engine(private val data: DataSource, scheme: String, userFile: File?) {
    private val table = SpellingTable(data.text("spelling.txt"))
    val user = UserDictionary(userFile, table.names)
    var scheme = scheme; private set
    private var speller = Speller(table, scheme)
    private val mainLexicon = Lexicon(data.map("main.lex"))
    private val keywordLexicon by lazy { Lexicon(data.map("bible.lex")) }
    var main = Decoder(mainLexicon, speller, user); private set
    private var keywordDecoder: Decoder? = null
    /** 经文关键字词典：按圣经词频把拼音转成汉字 */
    val keyword: Decoder get() = keywordDecoder ?: Decoder(keywordLexicon, speller, null).also { keywordDecoder = it }
    val bible by lazy { Bible(data.map("bible.dat"), table.names) }
    val traditional by lazy { Traditional(data.text("s2t.txt")) }
    val symbols by lazy { data.text("symbols.txt") }
    val alphabet get() = speller.alphabet

    fun setScheme(s: String) {
        if (s == scheme) return
        scheme = s
        speller = Speller(table, s)
        main = Decoder(mainLexicon, speller, user)
        keywordDecoder = null
    }
}

/** 简 → 繁：最长匹配词组，其余逐字转换（与电脑版的 OpenCC s2t 结果一致） */
class Traditional(text: String) {
    private val table = HashMap<String, String>()
    private var longest = 1

    init {
        for (line in text.lineSequence()) {
            val t = line.indexOf('\t')
            if (t <= 0) continue
            val k = line.substring(0, t)
            table[k] = line.substring(t + 1)
            longest = maxOf(longest, k.length)
        }
    }

    fun convert(s: String): String {
        val out = StringBuilder()
        var i = 0
        scan@ while (i < s.length) {
            for (k in minOf(longest, s.length - i) downTo 1) {
                val t = table[s.substring(i, i + k)] ?: continue
                out.append(t)
                i += k
                continue@scan
            }
            out.append(s[i++])
        }
        return out.toString()
    }
}

/** 日期时间：rq 日期、sj 时间、xq 星期、dt 日期时间、ts 时间戳（同电脑版 csmp_date.lua） */
object DateCommands {
    fun candidates(input: String, now: Calendar = GregorianCalendar()): List<String> {
        if (input !in setOf("rq", "sj", "xq", "dt", "ts")) return emptyList()
        fun two(n: Int) = n.toString().padStart(2, '0')
        val y = now.get(Calendar.YEAR)
        val mo = now.get(Calendar.MONTH) + 1
        val d = now.get(Calendar.DAY_OF_MONTH)
        val h = now.get(Calendar.HOUR_OF_DAY)
        val mi = now.get(Calendar.MINUTE)
        val date = "$y-${two(mo)}-${two(d)}"
        val time = "${two(h)}:${two(mi)}:${two(now.get(Calendar.SECOND))}"
        return when (input) {
            "rq" -> listOf(date, "${y}年${mo}月${d}日", "$y/${two(mo)}/${two(d)}",
                y.toString().map { "〇一二三四五六七八九"[it - '0'] }.joinToString("") + "年${mo}月${d}日")
            "sj" -> listOf("${two(h)}:${two(mi)}", time, "${h}点${mi}分")
            "xq" -> "日一二三四五六"[now.get(Calendar.DAY_OF_WEEK) - 1].let { listOf("星期$it", "周$it") }
            "dt" -> listOf("$date $time", "${date}T$time")
            else -> listOf((now.timeInMillis / 1000).toString())
        }
    }
}
