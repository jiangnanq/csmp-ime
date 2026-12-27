package com.jiangnanq.csmp

import android.content.Context
import com.jiangnanq.csmp.engine.Bible
import com.jiangnanq.csmp.engine.Options

/** 键盘设置，存在 App 自己的目录里 */
data class Settings(
    val options: Options = Options(),
    val asciiPunctuation: Boolean = false,
    val fullShape: Boolean = false,
    val sound: Boolean = false,
    val vibrate: Boolean = true,
) {
    fun save(c: Context) = store(c).edit()
        .putString("scheme", options.scheme)
        .putBoolean("traditional", options.traditional)
        .putBoolean("keepShenSpace", options.keepShenSpace)
        .putInt("format", options.format)
        .putBoolean("asciiPunctuation", asciiPunctuation)
        .putBoolean("fullShape", fullShape)
        .putBoolean("sound", sound)
        .putBoolean("vibrate", vibrate)
        .apply()

    companion object {
        val schemes = listOf("quanpin" to "全拼", "mspy" to "微软双拼", "xiaohe" to "小鹤", "ziranma" to "自然码")
        private fun store(c: Context) = c.getSharedPreferences("settings", Context.MODE_PRIVATE)

        fun load(c: Context): Settings = store(c).run {
            Settings(
                Options(getString("scheme", null) ?: "quanpin", getBoolean("traditional", false), getBoolean("keepShenSpace", false),
                    getInt("format", 0).coerceIn(Bible.Format.entries.indices)),
                getBoolean("asciiPunctuation", false), getBoolean("fullShape", false),
                getBoolean("sound", false), getBoolean("vibrate", true),
            )
        }
    }
}
