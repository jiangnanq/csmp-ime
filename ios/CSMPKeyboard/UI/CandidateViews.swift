import UIKit

extension UIScrollView {
    /// iOS 26 起，滚动区域靠近边缘的内容会被系统模糊掉。键盘里的列表都很矮，
    /// 整排候选会被盖住，所以关掉；也不让安全区改动内容位置。
    func plainEdges() {
        contentInsetAdjustmentBehavior = .never
        if #available(iOS 26.0, *) {
            for e in [topEdgeEffect, leftEdgeEffect, bottomEdgeEffect, rightEdgeEffect] { e.isHidden = true }
        }
    }
}

func iconButton(_ name: String, _ label: String, size: CGFloat = 17, action: @escaping () -> Void) -> UIButton {
    let b = UIButton(type: .system, primaryAction: UIAction { _ in action() })
    b.setImage(UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size)), for: .normal)
    b.tintColor = .label
    b.accessibilityLabel = label
    b.widthAnchor.constraint(equalToConstant: 42).isActive = true
    return b
}

func chip(_ title: String, icon: String? = nil, selected: Bool = false, action: @escaping () -> Void) -> UIButton {
    var c = UIButton.Configuration.filled()
    c.title = title
    c.image = icon.flatMap { UIImage(systemName: $0, withConfiguration: UIImage.SymbolConfiguration(pointSize: 13)) }
    c.imagePadding = 4
    c.cornerStyle = .capsule
    c.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: 11, bottom: 5, trailing: 11)
    c.baseBackgroundColor = selected ? Theme.accent : Theme.function
    c.baseForegroundColor = selected ? .systemBackground : .label
    c.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { var a = $0; a.font = .systemFont(ofSize: 14, weight: .medium); return a }
    c.titleLineBreakMode = .byTruncatingTail
    let b = UIButton(configuration: c, primaryAction: UIAction { _ in action() })
    b.isSelected = selected
    b.setContentCompressionResistancePriority(.required, for: .horizontal)
    return b
}

/// 文字候选格：横排候选条和展开后的候选面板共用
private final class WordCell: UICollectionViewCell {
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        contentView.addSubview(label)
        isAccessibilityElement = true
        accessibilityTraits = .button
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); label.frame = contentView.bounds.insetBy(dx: 4, dy: 0) }
    override var isHighlighted: Bool { didSet { contentView.backgroundColor = isHighlighted ? Theme.function : .clear; contentView.layer.cornerRadius = 6 } }
}

final class WordList: UICollectionView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    private var items: [String] = []
    private let fontSize: CGFloat
    private let horizontal: Bool
    var picked: ((Int) -> Void)?

    init(horizontal: Bool, fontSize: CGFloat = 20) {
        self.horizontal = horizontal
        self.fontSize = fontSize
        let l = UICollectionViewFlowLayout()
        l.scrollDirection = horizontal ? .horizontal : .vertical
        l.minimumInteritemSpacing = 0
        l.minimumLineSpacing = 0
        super.init(frame: .zero, collectionViewLayout: l)
        backgroundColor = .clear
        plainEdges()
        showsHorizontalScrollIndicator = false
        alwaysBounceVertical = !horizontal
        register(WordCell.self, forCellWithReuseIdentifier: "w")
        dataSource = self
        delegate = self
    }
    required init?(coder: NSCoder) { fatalError() }

    func show(_ s: [String]) {
        items = s
        reloadData()
        setContentOffset(.zero, animated: false)
    }

    func collectionView(_ v: UICollectionView, numberOfItemsInSection s: Int) -> Int { items.count }
    func collectionView(_ v: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell {
        let c = v.dequeueReusableCell(withReuseIdentifier: "w", for: i) as! WordCell
        c.label.text = items[i.item]
        c.label.font = .systemFont(ofSize: fontSize)
        c.label.textColor = horizontal && i.item == 0 ? Theme.accent : .label
        c.accessibilityLabel = items[i.item]
        return c
    }
    func collectionView(_ v: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt i: IndexPath) -> CGSize {
        let w = (items[i.item] as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: fontSize)]).width + 24
        if horizontal { return CGSize(width: min(max(w, 42), 320), height: v.bounds.height) }
        let unit = floor(v.bounds.width / 6)        // 面板：按六等分取整，排列整齐
        return CGSize(width: min(unit * ceil(w / unit), unit * 6), height: 46)
    }
    func collectionView(_ v: UICollectionView, didSelectItemAt i: IndexPath) { picked?(i.item) }
}

/// 经文候选：竖排列表，每条最多三行，关键字标出
final class VerseList: UITableView, UITableViewDataSource, UITableViewDelegate {
    private var items: [Candidate] = []
    var picked: ((Int) -> Void)?

    init() {
        super.init(frame: .zero, style: .plain)
        backgroundColor = .clear
        plainEdges()
        rowHeight = UITableView.automaticDimension
        estimatedRowHeight = 60
        separatorInset = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
        register(UITableViewCell.self, forCellReuseIdentifier: "v")
        dataSource = self
        delegate = self
    }
    required init?(coder: NSCoder) { fatalError() }

    func show(_ c: [Candidate]) {
        items = c
        reloadData()
        layoutIfNeeded()
        setContentOffset(.zero, animated: false)
    }

    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { items.count }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let cell = t.dequeueReusableCell(withIdentifier: "v", for: i), c = items[i.row]
        var conf = UIListContentConfiguration.cell()
        conf.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        conf.textProperties.numberOfLines = 3
        let isBook: Bool
        if case .book = c.kind { isBook = true } else { isBook = false }
        let text = NSMutableAttributedString(string: c.text, attributes: [.font: UIFont.systemFont(ofSize: isBook ? 18 : 16), .foregroundColor: UIColor.label])
        let chars = Array(c.text)
        for r in c.highlight where r.upperBound <= chars.count {
            let at = String(chars[..<r.lowerBound]).utf16.count, len = String(chars[r]).utf16.count
            text.addAttributes([.foregroundColor: Theme.accent, .font: UIFont.systemFont(ofSize: 16, weight: .bold)], range: NSRange(location: at, length: len))
        }
        if !c.comment.isEmpty {
            text.append(NSAttributedString(string: "   " + c.comment, attributes: [.font: UIFont.systemFont(ofSize: 13), .foregroundColor: UIColor.secondaryLabel]))
        }
        conf.attributedText = text
        cell.contentConfiguration = conf
        cell.backgroundColor = .clear
        cell.accessibilityTraits = .button
        return cell
    }
    func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) {
        t.deselectRow(at: i, animated: false)
        picked?(i.row)
    }
}

/// 横向滚动的一排小按钮
final class ChipRow: UIScrollView {
    private let stack = UIStackView()
    override init(frame: CGRect) {
        super.init(frame: frame)
        plainEdges()
        showsHorizontalScrollIndicator = false
        stack.spacing = 6
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
    func show(_ b: [UIView]) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        b.forEach(stack.addArrangedSubview)
    }
}
