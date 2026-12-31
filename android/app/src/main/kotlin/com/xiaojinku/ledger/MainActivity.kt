package com.xiaojinku.ledger

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** 只负责两件事：打开网页、调起系统安装器。 */
class MainActivity : FlutterActivity() {
    private val linkChannelName = "com.xiaojinku.ledger/links"
    private val installChannelName = "com.xiaojinku.ledger/install"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, linkChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "open") { result.notImplemented(); return@setMethodCallHandler }
                val url = call.argument<String>("url")?.trim()
                if (url == null || !(url.startsWith("https://") || url.startsWith("http://"))) {
                    result.error("BAD_URL", "Only http(s) URLs are allowed.", null); return@setMethodCallHandler
                }
                try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))); result.success(true) }
                catch (error: Exception) { result.error("NO_BROWSER", error.message, null) }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, installChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "cacheDir") { result.success(cacheDir.absolutePath); return@setMethodCallHandler }
                if (call.method != "installApk") { result.notImplemented(); return@setMethodCallHandler }
                val path = call.argument<String>("path")?.trim()
                if (path.isNullOrEmpty()) { result.error("NO_FILE", "Missing APK path.", null); return@setMethodCallHandler }
                installApk(path, result)
            }
    }

    private fun installApk(path: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
            try {
                startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
            } catch (_: Exception) { }
            result.error("NEED_PERMISSION", "请先允许安装应用。", null); return
        }
        try {
            val source = File(path)
            if (!source.isFile) { result.error("NO_FILE", "APK file does not exist.", null); return }
            val target = File(cacheDir, "update.apk")
            if (source.canonicalPath != target.canonicalPath) source.copyTo(target, overwrite = true)
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", target)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent); result.success(true)
        } catch (error: Exception) { result.error("INSTALL_FAILED", error.message, null) }
    }

}
