import UIKit

private final class ClickableInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

class KeyboardViewController: UIInputViewController, KeysViewDelegate {
    private var settings = Settings()
    private lazy var session = Session(engine: Engine(scheme: settings.options.scheme, userDictionary: Settings.userDictionaryURL),
                                       options: settings.options)
    private var layout = LayoutContext()
    private var lastShift = Date.distantPast
    private var expanded = false
    private var saveTimer: Timer?

    private let toolbar = UIStackView()             // 没在输入时：经文入口和设置
    private let bar = UIStackView()                 // 拼音候选条
    private let preedit = UILabel()
    private let words = WordList(horizontal: true)
    private let grid = WordList(horizontal: false)
    private let bibleHeader = UIStackView()         // 经文模式的标题行
    private let bibleTitle = UILabel()
    private let chips = ChipRow()
    private let verses = VerseList()
    private let hint = UILabel()
    private let top = UIView()
    private let keys = KeysView()
    private var expandButton: UIButton!
    private var panel: UIView?
    private var height: NSLayoutConstraint!
    private var topHeight: NSLayoutConstraint!

    override func loadView() {
        let v = ClickableInputView(frame: .zero, inputViewStyle: .keyboard)
        v.allowsSelfSizing = true
        view = v
        inputView = v
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        keys.delegate = self
        build()
        update()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        syncTraits()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        session.reset()
        session.engine.user.save()
        closePanel()
        update()
    }

    override func viewWillTransition(to size: CGSize, with c: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: c)
        c.animate(alongsideTransition: { _ in self.updateHeight() })
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        syncTraits()
    }

    private func syncTraits() {
        overrideUserInterfaceStyle = textDocumentProxy.keyboardAppearance == .dark ? .dark : .unspecified
        layout.needsGlobe = needsInputModeSwitchKey
        layout.returnTitle = switch textDocumentProxy.returnKeyType ?? .default {
        case .send: "发送"
        case .search, .google, .yahoo: "搜索"
        case .go: "前往"
        case .done: "完成"
        case .next: "下一项"
        case .join: "加入"
        case .continue: "继续"
        default: "换行"
        }
        autoShift()
        update()
    }

    // MARK: 布局

    private func build() {
        toolbar.addArrangedSubview(chip("章节", icon: "book") { [weak self] in self?.enter(.reference) })
        toolbar.addArrangedSubview(chip("搜经文", icon: "magnifyingglass") { [weak self] in self?.enter(.keyword) })
        toolbar.addArrangedSubview(UIView())
        toolbar.addArrangedSubview(iconButton("gearshape", "设置") { [weak self] in self?.openSettings() })
        toolbar.addArrangedSubview(iconButton("keyboard.chevron.compact.down", "收起键盘") { [weak self] in self?.dismissKeyboard() })
        toolbar.spacing = 8
        toolbar.alignment = .center
        toolbar.isLayoutMarginsRelativeArrangement = true
        toolbar.directionalLayoutMargins = .init(top: 0, leading: 8, bottom: 0, trailing: 2)

        preedit.font = .systemFont(ofSize: 13)
        preedit.textColor = .secondaryLabel
        let left = UIStackView(arrangedSubviews: [preedit, words])
        left.axis = .vertical
        left.isLayoutMarginsRelativeArrangement = true
        left.directionalLayoutMargins = .init(top: 2, leading: 6, bottom: 0, trailing: 0)
        preedit.heightAnchor.constraint(equalToConstant: 16).isActive = true
        expandButton = iconButton("chevron.down", "展开候选", size: 15) { [weak self] in
            guard let self else { return }
            expanded.toggle()
            update()
        }
        bar.addArrangedSubview(left)
        bar.addArrangedSubview(iconButton("text.magnifyingglass", "用这些拼音搜经文") { [weak self] in self?.enter(.keyword) })
        bar.addArrangedSubview(expandButton)

        bibleTitle.font = .systemFont(ofSize: 16, weight: .semibold)
        bibleTitle.textColor = Theme.accent
        bibleTitle.lineBreakMode = .byTruncatingHead
        bibleTitle.setContentCompressionResistancePriority(.init(740), for: .horizontal)
        bibleTitle.setContentHuggingPriority(.required, for: .horizontal)
        bibleHeader.addArrangedSubview(bibleTitle)
        bibleHeader.addArrangedSubview(chips)
        bibleHeader.isLayoutMarginsRelativeArrangement = true
        bibleHeader.directionalLayoutMargins = .init(top: 0, leading: 14, bottom: 0, trailing: 0)
        bibleHeader.heightAnchor.constraint(equalToConstant: 40).isActive = true
        chips.widthAnchor.constraint(greaterThanOrEqualToConstant: 120).isActive = true
        hint.font = .systemFont(ofSize: 14)
        hint.textColor = .secondaryLabel
        hint.numberOfLines = 0
        hint.textAlignment = .center

        let listArea = UIView()
        fill(listArea, verses)
        hint.translatesAutoresizingMaskIntoConstraints = false
        listArea.addSubview(hint)
        NSLayoutConstraint.activate([
            hint.centerYAnchor.constraint(equalTo: listArea.centerYAnchor),
            hint.leadingAnchor.constraint(equalTo: listArea.leadingAnchor, constant: 20),
            hint.trailingAnchor.constraint(equalTo: listArea.trailingAnchor, constant: -20),
        ])
        let bible = UIStackView(arrangedSubviews: [bibleHeader, listArea])
        bible.axis = .vertical
        bibleArea = bible

        for v in [toolbar, bar, bible] { fill(top, v) }
        for v in [top, keys, grid] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(v) }
        view.bringSubviewToFront(keys)          // 按键气泡要盖在候选条上面
        view.bringSubviewToFront(grid)
        height = view.heightAnchor.constraint(equalToConstant: 270)
        height.priority = .init(999)
        topHeight = top.heightAnchor.constraint(equalToConstant: 50)
        NSLayoutConstraint.activate([
            height, topHeight,
            top.leadingAnchor.constraint(equalTo: view.leadingAnchor), top.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            top.topAnchor.constraint(equalTo: view.topAnchor),
            keys.leadingAnchor.constraint(equalTo: view.leadingAnchor), keys.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keys.topAnchor.constraint(equalTo: top.bottomAnchor), keys.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -3),
            grid.leadingAnchor.constraint(equalTo: keys.leadingAnchor), grid.trailingAnchor.constraint(equalTo: keys.trailingAnchor),
            grid.topAnchor.constraint(equalTo: keys.topAnchor), grid.bottomAnchor.constraint(equalTo: keys.bottomAnchor),
        ])

        words.picked = { [weak self] in self?.pick($0) }
        grid.picked = { [weak self] in self?.pick($0) }
        verses.picked = { [weak self] in self?.pick($0) }
    }
    private var bibleArea: UIView!

    /// 屏幕大小（离屏测试时可覆盖）
    var screenSize: CGSize { view.window?.windowScene?.screen.bounds.size ?? UIScreen.main.bounds.size }

    private func updateHeight() {
        let screen = screenSize
        let landscape = screen.width > screen.height
        let row: CGFloat = landscape ? 38 : 54
        let bible = session.mode != .pinyin
        let rows: CGFloat = session.mode == .reference ? 5 : 4
        let rowHeight = bible && !landscape ? min(row, 48) : row
        // 经文列表：竖屏约占屏幕四分之一，横屏只留一条多
        let list: CGFloat = landscape ? 50 : min(max(screen.height * 0.23, 130), 210)
        topHeight.constant = bible ? 40 + list : 50
        height.constant = topHeight.constant + rows * rowHeight + 3
    }

    private func update() {
        guard isViewLoaded else { return }
        let composing = session.isComposing, bible = session.mode != .pinyin
        toolbar.isHidden = composing
        bar.isHidden = !composing || bible
        bibleArea.isHidden = !bible
        if !composing || bible { expanded = false }
        grid.isHidden = !expanded
        keys.isHidden = expanded || panel != nil
        top.isHidden = panel != nil
        layout.mode = session.mode
        layout.semicolon = session.engine.speller?.alphabet.contains(";") ?? false
        layout.asciiPunctuation = settings.asciiPunctuation
        keys.show(layout)
        if bible { updateBible() } else if composing {
            preedit.text = session.preedit
            let t = session.candidates.map(\.text)
            words.show(t)
            if expanded { grid.show(t) }
            expandButton.setImage(UIImage(systemName: expanded ? "chevron.up" : "chevron.down"), for: .normal)
            expandButton.accessibilityLabel = expanded ? "收起候选" : "展开候选"
        }
        updateHeight()
    }

    private func updateBible() {
        let ref = session.mode == .reference
        bibleTitle.text = session.preedit.isEmpty ? (ref ? "引用经文" : "搜索经文") : session.preedit
        verses.show(session.candidates)
        if !session.candidates.isEmpty { hint.text = nil }
        else if session.input.isEmpty {
            hint.text = ref ? "打书卷和章节，如 yhfy3:16、chuang3:1-3\n书卷可用首字母、全拼、简称或英文缩写" : "打关键字的拼音，如 shenaishiren（神爱世人）\n也可以只打首字母，如 yhhswdmz"
        } else {
            hint.text = ref ? "没有这一章节" : session.input.count < 3 ? "接着打，至少两个字" : "没有找到这句经文"
        }
        if ref {
            chips.show(!session.hasLocation ? [] : Bible.Format.allCases.map { f in
                chip(f.title, selected: session.format == f.rawValue) { [weak self] in self?.session.setFormat(f.rawValue); self?.update() }
            })
        } else {
            chips.show(session.words.count < 2 ? [] : session.words.prefix(12).enumerated().map { i, w in
                chip(w, selected: session.wordIndex == i) { [weak self] in self?.session.chooseWord(i); self?.update() }
            })
        }
    }

    // MARK: 面板

    private func open(_ p: UIView) {
        closePanel()
        panel = p
        fill(view, p)
        update()
    }
    private func closePanel() { panel?.removeFromSuperview(); panel = nil }

    private func openSettings() {
        let p = SettingsPanel(settings)
        p.changed = { [weak self] s in
            guard let self else { return }
            settings = s
            s.save()
            session.options = s.options
        }
        p.clearLearned = { [weak self] in self?.session.engine.user.clear() }
        p.close = { [weak self] in self?.closePanel(); self?.update() }
        open(p)
    }

    private func openSymbols() {
        let p = SymbolPanel()
        p.picked = { [weak self] in self?.insert($0) }
        p.close = { [weak self] in self?.closePanel(); self?.update() }
        open(p)
    }

    // MARK: 输入

    private func enter(_ m: Session.Mode) {
        layout.english = false
        layout.page = .letters
        session.setMode(m)
        update()
    }

    private func insert(_ s: String) {
        guard !s.isEmpty else { return }
        textDocumentProxy.insertText(s)
    }

    private func pick(_ i: Int) {
        if let t = session.select(i) { insert(t); scheduleSave() }
        update()
    }

    /// 半角 → 全角（设置里打开时，对直接上屏的字母、数字、符号有效）
    private func shape(_ s: String) -> String {
        guard settings.fullShape else { return s }
        return String(String.UnicodeScalarView(s.unicodeScalars.map {
            $0 == " " ? "\u{3000}" : (0x21...0x7E).contains($0.value) ? Unicode.Scalar($0.value + 0xFEE0)! : $0
        }))
    }

    private func scheduleSave() {
        saveTimer?.invalidate()
        saveTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in self?.session.engine.user.save() }
    }

    private func autoShift() {
        guard layout.english, !layout.capsLocked else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let trimmed = before.trimmingCharacters(in: .whitespaces)
        layout.shifted = switch textDocumentProxy.autocapitalizationType ?? .none {
        case .none: false
        case .allCharacters: true
        case .words: before.isEmpty || before.last!.isWhitespace
        default: before.isEmpty || before.hasSuffix("\n") || (before.last == " " && ".!?".contains(trimmed.last ?? "x"))
        }
    }

    func keyDown(_ key: Key) { if settings.clicks { UIDevice.current.playInputClick() } }
    func moveCursor(_ offset: Int) { if !session.isComposing { textDocumentProxy.adjustTextPosition(byCharacterOffset: offset) } }
    func globeTouched(_ view: UIView, event: UIEvent) { handleInputModeList(from: view, with: event) }

    func keyTapped(_ key: Key) {
        switch key {
        case .char(let s): typed(s)
        case .backspace:
            if !session.backspace() { textDocumentProxy.deleteBackward() }
        case .space:
            if session.isComposing { insert(session.commitFirst()); scheduleSave() } else { insert(shape(" ")); autoShift() }
        case .enter:
            if session.isComposing { insert(session.commitReturn()) } else { insert("\n"); autoShift() }
        case .shift:
            if Date().timeIntervalSince(lastShift) < 0.35 { layout.capsLocked = true }
            else if layout.capsLocked { layout.capsLocked = false; layout.shifted = false }
            else { layout.shifted.toggle() }
            lastShift = Date()
        case .page(let p): layout.page = p
        case .language:
            if session.isComposing { insert(session.commitReturn()) }       // 同电脑版 Shift：把编码上屏
            layout.english.toggle()
            layout.shifted = false; layout.capsLocked = false
            autoShift()
        case .symbols: if session.isComposing { insert(session.commitFirst()) }; openSymbols(); return
        case .exitBible: session.reset()
        case .globe: advanceToNextInputMode()
        }
        update()
    }

    private func typed(_ s: String) {
        let c = Character(s)
        // 与电脑版相同的引导键：` 搜索，`` 引用
        if c == "`", !layout.english {
            if session.mode == .keyword, session.input.isEmpty { enter(.reference); return }
            if session.isComposing { insert(session.commitFirst()) }
            enter(.keyword)
            return
        }
        if !layout.english, session.type(c) { return }
        if session.mode != .pinyin { return }
        if session.isComposing { insert(session.commitFirst()); scheduleSave() }
        if s == "'" && !layout.english && layout.page == .letters { return }     // 空的「分词」
        insert(shape(s))
        if layout.english {
            if !layout.capsLocked { layout.shifted = false }
            autoShift()
        }
    }
}
