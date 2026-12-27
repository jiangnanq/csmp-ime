package com.jiangnanq.csmp

import com.jiangnanq.csmp.engine.Session

sealed interface Key {
    data class Char(val c: kotlin.Char) : Key
    data class GoTo(val page: Page) : Key   // 切换键盘页
    data object Shift : Key
    data object Backspace : Key
    data object Space : Key
    data object Enter : Key
    data object Globe : Key
    data object Language : Key              // 中 / 英
    data object Symbols : Key               // 更多符号
    data object ExitBible : Key             // 退出经文模式
}

enum class Page { LETTERS, NUMBERS, MORE }

/** 一个键：宽度以「一个字母键」为单位 */
data class KeySpec(
    val key: Key,
    val label: String = "",
    val icon: Int = 0,
    val width: Float = 1f,
    val description: String = label,
    val isFunction: Boolean = false,
)

data class LayoutContext(
    val page: Page = Page.LETTERS,
    val english: Boolean = false,
    val shifted: Boolean = false,
    val capsLocked: Boolean = false,
    val mode: Session.Mode = Session.Mode.PINYIN,
    val semicolon: Boolean = false,         // 双拼方案用到 ;
    val asciiPunctuation: Boolean = false,
    val needsGlobe: Boolean = false,
    val returnTitle: String = "换行",
)

object KeyLayout {
    fun rows(c: LayoutContext): List<List<KeySpec>> = when {
        c.mode != Session.Mode.PINYIN -> bible(c)
        c.page == Page.LETTERS -> letters(c)
        else -> numbers(c)
    }

    private val names = mapOf('`' to "反引号", '：' to "冒号", ':' to "冒号", '-' to "到", '；' to "分号", ';' to "分号",
        '，' to "逗号", ',' to "逗号", '。' to "句号", '.' to "句点")
    private fun char(c: Char, width: Float = 1f) = KeySpec(Key.Char(c), c.toString(), width = width, description = names[c] ?: c.toString())
    private fun chars(s: String, width: Float = 1f) = s.map { char(it, width) }

    private val backspace = KeySpec(Key.Backspace, icon = R.drawable.ic_backspace, width = 1.4f, description = "删除", isFunction = true)
    private val globe = KeySpec(Key.Globe, icon = R.drawable.ic_globe, width = 1.1f, description = "下一个输入法", isFunction = true)
    private fun enter(c: LayoutContext) = KeySpec(Key.Enter, c.returnTitle, width = 1.8f, isFunction = true)

    private fun alphabet(c: LayoutContext, left: KeySpec): List<List<KeySpec>> {
        val up = c.shifted || c.capsLocked
        fun f(s: String) = chars(if (up) s.uppercase() else s)
        return listOf(f("qwertyuiop"), f("asdfghjkl") + if (c.semicolon && !c.english) chars(";") else emptyList(),
            listOf(left) + f("zxcvbnm") + backspace)
    }

    private fun letters(c: LayoutContext): List<List<KeySpec>> {
        val left = if (c.english) KeySpec(Key.Shift, icon = if (c.capsLocked) R.drawable.ic_caps else if (c.shifted) R.drawable.ic_shift_on else R.drawable.ic_shift,
            width = 1.4f, description = if (c.capsLocked) "大写锁定" else "大写", isFunction = true)
        else KeySpec(Key.Char('\''), "分词", width = 1.4f, isFunction = true)
        val half = c.english || c.asciiPunctuation
        return alphabet(c, left) + listOf(listOfNotNull(
            KeySpec(Key.GoTo(Page.NUMBERS), "123", width = 1.25f, description = "数字", isFunction = true),
            globe.takeIf { c.needsGlobe },
            KeySpec(Key.Language, if (c.english) "英/中" else "中/英", width = 1.25f, description = if (c.english) "切换到中文" else "切换到英文", isFunction = true),
            char(if (half) ',' else '，'),
            KeySpec(Key.Space, if (c.english) "English" else "空格", width = if (c.needsGlobe) 2.6f else 3.7f, description = "空格"),
            char(if (half) '.' else '。'),
            enter(c),
        ))
    }

    private fun numbers(c: LayoutContext): List<List<KeySpec>> {
        val half = c.english || c.asciiPunctuation
        val more = c.page == Page.MORE
        val r1 = if (more) (if (half) "[]{}#%^*+=" else "【】『』#%^*+=") else "1234567890"
        val r2 = if (more) (if (half) "_\\|~<>€£¥•" else "_—\\｜～《》$&·") else if (half) "-/:;()$&@\"" else "-/：；（）￥@“”"
        val r3 = if (more) "`" + (if (half) ".,?!'" else "…，？！'") else if (half) ".,?!'" else "。，、？！."
        val toggle = KeySpec(Key.GoTo(if (more) Page.NUMBERS else Page.MORE), if (more) "123" else "#+=", width = 1.4f,
            description = if (more) "数字" else "更多标点", isFunction = true)
        return listOf(chars(r1), chars(r2), listOf(toggle) + chars(r3, 7f / r3.length) + backspace, listOfNotNull(
            KeySpec(Key.GoTo(Page.LETTERS), if (c.english) "ABC" else "拼音", width = 1.6f, description = "字母", isFunction = true),
            globe.takeIf { c.needsGlobe },
            KeySpec(Key.Symbols, "符号", width = 1.4f, description = "符号表", isFunction = true),
            KeySpec(Key.Space, if (c.english) "English" else "空格", width = if (c.needsGlobe) 4.1f else 5.2f, description = "空格"),
            enter(c),
        ))
    }

    /** 经文模式：引用时多一排数字，底排是 : 和 - */
    private fun bible(c: LayoutContext): List<List<KeySpec>> {
        val exit = KeySpec(Key.ExitBible, "退出", width = 1.8f, description = "退出经文模式", isFunction = true)
        val letters = alphabet(LayoutContext(semicolon = c.semicolon), exit)
        if (c.mode == Session.Mode.KEYWORD) return letters + listOf(listOf(KeySpec(Key.Space, "上屏第一条", width = 10f)))
        return listOf(chars("1234567890")) + letters + listOf(listOf(
            char(':', 2.2f), KeySpec(Key.Space, "上屏第一条", width = 5.6f), char('-', 2.2f)))
    }
}
