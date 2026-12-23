package com.veerashaiva.vel.admin

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: Pair<String, MethodChannel.Result>? = null
    private val saveRequest = 7081

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "vel/export").setMethodCallHandler { call, result ->
            if (call.method != "save") {
                result.notImplemented()
            } else if (pending != null) {
                result.error("busy", "An export is already in progress", null)
            } else {
                pending = Pair(call.arguments as String, result)
                try {
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, "VEL-export.json")
                    }
                    startActivityForResult(intent, saveRequest)
                } catch (error: Exception) {
                    pending = null
                    result.error("picker", error.message, null)
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != saveRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (content, result) = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return
        }
        Thread {
            try {
                checkNotNull(contentResolver.openOutputStream(uri)).bufferedWriter().use { it.write(content) }
                runOnUiThread { result.success(true) }
            } catch (error: Exception) {
                runOnUiThread { result.error("write", error.message, null) }
            }
        }.start()
    }
}
