package com.example.ortoo_community

import android.app.Activity
import android.content.Intent
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var pendingFile: MethodChannel.Result? = null
    private val fileRequest = 7041

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val settings = getSharedPreferences("ortoo", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ortoo.community/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "loadTheme" -> result.success(settings.getString("theme", null))
                    "saveTheme" -> {
                        settings.edit().putString("theme", call.arguments as String).apply()
                        result.success(null)
                    }
                    "pickFile" -> {
                        if (pendingFile != null) {
                            result.error("busy", "A document picker is already open.", null)
                        } else {
                            pendingFile = result
                            try {
                                startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    type = "*/*"
                                }, fileRequest)
                            } catch (error: Exception) {
                                pendingFile = null
                                result.error("picker", error.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != fileRequest) return
        val result = pendingFile ?: return
        pendingFile = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }

        Thread {
            try {
                val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME),
                    null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else null
                } ?: "document"
                val bytes = contentResolver.openInputStream(uri)?.use { stream ->
                    val output = ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    var count = stream.read(buffer)
                    while (count != -1) {
                        require(output.size() + count <= 20 * 1024 * 1024)
                        output.write(buffer, 0, count)
                        count = stream.read(buffer)
                    }
                    output.toByteArray()
                } ?: error("Unable to open document.")
                runOnUiThread { result.success(mapOf("name" to name, "bytes" to bytes)) }
            } catch (error: IllegalArgumentException) {
                runOnUiThread { result.error("tooLarge", null, null) }
            } catch (error: Exception) {
                runOnUiThread { result.error("read", error.message, null) }
            }
        }.start()
    }
}
