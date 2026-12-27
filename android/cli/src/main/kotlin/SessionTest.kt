// 操作流程测试，与 ios/tools/session_test 对应
import com.jiangnanq.csmp.engine.*
import com.jiangnanq.csmp.engine.Session.Mode.*
import java.io.File
import java.util.Random
import kotlin.system.exitProcess

fun sessionTest(data: DataSource) {
    val file = File.createTempFile("csmp-session-test", ".txt").apply { delete() }
    var failed = 0
    fun check(ok: Boolean, what: String) { if (!ok) { failed++; println("失败：$what") } }
    fun make(o: Options = Options()) = Session(Engine(data, o.scheme, file), o)
    fun Session.keys(t: String) = t.forEach { type(it) }
    fun Session.at(t: String) = candidates.indexOfFirst { it.text == t }

    // 分段选词、退格还原、学成新词
    var s = make()
    s.keys("nihaoshijie")
    check(s.select(s.at("你")) == null && s.preedit.startsWith("你"), "选了一部分后继续：${s.preedit}")
    while (s.input.isNotEmpty() && s.preedit.startsWith("你")) s.backspace()
    check(s.isComposing, "删掉剩余拼音后，还能退回已选的字")
    s.reset(); check(!s.isComposing && s.candidates.isEmpty(), "清空")
    s.keys("shi"); check(s.candidates[0].text == "是", "shi 首选 ${s.candidates[0].text}")
    s.learning = false
    repeat(2) { s.reset(); s.keys("shi"); s.select(s.at("诗")) }
    s.keys("shi"); check(s.candidates[0].text == "是", "无痕输入不记录")
    s.learning = true
    repeat(2) { s.reset(); s.keys("shi"); check(s.select(s.at("诗")) == "诗", "选诗") }
    s.keys("shi"); check(s.candidates[0].text == "诗", "选过的字排到前面")
    s.reset(); s.engine.user.save()
    val again = make(); again.keys("shi"); check(again.candidates[0].text == "诗", "学习记录重开后还在")
    again.engine.user.clear(); again.reset(); again.keys("shi"); check(again.candidates[0].text == "是", "清除学习记录")

    // 空格、回车
    s = make(); s.keys("nihao"); check(s.commitFirst() == "你好" && !s.isComposing, "空格上屏")
    s.keys("nihao"); check(s.commitReturn() == "nihao", "回车上屏字母")
    check(!s.type('A') && !s.type('1') && !s.type('，') && !s.isComposing, "不属于拼音的键直接上屏")
    check(!s.backspace(), "没有输入时退格交给文本")

    // 引用：选书卷、格式、范围、非法按键
    s.setMode(REFERENCE); s.keys("shi")
    check(s.candidates.map { it.text } == listOf("士师记", "诗篇", "使徒行传"), "书卷提示 ${s.candidates.map { it.text }}")
    check(s.select(1) == null && s.input == "psa", "选书卷后接着打章节")
    s.keys("23:1"); check(s.candidates.size == 4 && s.candidates[3].text == "诗篇 23:1", "四种格式")
    s.setFormat(3); check(s.candidates[0].text == "诗篇 23:1", "换格式")
    check(s.commitFirst() == "诗篇 23:1" && s.mode == PINYIN, "上屏后回到拼音")
    s.setMode(REFERENCE); s.keys("shi23"); check(s.preedit.startsWith("诗篇 23（共6节"), "标题：${s.preedit}")
    s.reset(); s.setMode(REFERENCE); s.keys("yhfy3:16"); check(s.format == 0, "换了章节，格式回到默认")
    check(!s.type(',') && !s.type(':') && !s.type('a') && s.input == "yhfy3:16", "不合格式的键不接受")
    s.keys("-18"); check(s.candidates[1].text.startsWith("约翰福音 3:16-18 ¹⁶「神爱世人"), "多节带节号")
    repeat(20) { s.backspace() }; check(!s.isComposing, "一直退格会退出经文模式")
    s.setMode(REFERENCE); s.keys("yhfy99"); check(s.candidates.isEmpty() && s.commitFirst() == "yhfy99", "没有的章节")
    s.setMode(REFERENCE); s.keys("yhfy3.16"); check(s.input == "yhfy3:16", ". 等于 :")

    // 关键字：带入拼音、换词、高亮、上屏干净
    s.reset(); s.keys("nanren"); s.setMode(KEYWORD)
    check(s.words == listOf("男人", "南人"), "同音词 ${s.words}")
    s.chooseWord(1); check("迦南人" in s.candidates[0].text, "换词")
    val r = s.candidates[0].highlight.firstOrNull()?.let { s.candidates[0].text.substring(it) }
    check(r == "南人", "高亮位置 $r")
    s.reset(); s.setMode(KEYWORD); s.keys("ai"); check(s.candidates.isEmpty(), "单字不搜")
    s.reset(); s.setMode(KEYWORD); s.keys("aishihengjiurennai")
    check(s.commitReturn().endsWith("（哥林多前书 13:4）"), "回车上屏第一条")

    // 设置
    s = make(Options(traditional = true)); s.setMode(REFERENCE); s.keys("yhfy3:16")
    check(s.candidates[3].text == "約翰福音 3:16" && "神愛世人" in s.candidates[0].text, "繁体")
    s.reset(); s.keys("zhonghua"); check(s.commitFirst() == "中華", "繁体拼音")
    s.options = Options(keepShenSpace = true)
    s.setMode(REFERENCE); s.keys("gen1:1"); check(s.candidates[2].text == "起初，　神创造天地。", "保留神前空格")
    s.reset(); s.options = Options(scheme = "mspy")
    s.keys("nihk"); check(s.candidates.firstOrNull()?.text == "你好", "切到微软双拼")
    s.reset(); s.setMode(REFERENCE); s.keys("yifusouu3:1"); check(s.preedit.startsWith("以弗所书 3:1"), "双拼打书名 ${s.preedit}")
    s.reset(); s.keys("x;"); check(s.candidates.firstOrNull()?.text in listOf("行", "性", "星", "形", "型"), "; 键")
    s.options = Options(scheme = "xiaohe"); s.reset(); s.keys("nihc"); check(s.candidates.firstOrNull()?.text == "你好", "小鹤")
    s.options = Options(scheme = "ziranma"); s.reset(); s.keys("nihk"); check(s.candidates.firstOrNull()?.text == "你好", "自然码")

    // 乱按不会崩
    s = make()
    val rnd = Random(7)
    val keys = "abcdefghijklmnopqrstuvwxyz;':-0123456789."
    val end = System.nanoTime() + 8_000_000_000
    var n = 0
    var slow = 0L
    while (System.nanoTime() < end) {
        val t = System.nanoTime()
        when (rnd.nextInt(24)) {
            0 -> s.select(rnd.nextInt(12))
            1 -> s.setMode(Session.Mode.entries[rnd.nextInt(3)])
            2, 3 -> s.backspace()
            4 -> s.commitFirst()
            5 -> s.chooseWord(rnd.nextInt(4))
            6 -> s.setFormat(rnd.nextInt(4))
            else -> s.type(keys[rnd.nextInt(keys.length)])
        }
        slow = maxOf(slow, System.nanoTime() - t)
        n++
        if (s.input.length > 40) s.reset()
    }
    println("随机操作 $n 次，最慢 ${slow / 1_000_000} ms")
    file.delete()
    println(if (failed == 0) "全部通过" else "$failed 项失败")
    exitProcess(if (failed == 0) 0 else 1)
}
