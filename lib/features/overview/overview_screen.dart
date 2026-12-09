import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/debts/debts_screen.dart';
import 'package:money_manager_app/features/garden/lucky_garden_screen.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/recurring/recurring_screen.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/settings/category_budgets_screen.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/features/transactions/screens/add_transaction_screen.dart';
import 'package:money_manager_app/features/transactions/widgets/edit_transaction_sheet.dart';
import 'package:money_manager_app/features/transactions/widgets/transaction_tile.dart';
import 'package:money_manager_app/features/wallets/widgets/wallet_dialogs.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class OverviewScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onNavigateToHistory;
  final AppLockService? lockService;
  final NotificationService? notificationService;

  const OverviewScreen({
    super.key,
    required this.state,
    required this.onNavigateToHistory,
    this.lockService,
    this.notificationService,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final baseCode = state.baseCurrencyCode;
    final baseInfo = CurrencyRegistry.byCode(baseCode);
    var monthlyIncome = 0;
    var monthlyExpense = 0;
    for (final item in state.transactions) {
      if (item.dateTime.year != now.year || item.dateTime.month != now.month) continue;
      final converted = state.convertToBase(
        item.amount,
        state.transactionCurrency(item),
      );
      if (item.isExpense) {
        monthlyExpense += converted;
      } else {
        monthlyIncome += converted;
      }
    }
    for (final transfer in state.transfers) {
      if (transfer.dateTime.year == now.year &&
          transfer.dateTime.month == now.month) {
        monthlyExpense += state.convertToBase(
          transfer.fee,
          state.walletCurrency(transfer.fromWalletId),
        );
      }
    }
    final monthlySurplusPct = monthlyIncome == 0 ? 0 :
        ((monthlyIncome - monthlyExpense) / monthlyIncome * 100).round().clamp(0, 100);
    final recentTransactions = state.transactions.take(5).toList();
    final monthlyBudgets = _collectMonthlyBudgets(state, now);
    final notebookMessage = _buildNotebookMessage(
      month: now.month,
      hasTransactions: state.transactions.isNotEmpty,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      monthlySurplusPct: monthlySurplusPct,
      currencyCode: state.baseCurrencyCode,
      budgets: monthlyBudgets,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_stories, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                Text(
                  'SỔ CHI TIÊU',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Tổng quan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (ctx) => SettingsScreen(
                    state: state,
                    lockService: lockService,
                    notificationService: notificationService,
                  ),
                ),
              );
            },
            icon: Icon(Icons.settings_outlined, color: AppColors.onSurfaceVariant),
            tooltip: 'Cài đặt',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Greeting & Date
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Hôm nay, ${now.day}/${now.month}/${now.year}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Chào buổi sáng, gia đình!',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(radius: 3, backgroundColor: AppColors.primary),
                      SizedBox(width: 6),
                      Text(
                        'Tháng ${now.month}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Primary Balance Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -10,
                    top: -10,
                    child: Opacity(
                      opacity: 0.05,
                      child: Icon(Icons.menu_book, size: 80, color: AppColors.primary),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            runSpacing: 2,
                            children: [
                              Text(
                                'SỐ DƯ HIỆN TẠI',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.0,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    state.toggleHideTotalBalance(),
                                icon: Icon(
                                  state.preferences.hideTotalBalance
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 17,
                                  color: AppColors.onSurfaceVariant,
                                ),
                                tooltip: state.preferences.hideTotalBalance
                                    ? 'Hiện số dư'
                                    : 'Ẩn số dư',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 24,
                                  height: 24,
                                ),
                                visualDensity: VisualDensity.compact,
                                style: const ButtonStyle(
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.home, size: 13, color: AppColors.primary),
                                SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Sổ chi tiêu gia đình',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              state.preferences.hideTotalBalance
                                  ? '••••••'
                                  : '${state.currentBalance < 0 ? '−' : ''}${formatCurrencyNumber(state.currentBalance, baseCode)}',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              baseInfo.symbol,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Mini Family Budget Progress Indicator
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Tỷ lệ thu nhập còn lại',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$monthlySurplusPct%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (monthlySurplusPct / 100).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: AppColors.surfaceContainer,
                              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // My Wallets Strip (Ví của tôi & Chuyển tiền nội bộ)
            _buildWalletsSection(context),
            const SizedBox(height: 12),

            // Two Month Summary Cards (Thu tháng này / Chi tháng này)
            Row(
              children: [
                // Income Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Thu tháng này',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: AppColors.tertiaryFixed.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.arrow_upward, size: 16, color: AppColors.tertiary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          state.preferences.hideTotalBalance
                              ? '+•••••• ${baseInfo.symbol}'
                              : '+${formatCurrencyAmount(monthlyIncome, baseCode)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.tertiary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.trending_up, size: 13, color: AppColors.tertiary),
                            SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                'Dòng tiền vào',
                                style: TextStyle(fontSize: 11, color: AppColors.tertiary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Expense Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Chi tháng này',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: AppColors.secondaryFixed.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.arrow_downward, size: 16, color: AppColors.secondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          state.preferences.hideTotalBalance
                              ? '−•••••• ${baseInfo.symbol}'
                              : '−${formatCurrencyAmount(monthlyExpense, baseCode)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.wallet, size: 13, color: AppColors.secondary),
                            SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                'Chi tiêu tiết chế',
                                style: TextStyle(fontSize: 11, color: AppColors.secondary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Quick Action Banner CTA
            InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => AddTransactionScreen(state: state),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primaryContainer, AppColors.primary],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryContainer.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_note, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ghi nhanh chi tiêu',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Giữ thói quen ghi chép mỗi ngày',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add, color: AppColors.primary, size: 22),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Monthly Category Budgets Card
            _buildBudgetsCard(context, now.month, monthlyBudgets),
            const SizedBox(height: 12),

            // Debt Summary Card (Công nợ)
            _buildDebtsCard(context),
            const SizedBox(height: 12),

            // Recurring Items Card (Khoản định kỳ)
            _buildRecurringCard(context, now),
            const SizedBox(height: 12),

            // Lucky Garden Card (Vườn tích xu)
            _buildGardenCard(context),
            const SizedBox(height: 18),

            // Recent Transactions Section Header
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.receipt_long, size: 18, color: AppColors.primary),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Giao dịch gần đây',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: onNavigateToHistory,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.primary,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Xem tất cả',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      Icon(Icons.chevron_right, size: 18),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Recent Transactions List Container
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: recentTransactions.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Chưa có giao dịch nào',
                          style: TextStyle(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recentTransactions.length,
                      separatorBuilder: (ctx, i) => Divider(
                        height: 1,
                        indent: 68,
                        color: AppColors.surfaceContainerLow,
                      ),
                      itemBuilder: (ctx, i) {
                        final tx = recentTransactions[i];
                        final nativeCode = state.transactionCurrency(tx);
                        return TransactionTile(
                          transaction: tx,
                          showDate: true,
                          currencyCode: nativeCode,
                          displayAmount: state.convertToBase(
                            tx.amount,
                            nativeCode,
                          ),
                          displayCurrencyCode: baseCode,
                          walletName: state.wallets.length > 1
                              ? state.walletById(state.resolvedWalletId(tx))?.name
                              : null,
                          categoryIcon: CategoryItem.iconFor(
                            tx.category,
                            isExpense: tx.isExpense,
                            categories: tx.isExpense
                                ? state.expenseCategories
                                : state.incomeCategories,
                          ),
                          onTap: () {
                            EditTransactionSheet.show(
                              context,
                              transaction: tx,
                              wallets: state.wallets,
                              onSave: (updated) => state.updateTransaction(updated),
                              onDelete: () => state.deleteTransaction(tx.id),
                            );
                          },
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),

            // Warm Homely Tip / Delight Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: Color(0x22005144),
                    child: Icon(Icons.wb_sunny, color: AppColors.primary, size: 16),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lời nhắn sổ tay',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          notebookMessage,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<({CategoryItem category, CategoryBudget budget, int spent})>
  _collectMonthlyBudgets(AppState state, DateTime month) {
    final items =
        <({CategoryItem category, CategoryBudget budget, int spent})>[];
    for (final category in state.expenseCategories) {
      final budget = state.effectiveBudget(category.id, month);
      if (budget == null) {
        continue;
      }
      items.add((
        category: category,
        budget: budget,
        spent: state.spentForCategory(category.name, month),
      ));
    }
    items.sort((a, b) {
      final aLimit = state.budgetLimitInBase(a.budget);
      final bLimit = state.budgetLimitInBase(b.budget);
      return (b.spent / (bLimit <= 0 ? 1 : bLimit)).compareTo(
        a.spent / (aLimit <= 0 ? 1 : aLimit),
      );
    });
    return items;
  }

  String _buildNotebookMessage({
    required int month,
    required bool hasTransactions,
    required int monthlyIncome,
    required int monthlyExpense,
    required int monthlySurplusPct,
    required String currencyCode,
    required List<({CategoryItem category, CategoryBudget budget, int spent})>
    budgets,
  }) {
    final exceeded = budgets
        .where((item) => item.spent > state.budgetLimitInBase(item.budget))
        .toList();
    if (exceeded.isNotEmpty) {
      final top = exceeded.first;
      final over = top.spent - state.budgetLimitInBase(top.budget);
      return 'Danh mục ${top.category.name} đã vượt hạn mức tháng $month thêm ${formatCurrencyAmount(over, currencyCode)}. Bạn nên cân đối lại các khoản chi còn lại.';
    }
    if (!hasTransactions) {
      return 'Bắt đầu bằng cách bấm "Ghi thu chi" hoặc vào Cài đặt để nhập số dư ban đầu của bạn.';
    }
    if (monthlyIncome > 0 && monthlyExpense > monthlyIncome) {
      return 'Chi tiêu tháng $month đang cao hơn thu nhập ${formatCurrencyAmount(monthlyExpense - monthlyIncome, currencyCode)}. Hãy xem Báo cáo để điều chỉnh kịp thời.';
    }
    if (monthlyIncome > 0) {
      return 'Tháng $month bạn đang giữ lại được $monthlySurplusPct% thu nhập. Duy trì thói quen ghi chép đều đặn mỗi ngày nhé!';
    }
    if (monthlyExpense > 0) {
      return 'Tháng $month đã ghi ${formatCurrencyAmount(monthlyExpense, currencyCode)} tiền chi. Nhớ ghi thêm các khoản thu để theo dõi số dư chính xác.';
    }
    return 'Tháng $month chưa có giao dịch nào. Bấm "Ghi thu chi" để bắt đầu ghi chép hôm nay!';
  }

  Widget _buildWalletsSection(BuildContext context) {
    final wallets = state.wallets;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Ví của tôi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        WalletTransferSheet.show(context, state: state),
                    icon: const Icon(Icons.swap_horiz, size: 16),
                    label: const Text('Chuyển tiền'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => WalletFormDialog.show(context, state: state),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Thêm ví'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final baseCode = state.baseCurrencyCode;
              final hasForeignWallet = wallets.any(
                (w) => w.currencyCode != baseCode,
              );
              return SizedBox(
                height: hasForeignWallet ? 104 : 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: wallets.length,
                  separatorBuilder: (ctx, i) => const SizedBox(width: 10),
                  itemBuilder: (ctx, i) {
                    final wallet = wallets[i];
                    final nativeBalance = state.walletBalance(wallet.id);
                    final isForeign = wallet.currencyCode != baseCode;
                    final displayBalance = isForeign
                        ? state.convertToBase(
                            nativeBalance,
                            wallet.currencyCode,
                          )
                        : nativeBalance;
                    return InkWell(
                      onTap: () => WalletFormDialog.show(
                        context,
                        state: state,
                        existing: wallet,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 132),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  wallet.type.icon,
                                  size: 15,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  wallet.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  state.preferences.hideTotalBalance
                                      ? '•••••• ${CurrencyRegistry.byCode(baseCode).symbol}'
                                      : formatCurrencyAmount(
                                          displayBalance,
                                          baseCode,
                                          signed: true,
                                        ),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: displayBalance < 0
                                        ? AppColors.secondary
                                        : AppColors.primary,
                                  ),
                                ),
                                if (isForeign)
                                  Text(
                                    state.preferences.hideTotalBalance
                                        ? '•••••• ${CurrencyRegistry.byCode(wallet.currencyCode).symbol}'
                                        : formatCurrencyAmount(
                                            nativeBalance,
                                            wallet.currencyCode,
                                            signed: true,
                                          ),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDebtsCard(BuildContext context) {
    final activeDebts = state.debts.where((d) => !d.isSettled).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.handshake_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Công nợ',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => DebtsScreen(state: state),
                  ),
                ),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: AppColors.primary,
                ),
                child: const Text('Quản lý'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (activeDebts.isEmpty)
            Text(
              'Chưa có khoản vay/cho vay nào đang theo dõi.',
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Cho vay còn thu: ${formatCurrencyAmount(state.totalReceivable, state.baseCurrencyCode)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.tertiary,
                  ),
                ),
                Text(
                  'Đi vay còn trả: ${formatCurrencyAmount(state.totalPayable, state.baseCurrencyCode)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRecurringCard(BuildContext context, DateTime now) {
    final all = state.recurringItems;
    final due = state.dueRecurringItems(now);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.event_repeat_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Khoản định kỳ',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  if (due.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${due.length} đến hạn',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => RecurringScreen(state: state),
                  ),
                ),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: AppColors.primary,
                ),
                child: const Text('Quản lý'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (all.isEmpty)
            Text(
              'Chưa có khoản định kỳ nào (tiền nhà, điện, lương...).',
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            )
          else if (due.isEmpty)
            Text(
              'Sắp tới: ${all.first.title} (${all.first.nextDueDate.day}/${all.first.nextDueDate.month}) • ${formatCurrencyAmount(all.first.expectedAmount, state.walletCurrency(all.first.walletId))}',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else
            for (final item in due.take(2))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${item.title} • ${item.isExpense ? '-' : '+'}${formatCurrencyAmount(item.expectedAmount, state.walletCurrency(item.walletId))}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: item.isExpense
                            ? AppColors.secondary
                            : AppColors.tertiary,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await state.confirmRecurring(item.id);
                        if (context.mounted) {
                          TopNoticeHost.show(
                            context,
                            'Đã xác nhận "${item.title}"!',
                          );
                        }
                      },
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Xác nhận'),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildGardenCard(BuildContext context) {
    final garden = state.garden;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.park_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Vườn tích xu • ${garden.stageTitle}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '${garden.coins} xu • ${garden.waterDrops} giọt nước • ${garden.streakDays} ngày',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (ctx) => LuckyGardenScreen(state: state),
              ),
            ),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: AppColors.primary,
            ),
            child: const Text('Mở vườn'),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetsCard(
    BuildContext context,
    int month,
    List<({CategoryItem category, CategoryBudget budget, int spent})> budgets,
  ) {
    final visible = budgets.take(3).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.savings_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Ngân sách tháng $month',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (ctx) => CategoryBudgetsScreen(state: state),
                  ),
                ),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.primary,
                ),
                child: Text(budgets.isEmpty ? 'Thiết lập' : 'Quản lý'),
              ),
            ],
          ),
          if (budgets.isEmpty)
            Text(
              'Chưa đặt hạn mức chi cho tháng này. Bấm Thiết lập để theo dõi mức chi theo danh mục.',
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            )
          else ...[
            const SizedBox(height: 8),
            for (final item in visible) ...[
              Builder(
                builder: (context) {
                  final limitInBase = state.budgetLimitInBase(item.budget);
                  final remaining = limitInBase - item.spent;
                  final exceeded = remaining < 0;
                  final progress = (item.spent / (limitInBase <= 0 ? 1 : limitInBase))
                      .clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              item.category.icon,
                              size: 16,
                              color: item.category.iconColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.category.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            Text(
                              exceeded
                                  ? 'Vượt ${formatCurrencyAmount(remaining.abs(), state.baseCurrencyCode)}'
                                  : 'Còn ${formatCurrencyAmount(remaining, state.baseCurrencyCode)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: exceeded
                                    ? AppColors.error
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceContainer,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              exceeded ? AppColors.error : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            if (budgets.length > 3)
              Text(
                'Còn ${budgets.length - 3} danh mục khác trong mục Quản lý.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
