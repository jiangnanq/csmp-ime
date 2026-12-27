import Foundation

/// 数据文件与各部件的入口；词典只在用到时打开。
final class Engine {
    /// 数据所在目录：键盘里是扩展自己的 bundle，命令行测试时由参数指定
    static var dataDirectory: URL = Bundle.main.resourceURL ?? Bundle.main.bundleURL
    static func dataURL(_ name: String) -> URL { dataDirectory.appendingPathComponent(name) }

    let user: UserDictionary
    private(set) var scheme: String
    private(set) var main: Decoder?
    /// 经文关键字词典：按圣经词频把拼音转成汉字
    private(set) lazy var keyword: Decoder? = speller.flatMap { s in
        Lexicon(url: Self.dataURL("bible.lex")).map { Decoder(lexicon: $0, speller: s, user: nil) }
    }
    private(set) lazy var bible: Bible? = Bible(url: Self.dataURL("bible.dat"))
    private(set) lazy var traditional = Traditional(url: Self.dataURL("s2t.txt"))
    private(set) var speller: Speller?

    init(scheme: String, userDictionary: URL?) {
        self.scheme = scheme
        user = UserDictionary(url: userDictionary)
        load()
    }

    func setScheme(_ s: String) {
        guard s != scheme else { return }
        scheme = s
        load()
    }

    private func load() {
        let s = Speller(scheme: scheme)
        speller = s
        if let lex = main?.lexicon ?? Lexicon(url: Self.dataURL("main.lex")) {
            main = Decoder(lexicon: lex, speller: s, user: user)
        }
        if let k = keyword { keyword = Decoder(lexicon: k.lexicon, speller: s, user: nil) }
    }
}

/// 简 → 繁：最长匹配词组，其余逐字转换（与电脑版的 OpenCC s2t 结果一致）
final class Traditional {
    private var table: [String: String] = [:]
    private var longest = 1

    init(url: URL) {
        guard let s = try? String(contentsOf: url, encoding: .utf8) else { return }
        for line in s.split(separator: "\n") {
            let p = line.split(separator: "\t")
            guard p.count == 2 else { continue }
            table[String(p[0])] = String(p[1])
            longest = max(longest, p[0].count)
        }
    }

    func convert(_ s: String) -> String {
        let c = Array(s)
        var out = "", i = 0
        scan: while i < c.count {
            for k in stride(from: min(longest, c.count - i), to: 0, by: -1) {
                if let t = table[String(c[i..<(i + k)])] { out += t; i += k; continue scan }
            }
            out.append(c[i])
            i += 1
        }
        return out
    }
}

/// 日期时间：rq 日期、sj 时间、xq 星期、dt 日期时间、ts 时间戳（同电脑版 csmp_date.lua）
enum DateCommands {
    static func candidates(_ input: String, now: Date = Date()) -> [String] {
        guard ["rq", "sj", "xq", "dt", "ts"].contains(input) else { return [] }
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute, .second, .weekday], from: now)
        let y = c.year!, mo = c.month!, d = c.day!, h = c.hour!, mi = c.minute!, s = c.second!
        let two = { (n: Int) in n < 10 ? "0\(n)" : "\(n)" }
        let date = "\(y)-\(two(mo))-\(two(d))", time = "\(two(h)):\(two(mi)):\(two(s))"
        switch input {
        case "rq":
            let cn = String(String(y).map { Array("〇一二三四五六七八九")[$0.wholeNumberValue!] })
            return [date, "\(y)年\(mo)月\(d)日", "\(y)/\(two(mo))/\(two(d))", "\(cn)年\(mo)月\(d)日"]
        case "sj": return ["\(two(h)):\(two(mi))", time, "\(h)点\(mi)分"]
        case "xq":
            let w = Array("日一二三四五六")[c.weekday! - 1]
            return ["星期\(w)", "周\(w)"]
        case "dt": return ["\(date) \(time)", "\(date)T\(time)"]
        default: return [String(Int(now.timeIntervalSince1970))]
        }
    }
}
