import Foundation

struct Candidate {
    enum Kind {
        case word(Word)     // 拼音候选
        case plain          // 日期时间
        case verse          // 经文
        case book(Int)      // 书卷提示，选中后接着打章节
    }
    let text: String        // 显示并上屏的文字（已按简繁开关转换）
    var comment = ""
    var highlight: [Range<Int>] = []    // 关键字在 text 里的位置（按字符）
    let kind: Kind
}

struct Options: Equatable {
    var scheme = "quanpin"
    var traditional = false
    var keepShenSpace = false
    var format = 0                      // 默认经文格式
}

/// 一次输入的状态：按键进来，候选和上屏文字出去。不依赖 UIKit，可在电脑上测试。
final class Session {
    enum Mode { case pinyin, reference, keyword }
    static let maxResults = 50          // 同电脑版 bible/max_results

    let engine: Engine
    var options: Options { didSet { if options != oldValue { engine.setScheme(options.scheme); refresh() } } }

    private(set) var mode = Mode.pinyin
    private(set) var input = ""
    private(set) var preedit = ""
    private(set) var candidates: [Candidate] = []
    /// 关键字模式：同音的词；引用模式下为空
    private(set) var words: [String] = []
    private(set) var wordIndex = 0
    /// 引用模式：当前格式（按「书卷+章」记，换了章节回到默认）
    private(set) var format = 0
    private var formatKey = ""
    private(set) var hasLocation = false
    private var confirmed: [Word] = []
    private var groups: [Bible.Group] = []
    private var resolved: [String: [Int]] = [:]

    init(engine: Engine, options: Options = Options()) {
        self.engine = engine
        self.options = options
        engine.setScheme(options.scheme)
        format = options.format
    }

    var isComposing: Bool { mode != .pinyin || !input.isEmpty || !confirmed.isEmpty }

    // MARK: 输入

    /// 切换经文模式；已经打了的拼音会带过去（shenaishiren 后点「搜经文」）
    func setMode(_ m: Mode) {
        mode = m
        confirmed = []
        if m != .reference { input.removeAll { $0.isNumber || $0 == ":" || $0 == "-" } }
        wordIndex = 0
        refresh()
    }

    /// 返回 false 表示这个键不属于当前输入，由键盘直接上屏
    func type(_ c: Character) -> Bool {
        let letter = c.isASCII && c.isLowercase || (c == ";" && engine.speller?.alphabet.contains(";") == true)
        switch mode {
        case .pinyin:
            guard letter && !(c == ";" && input.isEmpty) || c == "'" && !input.isEmpty else { return false }
        case .keyword:
            guard letter else { return false }
        case .reference:
            // 只支持 书卷 + 章[:节[-节]]，与电脑版相同
            let k = c == "." || c == "：" ? ":" : c
            guard Self.isReferencePrefix(input + String(k)), letter || !c.isLetter else { return false }
            input.append(k)
            refresh()
            return true
        }
        input.append(c)
        wordIndex = 0
        refresh()
        return true
    }

    static func isReferencePrefix(_ s: String) -> Bool {
        s.range(of: "^[0-9]?[a-z;]*([0-9]+(:[0-9]*)?(-[0-9]*)?)?$", options: .regularExpression) != nil
    }

    /// 返回 false 表示没有可删的，由键盘去删文本
    func backspace() -> Bool {
        guard isComposing else { return false }
        if !input.isEmpty {
            input.removeLast()
        } else if let w = confirmed.popLast() {
            _ = w
            input = rawConfirmed.popLast() ?? ""
        } else {
            mode = .pinyin
        }
        wordIndex = 0
        refresh()
        return true
    }
    private var rawConfirmed: [String] = []

    func reset() {
        mode = .pinyin
        input = ""
        confirmed = []; rawConfirmed = []
        wordIndex = 0
        refresh()
    }

    // MARK: 选择

    /// 选第 i 个候选；返回要上屏的文字，nil 表示输入还没完
    func select(_ i: Int) -> String? {
        guard candidates.indices.contains(i) else { return nil }
        let c = candidates[i]
        switch c.kind {
        case .plain, .verse:
            reset()
            return c.text
        case .book(let b):
            input = Book.all[b - 1].english[0]
            refresh()
            return nil
        case .word(let w):
            let keys = Array(input)
            confirmed.append(w)
            rawConfirmed.append(String(keys[..<w.end]))
            input = String(keys[w.end...])
            if !input.isEmpty { refresh(); return nil }
            return finish()
        }
    }

    private func finish() -> String {
        let text = confirmed.map(\.text).joined(), code = confirmed.flatMap(\.code)
        if confirmed.count > 1 { confirmed.forEach { engine.user.learn($0.text, code: $0.code) } }
        if code.count <= 8 { engine.user.learn(text, code: code) }
        reset()
        return convert(text)
    }

    /// 空格：上屏第一个候选；没有候选时原样上屏
    func commitFirst() -> String {
        var out = ""
        while isComposing {
            guard !candidates.isEmpty else { return out + commitRaw() }
            if case .book = candidates[0].kind { let t = candidates[0].text; reset(); return t }
            let more = select(0)
            if let more { out += more; break }
        }
        return out
    }

    /// 回车：拼音原样上屏；经文模式上屏第一个候选（同电脑版）
    func commitReturn() -> String {
        mode != .pinyin && !candidates.isEmpty ? commitFirst() : commitRaw()
    }

    private func commitRaw() -> String {
        let s = convert(confirmed.map(\.text).joined()) + input
        reset()
        return s
    }

    func chooseWord(_ i: Int) {
        guard groups.indices.contains(i) else { return }
        wordIndex = i
        listVerses()
    }

    func setFormat(_ i: Int) {
        format = i
        refresh()
    }

    // MARK: 候选

    private func convert(_ s: String) -> String { options.traditional ? engine.traditional.convert(s) : s }

    private func refresh() {
        candidates = []
        words = []
        groups = []
        hasLocation = false
        preedit = ""
        switch mode {
        case .pinyin: refreshPinyin()
        case .reference: refreshReference()
        case .keyword: refreshKeyword()
        }
    }

    private func refreshPinyin() {
        guard let d = engine.main, !input.isEmpty else { return }
        let found = d.candidates(input)
        preedit = convert(confirmed.map(\.text).joined()) + d.segmented(input, as: found.first)
        if confirmed.isEmpty {
            candidates = DateCommands.candidates(input).map { Candidate(text: $0, kind: .plain) }
        }
        candidates += found.map { Candidate(text: convert($0.text), kind: .word($0)) }
    }

    // 引用：先认固定写法，再把按键当拼音转成汉字对照书名
    private func resolve(_ letters: String) -> [Int]? {
        if let a = Book.aliases[letters] { return a }
        let key = engine.scheme + ":" + letters
        if let r = resolved[key] { return r.isEmpty ? nil : r }
        var r: [Int] = []
        for d in [engine.keyword, engine.main] {
            let full = d?.candidates(letters, limit: 20).filter { $0.end == letters.utf8.count }.prefix(3) ?? []
            if let hit = full.lazy.compactMap({ Book.names[$0.text] }).first { r = hit; break }
        }
        resolved[key] = r
        return r.isEmpty ? nil : r
    }

    private func books(_ letters: String) -> (list: [Int], exact: Bool) {
        let exact = (resolve(letters) ?? []).sorted()
        var more = Set<Int>()
        for (a, l) in Book.aliases where a.hasPrefix(letters) { more.formUnion(l) }
        more.subtract(exact)
        return (Array((exact + more.sorted()).prefix(9)), !exact.isEmpty)
    }

    private func refreshReference() {
        preedit = input
        guard let bible = engine.bible,
              let r = input.range(of: "^[0-9]?[a-z;]+", options: .regularExpression) else { return }
        let letters = String(input[r]), rest = String(input[r.upperBound...])
        var (list, exact) = books(letters)
        guard let top = list.first else { return }
        preedit = convert(Book.all[top - 1].name)
        if rest.isEmpty {
            candidates = list.map { b in
                let n = bible.chapterCount(b)
                return Candidate(text: convert(Book.all[b - 1].name), comment: n > 1 ? "共\(n)章" : "只有一章", kind: .book(b))
            }
            return
        }
        preedit += " " + rest
        if !exact { list = [top] }
        let nums = rest.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard let c = nums.first else { return }
        var from: Int?, to: Int?
        if let colon = rest.firstIndex(of: ":") {
            let p = rest[rest.index(after: colon)...].split(separator: "-", omittingEmptySubsequences: false)
            from = Int(p[0])
            if p.count > 1 { to = Int(p[1]) }
        } else if let dash = rest.firstIndex(of: "-") {
            to = Int(rest[rest.index(after: dash)...])      // 一章的书卷：5-7 是节
        }
        let key = letters + String(c)
        if key != formatKey { formatKey = key; format = options.format }
        let all = Bible.Format.allCases
        for b in list {
            var ch = c, a = from
            let single = bible.chapterCount(b) == 1
            if single, a == nil, ch > 1 || to != nil { a = ch; ch = 1 }
            let verses = bible.chapter(b, ch)
            guard !verses.isEmpty else { continue }
            let title = convert(Book.all[b - 1].name) + " " + rest     // 标题跟第一条结果走（shi23 是诗篇，士师记没有 23 章）
            if let a {
                let end = max(a, to ?? a)
                let hit = verses.filter { $0.last >= a && $0.first <= end }
                if hit.isEmpty { continue }
                if candidates.isEmpty { preedit = title }
                for k in 0..<all.count { addVerse(bible.render(all[(format + k) % all.count], hit, keepShenSpace: options.keepShenSpace)) }
            } else {
                if candidates.isEmpty { preedit = title + "（共\(verses.last!.last)节）" }
                for v in verses { addVerse(bible.render(all[format], [v], keepShenSpace: options.keepShenSpace)) }
            }
        }
        hasLocation = !candidates.isEmpty
    }

    private func addVerse(_ simplified: String, highlight word: String? = nil) {
        var marks: [Range<Int>] = []
        if let word {
            let t = Array(simplified), w = Array(word)
            var i = 0
            while i + w.count <= t.count {
                if t[i] == w[0], Array(t[i..<(i + w.count)]) == w { marks.append(i..<(i + w.count)); i += w.count } else { i += 1 }
            }
        }
        candidates.append(Candidate(text: convert(simplified), highlight: marks, kind: .verse))
    }

    private func refreshKeyword() {
        preedit = input
        guard let bible = engine.bible, !input.isEmpty else { return }
        var phrases: [String] = [], codes: [[UInt16]] = [], byInitials = false
        for (d, isBible) in [(engine.keyword, true), (engine.main, false)] {
            let full = d?.candidates(input, limit: 60).filter { $0.end == input.utf8.count && $0.text.count >= 2 }.prefix(2) ?? []
            for w in full {
                if !phrases.contains(w.text) { phrases.append(w.text) }
                if !isBible, w.allSingleKeys, w.code.count >= 3 {
                    byInitials = true
                } else if isBible || !w.abbreviated, !codes.contains(w.code) {
                    codes.append(w.code)
                }
            }
        }
        if let d = engine.main { preedit = d.segmented(input, as: d.candidates(input, limit: 1).first) }
        guard !phrases.isEmpty else { return }
        groups = bible.search(codes: codes, phrases: phrases,
                              initials: byInitials && input.count >= 3 ? input : nil)
        words = groups.map { convert($0.word) }
        listVerses()
    }

    /// 当前词的经文在前，其余同音词接在后面
    private func listVerses() {
        candidates = []
        guard let bible = engine.bible, !groups.isEmpty else { return }
        wordIndex = min(wordIndex, groups.count - 1)
        var seen = Set<Int>()
        let f = Bible.Format(rawValue: options.format) ?? .textThenRef
        for g in [groups[wordIndex]] + groups.enumerated().filter({ $0.offset != wordIndex }).map(\.element) {
            for v in g.verses where seen.insert(v).inserted {
                if candidates.count >= Self.maxResults { return }
                addVerse(bible.render(f, [bible.verse(v)], keepShenSpace: options.keepShenSpace), highlight: g.word)
            }
        }
    }
}
