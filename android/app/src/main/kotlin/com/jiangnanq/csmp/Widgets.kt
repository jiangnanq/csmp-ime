package com.jiangnanq.csmp

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.TextUtils
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.HorizontalScrollView
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.jiangnanq.csmp.engine.Candidate
import kotlin.math.ceil

fun Context.dp(v: Float) = v * resources.displayMetrics.density
fun View.dp(v: Float) = context.dp(v)
fun View.px(v: Int) = dp(v.toFloat()).toInt()

fun View.rounded(color: Int, radius: Float) = GradientDrawable().apply { setColor(context.getColor(color)); cornerRadius = dp(radius) }
private fun View.pressable() = StateListDrawable().apply {
    addState(intArrayOf(android.R.attr.state_pressed), rounded(R.color.key_function, 6f))
    addState(intArrayOf(), ColorDrawable(0))
}

/** 键盘里的文字用 dp：高度是固定的，不能跟着系统字号变 */
fun View.label(size: Float, color: Int = R.color.text) = TextView(context).apply {
    setTextSize(TypedValue.COMPLEX_UNIT_PX, dp(size))
    setTextColor(context.getColor(color))
    gravity = Gravity.CENTER
    includeFontPadding = false
}

fun View.iconButton(icon: Int, description: String, action: () -> Unit) = ImageView(context).apply {
    setImageResource(icon)
    setColorFilter(context.getColor(R.color.text))
    scaleType = ImageView.ScaleType.CENTER
    contentDescription = description
    background = pressable()
    layoutParams = LinearLayout.LayoutParams(px(44), MATCH_PARENT)
    setOnClickListener { action() }
}

fun View.chip(title: String, icon: Int = 0, selected: Boolean = false, action: () -> Unit) =
    label(14f, if (selected) R.color.on_accent else R.color.text).apply {
        text = title
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        background = rounded(if (selected) R.color.accent else R.color.key_function, 16f)
        setPadding(px(12), 0, px(12), 0)
        if (icon != 0) {
            val d = context.getDrawable(icon)!!.mutate()
            d.setTint(currentTextColor)
            d.setBounds(0, 0, px(16), px(16))
            setCompoundDrawables(d, null, null, null)
            compoundDrawablePadding = px(5)
        }
        isSelected = selected
        layoutParams = LinearLayout.LayoutParams(WRAP_CONTENT, px(32)).apply { rightMargin = px(7) }
        setOnClickListener { action() }
    }

private class TextHolder(val text: TextView, picked: (Int) -> Unit) : RecyclerView.ViewHolder(text) {
    init { text.setOnClickListener { if (bindingAdapterPosition >= 0) picked(bindingAdapterPosition) } }
}

/** 文字候选：横排候选条，或展开后的候选面板 */
@SuppressLint("ViewConstructor", "NotifyDataSetChanged")
class WordList(context: Context, private val horizontal: Boolean, private val fontSize: Float = 20f, picked: (Int) -> Unit) : RecyclerView(context) {
    private var items: List<String> = emptyList()
    private val measure = Paint().apply { textSize = dp(fontSize) }

    init {
        itemAnimator = null
        overScrollMode = OVER_SCROLL_NEVER
        layoutManager = if (horizontal) LinearLayoutManager(context, HORIZONTAL, false) else GridLayoutManager(context, 6).apply {
            // 面板：按六等分取整，排列整齐
            spanSizeLookup = object : GridLayoutManager.SpanSizeLookup() {
                override fun getSpanSize(i: Int): Int {
                    val unit = this@WordList.width / 6f
                    return if (unit <= 0) 1 else ceil((measure.measureText(items[i]) + dp(20f)) / unit).toInt().coerceIn(1, 6)
                }
            }.apply { isSpanIndexCacheEnabled = true }
        }
        adapter = object : Adapter<ViewHolder>() {
            override fun getItemCount() = items.size
            override fun onCreateViewHolder(p: ViewGroup, type: Int): ViewHolder = TextHolder(label(fontSize).apply {
                background = pressable()
                setPadding(px(if (horizontal) 12 else 4), 0, px(if (horizontal) 12 else 4), 0)
                maxLines = if (horizontal) 1 else 2
                ellipsize = TextUtils.TruncateAt.END
                if (horizontal) minWidth = px(42)
                layoutParams = LayoutParams(if (horizontal) WRAP_CONTENT else MATCH_PARENT, if (horizontal) MATCH_PARENT else px(46))
            }, picked)
            override fun onBindViewHolder(h: ViewHolder, i: Int) = (h as TextHolder).text.run {
                text = items[i]
                setTextColor(context.getColor(if (horizontal && i == 0) R.color.accent else R.color.text))
            }
        }
    }

    fun show(s: List<String>) {
        items = s
        adapter!!.notifyDataSetChanged()
        scrollToPosition(0)
    }
}

/** 经文候选：竖排列表，每条最多三行，关键字标出 */
@SuppressLint("ViewConstructor", "NotifyDataSetChanged")
class VerseList(context: Context, picked: (Int) -> Unit) : RecyclerView(context) {
    private var items: List<Candidate> = emptyList()

    init {
        itemAnimator = null
        layoutManager = LinearLayoutManager(context)
        addItemDecoration(object : ItemDecoration() {
            private val paint = Paint().apply { color = context.getColor(R.color.divider) }
            override fun getItemOffsets(r: Rect, v: View, p: RecyclerView, s: State) { r.bottom = 1 }
            override fun onDraw(c: Canvas, p: RecyclerView, s: State) {
                for (i in 0 until p.childCount) p.getChildAt(i).let { c.drawRect(dp(14f), it.bottom.toFloat(), p.width - dp(14f), it.bottom + 1f, paint) }
            }
        })
        adapter = object : Adapter<ViewHolder>() {
            override fun getItemCount() = items.size
            override fun onCreateViewHolder(p: ViewGroup, type: Int): ViewHolder = TextHolder(TextView(context).apply {
                background = pressable()
                setTextColor(context.getColor(R.color.text))
                maxLines = 3
                ellipsize = TextUtils.TruncateAt.END
                setLineSpacing(0f, 1.08f)
                setPadding(px(14), px(8), px(14), px(8))
                layoutParams = LayoutParams(MATCH_PARENT, WRAP_CONTENT)
            }, picked)
            override fun onBindViewHolder(h: ViewHolder, i: Int) = (h as TextHolder).text.run {
                val c = items[i]
                setTextSize(TypedValue.COMPLEX_UNIT_SP, if (c.kind is Candidate.Kind.BookHint) 18f else 16f)
                text = styled(c)
            }
        }
    }

    private fun styled(c: Candidate): CharSequence {
        val s = SpannableStringBuilder(c.text)
        for (r in c.highlight) if (r.last < c.text.length) {
            s.setSpan(ForegroundColorSpan(context.getColor(R.color.accent)), r.first, r.last + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            s.setSpan(StyleSpan(Typeface.BOLD), r.first, r.last + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        if (c.comment.isNotEmpty()) {
            val at = s.length
            s.append("   ").append(c.comment)
            s.setSpan(ForegroundColorSpan(context.getColor(R.color.text_secondary)), at, s.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            s.setSpan(RelativeSizeSpan(0.75f), at, s.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        return s
    }

    fun show(c: List<Candidate>) {
        items = c
        adapter!!.notifyDataSetChanged()
        scrollToPosition(0)
    }
}

/** 横向滚动的一排小按钮 */
class ChipRow(context: Context) : HorizontalScrollView(context) {
    private val row = LinearLayout(context).apply { gravity = Gravity.CENTER_VERTICAL; setPadding(px(8), 0, px(2), 0) }
    init {
        isHorizontalScrollBarEnabled = false
        overScrollMode = OVER_SCROLL_NEVER
        isFillViewport = true
        addView(row, LayoutParams(WRAP_CONTENT, MATCH_PARENT))
    }
    fun show(chips: List<View>, keepScroll: Boolean = false) {
        row.removeAllViews()
        chips.forEach(row::addView)
        if (!keepScroll) scrollTo(0, 0)
    }
}
