package com.smartshop.app

import android.content.ContentValues
import android.os.Environment
import android.provider.MediaStore
import android.util.Base64
import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private companion object {
        const val CHANNEL = "com.smartshop.app/storage"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "saveBase64") {
                    val name = call.argument<String>("name") ?: "backup.json"
                    val base64 = call.argument<String>("base64") ?: ""
                    val ok = saveToDownloads(name, base64)
                    if (ok) result.success(true)
                    else result.error("SAVE_FAILED", "فشل حفظ الملف في Downloads", null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun saveToDownloads(name: String, base64: String): Boolean {
        return try {
            val safe = name.replace("[\\\\/:*?\"<>|]".toRegex(), "_")
            val bytes = Base64.decode(base64, Base64.DEFAULT)
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, safe)
                    put(MediaStore.Downloads.MIME_TYPE, "application/json")
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val item = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: return false
                contentResolver.openOutputStream(item)?.use { it.write(bytes) } ?: return false
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                contentResolver.update(item, values, null, null)
            } else {
                val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                if (!dir.exists() && !dir.mkdirs()) return false
                FileOutputStream(File(dir, safe)).use { it.write(bytes) }
            }
            runOnUiThread {
                Toast.makeText(this, "تم الحفظ في Downloads: $safe", Toast.LENGTH_LONG).show()
            }
            true
        } catch (e: Exception) {
            android.util.Log.e("SmartShop", "saveToDownloads", e)
            false
        }
    }
}