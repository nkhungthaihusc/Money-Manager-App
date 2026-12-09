package app.apporo.budgetmanager

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class NotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_QUICK_ADD) return
        val isExpense = intent.getBooleanExtra(EXTRA_IS_EXPENSE, true)
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_QUICK_ADD
            putExtra(EXTRA_IS_EXPENSE, isExpense)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        context.startActivity(launchIntent)
    }

    companion object {
        const val ACTION_QUICK_ADD = "app.apporo.budgetmanager.ACTION_QUICK_ADD"
        const val ACTION_QUICK_ADD_EXPENSE =
            "app.apporo.budgetmanager.ACTION_QUICK_ADD_EXPENSE"
        const val ACTION_QUICK_ADD_INCOME =
            "app.apporo.budgetmanager.ACTION_QUICK_ADD_INCOME"
        const val EXTRA_IS_EXPENSE = "is_expense"
    }
}
