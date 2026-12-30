package com.helkady.mushaf

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

/// «آية اليوم» on the home screen. It reads the same 366 picks the app uses,
/// so the widget and the app card show the same ayah, and refreshes itself
/// just after midnight.
class AyahWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { id -> appWidgetManager.updateAppWidget(id, build(context)) }
        scheduleNext(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, AyahWidgetProvider::class.java))
            ids.forEach { manager.updateAppWidget(it, build(context)) }
            scheduleNext(context)
        }
    }

    private fun build(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.ayah_widget)
        val pick = today(context)
        if (pick != null) {
            views.setTextViewText(R.id.widget_text, pick.optString("t"))
            views.setTextViewText(
                R.id.widget_footer,
                "سورة " + pick.optString("n") + " • آية " + pick.optInt("a"),
            )
            val open = Intent(context, MainActivity::class.java).apply {
                putExtra("ayat_open", "ayah:" + pick.optInt("s") + ":" + pick.optInt("a"))
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context, 0, open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
        }
        return views
    }

    private fun today(context: Context): JSONObject? = try {
        val raw = context.assets.open("flutter_assets/assets/data/ayah_daily.json")
            .bufferedReader().use { it.readText() }
        val arr = JSONArray(raw)
        val day = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        arr.getJSONObject((day - 1).coerceIn(0, arr.length() - 1))
    } catch (e: Exception) {
        null
    }

    private fun scheduleNext(context: Context) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val next = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 10)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val intent = Intent(context, AyahWidgetProvider::class.java).setAction(ACTION_REFRESH)
        val pending = PendingIntent.getBroadcast(
            context, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.setInexactRepeating(
            AlarmManager.RTC, next.timeInMillis, AlarmManager.INTERVAL_DAY, pending,
        )
    }

    companion object {
        const val ACTION_REFRESH = "com.helkady.mushaf.WIDGET_REFRESH"
    }
}
