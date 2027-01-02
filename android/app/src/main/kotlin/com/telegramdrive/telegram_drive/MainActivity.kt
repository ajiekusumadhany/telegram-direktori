package com.telegramdrive.telegram_drive

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.telegramdrive.telegram_drive/media_export"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                val fileName = call.argument<String>("fileName") ?: "file"
                val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                if (path.isNullOrBlank() || !File(path).exists()) {
                    result.error("FILE_NOT_FOUND", "File lokal tidak ditemukan", null)
                    return@setMethodCallHandler
                }
                Thread {
                    try {
                        val saved = when (call.method) {
                            "saveToGallery" -> saveToGallery(File(path), fileName, mimeType)
                            "saveToDownloads" -> saveToDownloads(File(path), fileName, mimeType)
                            else -> null
                        }
                        runOnUiThread {
                            if (saved != null) {
                                result.success(saved)
                            } else {
                                result.notImplemented()
                            }
                        }
                    } catch (e: Exception) {
                        runOnUiThread {
                            result.error("EXPORT_FAILED", e.message ?: "Gagal menyimpan file", null)
                        }
                    }
                }.start()
            }
    }

    private fun saveToGallery(src: File, fileName: String, mimeType: String): String {
        val isVideo = mimeType.startsWith("video/")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = if (isVideo) {
                MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            } else {
                MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            }
            val relativeDir = if (isVideo) {
                "${Environment.DIRECTORY_MOVIES}/Telegram Direktori"
            } else {
                "${Environment.DIRECTORY_PICTURES}/Telegram Direktori"
            }
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeDir)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(collection, values)
                ?: throw IllegalStateException("Gagal membuat entri MediaStore")
            contentResolver.openOutputStream(uri)?.use { out ->
                src.inputStream().use { input -> input.copyTo(out) }
            } ?: throw IllegalStateException("Gagal membuka output stream")
            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return relativeDir
        } else {
            val baseDir = Environment.getExternalStoragePublicDirectory(
                if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
            )
            val targetDir = File(baseDir, "Telegram Direktori").apply { mkdirs() }
            val dst = uniqueFile(targetDir, fileName)
            src.copyTo(dst, overwrite = true)
            MediaScannerConnection.scanFile(this, arrayOf(dst.absolutePath), arrayOf(mimeType), null)
            return dst.absolutePath
        }
    }

    private fun saveToDownloads(src: File, fileName: String, mimeType: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val relativeDir = "${Environment.DIRECTORY_DOWNLOADS}/Telegram Direktori"
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeDir)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(collection, values)
                ?: throw IllegalStateException("Gagal membuat entri Downloads")
            contentResolver.openOutputStream(uri)?.use { out ->
                src.inputStream().use { input -> input.copyTo(out) }
            } ?: throw IllegalStateException("Gagal membuka output stream")
            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return relativeDir
        } else {
            val baseDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            val targetDir = File(baseDir, "Telegram Direktori").apply { mkdirs() }
            val dst = uniqueFile(targetDir, fileName)
            src.copyTo(dst, overwrite = true)
            MediaScannerConnection.scanFile(this, arrayOf(dst.absolutePath), arrayOf(mimeType), null)
            return dst.absolutePath
        }
    }

    private fun uniqueFile(dir: File, name: String): File {
        var candidate = File(dir, name)
        if (!candidate.exists()) return candidate
        val dot = name.lastIndexOf('.')
        val base = if (dot > 0) name.substring(0, dot) else name
        val ext = if (dot > 0) name.substring(dot) else ""
        var i = 1
        while (candidate.exists()) {
            candidate = File(dir, "${base}_$i$ext")
            i++
        }
        return candidate
    }
}
