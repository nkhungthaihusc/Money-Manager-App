package app.apporo.budgetmanager.widgets

import android.content.Context
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.actionSendBroadcast
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import app.apporo.budgetmanager.R

class IncomeExpenditureAddWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = IncomeExpenditureAddWidget()
}

class IncomeExpenditureAddWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val openAction = actionStartActivity(WidgetDataStore.openAppIntent(context))
        val toggleAction = actionSendBroadcast(WidgetDataStore.toggleHideIntent(context))
        val addExpenseAction = actionStartActivity(
            WidgetDataStore.quickAddIntent(context, isExpense = true)
        )
        val addIncomeAction = actionStartActivity(
            WidgetDataStore.quickAddIntent(context, isExpense = false)
        )
        provideContent {
            val prefs = currentState<Preferences>()
            val snapshot = WidgetDataStore.readSnapshot(context, prefs)
            val palette = WidgetDataStore.paletteFor(snapshot)
            Column(
                modifier = GlanceModifier
                    .fillMaxSize()
                    .background(ColorProvider(palette.surface))
                    .cornerRadius(20.dp)
                    .padding(12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = "Ghi nhanh",
                        style = TextStyle(
                            color = ColorProvider(palette.muted),
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                        ),
                        maxLines = 1,
                        modifier = GlanceModifier.clickable(openAction),
                    )
                    Spacer(modifier = GlanceModifier.width(8.dp))
                    Text(
                        text = snapshot.balanceText,
                        style = TextStyle(
                            color = ColorProvider(palette.onSurface),
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            textAlign = TextAlign.End,
                        ),
                        maxLines = 1,
                        modifier = GlanceModifier
                            .defaultWeight()
                            .clickable(openAction),
                    )
                    Spacer(modifier = GlanceModifier.width(8.dp))
                    Box(
                        modifier = GlanceModifier
                            .size(width = 32.dp, height = 26.dp)
                            .background(ColorProvider(palette.card))
                            .cornerRadius(13.dp)
                            .clickable(toggleAction),
                        contentAlignment = Alignment.Center,
                    ) {
                        Image(
                            provider = ImageProvider(
                                if (snapshot.hideBalance) {
                                    R.drawable.ic_widget_visibility_off
                                } else {
                                    R.drawable.ic_widget_visibility
                                }
                            ),
                            contentDescription = if (snapshot.hideBalance) "Hiện số dư" else "Ẩn số dư",
                            colorFilter = ColorFilter.tint(ColorProvider(palette.primary)),
                            modifier = GlanceModifier.size(15.dp),
                        )
                    }
                }
                Spacer(modifier = GlanceModifier.height(8.dp))
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    Box(
                        modifier = GlanceModifier
                            .defaultWeight()
                            .background(ColorProvider(palette.expenseBg))
                            .cornerRadius(14.dp)
                            .clickable(addExpenseAction)
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text(
                            text = "+ Ghi chi",
                            style = TextStyle(
                                color = ColorProvider(palette.expense),
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                    }
                    Spacer(modifier = GlanceModifier.width(8.dp))
                    Box(
                        modifier = GlanceModifier
                            .defaultWeight()
                            .background(ColorProvider(palette.incomeBg))
                            .cornerRadius(14.dp)
                            .clickable(addIncomeAction)
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text(
                            text = "+ Ghi thu",
                            style = TextStyle(
                                color = ColorProvider(palette.income),
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                    }
                }
            }
        }
    }
}
