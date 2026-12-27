// 命令行测试：cli <数据目录> <方案> [--trad] <输入>...
// 输出格式与 tools/rtest.c 相同，便于和电脑版对照。`` 开头为引用，` 开头为关键字。
import Foundation

var args = Array(CommandLine.arguments.dropFirst())
Engine.dataDirectory = URL(fileURLWithPath: args.removeFirst())
let id = args.removeFirst()
var opt = Options(scheme: ["csmp": "quanpin", "csmp_sp": "mspy"][id] ?? id)
if args.first == "--trad" { opt.traditional = true; args.removeFirst() }
var time = args.first == "--time"
if time { args.removeFirst() }
let session = Session(engine: Engine(scheme: opt.scheme, userDictionary: nil), options: opt)
for a in args {
    session.reset()
    var keys = Substring(a), slowest = 0.0
    if keys.hasPrefix("``") { session.setMode(.reference); keys = keys.dropFirst(2) }
    else if keys.hasPrefix("`") { session.setMode(.keyword); keys = keys.dropFirst() }
    for c in keys {
        let t = DispatchTime.now().uptimeNanoseconds
        _ = session.type(c)
        slowest = max(slowest, Double(DispatchTime.now().uptimeNanoseconds - t) / 1e6)
    }
    print("[\(id)] \(a)" + (time ? String(format: "   最慢一键 %.1f ms", slowest) : ""))
    print("  preedit: \(session.preedit)" + (session.words.isEmpty ? "" : "  " + session.words.prefix(6).joined(separator: "/")))
    for (i, c) in session.candidates.prefix(9).enumerated() { print("  \(i + 1). \(c.text)") }
}
