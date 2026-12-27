import UIKit

/// 符号表：上面分类，下面符号
final class SymbolPanel: UIView {
    var picked: ((String) -> Void)?
    var close: (() -> Void)?
    private let list = WordList(horizontal: false, fontSize: 21)
    private let tabs = ChipRow()
    private lazy var groups: [(String, [String])] = {
        let s = (try? String(contentsOf: Engine.dataURL("symbols.txt"), encoding: .utf8)) ?? ""
        return s.split(separator: "\n").compactMap { l in
            let p = l.split(separator: "\t")
            return p.count == 2 ? (String(p[0]), p[1].split(separator: " ").map(String.init)) : nil
        }
    }()
    private var index = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        let back = iconButton("keyboard", "返回键盘") { [weak self] in self?.close?() }
        let top = UIStackView(arrangedSubviews: [tabs, back])
        let all = UIStackView(arrangedSubviews: [top, list])
        all.axis = .vertical
        top.heightAnchor.constraint(equalToConstant: 42).isActive = true
        fill(self, all)
        list.picked = { [weak self] i in guard let self else { return }; picked?(groups[index].1[i]) }
        select(0)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func select(_ i: Int) {
        guard groups.indices.contains(i) else { return }
        index = i
        tabs.show(groups.enumerated().map { k, g in chip(g.0, selected: k == i) { [weak self] in self?.select(k) } })
        list.show(groups[i].1)
    }
}

func fill(_ parent: UIView, _ child: UIView) {
    child.translatesAutoresizingMaskIntoConstraints = false
    parent.addSubview(child)
    NSLayoutConstraint.activate([
        child.leadingAnchor.constraint(equalTo: parent.leadingAnchor), child.trailingAnchor.constraint(equalTo: parent.trailingAnchor),
        child.topAnchor.constraint(equalTo: parent.topAnchor), child.bottomAnchor.constraint(equalTo: parent.bottomAnchor),
    ])
}

/// 设置（相当于电脑版按 ~ 弹出的菜单）
final class SettingsPanel: UIView {
    var changed: ((Settings) -> Void)?
    var clearLearned: (() -> Void)?
    var close: (() -> Void)?
    private var settings: Settings

    init(_ s: Settings) {
        settings = s
        super.init(frame: .zero)
        let title = UILabel()
        title.text = "设置"
        title.font = .systemFont(ofSize: 16, weight: .semibold)
        let top = UIStackView(arrangedSubviews: [title, UIView(), iconButton("keyboard", "返回键盘") { [weak self] in self?.close?() }])
        top.isLayoutMarginsRelativeArrangement = true
        top.directionalLayoutMargins = .init(top: 0, leading: 14, bottom: 0, trailing: 0)
        top.heightAnchor.constraint(equalToConstant: 42).isActive = true

        let rows = UIStackView(arrangedSubviews: [
            choice("输入方案", Settings.schemes.map(\.1), Settings.schemes.firstIndex { $0.0 == s.options.scheme } ?? 0) { $0.options.scheme = Settings.schemes[$1].0 },
            choice("文字", ["简体", "繁体"], s.options.traditional ? 1 : 0) { $0.options.traditional = $1 == 1 },
            choice("经文格式", ["经文(出处)", "出处 经文", "经文", "出处"], s.options.format) { $0.options.format = $1 },
            choice("标点", ["中文标点", "英文标点"], s.asciiPunctuation ? 1 : 0) { $0.asciiPunctuation = $1 == 1 },
            choice("字母数字", ["半角", "全角"], s.fullShape ? 1 : 0) { $0.fullShape = $1 == 1 },
            choice("「神」前空格", ["去掉", "保留"], s.options.keepShenSpace ? 1 : 0) { $0.options.keepShenSpace = $1 == 1 },
            choice("按键音", ["关", "开"], s.clicks ? 1 : 0) { $0.clicks = $1 == 1 },
            clearRow(),
        ])
        rows.axis = .vertical
        rows.spacing = 10
        let scroll = UIScrollView()
        scroll.plainEdges()
        rows.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(rows)
        NSLayoutConstraint.activate([
            rows.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 14),
            rows.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -14),
            rows.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 4),
            rows.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -12),
            rows.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -28),
        ])
        let all = UIStackView(arrangedSubviews: [top, scroll])
        all.axis = .vertical
        fill(self, all)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func choice(_ title: String, _ options: [String], _ selected: Int, _ set: @escaping (inout Settings, Int) -> Void) -> UIView {
        let l = UILabel()
        l.text = title
        l.font = .systemFont(ofSize: 14)
        l.widthAnchor.constraint(equalToConstant: 84).isActive = true
        let seg = UISegmentedControl(items: options)
        seg.selectedSegmentIndex = selected
        seg.apportionsSegmentWidthsByContent = options.count > 2
        seg.accessibilityLabel = title
        seg.addAction(UIAction { [weak self, weak seg] _ in
            guard let self, let seg else { return }
            set(&settings, seg.selectedSegmentIndex)
            changed?(settings)
        }, for: .valueChanged)
        let row = UIStackView(arrangedSubviews: [l, seg])
        row.spacing = 8
        return row
    }

    private func clearRow() -> UIView {
        var asked = false
        let b = UIButton(type: .system)
        b.setTitle("清除输入习惯", for: .normal)
        b.tintColor = .systemRed
        b.addAction(UIAction { [weak self, weak b] _ in
            if asked { self?.clearLearned?(); b?.setTitle("已清除", for: .normal); b?.isEnabled = false }
            else { asked = true; b?.setTitle("再点一次，清除全部输入习惯", for: .normal) }
        }, for: .touchUpInside)
        return b
    }
}
