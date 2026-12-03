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

/// Cores de um tema do widget (as mesmas de widgetColors no Dart).
private data class WidgetTheme(val background: Int, val text: Long, val ref: Long)

/// Tema gravado pelo app em "widget_theme"; Brasa se faltar ou for outro.
private fun widgetTheme(name: String?): WidgetTheme = when (name) {
    "areia" -> WidgetTheme(R.drawable.verse_widget_bg_areia, 0xFF2A0D12, 0xFFB3400F)
    "noite" -> WidgetTheme(R.drawable.verse_widget_bg_noite, 0xFFFBEEE3, 0xFFFFD27A)
    "oliva" -> WidgetTheme(R.drawable.verse_widget_bg_oliva, 0xFFF4F1E6, 0xFFD9E5A7)
    "ceu" -> WidgetTheme(R.drawable.verse_widget_bg_ceu, 0xFF12344A, 0xFF1F5F86)
    else -> WidgetTheme(R.drawable.verse_widget_bg, 0xFFFBEEE3, 0xFFFFD27A)
}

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
        val theme = widgetTheme(widgetData.getString("widget_theme", null))
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.verse_widget).apply {
                setTextViewText(R.id.verse_text, text ?: missing)
                setTextViewText(R.id.verse_ref, ref ?: "Sarça")
                // Fundo por recurso (mantém os cantos arredondados).
                setInt(R.id.verse_widget_root, "setBackgroundResource", theme.background)
                setTextColor(R.id.verse_text, theme.text.toInt())
                setTextColor(R.id.verse_ref, theme.ref.toInt())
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
