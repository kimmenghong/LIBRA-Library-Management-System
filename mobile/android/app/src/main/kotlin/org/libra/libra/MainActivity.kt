package org.libra.libra

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "org.libra.libra/profile_photo"
    private val pickerCode = 7425
    private val maxBytes = 12 * 1024 * 1024
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "chooseImage") {
                    result.notImplemented()
                } else if (pending != null) {
                    result.error("busy", "A photo dialog is already open.", null)
                } else {
                    pending = result
                    try {
                        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/jpeg", "image/png"))
                        }, pickerCode)
                    } catch (_: Exception) {
                        pending = null
                        result.error("picker_unavailable", "Could not open the photo picker.", null)
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickerCode) return
        val receiver = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            receiver.success(null)
            return
        }
        Thread {
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val output = ByteArrayOutputStream()
                    val buffer = ByteArray(16384)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        if (output.size() + read > maxBytes) throw IllegalArgumentException()
                        output.write(buffer, 0, read)
                    }
                    output.toByteArray()
                } ?: throw IllegalStateException()
                runOnUiThread { receiver.success(bytes) }
            } catch (_: IllegalArgumentException) {
                runOnUiThread { receiver.error("too_large", "Choose an image under 12 MB.", null) }
            } catch (_: Exception) {
                runOnUiThread { receiver.error("read_failed", "Could not read this image.", null) }
            }
        }.start()
    }
}
