// 操作流程测试：session_test <数据目录>
import Foundation

Engine.dataDirectory = URL(fileURLWithPath: CommandLine.arguments[1])
let file = FileManager.default.temporaryDirectory.appendingPathComponent("csmp-session-test.txt")
try? FileManager.default.removeItem(at: file)
var failed = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { failed += 1; print("失败（第 \(line) 行）：\(what)") } }
func make(_ o: Options = Options()) -> Session { Session(engine: Engine(scheme: o.scheme, userDictionary: file), options: o) }
func type(_ s: Session, _ t: String) { for c in t { _ = s.type(c) } }
func index(_ s: Session, _ t: String) -> Int { s.candidates.firstIndex { $0.text == t } ?? -1 }

// 分段选词、退格还原、学成新词
var s = make()
type(s, "nihaoshijie")
check(s.select(index(s, "你")) == nil && s.preedit.hasPrefix("你"), "选了一部分后继续：\(s.preedit)")
check(s.backspace() == true, "退格")
type(s, "")
while s.input.count > 0 && s.preedit.hasPrefix("你") { _ = s.backspace() }
check(s.isComposing, "删掉剩余拼音后，还能退回已选的字")
s.reset(); check(!s.isComposing && s.candidates.isEmpty, "清空")
type(s, "zhangsanfengwu")
let rare = s.candidates.first!.text
s.reset()
type(s, "shi"); check(s.candidates[0].text == "是", "shi 首选 \(s.candidates[0].text)")
for _ in 0..<2 { s.reset(); type(s, "shi"); check(s.select(index(s, "诗")) == "诗", "选诗") }
type(s, "shi"); check(s.candidates[0].text == "诗", "选过的字排到前面")
s.reset(); s.engine.user.save()
let again = make(); type(again, "shi"); check(again.candidates[0].text == "诗", "学习记录重开后还在")
again.engine.user.clear(); again.reset(); type(again, "shi"); check(again.candidates[0].text == "是", "清除学习记录")
_ = rare

// 空格、回车
s = make(); type(s, "nihao"); check(s.commitFirst() == "你好" && !s.isComposing, "空格上屏")
type(s, "nihao"); check(s.commitReturn() == "nihao", "回车上屏字母")
check(s.type("A") == false && s.type("1") == false && s.type("，") == false && !s.isComposing, "不属于拼音的键直接上屏")
check(s.backspace() == false, "没有输入时退格交给文本")

// 引用：选书卷、格式、范围、非法按键
s.setMode(.reference); type(s, "shi")
check(s.candidates.map(\.text) == ["士师记", "诗篇", "使徒行传"], "书卷提示 \(s.candidates.map(\.text))")
check(s.select(1) == nil && s.input == "psa", "选书卷后接着打章节")
type(s, "23:1"); check(s.candidates.count == 4 && s.candidates[3].text == "诗篇 23:1", "四种格式")
s.setFormat(3); check(s.candidates[0].text == "诗篇 23:1", "换格式")
check(s.commitFirst() == "诗篇 23:1" && s.mode == .pinyin, "上屏后回到拼音")
s.setMode(.reference); type(s, "shi23"); check(s.preedit.hasPrefix("诗篇 23（共6节"), "标题：\(s.preedit)")
s.reset(); s.setMode(.reference); type(s, "yhfy3:16"); check(s.format == 0, "换了章节，格式回到默认")
check(s.type(",") == false && s.type(":") == false && s.type("a") == false && s.input == "yhfy3:16", "不合格式的键不接受")
type(s, "-18"); check(s.candidates[1].text.hasPrefix("约翰福音 3:16-18 ¹⁶「神爱世人"), "多节带节号")
for _ in 0..<20 { _ = s.backspace() }; check(!s.isComposing, "一直退格会退出经文模式")
s.setMode(.reference); type(s, "yhfy99"); check(s.candidates.isEmpty && s.commitFirst() == "yhfy99", "没有的章节")
s.setMode(.reference); type(s, "yhfy3.16"); check(s.input == "yhfy3:16", ". 等于 :")

// 关键字：带入拼音、换词、高亮、上屏干净
s.reset(); type(s, "nanren"); s.setMode(.keyword)
check(s.words == ["男人", "南人"], "同音词 \(s.words)")
s.chooseWord(1); check(s.candidates[0].text.contains("迦南人"), "换词")
let c = s.candidates[0]; let r = c.highlight.first.map { String(Array(c.text)[$0]) }
check(r == "南人", "高亮位置 \(r ?? "无")")
s.reset(); s.setMode(.keyword); type(s, "ai"); check(s.candidates.isEmpty, "单字不搜")
s.reset(); s.setMode(.keyword); type(s, "aishihengjiurennai")
check(s.commitReturn().hasSuffix("（哥林多前书 13:4）"), "回车上屏第一条")

// 设置
var o = Options(); o.traditional = true
s = make(o); s.setMode(.reference); type(s, "yhfy3:16")
check(s.candidates[3].text == "約翰福音 3:16" && s.candidates[0].text.contains("神愛世人"), "繁体")
s.reset(); type(s, "zhonghua"); check(s.commitFirst() == "中華", "繁体拼音")
o = Options(); o.keepShenSpace = true; s.options = o
s.setMode(.reference); type(s, "gen1:1"); check(s.candidates[2].text == "起初，　神创造天地。", "保留神前空格")
s.reset(); o = Options(); o.scheme = "mspy"; s.options = o
type(s, "nihk"); check(s.candidates.first?.text == "你好", "切到微软双拼")
s.reset(); s.setMode(.reference); type(s, "yifusouu3:1"); check(s.preedit.hasPrefix("以弗所书 3:1"), "双拼打书名 \(s.preedit)")
s.reset(); type(s, "x;"); check(s.candidates.first.map { ["行", "性", "星", "形", "型"].contains($0.text) } ?? false, "; 键 \(s.candidates.first?.text ?? "")")
o.scheme = "xiaohe"; s.options = o; s.reset(); type(s, "nihc"); check(s.candidates.first?.text == "你好", "小鹤")
o.scheme = "ziranma"; s.options = o; s.reset(); type(s, "nihk"); check(s.candidates.first?.text == "你好", "自然码")

// 乱按不会崩
s = make(); var seed: UInt64 = 7
func rnd(_ n: Int) -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int(seed >> 33) % n }
let keys = Array("abcdefghijklmnopqrstuvwxyz;':-0123456789."), end = Date().addingTimeInterval(8)
var n = 0, slow = 0.0
while Date() < end {
    let t = Date()
    switch rnd(24) {
    case 0: _ = s.select(rnd(12)); case 1: s.setMode([.pinyin, .reference, .keyword][rnd(3)])
    case 2, 3: _ = s.backspace(); case 4: _ = s.commitFirst(); case 5: s.chooseWord(rnd(4)); case 6: s.setFormat(rnd(4))
    default: _ = s.type(keys[rnd(keys.count)])
    }
    slow = max(slow, Date().timeIntervalSince(t)); n += 1
    if s.input.count > 40 { s.reset() }
}
var u = rusage_info_v4()
_ = withUnsafeMutablePointer(to: &u) { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0) } }
print(String(format: "随机操作 %d 次，最慢 %.0f ms；内存占用 %.1f MB（峰值 %.1f MB）", n, slow * 1000, Double(u.ri_phys_footprint) / 1e6, Double(u.ri_lifetime_max_phys_footprint) / 1e6))
try? FileManager.default.removeItem(at: file)
print(failed == 0 ? "全部通过" : "\(failed) 项失败")
exit(failed == 0 ? 0 : 1)
