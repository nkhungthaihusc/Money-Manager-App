package app.apporo.budgetmanager.widgets

import android.content.Context
import android.content.Intent
import androidx.compose.ui.graphics.Color
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.state.updateAppWidgetState
import app.apporo.budgetmanager.MainActivity
import app.apporo.budgetmanager.NotificationActionReceiver
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.json.JSONObject

data class WidgetWalletRow(
    val name: String,
    val balance: String,
)

data class WidgetSnapshot(
    val balanceText: String = "0 ₫",
    val incomeText: String = "+0 ₫",
    val expenseText: String = "−0 ₫",
    val surplusPercentage: Int = 0,
    val monthLabel: String = "Tháng này",
    val hideBalance: Boolean = false,
    val paletteId: String = "emerald",
    val darkMode: Boolean = false,
    val updatedAt: String = "",
    val wallets: List<WidgetWalletRow> = emptyList(),
)

data class WidgetPalette(
    val surface: Color,
    val card: Color,
    val primary: Color,
    val onSurface: Color,
    val muted: Color,
    val income: Color,
    val incomeBg: Color,
    val expense: Color,
    val expenseBg: Color,
)

object WidgetDataStore {
    private const val PREFS_NAME = "budget_home_widgets"
    private const val KEY_SNAPSHOT_JSON = "snapshot_json"
    private const val KEY_HAS_PENDING_HIDE = "has_pending_hide_sync"
    private const val KEY_PENDING_HIDE_VALUE = "pending_hide_value"

    private val PREF_SNAPSHOT_JSON = stringPreferencesKey("snapshot_json")
    private val PREF_HAS_PENDING_HIDE = booleanPreferencesKey("has_pending_hide_sync")
    private val PREF_PENDING_HIDE_VALUE = booleanPreferencesKey("pending_hide_value")
    private val PREF_REVISION = longPreferencesKey("revision")

    private val mutex = Mutex()

    @Volatile
    private var hideChangedListener: ((Boolean) -> Unit)? = null

    fun setHideChangedListener(listener: ((Boolean) -> Unit)?) {
        hideChangedListener = listener
    }

    suspend fun saveAndRefresh(context: Context, snapshotJson: String) {
        val appContext = context.applicationContext
        mutex.withLock {
            val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(KEY_SNAPSHOT_JSON, snapshotJson)
                .putBoolean(KEY_HAS_PENDING_HIDE, false)
                .commit()
            refreshAllWidgetsLocked(appContext)
        }
    }

    suspend fun toggleHideBalance(context: Context) {
        val appContext = context.applicationContext
        var nextHidden = false
        mutex.withLock {
            val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val currentHidden = readSnapshot(appContext, null).hideBalance
            nextHidden = !currentHidden
            val raw = prefs.getString(KEY_SNAPSHOT_JSON, null)
            val patchedJson = if (raw != null) {
                try {
                    JSONObject(raw).put("hideBalance", nextHidden).toString()
                } catch (_: Exception) {
                    raw
                }
            } else {
                null
            }
            val editor = prefs.edit()
                .putBoolean(KEY_HAS_PENDING_HIDE, true)
                .putBoolean(KEY_PENDING_HIDE_VALUE, nextHidden)
            if (patchedJson != null) {
                editor.putString(KEY_SNAPSHOT_JSON, patchedJson)
            }
            editor.commit()
            refreshAllWidgetsLocked(appContext)
        }
        hideChangedListener?.invoke(nextHidden)
    }

    suspend fun consumePendingHideBalance(context: Context): Boolean? {
        val appContext = context.applicationContext
        return mutex.withLock {
            val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.getBoolean(KEY_HAS_PENDING_HIDE, false)) {
                return@withLock null
            }
            val value = prefs.getBoolean(KEY_PENDING_HIDE_VALUE, false)
            prefs.edit().putBoolean(KEY_HAS_PENDING_HIDE, false).commit()
            value
        }
    }

    private suspend fun refreshAllWidgetsLocked(appContext: Context) {
        val shared = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawJson = shared.getString(KEY_SNAPSHOT_JSON, null)
        val hasPending = shared.getBoolean(KEY_HAS_PENDING_HIDE, false)
        val pendingValue = shared.getBoolean(KEY_PENDING_HIDE_VALUE, false)
        val revision = System.nanoTime()

        val manager = GlanceAppWidgetManager(appContext)
        val targets: List<GlanceAppWidget> = listOf(
            BalanceWidget(),
            DetailsStatisticsWidget(),
            IncomeExpenditureAddWidget(),
        )
        for (widget in targets) {
            val ids = runCatching { manager.getGlanceIds(widget::class.java) }
                .getOrDefault(emptyList())
            for (id in ids) {
                runCatching {
                    updateAppWidgetState(appContext, id) { statePrefs ->
                        if (rawJson != null) {
                            statePrefs[PREF_SNAPSHOT_JSON] = rawJson
                        }
                        statePrefs[PREF_HAS_PENDING_HIDE] = hasPending
                        statePrefs[PREF_PENDING_HIDE_VALUE] = pendingValue
                        statePrefs[PREF_REVISION] = revision
                    }
                    widget.update(appContext, id)
                }
            }
        }
    }

    fun readSnapshot(
        context: Context,
        glancePrefs: Preferences? = null,
    ): WidgetSnapshot {
        val shared = context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = glancePrefs?.get(PREF_SNAPSHOT_JSON)
            ?: shared.getString(KEY_SNAPSHOT_JSON, null)
        val hasPending = glancePrefs?.get(PREF_HAS_PENDING_HIDE)
            ?: shared.getBoolean(KEY_HAS_PENDING_HIDE, false)
        val pendingValue = glancePrefs?.get(PREF_PENDING_HIDE_VALUE)
            ?: shared.getBoolean(KEY_PENDING_HIDE_VALUE, false)

        if (raw == null) {
            return WidgetSnapshot(hideBalance = hasPending && pendingValue)
        }

        return try {
            val json = JSONObject(raw)
            val effectiveHidden = if (hasPending) {
                pendingValue
            } else {
                json.optBoolean("hideBalance", false)
            }
            val maskedBase = json.optString("maskedBaseText", "•••••• ₫")

            val balanceText = if (effectiveHidden) {
                maskedBase
            } else {
                json.optString("rawBalanceText", json.optString("balanceText", "0 ₫"))
            }
            val incomeText = if (effectiveHidden) {
                "+$maskedBase"
            } else {
                json.optString("rawIncomeText", json.optString("incomeText", "+0 ₫"))
            }
            val expenseText = if (effectiveHidden) {
                "−$maskedBase"
            } else {
                json.optString("rawExpenseText", json.optString("expenseText", "−0 ₫"))
            }

            val rawWalletArray = json.optJSONArray("rawWallets")
            val walletArray = rawWalletArray ?: json.optJSONArray("wallets")
            val wallets = buildList {
                if (walletArray != null) {
                    for (i in 0 until walletArray.length()) {
                        val obj = walletArray.optJSONObject(i) ?: continue
                        val name = obj.optString("name")
                        if (name.isEmpty()) continue
                        val balance = if (effectiveHidden) {
                            obj.optString("maskedBalance", "••••••")
                        } else {
                            obj.optString("balance")
                        }
                        add(WidgetWalletRow(name = name, balance = balance))
                    }
                }
            }

            WidgetSnapshot(
                balanceText = balanceText,
                incomeText = incomeText,
                expenseText = expenseText,
                surplusPercentage = json.optInt("surplusPercentage", 0).coerceIn(0, 100),
                monthLabel = json.optString("monthLabel", "Tháng này"),
                hideBalance = effectiveHidden,
                paletteId = json.optString("paletteId", "emerald"),
                darkMode = json.optBoolean("darkMode", false),
                updatedAt = json.optString("updatedAt", ""),
                wallets = wallets,
            )
        } catch (_: Exception) {
            WidgetSnapshot()
        }
    }

    fun paletteFor(snapshot: WidgetSnapshot): WidgetPalette {
        val primary = when (snapshot.paletteId) {
            "ocean" -> if (snapshot.darkMode) Color(0xFF4FC3F7) else Color(0xFF005A8D)
            "amber" -> if (snapshot.darkMode) Color(0xFFFFB74D) else Color(0xFF9A5B00)
            "rose" -> if (snapshot.darkMode) Color(0xFFF48FB1) else Color(0xFF8E244D)
            else -> if (snapshot.darkMode) Color(0xFF4DB6AC) else Color(0xFF004D40)
        }
        return if (snapshot.darkMode) {
            WidgetPalette(
                surface = Color(0xFF14181F),
                card = Color(0xFF232B36),
                primary = primary,
                onSurface = Color(0xFFF1F5F9),
                muted = Color(0xFF94A3B8),
                income = Color(0xFF4ADE80),
                incomeBg = Color(0xFF163326),
                expense = Color(0xFFF87171),
                expenseBg = Color(0xFF3B1B1E),
            )
        } else {
            WidgetPalette(
                surface = Color(0xFFFFFFFF),
                card = Color(0xFFF1F5F9),
                primary = primary,
                onSurface = Color(0xFF111827),
                muted = Color(0xFF64748B),
                income = Color(0xFF0F766E),
                incomeBg = Color(0xFFE6F4F1),
                expense = Color(0xFFC2410C),
                expenseBg = Color(0xFFFCEEE9),
            )
        }
    }

    fun toggleHideIntent(context: Context): Intent {
        return Intent(context, WidgetActionReceiver::class.java).apply {
            action = WidgetActionReceiver.ACTION_TOGGLE_HIDE
        }
    }

    fun openAppIntent(context: Context): Intent {
        return Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
    }

    fun quickAddIntent(context: Context, isExpense: Boolean): Intent {
        return Intent(context, MainActivity::class.java).apply {
            action = if (isExpense) {
                NotificationActionReceiver.ACTION_QUICK_ADD_EXPENSE
            } else {
                NotificationActionReceiver.ACTION_QUICK_ADD_INCOME
            }
            putExtra(NotificationActionReceiver.EXTRA_IS_EXPENSE, isExpense)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
    }
}
