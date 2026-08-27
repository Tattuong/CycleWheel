package com.CycleWheelMNG.CycleWheel

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

class CycleWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val prefs = context.getSharedPreferences(MainActivity.PREFS, Context.MODE_PRIVATE)
        val time = prefs.getString("time", "CycleWheel") ?: "CycleWheel"
        val next = prefs.getString("next", "") ?: ""
        val glow = prefs.getBoolean("glow", false)
        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.orbit_widget)
            views.setTextViewText(R.id.widget_time, time)
            views.setTextViewText(R.id.widget_next, next)
            views.setInt(
                R.id.widget_root,
                "setBackgroundResource",
                if (glow) R.drawable.orbit_widget_bg_glow else R.drawable.orbit_widget_bg,
            )
            manager.updateAppWidget(id, views)
        }
    }

    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, CycleWidgetProvider::class.java))
            if (ids.isNotEmpty()) {
                CycleWidgetProvider().onUpdate(context, manager, ids)
            }
        }
    }
}
