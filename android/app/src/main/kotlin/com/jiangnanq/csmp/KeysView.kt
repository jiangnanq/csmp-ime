package com.jiangnanq.csmp

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.drawable.Drawable
import android.util.SparseArray
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import com.jiangnanq.csmp.engine.Session
import kotlin.math.abs
import kotlin.math.max

/** 单个键帽。触摸统一由 KeysView 处理，这样快速连打时不会丢键。 */
@SuppressLint("ViewConstructor")
private class KeyCap(context: Context, tapped: (Key) -> Unit) : View(context) {
    var spec = KeySpec(Key.Space); private set
    private var icon: Drawable? = null
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER }

    init {
        setOnClickListener { tapped(spec.key) }     // 只有读屏软件会走到这里
        isSoundEffectsEnabled = false
    }

    fun bind(s: KeySpec) {
        if (s != spec) {
            spec = s
            icon = if (s.icon != 0) context.getDrawable(s.icon)!!.mutate().apply { setTint(context.getColor(R.color.text)) } else null
            contentDescription = s.description
        }
        isPressed = false
        invalidate()
    }

    override fun dispatchSetPressed(pressed: Boolean) = invalidate()

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        val r = dp(6f)
        val edge = dp(1f)
        paint.color = context.getColor(R.color.key_shadow)
        canvas.drawRoundRect(0f, edge, w, h, r, r, paint)
        paint.color = context.getColor(if (isPressed) R.color.key_pressed else if (spec.isFunction) R.color.key_function else R.color.key)
        canvas.drawRoundRect(0f, 0f, w, h - edge, r, r, paint)
        icon?.let {
            val s = dp(11f).toInt()
            it.setBounds(width / 2 - s, height / 2 - s, width / 2 + s, height / 2 + s)
            it.draw(canvas)
            return
        }
        paint.color = context.getColor(R.color.text)
        paint.textSize = dp(if (spec.label.length > 1) 15f else 22f)
        val fit = (w - dp(4f)) / paint.measureText(spec.label)
        if (fit < 1) paint.textSize *= max(fit, 0.6f)
        canvas.drawText(spec.label, w / 2, (h - edge - paint.ascent() - paint.descent()) / 2, paint)
    }
}

class KeysView(context: Context, private val host: Host) : ViewGroup(context) {
    interface Host {
        fun keyTapped(key: Key)
        fun keyDown(key: Key)
        fun keyLongPressed(key: Key)
        fun moveCursor(offset: Int)
    }

    private val caps = ArrayList<KeyCap>()
    private var rows: List<List<KeyCap>> = emptyList()
    private var shown: LayoutContext? = null
    private val active = SparseArray<KeyCap>()      // 手指 → 按着的键
    private val consumed = HashSet<Int>()           // 已经处理过、抬起时不再触发的手指
    private val popup = label(32f).apply {
        background = rounded(R.color.popup, 9f)
        elevation = dp(4f)
        visibility = INVISIBLE
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }
    private var cursorStart = 0f
    private var cursorSteps = 0
    private val repeat = object : Runnable {
        override fun run() { host.keyTapped(Key.Backspace); postDelayed(this, 60) }
    }
    private val longPress = Runnable {
        for (i in 0 until active.size()) if (active.valueAt(i).spec.key == Key.Globe) {
            consumed.add(active.keyAt(i))
            host.keyLongPressed(Key.Globe)
            break
        }
    }

    init {
        clipChildren = false
        clipToPadding = false
        addView(popup)
    }

    fun show(c: LayoutContext) {
        if (c == shown) return
        shown = c
        stopTimers()
        active.clear()
        popup.visibility = INVISIBLE
        val specs = KeyLayout.rows(c)
        val count = specs.sumOf { it.size }
        while (caps.size < count) KeyCap(context, host::keyTapped).also { caps.add(it); addView(it, caps.size - 1) }
        while (caps.size > count) removeView(caps.removeAt(caps.size - 1))
        var i = 0
        rows = specs.map { r -> r.map { s -> caps[i++].also { it.bind(s) } } }
        arrange()
    }

    override fun onMeasure(w: Int, h: Int) = setMeasuredDimension(MeasureSpec.getSize(w), MeasureSpec.getSize(h))
    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) = arrange()

    private fun arrange() {
        if (rows.isEmpty() || width == 0) return
        val side = dp(3f)
        val gap = dp(5.5f)
        val h = height / rows.size.toFloat()
        val unit = (width - side * 2) / 10
        val vertical = dp(if (h > dp(48f)) 5f else 3.5f)
        rows.forEachIndexed { r, row ->
            val total = row.sumOf { it.spec.width.toDouble() }.toFloat()
            // 字母排按标准键宽居中，其余各排撑满
            val scale = if (total < 9.9f && row.none { it.spec.isFunction }) unit else (width - side * 2) / total
            var x = (width - total * scale) / 2
            for (cap in row) {
                val w = cap.spec.width * scale
                cap.layout((x + gap / 2).toInt(), (r * h + vertical).toInt(), (x + w - gap / 2).toInt(), ((r + 1) * h - vertical).toInt())
                x += w
            }
        }
    }

    /** 离触点最近的键：键缝和边缘也算数 */
    private fun capAt(x: Float, y: Float): KeyCap? {
        if (rows.isEmpty() || height == 0) return null
        val r = (y / (height / rows.size.toFloat())).toInt().coerceIn(rows.indices)
        return rows[r].minByOrNull { maxOf(it.left - x, x - it.right, 0f) }
    }

    // ---- 触摸

    override fun onInterceptTouchEvent(e: MotionEvent) = true

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(e: MotionEvent): Boolean {
        val i = e.actionIndex
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> down(e.getPointerId(i), e.getX(i), e.getY(i))
            MotionEvent.ACTION_MOVE -> for (k in 0 until e.pointerCount) move(e.getPointerId(k), e.getX(k), e.getY(k))
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> {
                val id = e.getPointerId(i)
                val cap = active[id]
                release(id)
                if (cap != null && id !in consumed) host.keyTapped(cap.spec.key)
                consumed.remove(id)
            }
            MotionEvent.ACTION_CANCEL -> {
                while (active.size() > 0) release(active.keyAt(0))
                consumed.clear()
            }
        }
        return true
    }

    private fun down(id: Int, x: Float, y: Float) {
        // 上一个键还没抬起就按了下一个：先把上一个打出来
        val held = (0 until active.size()).map { active.keyAt(it) to active.valueAt(it) }
        for ((old, cap) in held) {
            release(old)
            if (consumed.add(old)) host.keyTapped(cap.spec.key)
        }
        consumed.remove(id)
        val cap = capAt(x, y) ?: return
        active.put(id, cap)
        cap.isPressed = true
        val key = cap.spec.key
        host.keyDown(key)
        when (key) {
            is Key.Char -> showPopup(cap)
            Key.Backspace -> {
                consumed.add(id)
                postDelayed(repeat, 400)
                host.keyTapped(key)
            }
            Key.Space -> { cursorStart = x; cursorSteps = 0 }
            Key.Globe -> postDelayed(longPress, 500)
            else -> {}
        }
    }

    private fun move(id: Int, x: Float, y: Float) {
        val old = active[id] ?: return
        if (old.spec.key == Key.Space && shown?.mode == Session.Mode.PINYIN) {      // 空格左右滑：移动光标
            if (abs(x - cursorStart) > dp(18f)) consumed.add(id)
            val steps = ((x - cursorStart) / dp(12f)).toInt()
            if (id in consumed && steps != cursorSteps) {
                host.moveCursor(steps - cursorSteps)
                cursorSteps = steps
            }
            return
        }
        if (id in consumed) return
        val new = capAt(x, y) ?: return
        if (new === old) return
        old.isPressed = false
        new.isPressed = true
        active.put(id, new)
        removeCallbacks(longPress)
        showPopup(new)
    }

    private fun release(id: Int) {
        val cap = active[id] ?: return
        active.remove(id)
        cap.isPressed = false
        stopTimers()
        popup.visibility = INVISIBLE
    }

    private fun showPopup(cap: KeyCap) {
        if (cap.spec.key !is Key.Char || cap.spec.isFunction) { popup.visibility = INVISIBLE; return }
        popup.text = cap.spec.label
        val w = max(cap.width + dp(14f), dp(46f)).toInt()
        val h = dp(52f).toInt()
        val x = (cap.left + cap.right - w) / 2
        val left = x.coerceIn(dp(2f).toInt(), max(dp(2f).toInt(), width - w - dp(2f).toInt()))
        val top = cap.top - h - dp(2f).toInt()
        popup.measure(MeasureSpec.makeMeasureSpec(w, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(h, MeasureSpec.EXACTLY))
        popup.layout(left, top, left + w, top + h)
        popup.visibility = VISIBLE
    }

    private fun stopTimers() { removeCallbacks(repeat); removeCallbacks(longPress) }
    override fun onDetachedFromWindow() { super.onDetachedFromWindow(); stopTimers() }
}
