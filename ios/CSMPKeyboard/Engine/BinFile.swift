import Foundation

/// 只读映射的数据文件（格式见 ios/tools/build_data.py）。
/// 用 mmap 打开，页面由系统按需换入换出，不计入键盘扩展的内存上限。
final class BinFile {
    private let data: NSData
    private let base: UnsafeRawPointer
    private var sections: [(offset: Int, size: Int)] = []

    init?(url: URL) {
        guard let d = try? NSData(contentsOf: url, options: .alwaysMapped), d.length >= 8,
              d.bytes.load(as: UInt32.self) == 0x504D_5343 else { return nil }   // "CSMP"
        data = d
        base = d.bytes
        for i in 0..<Int(base.load(fromByteOffset: 4, as: UInt32.self)) {
            let off = Int(base.load(fromByteOffset: 8 + i * 16, as: UInt64.self))
            let size = Int(base.load(fromByteOffset: 16 + i * 16, as: UInt64.self))
            guard off + size <= d.length else { return nil }
            sections.append((off, size))
        }
    }

    func array<T>(_ i: Int, as type: T.Type) -> UnsafeBufferPointer<T> {
        let s = sections[i]
        return UnsafeBufferPointer(start: (base + s.offset).assumingMemoryBound(to: T.self),
                                   count: s.size / MemoryLayout<T>.stride)
    }
}

/// 词典：以音节编号为边的前缀树，节点按层存放，子节点连续且按编号升序。
final class Lexicon {
    private let file: BinFile
    let syllable: UnsafeBufferPointer<UInt16>
    private let child: UnsafeBufferPointer<UInt32>
    private let entry: UnsafeBufferPointer<UInt32>
    private let textOffset: UnsafeBufferPointer<UInt32>
    private let weights: UnsafeBufferPointer<Int16>
    private let text: UnsafeBufferPointer<UInt16>

    init?(url: URL) {
        guard let f = BinFile(url: url) else { return nil }
        file = f
        syllable = f.array(0, as: UInt16.self)
        child = f.array(1, as: UInt32.self)
        entry = f.array(2, as: UInt32.self)
        textOffset = f.array(3, as: UInt32.self)
        weights = f.array(4, as: Int16.self)
        text = f.array(5, as: UInt16.self)
    }

    @inline(__always) func children(_ n: Int) -> Range<Int> { Int(child[n])..<Int(child[n + 1]) }
    @inline(__always) func entries(_ n: Int) -> Range<Int> { Int(entry[n])..<Int(entry[n + 1]) }
    /// ln(词频)
    @inline(__always) func weight(_ e: Int) -> Double { Double(weights[e]) / 1000 }

    func string(_ e: Int) -> String {
        let r = Int(textOffset[e])..<Int(textOffset[e + 1])
        return String(decoding: UnsafeBufferPointer(rebasing: text[r]), as: UTF16.self)
    }

    func find(_ syl: UInt16, in range: Range<Int>) -> Int? {
        var lo = range.lowerBound, hi = range.upperBound
        while lo < hi {
            let mid = (lo + hi) / 2
            if syllable[mid] < syl { lo = mid + 1 } else { hi = mid }
        }
        return lo < range.upperBound && syllable[lo] == syl ? lo : nil
    }

    func weight(of word: String, code: [UInt16]) -> Double? {
        var n = 0
        for s in code {
            guard let c = find(s, in: children(n)) else { return nil }
            n = c
        }
        return entries(n).first { string($0) == word }.map(weight)
    }
}
