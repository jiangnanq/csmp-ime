package com.jiangnanq.csmp.engine

import java.nio.ByteBuffer
import java.nio.ByteOrder

/** 数据文件从哪里来：手机上是安装包，电脑上测试时是目录 */
interface DataSource {
    /** 只读映射，不整体读入内存 */
    fun map(name: String): ByteBuffer
    fun text(name: String): String
}

/** 分段的数据文件（格式见 ios/tools/build_data.py，与 iPhone 版共用） */
class BinFile(source: ByteBuffer) {
    private val data = source.duplicate().order(ByteOrder.LITTLE_ENDIAN)

    init { require(data.getInt(0) == 0x504D5343) { "不是 CSMP 数据文件" } }

    fun section(i: Int): ByteBuffer {
        val off = data.getLong(8 + i * 16).toInt()
        val size = data.getLong(16 + i * 16).toInt()
        val d = data.duplicate()
        d.position(off).limit(off + size)
        return d.slice().order(ByteOrder.LITTLE_ENDIAN)
    }
    fun shorts(i: Int): ShortArray = section(i).asShortBuffer().let { b -> ShortArray(b.remaining()).also { b.get(it) } }
    fun ints(i: Int): IntArray = section(i).asIntBuffer().let { b -> IntArray(b.remaining()).also { b.get(it) } }
    fun chars(i: Int): CharArray = section(i).asCharBuffer().let { b -> CharArray(b.remaining()).also { b.get(it) } }
    fun bytes(i: Int): ByteArray = section(i).let { b -> ByteArray(b.remaining()).also { b.get(it) } }
}

/** 词典：以音节编号为边的前缀树，节点按层存放，子节点连续且按编号升序。 */
class Lexicon(source: ByteBuffer) {
    private val syllables: java.nio.ShortBuffer
    private val child: java.nio.IntBuffer
    private val entry: java.nio.IntBuffer
    private val textOffset: java.nio.IntBuffer
    private val weights: java.nio.ShortBuffer
    private val text: java.nio.CharBuffer

    init {
        val f = BinFile(source)
        syllables = f.section(0).asShortBuffer()
        child = f.section(1).asIntBuffer()
        entry = f.section(2).asIntBuffer()
        textOffset = f.section(3).asIntBuffer()
        weights = f.section(4).asShortBuffer()
        text = f.section(5).asCharBuffer()
    }

    fun syllable(n: Int) = syllables.get(n).toInt() and 0xFFFF
    /** 子节点范围 [childStart(n), childStart(n + 1)) */
    fun childStart(n: Int) = child.get(n)
    /** 词条范围 [entryStart(n), entryStart(n + 1))，词频从高到低 */
    fun entryStart(n: Int) = entry.get(n)
    fun hasEntries(n: Int) = entry.get(n) < entry.get(n + 1)
    /** ln(词频) */
    fun weight(e: Int) = weights.get(e) / 1000.0

    fun string(e: Int): String {
        val from = textOffset.get(e)
        return String(CharArray(textOffset.get(e + 1) - from) { text.get(from + it) })
    }

    /** 找不到返回 -1 */
    fun find(syl: Int, from: Int, to: Int): Int {
        var lo = from
        var hi = to
        while (lo < hi) {
            val mid = (lo + hi) ushr 1
            if (syllable(mid) < syl) lo = mid + 1 else hi = mid
        }
        return if (lo < to && syllable(lo) == syl) lo else -1
    }
}
