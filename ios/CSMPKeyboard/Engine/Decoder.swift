import Foundation

/// 一个拼音候选
struct Word {
    let text: String
    let end: Int                // 用掉了多少个按键
    let code: [UInt16]          // 音节编号
    var abbreviated = false     // 含简拼
    var allSingleKeys = false   // 每个音节都只打了一个键（纯首字母）
}

/// 拼音 → 汉字。思路同 Rime 的 script_translator：
/// 候选按长度从长到短、同长按词频；没有能盖住整串输入的词时，用词频连出整句放第一位。
final class Decoder {
    private struct Chunk {
        let node: Int, end: Int, credibility: Double, code: [UInt16], kind: Speller.Kind, allSingle: Bool
    }
    /// 每多一个词的代价：Rime 的词典把词频除以 1e8，造句时每个词再乘 1e-8
    private static let wordPenalty = -2 * 18.420680743952367
    private static let nodeBudget = 60_000

    let lexicon: Lexicon
    let speller: Speller
    let user: UserDictionary?

    init(lexicon: Lexicon, speller: Speller, user: UserDictionary?) {
        self.lexicon = lexicon
        self.speller = speller
        self.user = user
    }

    /// 从 start 起能查到的所有词，按结束位置分组
    private func lookup(_ g: Speller.Graph, from start: Int) -> [Int: [Chunk]] {
        var out: [Int: [Chunk]] = [:]
        var budget = Self.nodeBudget
        var code: [UInt16] = []
        func walk(_ node: Int, _ pos: Int, _ cred: Double, _ kind: Speller.Kind, _ single: Bool) {
            let kids = lexicon.children(node)
            if kids.isEmpty { return }
            for e in g.edges[pos] {
                for s in e.spellings {
                    guard budget > 0 else { return }
                    guard let c = lexicon.find(s.syllable, in: kids) else { continue }
                    budget -= 1
                    code.append(s.syllable)
                    let k = max(kind, s.kind), cr = cred + s.credibility, sg = single && e.end - pos == 1
                    if !lexicon.entries(c).isEmpty {
                        out[e.end, default: []].append(Chunk(node: c, end: e.end, credibility: cr, code: code, kind: k, allSingle: sg))
                    }
                    walk(c, e.end, cr, k, sg)
                    code.removeLast()
                }
            }
        }
        walk(0, start, 0, .normal, true)
        return out
    }

    /// limit：最多给出多少个候选
    func candidates(_ input: String, limit: Int = 300) -> [Word] {
        let keys = Array(input.utf8)
        guard !keys.isEmpty else { return [] }
        let g = speller.graph(keys)
        guard g.end > 0 else { return [] }
        let first = lookup(g, from: 0)
        let userFirst = user?.matches(g, from: 0) ?? [:]
        var out: [Word] = [], seen = Set<String>()
        func add(_ w: Word) {
            if out.count < limit, seen.insert(w.text).inserted { out.append(w) }
        }
        let ends = Set(first.keys).union(userFirst.keys).sorted(by: >)
        if ends.first != g.end, let s = sentence(g, first: first, userFirst: userFirst) { add(s) }
        for end in ends {
            for u in userFirst[end] ?? [] { add(Word(text: u.text, end: end, code: u.code)) }
            guard let chunks = first[end] else { continue }
            var list: [(w: Double, e: Int, c: Int)] = []
            for (i, c) in chunks.enumerated() {
                for e in lexicon.entries(c.node).prefix(limit) { list.append((lexicon.weight(e) + c.credibility, e, i)) }
            }
            list.sort { $0.w != $1.w ? $0.w > $1.w : $0.e < $1.e }
            for x in list.prefix(limit) {
                let c = chunks[x.c]
                add(Word(text: lexicon.string(x.e), end: end, code: c.code,
                         abbreviated: c.kind >= .abbreviation, allSingleKeys: c.allSingle))
            }
            if end == g.end { completions(chunks).forEach(add) }
            if out.count >= limit { break }
        }
        return out
    }

    /// 四个音节以上时联想更长的词（中华人民 → 中华人民共和国）
    private func completions(_ chunks: [Chunk]) -> [Word] {
        var found: [(Double, Int, Chunk, [UInt16])] = []
        for c in chunks where c.code.count >= 4 && c.kind < .abbreviation {
            var queue: [(Int, [UInt16])] = [(c.node, c.code)], i = 0
            while i < queue.count && queue.count < 500 {
                for k in lexicon.children(queue[i].0) {
                    let code = queue[i].1 + [lexicon.syllable[k]]
                    queue.append((k, code))
                    if let e = lexicon.entries(k).first { found.append((lexicon.weight(e), e, c, code)) }
                }
                i += 1
            }
        }
        return found.sorted { $0.0 > $1.0 }.prefix(20).map {
            Word(text: lexicon.string($0.1), end: $0.2.end, code: $0.3, abbreviated: true)
        }
    }

    private func sentence(_ g: Speller.Graph, first: [Int: [Chunk]],
                          userFirst: [Int: [UserDictionary.Match]]) -> Word? {
        struct Step { var score: Double; var from: Int; var text: String; var code: [UInt16]; var kind: Speller.Kind; var single: Bool }
        var best = [Step?](repeating: nil, count: g.end + 1)
        best[0] = Step(score: 0, from: -1, text: "", code: [], kind: .normal, single: true)
        for i in 0..<g.end {
            guard let here = best[i], !g.edges[i].isEmpty else { continue }
            for (end, chunks) in i == 0 ? first : lookup(g, from: i) {
                var top = -Double.infinity, at: Chunk?
                for c in chunks {
                    let w = lexicon.weight(lexicon.entries(c.node).lowerBound) + c.credibility
                    if w > top { top = w; at = c }
                }
                guard let c = at else { continue }
                let score = here.score + top + Self.wordPenalty
                if score > best[end]?.score ?? -.infinity {
                    best[end] = Step(score: score, from: i, text: lexicon.string(lexicon.entries(c.node).lowerBound),
                                     code: c.code, kind: c.kind, single: c.allSingle)
                }
            }
            for (end, us) in i == 0 ? userFirst : user?.matches(g, from: i) ?? [:] {
                guard let u = us.first else { continue }
                let score = here.score + u.weight + Self.wordPenalty
                if score > best[end]?.score ?? -.infinity {
                    best[end] = Step(score: score, from: i, text: u.text, code: u.code, kind: .normal, single: false)
                }
            }
        }
        guard best[g.end] != nil else { return nil }
        var steps: [Step] = [], p = g.end
        while p > 0 { steps.append(best[p]!); p = best[p]!.from }
        steps.reverse()
        return Word(text: steps.map(\.text).joined(), end: g.end, code: steps.flatMap(\.code),
                    abbreviated: steps.contains { $0.kind >= .abbreviation }, allSingleKeys: steps.allSatisfy(\.single))
    }

    /// 输入框里显示的切分：nihao → ni hao。按第一个候选的读音切，剩下的取代价最小的走法
    func segmented(_ input: String, as word: Word? = nil) -> String {
        let keys = Array(input.utf8)
        let g = speller.graph(keys)
        var cuts: [Int] = []
        func follow(_ code: ArraySlice<UInt16>, _ pos: Int) -> Bool {
            guard let s = code.first else { return pos == word!.end }
            for e in g.edges[pos] where e.spellings.contains(where: { $0.syllable == s }) {
                cuts.append(e.end)
                if follow(code.dropFirst(), e.end) { return true }
                cuts.removeLast()
            }
            return false
        }
        if let w = word { _ = follow(w.code[...], 0) }
        let start = cuts.last ?? 0
        var best = [(cost: Double, count: Int, from: Int)?](repeating: nil, count: g.end + 1)
        best[start] = (0, 0, start)
        for i in start..<max(start, g.end) {
            guard let b = best[i] else { continue }
            for e in g.edges[i] {
                let cost = b.cost - e.spellings.map(\.credibility).max()!
                if let o = best[e.end], (o.cost, o.count) <= (cost, b.count + 1) { continue }
                best[e.end] = (cost, b.count + 1, i)
            }
        }
        var tail: [Int] = [], p = g.end
        while p > start, let b = best[p] { tail.append(p); p = b.from }
        var parts: [String] = [], from = 0
        for c in cuts + tail.reversed() {
            parts.append(String(decoding: keys[from..<c], as: UTF8.self).replacingOccurrences(of: "'", with: ""))
            from = c
        }
        if from < keys.count { parts.append(String(decoding: keys[from...], as: UTF8.self)) }
        return parts.joined(separator: " ")
    }
}
