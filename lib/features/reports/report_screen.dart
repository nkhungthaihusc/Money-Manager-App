import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/reports/widgets/donut_chart_painter.dart';
import 'package:money_manager_app/features/reports/widgets/monthly_trend_chart.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/day_selector.dart';

class ReportScreen extends StatefulWidget {
  final AppState state;
  final AppLockService? lockService;
  final NotificationService? notificationService;

  const ReportScreen({
    super.key,
    required this.state,
    this.lockService,
    this.notificationService,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

enum _ReportPeriod { day, month, range }

class _ReportScreenState extends State<ReportScreen> {
  DateTime? _selectedDate;
  DateTime? _selectedMonth;
  DateTimeRange? _selectedRange;
  _ReportPeriod _period = _ReportPeriod.day;
  DateTime get _day => _selectedDate ?? DateUtils.dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final month = _selectedMonth ?? _day;
    final firstDay = switch (_period) {
      _ReportPeriod.day => _day,
      _ReportPeriod.month => DateTime(month.year, month.month),
      _ReportPeriod.range => _selectedRange?.start ?? _day,
    };
    final lastDay = switch (_period) {
      _ReportPeriod.day => _day,
      _ReportPeriod.month => DateTime(month.year, month.month + 1, 0),
      _ReportPeriod.range => _selectedRange?.end ?? _day,
    };
    final endExclusive = DateUtils.addDaysToDate(lastDay, 1);
    final baseCode = state.baseCurrencyCode;
    var totalIncome = 0;
    var totalExpense = 0;
    var incomeCount = 0;
    var expenseCount = 0;
    final expenseByCategory = <String, int>{};
    for (final transaction in state.transactions) {
      final transactionDay = DateUtils.dateOnly(transaction.dateTime);
      if (transactionDay.isBefore(firstDay) ||
          !transactionDay.isBefore(endExclusive)) {
        continue;
      }
      final converted = state.convertToBase(
        transaction.amount,
        state.transactionCurrency(transaction),
      );
      if (transaction.isExpense) {
        totalExpense += converted;
        expenseCount++;
        expenseByCategory.update(
          transaction.category,
          (amount) => amount + converted,
          ifAbsent: () => converted,
        );
      } else {
        totalIncome += converted;
        incomeCount++;
      }
    }
    for (final transfer in state.transfers) {
      if (transfer.fee <= 0) continue;
      final transferDay = DateUtils.dateOnly(transfer.dateTime);
      if (transferDay.isBefore(firstDay) ||
          !transferDay.isBefore(endExclusive)) {
        continue;
      }
      final feeConverted = state.convertToBase(
        transfer.fee,
        state.walletCurrency(transfer.fromWalletId),
      );
      totalExpense += feeConverted;
      expenseCount++;
      expenseByCategory.update(
        'Phí chuyển tiền',
        (amount) => amount + feeConverted,
        ifAbsent: () => feeConverted,
      );
    }
    final surplus = totalIncome - totalExpense;
    final surplusText =
        '${surplus < 0 ? '−' : ''}${formatCurrencyAmount(surplus, baseCode)}';
    final surplusPct = totalIncome > 0
        ? (surplus / totalIncome * 100).round().clamp(0, 100)
        : 0;
    final expensePct = totalIncome == 0 && totalExpense == 0
        ? 0
        : 100 - surplusPct;
    final sortedExpenses = expenseByCategory.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    final categories = {
      for (final item in state.expenseCategories) item.name: item,
    };
    final periodLabel = switch (_period) {
      _ReportPeriod.day => _dateLabel(firstDay),
      _ReportPeriod.month => 'Tháng ${month.month}/${month.year}',
      _ReportPeriod.range => '${_dateLabel(firstDay)} – ${_dateLabel(lastDay)}',
    };
    final monthlyBudgets = _period == _ReportPeriod.month
        ? _collectBudgets(state, month)
        : const <({CategoryItem category, CategoryBudget budget, int spent})>[];
    final tip = _buildReportTip(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      surplus: surplus,
      surplusPct: surplusPct,
      currencyCode: baseCode,
      topExpenseCategory: sortedExpenses.isEmpty
          ? null
          : sortedExpenses.first.key,
      exceededBudgets: monthlyBudgets
          .where((item) => item.spent > state.budgetLimitInBase(item.budget))
          .toList(),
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
              child: const Icon(Icons.bar_chart, color: Colors.white, size: 20),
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
                    'Báo cáo',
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
                    lockService: widget.lockService,
                    notificationService: widget.notificationService,
                  ),
                ),
              );
            },
            icon: Icon(
              Icons.settings_outlined,
              color: AppColors.onSurfaceVariant,
            ),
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _buildPeriodSelector(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Warm Household Note Greeting
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.tertiaryFixed,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.verified,
                            size: 18,
                            color: AppColors.onTertiaryFixed,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tổng kết thu chi',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              Text(
                                'Bạn đã giữ lại được $surplusPct% thu nhập cho gia đình.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Text('🌱', style: TextStyle(fontSize: 22)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Summary Metrics Ledger Card (3 Key Indicators)
                  Container(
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
                                  Icons.account_balance_wallet,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Cân đối thu chi gia đình',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              periodLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            // Metric 1: Income
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.arrow_downward,
                                          size: 13,
                                          color: AppColors.tertiary,
                                        ),
                                        SizedBox(width: 2),
                                        Expanded(
                                          child: Text(
                                            'Tổng thu',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.tertiary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      formatCurrencyAmount(
                                        totalIncome,
                                        baseCode,
                                      ),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.tertiary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$incomeCount khoản',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Metric 2: Expense
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.arrow_upward,
                                          size: 13,
                                          color: AppColors.secondary,
                                        ),
                                        SizedBox(width: 2),
                                        Expanded(
                                          child: Text(
                                            'Tổng chi',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      formatCurrencyAmount(
                                        totalExpense,
                                        baseCode,
                                      ),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$expenseCount khoản',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Metric 3: Surplus
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryFixed.withValues(
                                    alpha: 0.35,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.savings,
                                          size: 13,
                                          color: AppColors.primary,
                                        ),
                                        SizedBox(width: 2),
                                        Expanded(
                                          child: Text(
                                            'Chênh lệch',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      surplusText,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Dư $surplusPct%',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Financial Structure Visual Doughnut Card
                  Container(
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
                                  Icons.donut_large,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Cơ cấu dòng tiền',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Tổng: ${formatCurrencyAmount(totalIncome, baseCode)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            // Donut Chart
                            SizedBox(
                              width: 100,
                              height: 100,
                              child: CustomPaint(
                                painter: DonutChartPainter(
                                  surplusPercentage: surplusPct.toDouble(),
                                  expensePercentage: expensePct.toDouble(),
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$surplusPct%',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      Text(
                                        'Dư tiền',
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Legend & Insights
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 4,
                                    runSpacing: 2,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircleAvatar(
                                            radius: 4,
                                            backgroundColor: AppColors.primary,
                                          ),
                                          SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Tiết kiệm / Dư',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.onSurface,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        surplusText,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 4,
                                    runSpacing: 2,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircleAvatar(
                                            radius: 4,
                                            backgroundColor:
                                                AppColors.secondary,
                                          ),
                                          SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Đã chi tiêu',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.onSurface,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        formatCurrencyAmount(
                                          totalExpense,
                                          baseCode,
                                        ),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Divider(
                                    height: 1,
                                    color: AppColors.surfaceContainer,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Biểu đồ thể hiện tỷ lệ chi và phần dư của kỳ đã chọn.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.35,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (_period == _ReportPeriod.month) ...[
                    MonthlyTrendChart(
                      transactions: state.transactions,
                      transfers: state.transfers,
                      anchorMonth: month,
                      currencyCode: baseCode,
                      convertTxAmount: (tx) => state.convertToBase(
                        tx.amount,
                        state.transactionCurrency(tx),
                      ),
                      convertTransferFee: (tr) => state.convertToBase(
                        tr.fee,
                        state.walletCurrency(tr.fromWalletId),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Spending by Category (Chi theo danh mục)
                  Container(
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
                                  Icons.equalizer,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Chi theo danh mục',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Tổng chi: ${formatCurrencyAmount(totalExpense, baseCode)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (sortedExpenses.isEmpty)
                          const Text('Không có khoản chi trong kỳ.')
                        else
                          for (final entry in sortedExpenses)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _buildCategoryBar(
                                icon:
                                    categories[entry.key]?.icon ??
                                    (entry.key == 'Phí chuyển tiền'
                                        ? Icons.swap_horiz
                                        : Icons.category),
                                name: entry.key,
                                subtitle: categories[entry.key]?.subtitle ?? '',
                                amount: entry.value,
                                currencyCode: baseCode,
                                percentage: entry.value / totalExpense,
                                percentLabel:
                                    '${(entry.value / totalExpense * 100).round()}%',
                                isActive: true,
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (monthlyBudgets.isNotEmpty) ...[
                    _buildBudgetSection(month, monthlyBudgets, baseCode),
                    const SizedBox(height: 12),
                  ],

                  // Dynamic Ledger Insight Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.primaryContainer,
                              child: Icon(
                                Icons.lightbulb,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tip.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tip.body,
                          style: TextStyle(
                            fontSize: 11,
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
          ),
        ],
      ),
    );
  }

  List<({CategoryItem category, CategoryBudget budget, int spent})>
  _collectBudgets(AppState state, DateTime month) {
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

  ({String title, String body}) _buildReportTip({
    required int totalIncome,
    required int totalExpense,
    required int surplus,
    required int surplusPct,
    required String currencyCode,
    required String? topExpenseCategory,
    required List<({CategoryItem category, CategoryBudget budget, int spent})>
    exceededBudgets,
  }) {
    if (exceededBudgets.isNotEmpty) {
      final top = exceededBudgets.first;
      final over = top.spent - widget.state.budgetLimitInBase(top.budget);
      return (
        title: 'Cảnh báo vượt hạn mức',
        body:
            'Danh mục ${top.category.name} đã vượt hạn mức ${formatCurrencyAmount(over, currencyCode)}'
            '${exceededBudgets.length > 1 ? ' (và ${exceededBudgets.length - 1} danh mục khác)' : ''}. '
            'Hãy cân nhắc giảm bớt khoản chi ở nhóm này.',
      );
    }
    if (totalIncome == 0 && totalExpense == 0) {
      return (
        title: 'Chưa có dữ liệu trong kỳ',
        body:
            'Ghi lại các khoản thu và chi trong kỳ này để xem phân tích cơ cấu dòng tiền và phân bổ theo danh mục.',
      );
    }
    if (surplus < 0) {
      return (
        title: 'Cần cân đối lại chi tiêu',
        body:
            'Chi tiêu kỳ này đang vượt thu nhập ${formatCurrencyAmount(surplus.abs(), currencyCode)}'
            '${topExpenseCategory != null ? ', cao nhất ở mục $topExpenseCategory' : ''}. '
            'Hãy rà soát lại các khoản chi lớn.',
      );
    }
    if (totalIncome == 0) {
      return (
        title: 'Theo dõi khoản chi trong kỳ',
        body:
            'Tổng chi kỳ này là ${formatCurrencyAmount(totalExpense, currencyCode)}'
            '${topExpenseCategory != null ? ', tập trung nhiều nhất ở $topExpenseCategory' : ''}.',
      );
    }
    if (surplusPct < 20) {
      return (
        title: 'Biên độ tiết kiệm còn mỏng',
        body:
            'Bạn giữ lại được $surplusPct% thu nhập kỳ này'
            '${topExpenseCategory != null ? ' (chi nhiều nhất cho $topExpenseCategory)' : ''}. '
            'Cân nhắc đặt hạn mức cho các danh mục chi chính.',
      );
    }
    return (
      title: 'Tình hình thu chi tích cực',
      body:
          'Bạn đã giữ lại được $surplusPct% thu nhập (${formatCurrencyAmount(surplus, currencyCode)})'
          '${topExpenseCategory != null ? ', mục chi lớn nhất là $topExpenseCategory' : ''}. '
          'Tiếp tục duy trì nhịp chi tiêu này nhé!',
    );
  }

  Widget _buildBudgetSection(
    DateTime month,
    List<({CategoryItem category, CategoryBudget budget, int spent})> items,
    String currencyCode,
  ) {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.savings_outlined, size: 16, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text(
                    'Ngân sách theo danh mục',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              Text(
                'Tháng ${month.month}/${month.year}',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final entry in items) ...[
            Builder(
              builder: (context) {
                final limitInBase = widget.state.budgetLimitInBase(
                  entry.budget,
                );
                final remaining = limitInBase - entry.spent;
                final exceeded = remaining < 0;
                final progress =
                    (entry.spent / (limitInBase <= 0 ? 1 : limitInBase)).clamp(
                      0.0,
                      1.0,
                    );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            entry.category.icon,
                            size: 16,
                            color: entry.category.iconColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.category.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            exceeded
                                ? 'Vượt ${formatCurrencyAmount(remaining.abs(), currencyCode)}'
                                : 'Còn ${formatCurrencyAmount(remaining, currencyCode)}',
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
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                          backgroundColor: AppColors.surfaceContainer,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            exceeded ? AppColors.error : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Đã chi ${formatCurrencyAmount(entry.spent, currencyCode)} / ${formatCurrencyAmount(limitInBase, currencyCode)}',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickRange() async {
    final selected = await showDateRangePicker(
      context: context,
      locale: const Locale('vi'),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _selectedRange ?? DateTimeRange(start: _day, end: _day),
    );
    if (mounted && selected != null) {
      setState(() => _selectedRange = selected);
    }
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';

  Widget _buildPeriodSelector() {
    final month = _selectedMonth ?? _day;
    final range = _selectedRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_ReportPeriod>(
          segments: const [
            ButtonSegment(value: _ReportPeriod.day, label: Text('Ngày')),
            ButtonSegment(value: _ReportPeriod.month, label: Text('Tháng')),
            ButtonSegment(
              value: _ReportPeriod.range,
              label: Text('Khoảng ngày'),
            ),
          ],
          showSelectedIcon: false,
          selected: {_period},
          onSelectionChanged: (value) => setState(() => _period = value.single),
        ),
        const SizedBox(height: 8),
        if (_period == _ReportPeriod.day)
          DaySelector(
            date: _day,
            onChanged: (date) => setState(() => _selectedDate = date),
          )
        else if (_period == _ReportPeriod.month)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Tháng trước',
                onPressed: () => setState(
                  () => _selectedMonth = DateTime(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Tháng ${month.month}/${month.year}'),
              IconButton(
                tooltip: 'Tháng sau',
                onPressed: () => setState(
                  () => _selectedMonth = DateTime(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          )
        else
          OutlinedButton.icon(
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range),
            label: Text(
              range == null
                  ? 'Chọn khoảng ngày'
                  : '${_dateLabel(range.start)} – ${_dateLabel(range.end)}',
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryBar({
    required IconData icon,
    required String name,
    required String subtitle,
    required int amount,
    required String currencyCode,
    required double percentage,
    required String percentLabel,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isActive ? AppColors.surfaceContainerLow : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.secondaryFixed
                      : AppColors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isActive
                      ? AppColors.secondary
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? AppColors.onSurface
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCurrencyAmount(amount, currencyCode),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isActive
                          ? AppColors.secondary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    percentLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isActive
                          ? AppColors.secondary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 5,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(
                isActive ? AppColors.secondary : AppColors.outlineVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
