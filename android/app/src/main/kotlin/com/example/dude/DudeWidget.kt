package com.example.dude

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONException
import org.json.JSONObject

/**
 * The home screen widget.
 *
 * The app writes a timeline (widget_timeline.dart) of what to show and when.
 * This class only picks the entry for the current moment and asks to be woken
 * when the next one begins.
 */
class DudeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        draw(context, manager, ids)
    }

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java)?.cancel(refreshIntent(context))
    }

    companion object {
        const val EXTRA_ROUTE = "dude_route"
        private const val PREFS = "dude_widget"
        private const val KEY_TIMELINE = "timeline"

        fun save(context: Context, json: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putString(KEY_TIMELINE, json).apply()
            val manager = AppWidgetManager.getInstance(context) ?: return
            draw(context, manager, widgetIds(context, manager))
        }

        private fun widgetIds(context: Context, manager: AppWidgetManager): IntArray =
            manager.getAppWidgetIds(ComponentName(context, DudeWidget::class.java))

        private fun draw(context: Context, manager: AppWidgetManager, ids: IntArray) {
            if (ids.isEmpty()) return
            val views = RemoteViews(context.packageName, R.layout.dude_widget)
            views.setOnClickPendingIntent(R.id.widget_root, open(context, 0, "/today"))
            views.setOnClickPendingIntent(R.id.widget_attendance, open(context, 1, "/attendance"))
            views.setOnClickPendingIntent(R.id.widget_tasks, open(context, 2, "/tasks"))

            try {
                fill(context, views)
            } catch (_: JSONException) {
                // Keep the layout's own text; opening the app writes new data.
            }
            manager.updateAppWidget(ids, views)
        }

        private fun fill(context: Context, views: RemoteViews) {
            val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_TIMELINE, null) ?: return
            val timeline = JSONObject(json)
            val entries = timeline.getJSONArray("entries")
            val now = System.currentTimeMillis()

            var current: JSONObject? = null
            var nextStart: Long? = null
            for (i in 0 until entries.length()) {
                val entry = entries.getJSONObject(i)
                val from = entry.getLong("from")
                if (from <= now) {
                    current = entry
                } else {
                    nextStart = from
                    break
                }
            }

            current?.let {
                views.setTextViewText(R.id.widget_label, it.getString("label"))
                views.setTextViewText(R.id.widget_title, it.getString("title"))
                setOrHide(views, R.id.widget_detail, it.getString("detail"))
                setOrHide(views, R.id.widget_then, it.getString("then"))
                setOrHide(views, R.id.widget_tasks, it.getString("tasks"))
                views.setImageViewResource(
                    R.id.widget_otter,
                    when (it.getString("otter")) {
                        "excited" -> R.drawable.widget_otter_excited
                        "relaxed" -> R.drawable.widget_otter_relaxed
                        else -> R.drawable.widget_otter_ready
                    },
                )
            }
            views.setTextViewText(R.id.widget_attendance, timeline.getString("attendance"))

            // Not a wake-up alarm: nobody sees the widget while the screen is off.
            nextStart?.let {
                context.getSystemService(AlarmManager::class.java)
                    ?.setWindow(AlarmManager.RTC, it, 60_000, refreshIntent(context))
            }
        }

        private fun setOrHide(views: RemoteViews, id: Int, text: String) {
            views.setTextViewText(id, text)
            views.setViewVisibility(id, if (text.isEmpty()) View.GONE else View.VISIBLE)
        }

        private fun open(context: Context, request: Int, route: String): PendingIntent =
            PendingIntent.getActivity(
                context,
                request,
                Intent(context, MainActivity::class.java)
                    .setAction("com.example.dude.OPEN_$request")
                    .putExtra(EXTRA_ROUTE, route)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

        private fun refreshIntent(context: Context): PendingIntent {
            val manager = AppWidgetManager.getInstance(context)
            return PendingIntent.getBroadcast(
                context,
                100,
                Intent(context, DudeWidget::class.java)
                    .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                    .putExtra(
                        AppWidgetManager.EXTRA_APPWIDGET_IDS,
                        manager?.let { widgetIds(context, it) } ?: IntArray(0),
                    ),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
