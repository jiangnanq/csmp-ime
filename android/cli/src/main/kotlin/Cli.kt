// 命令行测试：cli <数据目录> <方案> [--trad] [--time] <输入>...
// 输出格式与 ios/tools/cli 相同，便于逐条对照。`` 开头为引用，` 开头为关键字。
import com.jiangnanq.csmp.engine.*
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

class Directory(private val dir: File) : DataSource {
    override fun map(name: String): ByteBuffer =
        RandomAccessFile(File(dir, name), "r").use { it.channel.map(FileChannel.MapMode.READ_ONLY, 0, it.length()) }
    override fun text(name: String) = File(dir, name).readText()
}

fun main(argv: Array<String>) {
    val args = argv.toMutableList()
    val data = Directory(File(args.removeAt(0)))
    if (args[0] == "--session-test") return sessionTest(data)
    val id = args.removeAt(0)
    val scheme = mapOf("csmp" to "quanpin", "csmp_sp" to "mspy")[id] ?: id
    val trad = args.remove("--trad")
    val time = args.remove("--time")
    val session = Session(Engine(data, scheme, null), Options(scheme = scheme, traditional = trad))
    for (a in args) {
        session.reset()
        var keys = a
        if (keys.startsWith("``")) { session.setMode(Session.Mode.REFERENCE); keys = keys.drop(2) }
        else if (keys.startsWith("`")) { session.setMode(Session.Mode.KEYWORD); keys = keys.drop(1) }
        var slowest = 0.0
        for (c in keys) {
            val t = System.nanoTime()
            session.type(c)
            slowest = maxOf(slowest, (System.nanoTime() - t) / 1e6)
        }
        println("[$id] $a" + if (time) "   最慢一键 %.1f ms".format(slowest) else "")
        println("  preedit: ${session.preedit}" + if (session.words.isEmpty()) "" else "  " + session.words.take(6).joinToString("/"))
        session.candidates.take(9).forEachIndexed { i, c -> println("  ${i + 1}. ${c.text}") }
    }
}
