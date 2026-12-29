package com.example.mobile_app

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream

class MainActivity : FlutterActivity() {
    private val channelName = "arthsaathi/uploads"
    private val fileRequest = 4101
    private val cameraRequest = 4102
    private val maxBytes = 5 * 1024 * 1024
    private var pending: MethodChannel.Result? = null
    private var capture: File? = null
    private var captureUri: Uri? = null
    private class TooLarge : Exception()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "pick" && call.method != "camera") {
                    result.notImplemented()
                } else if (pending != null) {
                    result.error("busy", "Another selection is active", null)
                } else {
                    pending = result
                    try {
                        if (call.method == "pick") {
                            val documents = call.argument<Boolean>("documents") == true
                            val types = if (documents)
                                arrayOf("image/png", "image/jpeg", "application/pdf", "text/plain")
                            else arrayOf("image/png", "image/jpeg")
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                                putExtra(Intent.EXTRA_MIME_TYPES, types)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivityForResult(intent, fileRequest)
                        } else {
                            val folder = File(cacheDir, "arthsaathi-captures")
                            folder.mkdirs()
                            // Only our private, previously abandoned captures can be removed.
                            folder.listFiles()?.filter {
                                it.isFile && it.name.startsWith("scan_") &&
                                    System.currentTimeMillis() - it.lastModified() > 24L * 60 * 60 * 1000
                            }?.forEach { it.delete() }
                            val file = File.createTempFile("scan_", ".jpg", folder)
                            capture = file
                            val uri = FileProvider.getUriForFile(this, "$packageName.arthsaathi.fileprovider", file)
                            captureUri = uri
                            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                                clipData = ClipData.newRawUri("Arth Saathi capture", uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                            }
                            startActivityForResult(intent, cameraRequest)
                        }
                    } catch (_: Exception) {
                        cleanupCapture()
                        pending = null
                        result.error("unavailable", "File picker or camera unavailable", null)
                    }
                }
            }
    }

    private fun cleanupCapture() {
        captureUri?.let {
            try {
                revokeUriPermission(it, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            } catch (_: Exception) {}
        }
        captureUri = null
        capture?.delete()
        capture = null
    }

    private fun boundedRead(stream: InputStream): ByteArray = stream.use { input ->
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        var size = 0
        while (true) {
            val count = input.read(buffer)
            if (count < 0) break
            if (count == 0) continue
            size += count
            if (size > maxBytes) throw TooLarge()
            output.write(buffer, 0, count)
        }
        if (size == 0) throw IllegalArgumentException("Empty file")
        output.toByteArray()
    }

    private fun fileName(uri: Uri): String {
        val given = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
        val suffix = when (contentResolver.getType(uri)) {
            "application/pdf" -> ".pdf"
            "text/plain" -> ".txt"
            "image/png" -> ".png"
            "image/jpeg" -> ".jpg"
            else -> ""
        }
        val clean = (given ?: "selected$suffix").map {
            if (it == '/' || it == '\\' || it.isISOControl()) '_' else it
        }.joinToString("")
        return if (clean.length <= 120) clean else "selected$suffix"
    }

    @Deprecated("Used by the Flutter Activity to receive system picker results")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != fileRequest && requestCode != cameraRequest) return
        val reply = pending ?: return
        if (resultCode != Activity.RESULT_OK) {
            cleanupCapture()
            pending = null
            reply.success(null)
            return
        }
        val selected = data?.data
        val photo = capture
        Thread {
            var result: Map<String, Any>? = null
            var error: String? = null
            try {
                if (requestCode == cameraRequest) {
                    val file = photo ?: throw IllegalArgumentException()
                    if (file.length() > maxBytes) throw TooLarge()
                    result = mapOf("name" to "camera.jpg", "bytes" to boundedRead(file.inputStream()))
                } else {
                    val uri = selected ?: throw IllegalArgumentException()
                    val name = fileName(uri)
                    val stream = contentResolver.openInputStream(uri) ?: throw IllegalArgumentException()
                    result = mapOf("name" to name, "bytes" to boundedRead(stream))
                }
            } catch (_: TooLarge) {
                error = "too_large"
            } catch (_: Exception) {
                error = "read_failed"
            }
            runOnUiThread {
                cleanupCapture()
                if (pending === reply) {
                    pending = null
                    if (error == null) reply.success(result)
                    else reply.error(error!!, "Could not read the selected file", null)
                }
            }
        }.start()
    }

    override fun onDestroy() {
        cleanupCapture()
        pending?.error("cancelled", "Activity closed", null)
        pending = null
        super.onDestroy()
    }
}
