package com.lizhengkun.pocket

import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * 小金库的原生音效播放器。
 *
 * 只播放安装包 res/raw 里的九个短音效，不联网、不读取用户文件。
 * 用 SoundPool 而不是引入第三方音频插件，依赖更少，启动更快。
 */
class MainActivity : FlutterActivity() {
    private val channelName = "com.lizhengkun.pocket/sound"
    private val linkChannelName = "com.lizhengkun.pocket/links"
    private val installChannelName = "com.lizhengkun.pocket/install"
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()

    // 直接引用 R.raw，避免 release 资源压缩把动态 getIdentifier 查不到的音效删掉。
    private val soundResources = mapOf(
        "ace" to R.raw.ace,
        "alert" to R.raw.alert,
        "coin" to R.raw.coin,
        "pop" to R.raw.pop,
        "bang" to R.raw.bang,
        "yay" to R.raw.yay,
        "economy" to R.raw.economy,
        "full" to R.raw.full,
        "hold" to R.raw.hold,
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val pool = SoundPool.Builder()
            .setMaxStreams(3)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
        soundPool = pool

        // 这几个音效都是原创合成的小片段，不包含任何游戏官方素材。
        for ((name, resId) in soundResources) {
            soundIds[name] = pool.load(this, resId, 1)
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "play") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val name = call.argument<String>("name")
                val id = name?.let { soundIds[it] } ?: 0
                if (id == 0) {
                    result.error("NOT_FOUND", "Unknown sound: $name", null)
                } else {
                    pool.play(id, 0.9f, 0.9f, 1, 0, 1.0f)
                    result.success(true)
                }
            }

        // 只负责把 GitHub 页面交给系统浏览器，作为自动更新失败时的兜底。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, linkChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val url = call.argument<String>("url")?.trim()
                if (url == null || !(url.startsWith("https://") || url.startsWith("http://"))) {
                    result.error("BAD_URL", "Only http(s) URLs are allowed.", null)
                    return@setMethodCallHandler
                }
                try {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                    startActivity(intent)
                    result.success(true)
                } catch (error: Exception) {
                    result.error("NO_BROWSER", error.message, null)
                }
            }

        // 下载完成后调起系统安装器。APK 来自 GitHub Release，安装前系统会再确认一次。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, installChannelName)
            .setMethodCallHandler { call, result ->
                // 给 Dart 一个 App 专属的临时下载目录，避免 systemTemp 在部分机型不可写。
                if (call.method == "cacheDir") {
                    result.success(cacheDir.absolutePath)
                    return@setMethodCallHandler
                }
                if (call.method != "installApk") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")?.trim()
                if (path.isNullOrEmpty()) {
                    result.error("NO_FILE", "Missing APK path.", null)
                    return@setMethodCallHandler
                }
                installApk(path, result)
            }
    }

    private fun installApk(path: String, result: MethodChannel.Result) {
        // Android 8.0 起需要用户单独允许“安装未知应用”。
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            try {
                val settingsIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                )
                startActivity(settingsIntent)
            } catch (_: Exception) {
                // 有些定制系统没有这个设置页，下面的提示仍然能告诉用户怎么手动开。
            }
            result.error("NEED_PERMISSION", "请先允许小金库安装应用。", null)
            return
        }

        try {
            val source = File(path)
            if (!source.isFile) {
                result.error("NO_FILE", "APK file does not exist.", null)
                return
            }
            // FileProvider 只共享 cache 目录，所以先复制一份过去。
            val target = File(cacheDir, "update.apk")
            if (source.canonicalPath != target.canonicalPath) {
                source.copyTo(target, overwrite = true)
            }
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                target
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            result.success(true)
        } catch (error: Exception) {
            result.error("INSTALL_FAILED", error.message, null)
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        super.onDestroy()
    }
}
