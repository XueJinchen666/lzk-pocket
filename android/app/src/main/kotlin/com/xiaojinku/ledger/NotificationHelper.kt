package com.xiaojinku.ledger

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.util.Calendar

/** 本地通知：不联网，不推送，所有内容都来自本机的账本汇总。 */
object NotificationHelper {
    const val PREFS = "xiaojinku_notify"
    const val CHANNEL_DAILY = "jinku_daily"
    const val CHANNEL_RECORD = "jinku_record"

    fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_DAILY, "昨日收支", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "每天提醒昨天的总收入和总支出"
            }
        )
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_RECORD, "记账提醒", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "每记完一笔收支后的即时提醒"
            }
        )
    }

    fun canNotify(context: Context): Boolean {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return ContextCompat.checkSelfPermission(
                context, Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        }
        return true
    }

    fun show(context: Context, title: String, body: String, id: Int, channelId: String, priority: Int) {
        if (!canNotify(context)) return
        ensureChannels(context)
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        val pending = PendingIntent.getActivity(
            context, 0, launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_jinku)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(pending)
            .setAutoCancel(true)
            .setPriority(priority)
            .build()
        try {
            NotificationManagerCompat.from(context).notify(id, notification)
        } catch (_: SecurityException) {
            // 用户在系统设置里关了通知权限，安静跳过。
        }
    }
}

/** 保存 Flutter 传来的设置与每日汇总，并安排下一条每日提醒。 */
object NotificationScheduler {
    fun sync(context: Context, args: Map<*, *>) {
        val json = JSONObject()
        val raw = args["summaries"] as? Map<*, *>
        raw?.forEach { (date, values) ->
            if (values is Map<*, *>) {
                json.put(
                    date.toString(),
                    JSONObject()
                        .put("income", (values["income"] as? Number)?.toDouble() ?: 0.0)
                        .put("expense", (values["expense"] as? Number)?.toDouble() ?: 0.0)
                )
            }
        }
        NotificationHelper.prefs(context).edit()
            .putBoolean("dailyEnabled", args["dailyEnabled"] as? Boolean ?: false)
            .putBoolean("recordEnabled", args["recordEnabled"] as? Boolean ?: false)
            .putInt("hour", (args["hour"] as? Number)?.toInt() ?: 8)
            .putInt("minute", (args["minute"] as? Number)?.toInt() ?: 0)
            .putBoolean("privacy", args["privacy"] as? Boolean ?: false)
            .putString("summaries", json.toString())
            .apply()
        NotificationHelper.ensureChannels(context)
        schedule(context)
    }

    fun schedule(context: Context) {
        val prefs = NotificationHelper.prefs(context)
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, DailySummaryReceiver::class.java)
            .setAction(DailySummaryReceiver.ACTION_DAILY)
        val pending = PendingIntent.getBroadcast(
            context, 1001, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        manager.cancel(pending)
        if (!prefs.getBoolean("dailyEnabled", false)) return
        val next = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, prefs.getInt("hour", 8))
            set(Calendar.MINUTE, prefs.getInt("minute", 0))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        // 不要求精确闹钟权限；系统可能晚几分钟送达，但不会打扰使用。
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, pending)
        } else {
            manager.set(AlarmManager.RTC_WAKEUP, next.timeInMillis, pending)
        }
    }
}
