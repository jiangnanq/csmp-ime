package com.jiangnanq.csmp

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Typeface
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.LinearLayout
import android.widget.ScrollView

/** 符号表：上面分类，下面符号 */
@SuppressLint("ViewConstructor")
class SymbolPanel(context: Context, text: String, picked: (String) -> Unit, close: () -> Unit) : LinearLayout(context) {
    private val groups = text.lines().map { it.split('\t') }.filter { it.size == 2 }.map { it[0] to it[1].split(' ') }
    private var index = 0
    private val tabs = ChipRow(context)
    private val list = WordList(context, horizontal = false, fontSize = 21f) { picked(groups[index].second[it]) }

    init {
        orientation = VERTICAL
        setBackgroundColor(context.getColor(R.color.board))
        isClickable = true
        val top = LinearLayout(context)
        top.addView(tabs, LayoutParams(0, MATCH_PARENT, 1f))
        top.addView(iconButton(R.drawable.ic_keyboard, "返回键盘", close))
        addView(top, LayoutParams(MATCH_PARENT, px(44)))
        addView(list, LayoutParams(MATCH_PARENT, 0, 1f))
        select(0)
    }

    private fun select(i: Int) {
        index = i
        tabs.show(groups.mapIndexed { k, g -> chip(g.first, selected = k == i) { select(k) } }, keepScroll = true)
        list.show(groups[i].second)
    }
}

/** 设置（相当于电脑版按 ~ 弹出的菜单） */
@SuppressLint("ViewConstructor")
class SettingsPanel(context: Context, private var settings: Settings, private val changed: (Settings) -> Unit,
                    clearLearned: () -> Unit, close: () -> Unit) : LinearLayout(context) {
    private val rows = LinearLayout(context).apply { orientation = VERTICAL; setPadding(px(14), px(2), px(8), px(12)) }

    init {
        orientation = VERTICAL
        setBackgroundColor(context.getColor(R.color.board))
        isClickable = true
        val top = LinearLayout(context)
        top.addView(label(16f).apply {
            text = "设置"
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER_VERTICAL
            setPadding(px(14), 0, 0, 0)
        }, LayoutParams(0, MATCH_PARENT, 1f))
        top.addView(iconButton(R.drawable.ic_keyboard, "返回键盘", close))
        addView(top, LayoutParams(MATCH_PARENT, px(44)))
        addView(ScrollView(context).apply { addView(rows) }, LayoutParams(MATCH_PARENT, 0, 1f))

        val o = settings.options
        choice("输入方案", Settings.schemes.map { it.second }, Settings.schemes.indexOfFirst { it.first == o.scheme }) { s, i -> s.copy(options = s.options.copy(scheme = Settings.schemes[i].first)) }
        choice("文字", listOf("简体", "繁体"), o.traditional.int) { s, i -> s.copy(options = s.options.copy(traditional = i == 1)) }
        choice("经文格式", listOf("经文(出处)", "出处 经文", "经文", "出处"), o.format) { s, i -> s.copy(options = s.options.copy(format = i)) }
        choice("标点", listOf("中文标点", "英文标点"), settings.asciiPunctuation.int) { s, i -> s.copy(asciiPunctuation = i == 1) }
        choice("字母数字", listOf("半角", "全角"), settings.fullShape.int) { s, i -> s.copy(fullShape = i == 1) }
        choice("「神」前空格", listOf("去掉", "保留"), o.keepShenSpace.int) { s, i -> s.copy(options = s.options.copy(keepShenSpace = i == 1)) }
        choice("按键音", listOf("关", "开"), settings.sound.int) { s, i -> s.copy(sound = i == 1) }
        choice("按键振动", listOf("关", "开"), settings.vibrate.int) { s, i -> s.copy(vibrate = i == 1) }
        var asked = false
        rows.addView(label(15f, R.color.danger).apply {
            text = "清除输入习惯"
            setOnClickListener {
                if (asked) { clearLearned(); text = "已清除"; isEnabled = false }
                else { asked = true; text = "再点一次，清除全部输入习惯" }
            }
        }, LayoutParams(MATCH_PARENT, px(44)))
    }
    private val Boolean.int get() = if (this) 1 else 0

    private fun choice(title: String, options: List<String>, selected: Int, set: (Settings, Int) -> Settings) {
        val row = LinearLayout(context).apply { gravity = Gravity.CENTER_VERTICAL }
        row.addView(label(14f).apply { text = title; gravity = Gravity.CENTER_VERTICAL }, LayoutParams(px(84), MATCH_PARENT))
        val chips = ChipRow(context)
        fun show(k: Int) {
            chips.show(options.mapIndexed { i, o ->
                chip(o, selected = i == k) { settings = set(settings, i); show(i); changed(settings) }.apply { contentDescription = "$title，$o" }
            }, keepScroll = true)
        }
        show(selected)
        row.addView(chips, LayoutParams(0, MATCH_PARENT, 1f))
        rows.addView(row, LayoutParams(MATCH_PARENT, px(42)))
    }
}
