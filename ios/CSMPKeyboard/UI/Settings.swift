import Foundation

/// 键盘设置。存在键盘扩展自己的沙盒里，所以不需要「完全访问」。
struct Settings {
    static let schemes = [("quanpin", "全拼"), ("mspy", "微软双拼"), ("xiaohe", "小鹤双拼"), ("ziranma", "自然码")]
    private static let store = UserDefaults.standard

    var options = Options()
    var asciiPunctuation = false
    var fullShape = false
    var clicks = true

    init() {
        let s = Self.store
        options.scheme = s.string(forKey: "scheme") ?? "quanpin"
        options.traditional = s.bool(forKey: "traditional")
        options.keepShenSpace = s.bool(forKey: "keepShenSpace")
        options.format = min(max(s.integer(forKey: "format"), 0), Bible.Format.allCases.count - 1)
        asciiPunctuation = s.bool(forKey: "asciiPunctuation")
        fullShape = s.bool(forKey: "fullShape")
        clicks = s.object(forKey: "clicks") as? Bool ?? true
    }

    func save() {
        let s = Self.store
        s.set(options.scheme, forKey: "scheme")
        s.set(options.traditional, forKey: "traditional")
        s.set(options.keepShenSpace, forKey: "keepShenSpace")
        s.set(options.format, forKey: "format")
        s.set(asciiPunctuation, forKey: "asciiPunctuation")
        s.set(fullShape, forKey: "fullShape")
        s.set(clicks, forKey: "clicks")
    }

    static var userDictionaryURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("csmp_userdict.txt")
    }
}
