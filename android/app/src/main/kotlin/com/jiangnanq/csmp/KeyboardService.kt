package com.jiangnanq.csmp

import android.content.Context
import android.content.res.Configuration
import android.inputmethodservice.InputMethodService
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.text.InputType
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import com.jiangnanq.csmp.engine.DataSource
import com.jiangnanq.csmp.engine.Engine
import com.jiangnanq.csmp.engine.Session
import java.io.File
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/** 数据直接从安装包里映射（build.gradle.kts 里设了不压缩），不用解压一份 */
class AssetData(private val context: Context) : DataSource {
    override fun map(name: String): ByteBuffer = context.assets.openFd(name).use { fd ->
        fd.createInputStream().use { it.channel.map(FileChannel.MapMode.READ_ONLY, fd.startOffset, fd.length) }
    }
    override fun text(name: String) = context.assets.open(name).use { it.readBytes().decodeToString() }
}

class KeyboardService : InputMethodService(), BoardView.Host {
    private lateinit var settings: Settings
    private lateinit var session: Session
    private var board: BoardView? = null
    private var layout = LayoutContext()
    private var englishByUser = false       // 用户在普通文本框里选的中 / 英
    private var specialField = false        // 密码、网址、数字：固定用英文
    private var offerSwitch = false
    private var lastShift = 0L
    private var cursor = -1                 // 光标位置；-1 表示有选中或不知道
    private val handler = Handler(Looper.getMainLooper())
    private val save = Runnable { session.engine.user.save() }

    override fun onCreate() {
        super.onCreate()
        settings = Settings.load(this)
        session = Session(Engine(AssetData(this), settings.options.scheme, File(filesDir, "userdict.txt")), settings.options)
    }

    override fun onCreateInputView(): View = BoardView(this, session, this).also { board = it; colorNavigationBar(); redraw() }

    /** 键盘下面的系统导航条与键盘同色，图标深浅跟着主题走 */
    @Suppress("DEPRECATION")
    private fun colorNavigationBar() {
        val w = window.window ?: return
        w.navigationBarColor = getColor(R.color.board)
        val night = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val flag = View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR
        w.decorView.systemUiVisibility = w.decorView.systemUiVisibility.let { if (night) it and flag.inv() else it or flag }
    }

    override fun onEvaluateFullscreenMode() = false
    override fun onDestroy() { handler.removeCallbacks(save); save.run(); super.onDestroy() }

    override fun onStartInput(info: EditorInfo, restarting: Boolean) {
        super.onStartInput(info, restarting)
        cursor = if (info.initialSelStart == info.initialSelEnd) info.initialSelStart else -1
        if (!restarting && session.isComposing) session.reset()
    }

    override fun onStartInputView(info: EditorInfo, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        val type = info.inputType and InputType.TYPE_MASK_CLASS
        val variation = info.inputType and InputType.TYPE_MASK_VARIATION
        val isText = type == InputType.TYPE_CLASS_TEXT
        val password = isText && variation in setOf(InputType.TYPE_TEXT_VARIATION_PASSWORD, InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD) || type == InputType.TYPE_CLASS_NUMBER && variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD
        val latin = isText && variation in setOf(InputType.TYPE_TEXT_VARIATION_URI, InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS,
            InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS)
        val number = type == InputType.TYPE_CLASS_NUMBER || type == InputType.TYPE_CLASS_PHONE || type == InputType.TYPE_CLASS_DATETIME
        session.learning = !password && info.imeOptions and EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING == 0
        if (!restarting) {
            specialField = password || latin || number
            layout = layout.copy(page = if (number) Page.NUMBERS else Page.LETTERS, english = specialField || englishByUser,
                shifted = false, capsLocked = false)
            board?.closePanel()
        }
        offerSwitch = Build.VERSION.SDK_INT >= 28 && shouldOfferSwitchingToNextInputMethod()
        layout = layout.copy(
            returnTitle = if (info.imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0) "换行"
            else when (info.imeOptions and EditorInfo.IME_MASK_ACTION) {
                EditorInfo.IME_ACTION_SEND -> "发送"
                EditorInfo.IME_ACTION_SEARCH -> "搜索"
                EditorInfo.IME_ACTION_GO -> "前往"
                EditorInfo.IME_ACTION_DONE -> "完成"
                EditorInfo.IME_ACTION_NEXT -> "下一项"
                EditorInfo.IME_ACTION_PREVIOUS -> "上一项"
                else -> "换行"
            })
        autoShift()
        redraw()
    }

    override fun onFinishInputView(finishing: Boolean) {
        super.onFinishInputView(finishing)
        session.reset()
        handler.removeCallbacks(save)
        save.run()
        board?.closePanel()
        redraw()
    }

    override fun onConfigurationChanged(c: Configuration) {
        board = null            // 横竖屏、深浅色变化后系统会重新要一份界面
        super.onConfigurationChanged(c)
    }

    override fun onUpdateSelection(oldStart: Int, oldEnd: Int, start: Int, end: Int, cStart: Int, cEnd: Int) {
        super.onUpdateSelection(oldStart, oldEnd, start, end, cStart, cEnd)
        cursor = if (start == end) start else -1
        val before = layout
        autoShift()
        if (layout != before) redraw()
    }

    override fun redraw() {
        layout = layout.copy(mode = session.mode, semicolon = ';' in session.engine.alphabet, asciiPunctuation = settings.asciiPunctuation,
            needsGlobe = offerSwitch && board?.systemSwitcher != true)
        board?.update(layout)
    }

    // ---- 面板

    override fun openSettings() {
        board?.open(SettingsPanel(this, settings, changed = {
            settings = it
            it.save(this)
            session.options = it.options
        }, clearLearned = { session.engine.user.clear() }, close = ::closePanel))
        redraw()
    }

    private fun openSymbols() {
        board?.open(SymbolPanel(this, session.engine.symbols, picked = ::insert, close = ::closePanel))
        redraw()
    }
    private fun closePanel() { board?.closePanel(); redraw() }

    // ---- 输入

    override fun enter(mode: Session.Mode) {
        layout = layout.copy(english = false, page = Page.LETTERS, shifted = false, capsLocked = false)
        session.setMode(mode)
        redraw()
    }

    override fun hide() = requestHideSelf(0)

    private fun insert(s: String) { if (s.isNotEmpty()) currentInputConnection?.commitText(s, 1) }

    override fun pick(i: Int) {
        session.select(i)?.let { insert(it); scheduleSave() }
        if (!session.isComposing && specialField) layout = layout.copy(english = true)
        redraw()
    }

    /** 半角 → 全角（设置里打开时，对中文状态下直接上屏的字母、数字、符号有效） */
    private fun shape(s: String) = if (!settings.fullShape || specialField) s else
        s.map { if (it == ' ') '\u3000' else if (it in '!'..'~') it + 0xFEE0 else it }.joinToString("")

    private fun scheduleSave() { handler.removeCallbacks(save); handler.postDelayed(save, 2000) }

    private fun autoShift() {
        if (!layout.english || layout.capsLocked) return
        val info = currentInputEditorInfo ?: return
        val caps = info.inputType != 0 && (currentInputConnection?.getCursorCapsMode(info.inputType) ?: 0) != 0
        layout = layout.copy(shifted = caps)
    }

    override fun keyDown(key: Key) {
        if (settings.vibrate) board?.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
        if (settings.sound) (getSystemService(AUDIO_SERVICE) as AudioManager).playSoundEffect(when (key) {
            Key.Backspace -> AudioManager.FX_KEYPRESS_DELETE
            Key.Space -> AudioManager.FX_KEYPRESS_SPACEBAR
            Key.Enter -> AudioManager.FX_KEYPRESS_RETURN
            else -> AudioManager.FX_KEYPRESS_STANDARD
        })
    }

    override fun keyLongPressed(key: Key) {
        if (key == Key.Globe) (getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager).showInputMethodPicker()
    }

    override fun moveCursor(offset: Int) {
        if (session.isComposing) return
        val ic = currentInputConnection ?: return
        if (cursor < 0) {       // 终端之类不报告光标位置的地方：发方向键
            repeat(kotlin.math.abs(offset)) { sendDownUpKeyEvents(if (offset < 0) KeyEvent.KEYCODE_DPAD_LEFT else KeyEvent.KEYCODE_DPAD_RIGHT) }
            return
        }
        // 按字符移动，不停在表情等双码字中间
        val text = (if (offset < 0) ic.getTextBeforeCursor(64, 0) else ic.getTextAfterCursor(64, 0)) ?: return
        var n = 0
        repeat(kotlin.math.abs(offset)) {
            if (n < text.length) {
                val i = if (offset < 0) text.length - 1 - n else n
                val pair = if (offset < 0) text[i].isLowSurrogate() && i > 0 else text[i].isHighSurrogate() && i + 1 < text.length
                n += if (pair) 2 else 1
            }
        }
        if (n == 0) return
        val to = if (offset < 0) cursor - n else cursor + n
        if (to >= 0 && ic.setSelection(to, to)) cursor = to
    }

    private fun enterKey() {
        if (currentInputEditorInfo?.inputType == InputType.TYPE_NULL) sendDownUpKeyEvents(KeyEvent.KEYCODE_ENTER)
        else if (!sendDefaultEditorAction(true)) insert("\n")
    }

    override fun keyTapped(key: Key) {
        when (key) {
            is Key.Char -> typed(key.c)
            Key.Backspace -> if (!session.backspace()) sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL)
            Key.Space -> if (session.isComposing) { insert(session.commitFirst()); scheduleSave() } else insert(shape(" "))
            Key.Enter -> if (session.isComposing) insert(session.commitReturn()) else enterKey()
            Key.Shift -> {
                val now = SystemClock.uptimeMillis()
                layout = when {
                    layout.capsLocked -> layout.copy(capsLocked = false, shifted = false)
                    now - lastShift < 350 -> layout.copy(capsLocked = true)
                    else -> layout.copy(shifted = !layout.shifted)
                }
                lastShift = now
            }
            is Key.GoTo -> layout = layout.copy(page = key.page)
            Key.Language -> {
                if (session.isComposing) insert(session.commitReturn())     // 同电脑版 Shift：把编码上屏
                layout = layout.copy(english = !layout.english, shifted = false, capsLocked = false)
                if (!specialField) englishByUser = layout.english
                autoShift()
            }
            Key.Symbols -> { if (session.isComposing) insert(session.commitFirst()); openSymbols(); return }
            Key.ExitBible -> session.reset()
            Key.Globe -> if (Build.VERSION.SDK_INT >= 28) switchToNextInputMethod(false)
        }
        redraw()
    }

    private fun typed(c: Char) {
        // 与电脑版相同的引导键：` 搜索，`` 引用
        if (c == '`' && !layout.english) {
            if (session.mode == Session.Mode.KEYWORD && session.input.isEmpty()) return enter(Session.Mode.REFERENCE)
            if (session.isComposing) insert(session.commitFirst())
            return enter(Session.Mode.KEYWORD)
        }
        if (!layout.english && session.type(c)) return
        if (session.mode != Session.Mode.PINYIN) return
        if (session.isComposing) { insert(session.commitFirst()); scheduleSave() }
        if (c == '\'' && !layout.english && layout.page == Page.LETTERS) return    // 空的「分词」
        insert(shape(c.toString()))
        if (layout.english && !layout.capsLocked) layout = layout.copy(shifted = false)     // 句首大写由 onUpdateSelection 再打开
    }
}
