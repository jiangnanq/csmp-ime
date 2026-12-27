import Foundation

/// 拼音方案：按键拼写 → 音节。规则在生成数据时已展开（spelling.txt）。
final class Speller {
    enum Kind: UInt8, Comparable {
        case normal = 0, ambiguous = 1, abbreviation = 2, completion = 3
        static func < (a: Kind, b: Kind) -> Bool { a.rawValue < b.rawValue }
    }
    struct Spelling { let syllable: UInt16; var kind: Kind; var credibility: Double }
    struct Edge { let end: Int; var spellings: [Spelling] }
    struct Graph { let edges: [[Edge]]; let end: Int }

    static let syllables = Table.shared.names
    let alphabet: Set<Character>
    private let table: [UInt64: [Spelling]]
    private let maxLength: Int

    init(scheme: String) {
        let s = Table.shared.schemes[scheme] ?? Table.shared.schemes["quanpin"]!
        alphabet = Set(s.alphabet)
        var t: [UInt64: [Spelling]] = [:]
        var longest = 0
        for line in s.lines {
            let p = line.split(separator: "\t")
            longest = max(longest, p[0].utf8.count)
            t[Self.key(Array(p[0].utf8)[...])] = p[1].split(separator: ",").map {
                let f = $0.split(separator: ":")
                return Spelling(syllable: UInt16(f[0])!, kind: Kind(rawValue: UInt8(f[1])!)!, credibility: Double(f[2])!)
            }
        }
        table = t
        maxLength = longest
    }

    private static func key(_ s: ArraySlice<UInt8>) -> UInt64 { s.reduce(0) { $0 << 8 | UInt64($1) } }

    /// 音节切分图，算法同 Rime 的 Syllabifier：
    /// 只保留能走到最远处的边；有正常拼写的走法时，丢掉同一段的简拼走法。
    func graph(_ input: [UInt8]) -> Graph {
        let n = input.count, quote = UInt8(ascii: "'")
        var edges = [[Edge]](repeating: [], count: n + 1)
        var vertex = [Kind?](repeating: nil, count: n + 1)
        vertex[0] = .normal
        var farthest = 0
        for i in 0..<n {
            guard let from = vertex[i] else { continue }
            for len in stride(from: 1, through: min(maxLength, n - i), by: 1) {
                guard let sp = table[Self.key(input[i..<(i + len)])] else { continue }
                var end = i + len
                while end < n && input[end] == quote { end += 1 }
                edges[i].append(Edge(end: end, spellings: sp))
                let kind = max(from, sp.map(\.kind).min()!)
                vertex[end] = min(vertex[end] ?? .completion, kind)
                farthest = max(farthest, end)
            }
        }
        if farthest < n, vertex[farthest] != nil {      // 末尾没打完的音节
            let tail = input[farthest...], count = tail.count
            var found: [UInt16: Double] = [:]
            for (k, sp) in table {
                var length = 0, x = k
                while x > 0 { length += 1; x >>= 8 }
                if length > count, k >> UInt64(8 * (length - count)) == Self.key(tail) {
                    for s in sp where s.kind == .normal { found[s.syllable] = s.credibility + log(0.5) }
                }
            }
            if !found.isEmpty {
                edges[farthest].append(Edge(end: n, spellings: found.sorted { $0.key < $1.key }.map {
                    Spelling(syllable: $0.key, kind: .completion, credibility: $0.value)
                }))
                vertex[n] = .completion
                farthest = n
            }
        }
        var good = [Bool](repeating: false, count: n + 1)
        good[farthest] = true
        let last = vertex[farthest] ?? .normal
        for i in stride(from: farthest - 1, through: 0, by: -1) where vertex[i] != nil {
            var kept: [Edge] = []
            for var e in edges[i] where good[e.end] {
                e.spellings.removeAll { $0.kind > last }
                if !e.spellings.isEmpty { kept.append(e) }
            }
            edges[i] = kept
            if vertex[i]! > last || kept.isEmpty { edges[i] = [] } else { good[i] = true }
        }
        return Graph(edges: edges, end: farthest)
    }

    /// spelling.txt 的内容，各方案共用
    private final class Table {
        static let shared = Table()
        var names: [String] = []
        var schemes: [String: (alphabet: String, lines: [Substring])] = [:]
        private init() {
            guard let s = try? String(contentsOf: Engine.dataURL("spelling.txt"), encoding: .utf8) else { return }
            var cur = "", alphabet = "", lines: [Substring] = []
            for line in s.split(separator: "\n") {
                if line.hasPrefix("S\t") {
                    names = line.dropFirst(2).split(separator: " ").map(String.init)
                } else if line.hasPrefix("P\t") {
                    if !cur.isEmpty { schemes[cur] = (alphabet, lines) }
                    let p = line.split(separator: "\t")
                    cur = String(p[1]); alphabet = String(p[2]); lines = []
                } else {
                    lines.append(line)
                }
            }
            schemes[cur] = (alphabet, lines)
        }
    }
}
