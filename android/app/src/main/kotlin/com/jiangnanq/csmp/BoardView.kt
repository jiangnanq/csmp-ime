package com.jiangnanq.csmp

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.Configuration
import android.graphics.Typeface
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.widget.FrameLayout
import android.widget.LinearLayout
import com.jiangnanq.csmp.engine.Bible
import com.jiangnanq.csmp.engine.Session

/** 整个键盘的界面：上面是工具条 / 候选 / 经文，下面是按键 */
@SuppressLint("ViewConstructor")
class BoardView(context: Context, private val session: Session, private val host: Host) : FrameLayout(context) {
    interface Host : KeysView.Host {
        fun enter(mode: Session.Mode)
        fun pick(i: Int)
        fun hide()
        fun openSettings()
        fun redraw()
    }

    private val toolbar = LinearLayout(context)             // 没在输入时：经文入口和设置
    private val bar = LinearLayout(context)                 // 拼音候选条
    private val preedit = label(13f, R.color.text_secondary)
    private val words = WordList(context, horizontal = true, picked = host::pick)
    private val grid = WordList(context, horizontal = false, picked = host::pick)
    private val expand = iconButton(R.drawable.ic_down, "展开候选") { expanded = !expanded; host.redraw() }
    private val bible = LinearLayout(context)               // 经文模式：标题行 + 列表
    private val bibleTitle = label(16f, R.color.accent)
    private val chips = ChipRow(context)
    private val verses = VerseList(context, host::pick)
    private val hint = label(14f, R.color.text_secondary)
    private val top = FrameLayout(context)
    private val keysArea = FrameLayout(context)
    private val keys = KeysView(context, host)
    private val column = LinearLayout(context)
    private var panel: View? = null
    private var expanded = false
    /** 系统已经在键盘下面放了切换输入法的按钮，就不用再占一个键 */
    var systemSwitcher = false; private set

    init {
        setBackgroundColor(context.getColor(R.color.board))
        clipChildren = false

        toolbar.gravity = Gravity.CENTER_VERTICAL
        toolbar.setPadding(px(8), 0, px(2), 0)
        toolbar.addView(chip("章节", R.drawable.ic_book) { host.enter(Session.Mode.REFERENCE) })
        toolbar.addView(chip("搜经文", R.drawable.ic_search) { host.enter(Session.Mode.KEYWORD) })
        toolbar.addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
        toolbar.addView(iconButton(R.drawable.ic_settings, "设置", host::openSettings))
        toolbar.addView(iconButton(R.drawable.ic_hide, "收起键盘", host::hide))

        val left = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        preedit.gravity = Gravity.CENTER_VERTICAL
        preedit.maxLines = 1
        preedit.ellipsize = TextUtils.TruncateAt.START
        preedit.setPadding(px(12), px(2), 0, 0)
        left.addView(preedit, LinearLayout.LayoutParams(MATCH_PARENT, px(18)))
        left.addView(words, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
        bar.addView(left, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f))
        bar.addView(iconButton(R.drawable.ic_search, "用这些拼音搜经文") { host.enter(Session.Mode.KEYWORD) })
        bar.addView(expand)

        bibleTitle.typeface = Typeface.DEFAULT_BOLD
        bibleTitle.maxLines = 1
        bibleTitle.ellipsize = TextUtils.TruncateAt.START
        bibleTitle.maxWidth = (resources.displayMetrics.widthPixels * 0.62f).toInt()
        bibleTitle.setPadding(px(14), 0, 0, 0)
        val header = LinearLayout(context)
        header.addView(bibleTitle, LinearLayout.LayoutParams(WRAP_CONTENT, MATCH_PARENT))
        header.addView(chips, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f))
        bible.orientation = LinearLayout.VERTICAL
        bible.addView(header, LinearLayout.LayoutParams(MATCH_PARENT, px(42)))
        val list = FrameLayout(context)
        list.addView(verses, LayoutParams(MATCH_PARENT, MATCH_PARENT))
        hint.setPadding(px(20), 0, px(20), 0)
        hint.setLineSpacing(0f, 1.3f)
        list.addView(hint, LayoutParams(MATCH_PARENT, MATCH_PARENT))
        bible.addView(list, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))

        for (v in listOf(toolbar, bar, bible)) top.addView(v, LayoutParams(MATCH_PARENT, MATCH_PARENT))
        keysArea.clipChildren = false
        keysArea.addView(keys, LayoutParams(MATCH_PARENT, MATCH_PARENT))
        keysArea.addView(grid, LayoutParams(MATCH_PARENT, MATCH_PARENT))
        column.orientation = LinearLayout.VERTICAL
        column.clipChildren = false             // 按键气泡要盖在候选条上面
        column.addView(top, LinearLayout.LayoutParams(MATCH_PARENT, 0))
        column.addView(keysArea, LinearLayout.LayoutParams(MATCH_PARENT, 0))
        addView(column, LayoutParams(MATCH_PARENT, WRAP_CONTENT))
    }

    /** 安卓 15 起键盘画到屏幕最底下，要给导航条（返回、切换输入法）和刘海留出位置 */
    override fun onApplyWindowInsets(insets: WindowInsets): WindowInsets {
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            // 手势导航时，系统在键盘下面另画一排「收起、切换输入法」，高度算在 captionBar 里
            val i = insets.getInsets(WindowInsets.Type.navigationBars() or WindowInsets.Type.captionBar() or WindowInsets.Type.displayCutout())
            setPadding(i.left, 0, i.right, i.bottom)
            val drawn = insets.getInsets(WindowInsets.Type.captionBar()).bottom > 0
            if (drawn != systemSwitcher) { systemSwitcher = drawn; post(host::redraw) }
        }
        return insets
    }

    fun update(layout: LayoutContext) {
        val composing = session.isComposing
        val isBible = session.mode != Session.Mode.PINYIN
        if (!composing || isBible) expanded = false
        toolbar.visible = !composing
        bar.visible = composing && !isBible
        bible.visible = isBible
        grid.visible = expanded
        keys.visible = !expanded
        column.visibility = if (panel == null) VISIBLE else INVISIBLE
        updateHeight()
        keys.show(layout)
        if (isBible) updateBible() else if (composing) {
            preedit.text = session.preedit
            val t = session.candidates.map { it.text }
            words.show(t)
            if (expanded) grid.show(t)
            expand.setImageResource(if (expanded) R.drawable.ic_up else R.drawable.ic_down)
            expand.contentDescription = if (expanded) "收起候选" else "展开候选"
        }
    }
    private var View.visible: Boolean
        get() = visibility == VISIBLE
        set(v) { visibility = if (v) VISIBLE else GONE }

    private fun updateBible() {
        val ref = session.mode == Session.Mode.REFERENCE
        bibleTitle.text = session.preedit.ifEmpty { if (ref) "引用经文" else "搜索经文" }
        verses.show(session.candidates)
        hint.visible = session.candidates.isEmpty()
        hint.text = when {
            session.input.isEmpty() ->
                if (ref) "打书卷和章节，如 yhfy3:16、chuang3:1-3\n书卷可用首字母、全拼、简称或英文缩写"
                else "打关键字的拼音，如 shenaishiren（神爱世人）\n也可以只打首字母，如 yhhswdmz"
            ref -> "没有这一章节"
            session.input.length < 3 -> "接着打，至少两个字"
            else -> "没有找到这句经文"
        }
        chips.show(when {
            ref && session.hasLocation -> Bible.Format.entries.map { f ->
                chip(f.title, selected = session.format == f.ordinal) { session.setFormat(f.ordinal); host.redraw() }
            }
            !ref && session.words.size > 1 -> session.words.take(12).mapIndexed { i, w ->
                chip(w, selected = session.wordIndex == i) { session.chooseWord(i); host.redraw() }
            }
            else -> emptyList()
        })
    }

    private fun updateHeight() {
        val c = resources.configuration
        val landscape = c.orientation == Configuration.ORIENTATION_LANDSCAPE && c.screenHeightDp < 600
        val isBible = session.mode != Session.Mode.PINYIN
        val row = if (landscape) 38 else if (isBible) 48 else 54
        val rows = if (session.mode == Session.Mode.REFERENCE) 5 else 4
        // 经文列表：竖屏约占屏幕四分之一，横屏只留一条多
        val list = if (landscape) 50 else (c.screenHeightDp * 0.23f).toInt().coerceIn(130, 210)
        setHeight(top, px(if (isBible) 42 + list else 52))
        setHeight(keysArea, px(row * rows + 3))
        panel?.let { setHeight(it, px(52 + row * 4 + 3)) }
    }
    private fun setHeight(v: View, h: Int) { val p = v.layoutParams; if (p.height != h) { p.height = h; v.layoutParams = p } }

    fun open(p: View) {
        closePanel()
        panel = p
        addView(p, LayoutParams(MATCH_PARENT, px(271)))
    }
    fun closePanel() { panel?.let(::removeView); panel = null }
}
