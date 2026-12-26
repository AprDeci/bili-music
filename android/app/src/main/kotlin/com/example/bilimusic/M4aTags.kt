package com.example.bilimusic

import java.io.ByteArrayOutputStream
import java.io.OutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer

private const val MAX_HEADER = 32 * 1024 * 1024
private const val UINT_MAX = 0xffffffffL

private fun box(type: String, payload: ByteArray): ByteArray =
    ByteBuffer.allocate(8 + payload.size).putInt(8 + payload.size)
        .put(type.toByteArray(Charsets.ISO_8859_1)).put(payload).array()

private fun tag(type: String, value: ByteArray, kind: Int = 1): ByteArray =
    box(type, box("data", ByteBuffer.allocate(8 + value.size).putInt(kind).putInt(0).put(value).array()))

private fun ByteBuffer.type(): String = String(ByteArray(4).also { get(it) }, Charsets.ISO_8859_1)

private fun children(data: ByteArray, prefix: Int = 0): Map<String, List<ByteArray>> {
    val input = ByteBuffer.wrap(data)
    input.position(prefix)
    val result = linkedMapOf<String, MutableList<ByteArray>>()
    while (input.hasRemaining()) {
        val start = input.position()
        val size = input.int
        val type = input.type()
        require(size >= 8 && size <= data.size - start)
        result.getOrPut(type) { mutableListOf() }.add(data.copyOfRange(start, start + size))
        input.position(start + size)
    }
    return result
}

private fun rewrite(parent: ByteArray, replacements: Map<String, ByteArray>, prefix: Int = 0): ByteArray {
    val payload = ByteArrayOutputStream()
    payload.write(parent, 8, prefix)
    val existing = children(parent, 8 + prefix)
    for ((name, parts) in existing) {
        val replacement = replacements[name]
        if (replacement != null) payload.write(replacement) else parts.forEach { payload.write(it) }
    }
    for ((name, value) in replacements) if (name !in existing) payload.write(value)
    return box(String(parent, 4, 4, Charsets.ISO_8859_1), payload.toByteArray())
}

private fun child(parent: ByteArray, name: String, prefix: Int = 0): ByteArray =
    children(parent, 8 + prefix)[name]?.single() ?: box(name, ByteArray(if (name == "meta") 4 else 0))

private fun taggedMovie(movie: ByteArray, tags: Map<String, ByteArray>): ByteArray {
    val user = child(movie, "udta")
    val meta = child(user, "meta")
    val list = child(meta, "ilst", 4)
    val changes = linkedMapOf<String, ByteArray>()
    if ("hdlr" !in children(meta, 12)) {
        val handler = ByteBuffer.allocate(25).putLong(0).put("mdirappl".toByteArray()).array()
        changes["hdlr"] = box("hdlr", handler)
    }
    changes["ilst"] = rewrite(list, tags)
    return rewrite(movie, mapOf("udta" to rewrite(user, mapOf("meta" to rewrite(meta, changes, 4)))))
}

private fun shiftOffsets(bytes: ByteArray, boundary: Long, delta: Int) {
    val data = ByteBuffer.wrap(bytes)
    fun shift(wide: Boolean) {
        val pos = data.position()
        val old = if (wide) data.long else data.int.toLong() and UINT_MAX
        require(old >= 0)
        if (old < boundary) return
        val updated = old + delta
        require(updated >= 0 && (wide || updated <= UINT_MAX))
        if (wide) data.putLong(pos, updated) else data.putInt(pos, updated.toInt())
    }
    fun visit(end: Int) {
        while (data.position() < end) {
            val start = data.position()
            val length = data.int
            val type = data.type()
            require(length >= 8 && length <= end - start)
            val limit = start + length
            when (type) {
                "moov", "trak", "mdia", "minf", "stbl", "moof", "traf", "mfra" -> visit(limit)
                "stco", "co64" -> {
                    data.int
                    val count = data.int
                    val width = if (type == "co64") 8 else 4
                    require(count >= 0 && count == (limit - data.position()) / width)
                    repeat(count) { shift(width == 8) }
                }
                "tfhd" -> {
                    val flags = data.int
                    data.int
                    if (flags and 1 != 0) shift(true)
                }
                "tfra" -> {
                    val wide = data.int ushr 24 == 1
                    data.int
                    val widths = data.int
                    val skip = 3 + (widths and 3) + (widths ushr 2 and 3) + (widths ushr 4 and 3)
                    val count = data.int
                    require(count in 0..length / 11)
                    repeat(count) {
                        data.position(data.position() + if (wide) 8 else 4)
                        shift(wide)
                        data.position(data.position() + skip)
                    }
                }
            }
            require(data.position() <= limit)
            data.position(limit)
        }
    }
    visit(bytes.size)
}

internal fun writeTaggedM4a(
    input: RandomAccessFile, output: OutputStream, title: String, artist: String?,
    lyrics: String?, artwork: ByteArray?,
) {
    val tags = linkedMapOf("©nam" to tag("©nam", title.toByteArray()))
    artist?.let { tags["©ART"] = tag("©ART", it.toByteArray()) }
    lyrics?.let { tags["©lyr"] = tag("©lyr", it.toByteArray()) }
    artwork?.let { tags["covr"] = tag("covr", it, 13) }
    val buffer = ByteArray(64 * 1024)
    val size = input.length()
    var boundary = 0L
    var delta = 0
    var hasMedia = false
    while (input.filePointer < size) {
        val start = input.filePointer
        val length = input.readInt().toLong() and UINT_MAX
        val type = String(ByteArray(4).also { input.readFully(it) }, Charsets.ISO_8859_1)
        val total = when (length) {
            0L -> size - start
            1L -> input.readLong()
            else -> length
        }
        require(total >= input.filePointer - start && total <= size - start)
        input.seek(start)
        if (type == "mdat") hasMedia = true
        if (type == "moov" || type == "moof" || type == "mfra") {
            require(total <= MAX_HEADER && length == total)
            val header = ByteArray(total.toInt()).also { input.readFully(it) }
            val updated = if (type == "moov") {
                require(boundary == 0L)
                boundary = start + total
                taggedMovie(header, tags).also { delta = it.size - header.size }
            } else {
                require(boundary > 0)
                header
            }
            if (delta != 0) shiftOffsets(updated, boundary, delta)
            output.write(updated)
        } else {
            var remaining = total
            while (remaining > 0) {
                val chunk = minOf(remaining, buffer.size.toLong()).toInt()
                input.readFully(buffer, 0, chunk)
                output.write(buffer, 0, chunk)
                remaining -= chunk
            }
        }
    }
    require(boundary > 0 && hasMedia)
}
