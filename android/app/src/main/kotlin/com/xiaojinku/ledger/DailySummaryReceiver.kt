package com.xiaojinku.ledger

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/** 每天触发一次：读取昨天的汇总并发出通知，再安排下一天。 */
class DailySummaryReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = NotificationHelper.prefs(context)
        if (!prefs.getBoolean("dailyEnabled", false)) return
        try {
            val cal = Calendar.getInstance()
            cal.add(Calendar.DAY_OF_YEAR, -1)
            val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
            val summaries = JSONObject(prefs.getString("summaries", "{}") ?: "{}")
            val day = summaries.optJSONObject(date)
            val income = day?.optDouble("income", 0.0) ?: 0.0
            val expense = day?.optDouble("expense", 0.0) ?: 0.0
            val body = if (prefs.getBoolean("privacy", false)) {
                "昨天的收支已记好，打开小金库看看吧"
            } else {
                "昨天支出 ${money(expense)} · 收入 ${money(income)}"
            }
            NotificationHelper.show(
                context, "昨天收支小结", body, 2001,
                NotificationHelper.CHANNEL_DAILY, NotificationCompat.PRIORITY_DEFAULT
            )
        } catch (_: Exception) {
            // 汇总损坏时也不影响下一次提醒。
        }
        NotificationScheduler.schedule(context)
    }

    private fun money(value: Double): String =
        String.format(Locale.CHINA, "¥%.2f", value)

    companion object {
        const val ACTION_DAILY = "com.xiaojinku.ledger.DAILY_SUMMARY"
    }
}

/** 手机重启或 App 更新后，把每日提醒重新排上。 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        NotificationScheduler.schedule(context)
    }
}
