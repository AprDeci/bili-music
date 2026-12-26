package com.example.bilimusic

import android.content.ContentResolver
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.provider.DocumentsContract
import java.io.ByteArrayOutputStream
import java.io.RandomAccessFile

internal class ExportTrack(
    val path: String, val name: String, val size: Long,
    val title: String, val artist: String?, val lyrics: String?, val cover: String?,
)

private fun cachedArtwork(path: String): ByteArray? {
    val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeFile(path, options)
    val dimension = maxOf(options.outWidth, options.outHeight)
    if (dimension !in 1..32768) return null
    options.inJustDecodeBounds = false
    options.inSampleSize = 1
    while (dimension / options.inSampleSize > 1024) options.inSampleSize *= 2
    val image = BitmapFactory.decodeFile(path, options) ?: return null
    return try {
        val bytes = ByteArrayOutputStream()
        if (image.compress(Bitmap.CompressFormat.JPEG, 92, bytes)) bytes.toByteArray() else null
    } finally {
        image.recycle()
    }
}

internal fun exportAudio(resolver: ContentResolver, tree: Uri, tracks: List<ExportTrack>): Int {
    val id = DocumentsContract.getTreeDocumentId(tree)
    val folder = DocumentsContract.buildDocumentUriUsingTree(tree, id)
    val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id)
    val names = mutableSetOf<String>()
    val columns = arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
    resolver.query(children, columns, null, null, null)?.use { cursor ->
        while (cursor.moveToNext()) names.add(cursor.getString(0).lowercase())
    } ?: error("Folder unavailable")

    return tracks.count { track ->
        var target: Uri? = null
        try {
            RandomAccessFile(track.path, "r").use { input ->
                check(input.length() == track.size && track.size > 0)
                val artwork = track.cover?.let { runCatching { cachedArtwork(it) }.getOrNull() }
                var name = "${track.name}.m4a"
                var index = 2
                while (!names.add(name.lowercase())) {
                    name = "${track.name} (${index++}).m4a"
                }
                val document = DocumentsContract.createDocument(resolver, folder, "audio/mp4", name)
                    ?: error("Cannot create document")
                target = document
                val output = resolver.openOutputStream(document) ?: error("Cannot write document")
                output.use { writeTaggedM4a(input, it, track.title, track.artist, track.lyrics, artwork) }
            }
            true
        } catch (error: Exception) {
            target?.let { runCatching { DocumentsContract.deleteDocument(resolver, it) } }
            false
        }
    }
}
