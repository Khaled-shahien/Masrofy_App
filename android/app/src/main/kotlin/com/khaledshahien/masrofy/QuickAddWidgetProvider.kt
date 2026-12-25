package com.khaledshahien.masrofy

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

/**
 * Two buttons that open the add sheet. It shows no amounts and never reads
 * the app's data, so it needs no updates and wakes nothing up.
 */
class QuickAddWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val views = RemoteViews(context.packageName, R.layout.quick_add_widget)
        views.setOnClickPendingIntent(R.id.quick_add_expense, open(context, 1, QuickAdd.EXPENSE))
        views.setOnClickPendingIntent(R.id.quick_add_income, open(context, 2, QuickAdd.INCOME))
        appWidgetManager.updateAppWidget(appWidgetIds, views)
    }

    // The request code tells the two apart: extras do not count when Android
    // looks for an existing PendingIntent.
    private fun open(context: Context, requestCode: Int, mode: String): PendingIntent =
        PendingIntent.getActivity(
            context,
            requestCode,
            QuickAdd.intent(context, mode),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}
