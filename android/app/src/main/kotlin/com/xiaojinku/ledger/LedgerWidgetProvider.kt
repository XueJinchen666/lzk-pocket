package com.xiaojinku.ledger

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import kotlin.math.roundToInt

/**
 * 桌面小组件的原生实现。
 *
 * Flutter 端只负责把一屏数据写成 JSON；这里根据 style 选择四套配色之一，
 * 不依赖任何第三方小组件插件，也不额外申请权限。
 */
class LedgerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { updateWidget(context, appWidgetManager, it) }
    }

    companion object {
        private const val PREFS = "ledger_widget"
        private const val KEY_SNAPSHOT = "snapshot"

        /** 由 MainActivity 的 MethodChannel 调用：保存快照并刷新所有已添加的小组件。 */
        @JvmStatic
        fun saveSnapshot(context: Context, json: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_SNAPSHOT, json)
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LedgerWidgetProvider::class.java)
            )
            ids.forEach { updateWidget(context, manager, it) }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int,
        ) {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_SNAPSHOT, null)
            val data = if (raw.isNullOrBlank()) JSONObject() else runCatching { JSONObject(raw) }.getOrElse { JSONObject() }
            val style = data.optInt("style", 0).coerceIn(0, 3)
            val layout = when (style) {
                0 -> R.layout.widget_ink
                1 -> R.layout.widget_paper
                2 -> R.layout.widget_green
                else -> R.layout.widget_cream
            }
            val views = RemoteViews(context.packageName, layout)
            views.setTextViewText(R.id.widget_brand, data.optString("brand", "小金库"))
            views.setTextViewText(R.id.widget_title, data.optString("title", "记一笔，慢慢攒"))
            views.setTextViewText(R.id.widget_value, data.optString("value", "¥ 0.00"))
            views.setTextViewText(R.id.widget_left_label, data.optString("leftLabel", "本月收入"))
            views.setTextViewText(R.id.widget_left_value, data.optString("leftValue", "¥ 0.00"))
            views.setTextViewText(R.id.widget_right_label, data.optString("rightLabel", "本月支出"))
            views.setTextViewText(R.id.widget_right_value, data.optString("rightValue", "¥ 0.00"))
            views.setTextViewText(R.id.widget_footer, data.optString("footer", "点一下，打开小金库"))
            val showProgress = data.optBoolean("showProgress", false)
            views.setViewVisibility(R.id.widget_progress, if (showProgress) View.VISIBLE else View.GONE)
            views.setProgressBar(
                R.id.widget_progress,
                100,
                data.optDouble("progress", 0.0).coerceIn(0.0, 100.0).roundToInt(),
                false,
            )

            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: Intent(context, MainActivity::class.java)
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val pending = PendingIntent.getActivity(
                context,
                widgetId,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            manager.updateAppWidget(widgetId, views)
        }
    }
}
