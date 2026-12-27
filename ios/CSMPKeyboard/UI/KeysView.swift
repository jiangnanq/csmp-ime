import UIKit

protocol KeysViewDelegate: AnyObject {
    func keyTapped(_ key: Key)
    func keyDown(_ key: Key)
    func moveCursor(_ offset: Int)
    func globeTouched(_ view: UIView, event: UIEvent)
}

/// 单个键帽。触摸统一由 KeysView 处理，这样快速连打时不会丢键。
private final class KeyCap: UIView {
    let spec: KeySpec
    private let label = UILabel()
    private var image: UIImageView?
    var activate: (() -> Void)?

    init(_ spec: KeySpec) {
        self.spec = spec
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        layer.cornerRadius = 6
        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.22
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowRadius = 0
        if let icon = spec.icon {
            let v = UIImageView(image: UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18)))
            v.tintColor = .label
            v.contentMode = .center
            addSubview(v)
            image = v
        } else {
            label.text = spec.label
            label.textAlignment = .center
            label.textColor = .label
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.6
            label.font = .systemFont(ofSize: spec.label.count > 1 ? 15 : 23)
            addSubview(label)
        }
        isAccessibilityElement = true
        accessibilityLabel = spec.accessibility ?? spec.label
        accessibilityTraits = .keyboardKey
        recolor()
    }
    required init?(coder: NSCoder) { fatalError() }

    var pressed = false { didSet { recolor() } }
    private func recolor() { backgroundColor = pressed ? Theme.pressed : spec.isFunction ? Theme.function : Theme.key }

    override func layoutSubviews() {
        label.frame = bounds.insetBy(dx: 2, dy: 0)
        image?.frame = bounds
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 6).cgPath
    }
    override func accessibilityActivate() -> Bool { activate?(); return true }
}

final class KeysView: UIView {
    weak var delegate: KeysViewDelegate?
    private var rows: [[KeyCap]] = []
    private var context: LayoutContext?
    private var active: [UITouch: KeyCap] = [:]
    private var consumed = Set<UITouch>()
    private let popup = UILabel()
    private var repeatTimer: Timer?
    private var cursorStart: CGFloat?
    private var cursorSteps = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        popup.textAlignment = .center
        popup.font = .systemFont(ofSize: 32)
        popup.backgroundColor = Theme.popup
        popup.layer.cornerRadius = 9
        popup.layer.masksToBounds = true
        popup.isHidden = true
        popup.isAccessibilityElement = false
        addSubview(popup)
    }
    required init?(coder: NSCoder) { fatalError() }

    func show(_ c: LayoutContext) {
        guard c != context else { return }
        context = c
        stopRepeat()
        active = [:]
        popup.isHidden = true
        rows.joined().forEach { $0.removeFromSuperview() }
        rows = KeyLayout.rows(c).map { $0.map { spec in
            let cap = KeyCap(spec)
            cap.activate = { [weak self] in self?.delegate?.keyTapped(spec.key) }
            insertSubview(cap, belowSubview: popup)
            return cap
        } }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        guard !rows.isEmpty, bounds.width > 0 else { return }
        let side: CGFloat = 3, gap: CGFloat = 6, h = bounds.height / CGFloat(rows.count)
        let unit = (bounds.width - side * 2) / 10
        let vertical: CGFloat = h > 48 ? 5.5 : 3.5
        for (r, row) in rows.enumerated() {
            let total = row.reduce(0) { $0 + $1.spec.width }
            // 字母排按标准键宽居中，其余各排撑满
            let scale = total < 9.9 && !row.contains(where: \.spec.isFunction) ? unit : (bounds.width - side * 2) / total
            var x = (bounds.width - total * scale) / 2
            for cap in row {
                let w = cap.spec.width * scale
                cap.frame = CGRect(x: x + gap / 2, y: CGFloat(r) * h + vertical, width: w - gap, height: h - vertical * 2)
                x += w
            }
        }
    }

    /// 离触点最近的键：键缝和边缘也算数
    private func cap(at p: CGPoint) -> KeyCap? {
        guard !rows.isEmpty else { return nil }
        let r = min(max(Int(p.y / (bounds.height / CGFloat(rows.count))), 0), rows.count - 1)
        return rows[r].min { distance($0, p.x) < distance($1, p.x) }
    }
    private func distance(_ c: KeyCap, _ x: CGFloat) -> CGFloat { max(c.frame.minX - x, x - c.frame.maxX, 0) }

    // MARK: 触摸

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            // 上一个键还没抬起就按了下一个：先把上一个打出来
            for (old, cap) in active where !consumed.contains(old) { fire(cap); release(old); consumed.insert(old) }
            guard let cap = cap(at: t.location(in: self)) else { continue }
            active[t] = cap
            cap.pressed = true
            delegate?.keyDown(cap.spec.key)
            switch cap.spec.key {
            case .char where !cap.spec.isFunction: showPopup(cap)
            case .backspace:
                consumed.insert(t)
                delegate?.keyTapped(.backspace)
                startRepeat()
            case .space: cursorStart = t.location(in: self).x; cursorSteps = 0
            case .globe: if let event { delegate?.globeTouched(cap, event: event) }
            default: break
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            guard let old = active[t] else { continue }
            let p = t.location(in: self)
            if old.spec.key == .space, context?.mode == .pinyin, let start = cursorStart {
                let steps = Int((p.x - start) / 12)
                if abs(p.x - start) > 18 { consumed.insert(t) }
                if consumed.contains(t), steps != cursorSteps {
                    delegate?.moveCursor(steps - cursorSteps)
                    cursorSteps = steps
                }
                continue
            }
            if old.spec.key == .globe, let event { delegate?.globeTouched(old, event: event); continue }
            guard !consumed.contains(t), let new = cap(at: p), new !== old else { continue }
            old.pressed = false
            new.pressed = true
            active[t] = new
            if case .char = new.spec.key, !new.spec.isFunction { showPopup(new) } else { popup.isHidden = true }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            if let cap = active[t] {
                if cap.spec.key == .globe, let event { delegate?.globeTouched(cap, event: event) }
                else if !consumed.contains(t) { fire(cap) }
            }
            release(t)
            consumed.remove(t)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { release($0); consumed.remove($0) }
    }

    private func fire(_ cap: KeyCap) { delegate?.keyTapped(cap.spec.key) }

    private func release(_ t: UITouch) {
        guard let cap = active.removeValue(forKey: t) else { return }
        cap.pressed = false
        if cap.spec.key == .backspace { stopRepeat() }
        if cap.spec.key == .space { cursorStart = nil }
        popup.isHidden = true
    }

    private func showPopup(_ cap: KeyCap) {
        popup.text = cap.spec.label
        let w = max(cap.frame.width + 16, 46)
        popup.frame = CGRect(x: min(max(cap.frame.midX - w / 2, 2), bounds.width - w - 2), y: cap.frame.minY - 54, width: w, height: 52)
        popup.isHidden = false
    }

    private func startRepeat() {
        stopRepeat()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { [weak self] _ in
                self?.delegate?.keyTapped(.backspace)
            }
        }
    }
    private func stopRepeat() { repeatTimer?.invalidate(); repeatTimer = nil }
}
