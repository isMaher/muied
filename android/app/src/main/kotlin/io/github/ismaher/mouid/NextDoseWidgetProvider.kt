package io.github.ismaher.mouid

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import org.json.JSONArray

/**
 * Home-screen widget: the next dose today and a big SOS button.
 *
 * The app saves the unlogged doses still due plus today's and tomorrow's
 * remaining ones (see lib/features/widget/widget_data.dart); this picks the
 * one to show from the clock, so the widget stays right between app launches.
 * A dose stays shown as due for [DUE_GRACE_MS] after its time, the same rule
 * as the app's home screen. With the app lock on, the app sends no medicine
 * names.
 */
class NextDoseWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, build(context, widgetData))
        }
    }

    private fun build(context: Context, data: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.next_dose_widget)
        val now = System.currentTimeMillis()

        val rtl = data.getBoolean("rtl", isSystemRtl(context))
        views.setInt(
            R.id.widget_root,
            "setLayoutDirection",
            if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR,
        )

        views.setTextViewText(
            R.id.widget_header,
            data.getString("header", null) ?: context.getString(R.string.widget_header),
        )
        val sos = data.getString("sos", null) ?: context.getString(R.string.widget_sos)
        views.setTextViewText(R.id.widget_sos, sos)

        val validUntil = (data.all["valid_until"] as? Number)?.toLong()
        val entry = pick(data.getString("doses", null), now)
        val due = data.getString("due", null) ?: context.getString(R.string.widget_due_now)
        when {
            validUntil == null || now >= validUntil -> {
                // Never synced, or the saved days ran out.
                views.setTextViewText(
                    R.id.widget_primary,
                    data.getString("stale", null) ?: context.getString(R.string.widget_stale),
                )
                views.setViewVisibility(R.id.widget_secondary, View.GONE)
            }
            entry == null -> {
                views.setTextViewText(
                    R.id.widget_primary,
                    data.getString("empty", null) ?: context.getString(R.string.widget_empty),
                )
                views.setViewVisibility(R.id.widget_secondary, View.GONE)
            }
            else -> {
                val second = secondary(entry, now, due)
                views.setTextViewText(R.id.widget_primary, entry.primary)
                views.setTextViewText(R.id.widget_secondary, second)
                views.setViewVisibility(
                    R.id.widget_secondary,
                    if (second.isEmpty()) View.GONE else View.VISIBLE,
                )
            }
        }

        views.setOnClickPendingIntent(
            R.id.widget_dose,
            HomeWidgetLaunchIntent.getActivity(
                context, MainActivity::class.java, Uri.parse("muied://reminders"),
            ),
        )
        views.setOnClickPendingIntent(
            R.id.widget_sos,
            HomeWidgetLaunchIntent.getActivity(
                context, MainActivity::class.java, Uri.parse("muied://sos"),
            ),
        )
        return views
    }

    private fun isSystemRtl(context: Context): Boolean =
        context.resources.configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL

    /** One saved dose entry. */
    data class Entry(val at: Long, val primary: String, val secondary: String)

    companion object {
        /** Same as doseDueGrace in lib/core/notifications/schedule.dart. */
        const val DUE_GRACE_MS = 60L * 60 * 1000

        /**
         * First entry whose due window has not ended: one still due (time
         * passed less than [DUE_GRACE_MS] ago), else the next one on the same
         * local day as [now]. Mirrors WidgetData.entryAt in Dart.
         */
        fun pick(json: String?, now: Long): Entry? {
            if (json == null) return null
            val list = try {
                JSONArray(json)
            } catch (e: Exception) {
                return null
            }
            val today = Calendar.getInstance().apply { timeInMillis = now }
            for (i in 0 until list.length()) {
                val o = list.optJSONObject(i) ?: continue
                val at = o.optLong("at")
                if (now >= at + DUE_GRACE_MS) continue
                val entry = Entry(at, o.optString("primary"), o.optString("secondary"))
                if (at <= now) return entry
                val day = Calendar.getInstance().apply { timeInMillis = at }
                val sameDay = day.get(Calendar.YEAR) == today.get(Calendar.YEAR) &&
                    day.get(Calendar.DAY_OF_YEAR) == today.get(Calendar.DAY_OF_YEAR)
                if (!sameDay) return null
                return entry
            }
            return null
        }

        /**
         * Second line: "Due now · 15:00" once the time has come. Mirrors
         * WidgetData.secondaryAt in Dart.
         */
        fun secondary(e: Entry, now: Long, due: String): String = when {
            e.at > now -> e.secondary
            e.secondary.isEmpty() -> due
            else -> "$due · ${e.secondary}"
        }
    }
}
