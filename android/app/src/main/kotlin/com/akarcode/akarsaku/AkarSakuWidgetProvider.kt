package com.akarcode.akarsaku

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class AkarSakuWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        private const val PREFS_NAME = "akarsaku_widget_prefs"
        const val KEY_AMOUNT = "amount_text"
        const val KEY_SUBTITLE = "subtitle_text"

        fun saveAndRefresh(context: Context, amountText: String, subtitleText: String) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_AMOUNT, amountText)
                .putString(KEY_SUBTITLE, subtitleText)
                .apply()
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(
                ComponentName(context, AkarSakuWidgetProvider::class.java)
            )
            for (id in ids) {
                updateSingleWidget(context, mgr, id)
            }
        }

        private fun updateSingleWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val amount = prefs.getString(KEY_AMOUNT, "Rp ••••••") ?: "Rp ••••••"
            val subtitle = prefs.getString(KEY_SUBTITLE, "Tahu. Atur. Tabung.")
                ?: "Tahu. Atur. Tabung."

            val views = RemoteViews(context.packageName, R.layout.akarsaku_widget)
            views.setTextViewText(R.id.widget_amount, amount)
            views.setTextViewText(R.id.widget_subtitle, subtitle)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            manager.updateAppWidget(widgetId, views)
        }
    }
}
