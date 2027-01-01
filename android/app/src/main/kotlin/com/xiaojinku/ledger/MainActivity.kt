package com.xiaojinku.ledger

import android.Manifest
import android.content.pm.PackageManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** 打开网页、调起系统安装器，以及发送本地记账通知。 */
class MainActivity : FlutterFragmentActivity() {
    private val linkChannelName = "com.xiaojinku.ledger/links"
    private val installChannelName = "com.xiaojinku.ledger/install"
    private val notifyChannelName = "com.xiaojinku.ledger/notify"
    private var pendingNotificationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NotificationHelper.ensureChannels(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, linkChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "openFeedback") {
                    val email = call.argument<String>("email")?.trim().orEmpty()
                    val subject = call.argument<String>("subject").orEmpty()
                    val body = call.argument<String>("body").orEmpty()
                    if (email.isEmpty() || !email.contains('@')) {
                        result.error("BAD_EMAIL", "Feedback email is missing.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_SENDTO).apply {
                            data = Uri.parse("mailto:")
                            putExtra(Intent.EXTRA_EMAIL, arrayOf(email))
                            putExtra(Intent.EXTRA_SUBJECT, subject)
                            putExtra(Intent.EXTRA_TEXT, body)
                        }
                        startActivity(Intent.createChooser(intent, "选择邮件应用"))
                        result.success(true)
                    } catch (error: Exception) {
                        result.success(false)
                    }
                    return@setMethodCallHandler
                }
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notifyChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> requestNotificationPermission(result)
                    "openSettings" -> {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        } else {
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(Uri.parse("package:$packageName"))
                        }
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "sync" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        NotificationScheduler.sync(this, args)
                        result.success(true)
                    }
                    "notifyRecord" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        val title = args["title"] as? String ?: "记账提醒"
                        val body = args["body"] as? String ?: ""
                        val enabled = NotificationHelper.prefs(this)
                            .getBoolean("recordEnabled", false)
                        val shown = enabled && NotificationHelper.canNotify(this)
                        if (shown) {
                            NotificationHelper.show(
                                this, title, body,
                                (System.currentTimeMillis() % 100000).toInt() + 3000,
                                NotificationHelper.CHANNEL_RECORD,
                                NotificationCompat.PRIORITY_HIGH
                            )
                        }
                        result.success(shown)
                    }
                    else -> result.notImplemented()
                }
            }

        // Flutter 每次打开或数据变化时，把一份 JSON 快照交给桌面小组件。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.xiaojinku.ledger/widget")
            .setMethodCallHandler { call, result ->
                if (call.method != "sync") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val json = call.arguments as? String ?: ""
                try {
                    LedgerWidgetProvider.saveSnapshot(this, json)
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(
                this, Manifest.permission.POST_NOTIFICATIONS
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            pendingNotificationResult?.success(false)
            pendingNotificationResult = result
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4001
            )
        } else {
            result.success(NotificationHelper.canNotify(this))
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4001) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationResult?.success(granted && NotificationHelper.canNotify(this))
            pendingNotificationResult = null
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
