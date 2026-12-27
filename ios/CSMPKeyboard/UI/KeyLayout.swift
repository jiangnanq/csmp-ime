import UIKit

enum Key: Equatable {
    case char(String)
    case shift, backspace, space, enter, globe
    case page(Page)         // 切换键盘页
    case language           // 中 / 英
    case symbols            // 更多符号
    case exitBible          // 退出经文模式

    enum Page { case letters, numbers, more }
}

/// 一个键：宽度以「一个字母键」为单位
struct KeySpec {
    let key: Key
    var label: String
    var icon: String?
    var width: CGFloat = 1
    var accessibility: String?
    var isFunction = false
}

enum Theme {
    static let accent = UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.93, green: 0.62, blue: 0.42, alpha: 1) : UIColor(red: 0.60, green: 0.22, blue: 0.13, alpha: 1) }
    static let key = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.30) : .white }
    static let function = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.14) : UIColor(red: 0.67, green: 0.70, blue: 0.75, alpha: 0.75) }
    static let pressed = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.48) : UIColor(white: 0.80, alpha: 1) }
    static let popup = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.42, alpha: 1) : .white }
}

struct LayoutContext: Equatable {
    var page = Key.Page.letters
    var english = false
    var shifted = false
    var capsLocked = false
    var mode = Session.Mode.pinyin
    var semicolon = false           // 双拼方案用到 ;
    var asciiPunctuation = false
    var needsGlobe = false
    var returnTitle = "换行"
}

enum KeyLayout {
    static func rows(_ c: LayoutContext) -> [[KeySpec]] {
        if c.mode != .pinyin { return bible(c) }
        switch c.page {
        case .letters: return letters(c)
        case .numbers, .more: return numbers(c)
        }
    }

    private static func chars(_ s: String) -> [KeySpec] {
        s.map { KeySpec(key: .char(String($0)), label: String($0), accessibility: names[$0]) }
    }
    private static let names: [Character: String] = ["`": "反引号", "：": "冒号", ":": "冒号", "-": "到", "；": "分号", ";": "分号"]

    private static let backspace = KeySpec(key: .backspace, label: "", icon: "delete.left", width: 1.4, accessibility: "删除", isFunction: true)

    private static func alphabet(_ c: LayoutContext, left: KeySpec) -> [[KeySpec]] {
        let up = c.shifted || c.capsLocked
        let f = { (s: String) in chars(up ? s.uppercased() : s) }
        return [f("qwertyuiop"), f("asdfghjkl") + (c.semicolon && !c.english ? chars(";") : []), [left] + f("zxcvbnm") + [backspace]]
    }

    private static func letters(_ c: LayoutContext) -> [[KeySpec]] {
        let left = c.english
            ? KeySpec(key: .shift, label: "", icon: c.capsLocked ? "capslock.fill" : c.shifted ? "shift.fill" : "shift", width: 1.4, accessibility: "大写", isFunction: true)
            : KeySpec(key: .char("'"), label: "分词", width: 1.4, accessibility: "分词", isFunction: true)
        let half = c.english || c.asciiPunctuation
        var bottom = [KeySpec(key: .page(.numbers), label: "123", width: 1.25, accessibility: "数字", isFunction: true)]
        if c.needsGlobe { bottom.append(globe) }
        bottom += [
            KeySpec(key: .language, label: c.english ? "英/中" : "中/英", width: 1.25, accessibility: c.english ? "切换到中文" : "切换到英文", isFunction: true),
            KeySpec(key: .char(half ? "," : "，"), label: half ? "," : "，", accessibility: "逗号"),
            KeySpec(key: .space, label: c.english ? "space" : "空格", width: c.needsGlobe ? 2.6 : 3.7, accessibility: "空格"),
            KeySpec(key: .char(half ? "." : "。"), label: half ? "." : "。", accessibility: "句号"),
            enter(c),
        ]
        return alphabet(c, left: left) + [bottom]
    }

    private static let globe = KeySpec(key: .globe, label: "", icon: "globe", width: 1.1, accessibility: "下一个键盘", isFunction: true)
    private static func enter(_ c: LayoutContext) -> KeySpec {
        KeySpec(key: .enter, label: c.returnTitle, width: 1.8, accessibility: c.returnTitle, isFunction: true)
    }

    private static func numbers(_ c: LayoutContext) -> [[KeySpec]] {
        let half = c.english || c.asciiPunctuation, more = c.page == .more
        let r1 = more ? (half ? "[]{}#%^*+=" : "【】『』#%^*+=") : "1234567890"
        let r2 = more ? (half ? "_\\|~<>€£¥•" : "_—\\｜～《》$&·") : (half ? "-/:;()$&@\"" : "-/：；（）￥@“”")
        let r3 = more ? "`" + (half ? ".,?!'" : "…，？！'") : (half ? ".,?!'" : "。，、？！") + (half ? "" : ".")
        let toggle = KeySpec(key: .page(more ? .numbers : .more), label: more ? "123" : "#+=", width: 1.4, accessibility: more ? "数字" : "更多标点", isFunction: true)
        let wide = chars(r3).map { k -> KeySpec in var k = k; k.width = 7 / CGFloat(r3.count); return k }
        var bottom = [KeySpec(key: .page(.letters), label: c.english ? "ABC" : "拼音", width: 1.6, accessibility: "字母", isFunction: true)]
        if c.needsGlobe { bottom.append(globe) }
        bottom += [KeySpec(key: .symbols, label: "符号", width: 1.4, accessibility: "符号表", isFunction: true),
                   KeySpec(key: .space, label: c.english ? "space" : "空格", width: c.needsGlobe ? 4.1 : 5.2, accessibility: "空格"), enter(c)]
        return [chars(r1), chars(r2), [toggle] + wide + [backspace], bottom]
    }

    /// 经文模式：引用时多一排数字，底排是 : 和 -
    private static func bible(_ c: LayoutContext) -> [[KeySpec]] {
        let exit = KeySpec(key: .exitBible, label: "退出", width: 1.8, accessibility: "退出经文模式", isFunction: true)
        let letters = alphabet(LayoutContext(semicolon: c.semicolon), left: exit)
        if c.mode == .keyword {
            return letters + [[KeySpec(key: .space, label: "上屏第一条", width: 10, accessibility: "上屏第一条")]]
        }
        return [chars("1234567890")] + letters + [[
            KeySpec(key: .char(":"), label: ":", width: 2.2, accessibility: "冒号"),
            KeySpec(key: .space, label: "上屏第一条", width: 5.6, accessibility: "上屏第一条"),
            KeySpec(key: .char("-"), label: "-", width: 2.2, accessibility: "到"),
        ]]
    }
}
