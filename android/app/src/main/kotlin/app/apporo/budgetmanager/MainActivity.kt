package app.apporo.budgetmanager

import android.content.Intent
import android.os.Handler
import android.os.Looper
import app.apporo.budgetmanager.widgets.WidgetDataStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : FlutterFragmentActivity() {
    private var actionChannel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null
    private var pendingQuickAction: String? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingQuickAction = extractQuickAction(intent)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ACTION_CHANNEL
        )
        channel.setMethodCallHandler { call, result ->
            if (call.method == "getInitialAction") {
                val action = pendingQuickAction
                pendingQuickAction = null
                result.success(action)
            } else {
                result.notImplemented()
            }
        }
        actionChannel = channel

        val widgets = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WIDGET_CHANNEL
        )
        widgets.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidgets" -> {
                    val payload = call.arguments as? String
                    if (payload == null) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    ioScope.launch {
                        WidgetDataStore.saveAndRefresh(applicationContext, payload)
                        withContext(Dispatchers.Main) {
                            result.success(null)
                        }
                    }
                }
                "consumePendingHideBalance" -> {
                    ioScope.launch {
                        val value = WidgetDataStore.consumePendingHideBalance(applicationContext)
                        withContext(Dispatchers.Main) {
                            result.success(value)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
        widgetChannel = widgets
        WidgetDataStore.setHideChangedListener { isHidden ->
            mainHandler.post {
                widgetChannel?.invokeMethod("onWidgetHideChanged", isHidden)
            }
        }
    }

    override fun onDestroy() {
        WidgetDataStore.setHideChangedListener(null)
        ioScope.cancel()
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = extractQuickAction(intent) ?: return
        val channel = actionChannel
        if (channel != null) {
            channel.invokeMethod("openQuickAdd", action)
        } else {
            pendingQuickAction = action
        }
    }

    private fun extractQuickAction(intent: Intent?): String? {
        return when (intent?.action) {
            NotificationActionReceiver.ACTION_QUICK_ADD_EXPENSE -> "quick_add:expense"
            NotificationActionReceiver.ACTION_QUICK_ADD_INCOME -> "quick_add:income"
            NotificationActionReceiver.ACTION_QUICK_ADD -> {
                val isExpense = intent.getBooleanExtra(
                    NotificationActionReceiver.EXTRA_IS_EXPENSE,
                    true
                )
                if (isExpense) "quick_add:expense" else "quick_add:income"
            }
            else -> null
        }
    }

    companion object {
        const val ACTION_CHANNEL = "app.apporo.budgetmanager/actions"
        const val WIDGET_CHANNEL = "app.apporo.budgetmanager/widgets"
    }
}
