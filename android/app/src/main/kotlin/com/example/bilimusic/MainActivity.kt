package com.example.bilimusic

import android.app.Activity
import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val exportRequest = 0xB117
    private var pendingExport: Pair<List<ExportTrack>, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bilimusic/audio_export")
            .setMethodCallHandler { call, result ->
                val tracks = call.arguments<List<Map<String, Any>>>()?.mapNotNull { item ->
                    val path = item["path"] as? String ?: return@mapNotNull null
                    val name = item["name"] as? String ?: return@mapNotNull null
                    val size = item["size"] as? Number ?: return@mapNotNull null
                    ExportTrack(
                        path, name, size.toLong(),
                        item["title"] as? String ?: return@mapNotNull null,
                        item["artist"] as? String,
                        item["lyrics"] as? String,
                        item["cover"] as? String,
                    )
                }
                when {
                    call.method != "export" -> result.notImplemented()
                    tracks.isNullOrEmpty() -> result.error("invalid", null, null)
                    pendingExport != null -> result.error("busy", null, null)
                    else -> {
                        pendingExport = tracks to result
                        try {
                            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), exportRequest)
                        } catch (error: RuntimeException) {
                            pendingExport = null
                            result.error("picker", null, null)
                        }
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != exportRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (tracks, result) = pendingExport ?: return
        pendingExport = null
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null)
            return
        }
        val resolver = applicationContext.contentResolver
        Thread {
            try {
                result.success(exportAudio(resolver, tree, tracks))
            } catch (error: Exception) {
                result.error("directory", null, null)
            }
        }.start()
    }

    override fun onDestroy() {
        pendingExport?.second?.success(null)
        pendingExport = null
        super.onDestroy()
    }
}
