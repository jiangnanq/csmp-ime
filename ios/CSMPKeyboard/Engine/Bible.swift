import Foundation

/// 和合本经文与读音索引（只读映射）
final class Bible {
    struct Verse { let index: Int, book: Int, chapter: Int, first: Int, last: Int }

    private let file: BinFile
    private let head: UnsafeBufferPointer<UInt8>
    let weight: UnsafeBufferPointer<UInt16>
    private let textOffset: UnsafeBufferPointer<UInt32>
    private let hanOffset: UnsafeBufferPointer<UInt32>
    private let text: UnsafeBufferPointer<UInt16>
    private let han: UnsafeBufferPointer<UInt16>        // 去掉标点的汉字
    private let syllable: UnsafeBufferPointer<UInt16>   // 与 han 逐字对应的读音
    let count: Int
    private var bookStart: [Int] = []                   // 每卷第一条的下标
    private lazy var firstLetter: [UInt8] = Speller.syllables.map { $0.utf8.first ?? 0 }

    init?(url: URL) {
        guard let f = BinFile(url: url) else { return nil }
        file = f
        head = f.array(0, as: UInt8.self)
        weight = f.array(1, as: UInt16.self)
        textOffset = f.array(2, as: UInt32.self)
        hanOffset = f.array(3, as: UInt32.self)
        text = f.array(4, as: UInt16.self)
        han = f.array(5, as: UInt16.self)
        syllable = f.array(6, as: UInt16.self)
        count = weight.count
        for i in 0..<count where Int(head[i * 4]) > bookStart.count { bookStart.append(i) }
        bookStart.append(count)
    }

    func verse(_ i: Int) -> Verse {
        Verse(index: i, book: Int(head[i * 4]), chapter: Int(head[i * 4 + 1]),
              first: Int(head[i * 4 + 2]), last: Int(head[i * 4 + 3]))
    }
    func text(_ i: Int) -> String { string(text, Int(textOffset[i])..<Int(textOffset[i + 1])) }
    private func string(_ b: UnsafeBufferPointer<UInt16>, _ r: Range<Int>) -> String {
        String(decoding: UnsafeBufferPointer(rebasing: b[r]), as: UTF16.self)
    }

    func chapterCount(_ book: Int) -> Int { verse(bookStart[book] - 1).chapter }
    func chapter(_ book: Int, _ chapter: Int) -> [Verse] {
        (bookStart[book - 1]..<bookStart[book]).lazy.map(verse).filter { $0.chapter == chapter }
    }

    // MARK: 关键字

    /// 同一读音的一个词（如 男人 / 南人）及含有它的经文
    final class Group {
        let word: String, rank: Int
        fileprivate(set) var verses: [Int] = []
        fileprivate var seen = Set<Int>(), hits = 0, clean = 0
        fileprivate var before: [UInt16: Int] = [:], after: [UInt16: Int] = [:]
        fileprivate init(_ w: String, _ r: Int) { word = w; rank = r }
        /// 不跨标点的出现次数；若前后几乎总是同一个字（迦南人），说明只是长词的一部分，降权
        fileprivate var score: Int {
            let m = max(before.values.max() ?? 0, after.values.max() ?? 0)
            return hits >= 3 && m * 2 >= hits ? clean - m : clean
        }
    }

    private func scan<T: Equatable>(_ hay: UnsafeBufferPointer<T>, _ n: Int, limit: Int, match: (Int) -> Bool,
                                    found: (_ verse: Int, _ at: Int) -> Bool) {
        var v = 0, hits = 0, i = 0
        let total = hay.count - n
        while i <= total {
            if match(i) {
                while Int(hanOffset[v + 1]) <= i { v += 1 }
                if i + n <= Int(hanOffset[v + 1]) {
                    if !found(v, i) { i = Int(hanOffset[v + 1]); continue }
                    hits += 1
                    if hits >= limit { return }
                }
            }
            i += 1
        }
    }

    /// 先按读音找（不受同音字转换错误影响），再按汉字找，纯首字母时按首字母找。
    /// 结果按实际的词分组，常用的在前；同一组内引用次数多的在前。
    func search(codes: [[UInt16]], phrases: [String], initials: String?) -> [Group] {
        var groups: [String: Group] = [:], order: [Group] = []
        func add(_ w: String, _ v: Int, _ at: Int?, _ n: Int) {
            let g: Group
            if let x = groups[w] { g = x } else { g = Group(w, order.count); groups[w] = g; order.append(g) }
            g.hits += 1
            if text(v).replacingOccurrences(of: "　", with: "").contains(w) { g.clean += 1 }
            if let at {
                if at > Int(hanOffset[v]) { g.before[han[at - 1], default: 0] += 1 }
                if at + n < Int(hanOffset[v + 1]) { g.after[han[at + n], default: 0] += 1 }
            }
            if g.seen.insert(v).inserted { g.verses.append(v) }
        }
        for c in codes {
            let n = c.count, c0 = c[0]
            scan(syllable, n, limit: 5000, match: { i in
                guard self.syllable[i] == c0 else { return false }
                for k in 1..<n where self.syllable[i + k] != c[k] { return false }
                return true
            }, found: { v, i in add(self.string(self.han, i..<(i + n)), v, i, n); return true })
        }
        for p in phrases where groups[p] == nil {
            let u = Array(p.utf16), n = u.count
            scan(han, n, limit: 5000, match: { i in
                for k in 0..<n where self.han[i + k] != u[k] { return false }
                return true
            }, found: { v, _ in add(p, v, nil, n); return false })
        }
        if let initials {
            let u = Array(initials.utf8), n = u.count
            let first = firstLetter
            scan(syllable, n, limit: 5000, match: { i in
                for k in 0..<n where first[Int(self.syllable[i + k])] != u[k] { return false }
                return true
            }, found: { v, i in add(self.string(self.han, i..<(i + n)), v, i, n); return true })
        }
        let scored = order.map { ($0, $0.score) }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.rank < $1.0.rank }
        for (g, _) in scored {
            g.verses.sort { weight[$0] != weight[$1] ? weight[$0] > weight[$1] : $0 < $1 }
            g.seen = []
        }
        return scored.map(\.0)
    }

    // MARK: 格式

    /// 候选格式，顺序同电脑版 csmp_common.yaml 的 bible/formats
    enum Format: Int, CaseIterable {
        case textThenRef, refThenText, text, ref
        var title: String { ["经文（出处）", "出处 经文", "只要经文", "只要出处"][rawValue] }
    }

    func render(_ f: Format, _ vs: [Verse], keepShenSpace: Bool) -> String {
        let a = vs[0], z = vs[vs.count - 1], name = Book.all[a.book - 1].name
        let label = { (v: Verse) in v.first == v.last ? "\(v.first)" : "\(v.first)-\(v.last)" }
        let ref = "\(name) \(a.chapter):" + (vs.count > 1 ? "\(a.first)-\(z.last)" : label(a))
        let clean = { (v: Verse) -> String in
            var t = self.text(v.index)
            if !keepShenSpace { t = t.replacingOccurrences(of: "　", with: "") }
            return t
        }
        switch f {
        case .textThenRef: return vs.map(clean).joined() + "（\(ref)）"
        case .refThenText:
            if vs.count == 1 { return "\(ref) \(clean(a))" }
            let sup = Array("⁰¹²³⁴⁵⁶⁷⁸⁹")
            return "\(ref) " + vs.map { v in
                String(label(v).map { c in c.wholeNumberValue.map { sup[$0] } ?? c }) + clean(v)
            }.joined()
        case .text: return vs.map(clean).joined()
        case .ref: return ref
        }
    }
}
