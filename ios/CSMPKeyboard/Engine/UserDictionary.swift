import Foundation

/// 学习记录：选过的词下次排前面，分几次选成的词会记成新词。
/// 只存在键盘自己的沙盒里，不需要「完全访问」，也不会离开手机。
final class UserDictionary {
    struct Match { let text: String; let code: [UInt16]; let weight: Double }
    private struct Item { let text: String; let code: [UInt16]; var count: Double; var tick: Int }

    private let url: URL?
    private var items: [UInt16: [Item]] = [:]       // 按首音节分组
    private var tick = 0
    private var dirty = false
    private static let capacity = 6000

    /// url 为 nil 时只在内存里记（测试用）
    init(url: URL?) {
        self.url = url
        guard let url, let s = try? String(contentsOf: url, encoding: .utf8) else { return }
        let ids = Dictionary(Speller.syllables.enumerated().map { ($1, UInt16($0)) }, uniquingKeysWith: { a, _ in a })
        for line in s.split(separator: "\n") {
            let p = line.split(separator: "\t")
            guard p.count == 4, let c = Double(p[2]), let t = Int(p[3]) else { continue }
            let code = p[1].split(separator: " ").compactMap { ids[String($0)] }
            guard let head = code.first, code.count == p[1].split(separator: " ").count else { continue }
            items[head, default: []].append(Item(text: String(p[0]), code: code, count: c, tick: t))
            tick = max(tick, t)
        }
    }

    /// 越常用、越近用过的分越高
    private func score(_ i: Item) -> Double { i.count * exp(Double(i.tick - tick) / 400) }

    func learn(_ text: String, code: [UInt16]) {
        guard let head = code.first, code.count <= 12, !text.isEmpty else { return }
        tick += 1
        dirty = true
        if let k = items[head]?.firstIndex(where: { $0.text == text && $0.code == code }) {
            items[head]![k].count = score(items[head]![k]) + 1
            items[head]![k].tick = tick
        } else {
            items[head, default: []].append(Item(text: text, code: code, count: 1, tick: tick))
        }
    }

    func forget(_ text: String) {
        for k in items.keys { items[k]!.removeAll { $0.text == text } }
        dirty = true
    }

    func clear() { items = [:]; tick = 0; dirty = true; save() }

    func matches(_ g: Speller.Graph, from start: Int) -> [Int: [Match]] {
        guard !items.isEmpty else { return [:] }
        var found: [Int: [(Double, Item)]] = [:]
        func end(_ code: [UInt16], _ k: Int, _ pos: Int, _ single: Bool) -> Int? {
            if k == code.count { return pos }
            var best: Int?
            for e in g.edges[pos] where e.spellings.contains(where: { $0.syllable == code[k] }) {
                if let r = end(code, k + 1, e.end, single), r > best ?? -1 { best = r }
            }
            return best
        }
        var heads = Set<UInt16>()
        for e in g.edges[start] { for s in e.spellings { heads.insert(s.syllable) } }
        for h in heads {
            for i in items[h] ?? [] {
                if let e = end(i.code, 0, start, true) { found[e, default: []].append((score(i), i)) }
            }
        }
        return found.mapValues { l in
            l.sorted { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1.tick > $1.1.tick }.map {
                // 与词库词频（ln，常用词约 10–17）放在同一尺度上比较
                Match(text: $0.1.text, code: $0.1.code, weight: min(18, 11 + log(1 + $0.0) * 2) + Double($0.1.code.count))
            }
        }
    }

    func save() {
        guard dirty, let url else { return }
        dirty = false
        var all = items.values.flatMap { $0 }
        if all.count > Self.capacity {
            all.sort { score($0) > score($1) }
            all.removeLast(all.count - Self.capacity * 4 / 5)
            items = Dictionary(grouping: all) { $0.code[0] }
        }
        let names = Speller.syllables
        let s = all.map { i in
            "\(i.text)\t\(i.code.map { names[Int($0)] }.joined(separator: " "))\t\(String(format: "%.3f", i.count))\t\(i.tick)"
        }.joined(separator: "\n")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? s.write(to: url, atomically: true, encoding: .utf8)
    }
}
