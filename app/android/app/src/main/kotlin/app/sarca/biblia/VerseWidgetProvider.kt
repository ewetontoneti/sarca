package app.sarca.biblia

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/// Widget do versículo do dia. O app grava o texto dos próximos 60 dias
/// (vod_AAAA-MM-DD_text / _ref); aqui só se lê a chave de hoje. O Android
/// chama de hora em hora, então o dia vira mesmo sem abrir o app.
class VerseWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val text = widgetData.getString("vod_${today}_text", null)
        val ref = widgetData.getString("vod_${today}_ref", null)
        val missing = widgetData.getString(
            "vod_missing",
            "Abra o Sarça para ver o versículo de hoje",
        )
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.verse_widget).apply {
                setTextViewText(R.id.verse_text, text ?: missing)
                setTextViewText(R.id.verse_ref, ref ?: "Sarça")
                val open = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("sarca://hoje"),
                )
                setOnClickPendingIntent(R.id.verse_widget_root, open)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
