package com.jiangnanq.csmp

import android.app.Activity
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.provider.Settings as SystemSettings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** 承载 App：启用键盘、试用、用法、数据来源 */
class MainActivity : Activity() {
    private lateinit var page: LinearLayout
    private lateinit var status: TextView
    private lateinit var enable: TextView
    private lateinit var choose: TextView

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(px(18), px(20), px(18), px(32)) }
        val scroll = ScrollView(this).apply { addView(page) }
        if (Build.VERSION.SDK_INT >= 30) scroll.setOnApplyWindowInsetsListener { v, i ->
            val b = i.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout() or WindowInsets.Type.ime())
            v.setPadding(b.left, b.top, b.right, b.bottom)
            i
        }
        setContentView(scroll)

        text("圣经经文输入法", 28f, bold = true)
        val start = card("启用键盘")
        status = start.line("")
        enable = start.button("第 1 步：打开「圣经经文输入法」") { startActivity(Intent(SystemSettings.ACTION_INPUT_METHOD_SETTINGS)) }
        choose = start.button("第 2 步：切换到「圣经经文输入法」") { ime().showInputMethodPicker() }
        start.line("第 1 步系统会弹出一两次提示，都点「确定」。其中「可能会收集您输入的内容」是安卓对所有输入法的统一提示。本输入法没有联网权限，输入的内容不会离开手机。", R.color.text_secondary, 14f)

        val trial = card("试一试")
        trial.addView(EditText(this).apply {
            id = android.R.id.edit                  // 有 id，转屏、换深浅色时系统才会保留打好的字
            hint = "点「章节」打 yhfy3:16，或点「搜经文」打 shenaishiren"
            minLines = 3
            gravity = Gravity.TOP
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            inputType = android.text.InputType.TYPE_CLASS_TEXT or android.text.InputType.TYPE_TEXT_FLAG_MULTI_LINE or android.text.InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
        }, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))

        card("章节").run {
            row("yhfy3:16", "约翰福音 3:16")
            row("chuang3:1-3", "创世记 3:1-3")
            row("shi23", "诗篇 23 章，逐节选")
            row("jud5", "犹大书第 5 节")
            line("书卷可以打首字母（csj）、全拼（chuangshiji）、简称（chuang、linqian）或英文缩写（gen、1co）。上方可以换格式：经文带出处、只要经文或只要出处。", R.color.text_secondary, 14f)
        }
        card("搜经文").run {
            row("shenaishiren", "神爱世人……")
            row("aishihengjiurennai", "爱是恒久忍耐……")
            row("yhhswdmz", "耶和华是我的牧者……")
            line("按读音查找，常被引用的经文排前面。同音的词（男人、南人）在上方点选。已经打了拼音时，点候选条右边的放大镜可以直接拿它搜经文。", R.color.text_secondary, 14f)
        }
        card("打字").run {
            row("rq  sj  xq", "日期  时间  星期")
            row("srf", "首字母：输入法")
            row("空格左右滑", "移动光标")
            row("` 和 ``", "同电脑版：搜索和引用")
            line("双拼、简体繁体、标点、经文默认格式、按键音和振动，都在键盘上的齿轮里设置。", R.color.text_secondary, 14f)
        }
        card("关于").run {
            val v = packageManager.getPackageInfo(packageName, 0).versionName
            line("版本 $v。完全离线，不申请任何权限，输入习惯只保存在这部手机上。")
            line("经文：《新标点和合本》简体（神版），取自 eBible.org，该站标注为公有领域；其他出版渠道注明版权属于联合圣经公会，由香港圣经公会代理。本 App 与这两个机构没有隶属关系，也未获其授权。\n" +
                "词库：雾凇拼音 rime-ice（GPL-3.0）\n简繁转换：OpenCC（Apache-2.0）\n符号表：Rime（LGPL-3.0）\n图标：Material Icons（Apache-2.0）", R.color.text_secondary, 14f)
        }
    }

    private fun ime() = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
    private fun px(v: Int) = dp(v.toFloat()).toInt()

    /** 从系统设置或输入法选择框回来时刷新 */
    override fun onWindowFocusChanged(focused: Boolean) {
        super.onWindowFocusChanged(focused)
        if (!focused) return
        showStatus()
        status.postDelayed(::showStatus, 600)       // 选择框关掉后，系统稍晚一点才真正切换
    }

    private fun showStatus() {
        val enabled = ime().enabledInputMethodList.any { it.packageName == packageName }
        val current = SystemSettings.Secure.getString(contentResolver, SystemSettings.Secure.DEFAULT_INPUT_METHOD)?.startsWith("$packageName/") == true
        status.text = if (!enabled) "按下面两步启用，只需要做一次。" else if (!current) "键盘已打开，还差一步：切换过去。" else "✓ 键盘已启用，可以在任何 App 里使用。"
        status.setTextColor(getColor(if (current && enabled) R.color.ok else R.color.text))
        enable.visibility = if (enabled) View.GONE else View.VISIBLE
        choose.visibility = if (current || !enabled) View.GONE else View.VISIBLE
    }

    private fun text(s: String, size: Float, color: Int = R.color.text, bold: Boolean = false, parent: LinearLayout = page) = TextView(this).apply {
        text = s
        setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
        setTextColor(getColor(color))
        setLineSpacing(0f, 1.15f)
        if (bold) typeface = Typeface.DEFAULT_BOLD
        parent.addView(this)
    }

    private fun card(title: String): LinearLayout {
        text(title, 15f, R.color.text_secondary, bold = true).setPadding(px(4), px(22), 0, px(8))
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = rounded(R.color.key, 14f)
            setPadding(px(16), px(10), px(16), px(12))
            page.addView(this, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        }
    }
    private fun LinearLayout.line(s: String, color: Int = R.color.text, size: Float = 16f) =
        text(s, size, color, parent = this).apply { setPadding(0, px(5), 0, px(5)) }
    private fun LinearLayout.row(keys: String, result: String) {
        val r = LinearLayout(context).apply { setPadding(0, px(6), 0, px(6)) }
        addView(r)
        text(keys, 16f, R.color.accent, parent = r).apply {
            typeface = Typeface.MONOSPACE
            layoutParams = LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT)
        }
        text(result, 15f, R.color.text_secondary, parent = r).apply {
            gravity = Gravity.END
            layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f)
        }
    }
    private fun LinearLayout.button(s: String, action: () -> Unit) = text(s, 16f, R.color.on_accent, bold = true, parent = this).apply {
        gravity = Gravity.CENTER
        background = rounded(R.color.accent, 12f)
        setPadding(px(12), px(12), px(12), px(12))
        layoutParams = LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = px(6); bottomMargin = px(6) }
        setOnClickListener { action() }
    }
}
