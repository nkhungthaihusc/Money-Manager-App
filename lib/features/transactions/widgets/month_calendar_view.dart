import 'package:flutter/material.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class MonthCalendarView extends StatelessWidget {
  const MonthCalendarView({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.weekStartDay,
    required this.transactions,
    required this.transfers,
    required this.onSelectDate,
    required this.onChangeMonth,
  });

  final DateTime month;
  final DateTime selectedDate;
  final int weekStartDay;
  final List<TransactionItem> transactions;
  final List<WalletTransfer> transfers;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<DateTime> onChangeMonth;

  static String compactAmount(int amount) {
    if (amount >= 1000000) {
      final millions = amount / 1000000;
      return millions == millions.roundToDouble()
          ? '${millions.toInt()}M'
          : '${millions.toStringAsFixed(1)}M';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).round()}k';
    }
    return '$amount';
  }

  List<String> get _weekdayLabels => weekStartDay == DateTime.sunday
      ? const ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7']
      : const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final leadingBlanks = (firstOfMonth.weekday - weekStartDay + 7) % 7;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final today = DateUtils.dateOnly(DateTime.now());

    final dailyTotals = <int, ({int income, int expense})>{};
    for (final tx in transactions) {
      if (tx.dateTime.year != month.year || tx.dateTime.month != month.month) {
        continue;
      }
      final day = tx.dateTime.day;
      final prev = dailyTotals[day] ?? (income: 0, expense: 0);
      dailyTotals[day] = (
        income: prev.income + (tx.isExpense ? 0 : tx.amount),
        expense: prev.expense + (tx.isExpense ? tx.amount : 0),
      );
    }
    for (final tr in transfers) {
      if (tr.fee <= 0 ||
          tr.dateTime.year != month.year ||
          tr.dateTime.month != month.month) {
        continue;
      }
      final day = tr.dateTime.day;
      final prev = dailyTotals[day] ?? (income: 0, expense: 0);
      dailyTotals[day] = (income: prev.income, expense: prev.expense + tr.fee);
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () =>
                    onChangeMonth(DateTime(month.year, month.month - 1)),
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Tháng trước',
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  'Tháng ${month.month}/${month.year}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              IconButton(
                onPressed: () =>
                    onChangeMonth(DateTime(month.year, month.month + 1)),
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Tháng sau',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final label in _weekdayLabels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var row = 0; row < totalCells ~/ 7; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _buildCell(
                        cellIndex: row * 7 + col,
                        leadingBlanks: leadingBlanks,
                        daysInMonth: daysInMonth,
                        today: today,
                        dailyTotals: dailyTotals,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCell({
    required int cellIndex,
    required int leadingBlanks,
    required int daysInMonth,
    required DateTime today,
    required Map<int, ({int income, int expense})> dailyTotals,
  }) {
    final dayNumber = cellIndex - leadingBlanks + 1;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 48);
    }

    final date = DateTime(month.year, month.month, dayNumber);
    final isSelected = DateUtils.isSameDay(date, selectedDate);
    final isToday = DateUtils.isSameDay(date, today);
    final summary = dailyTotals[dayNumber];
    final hasIncome = (summary?.income ?? 0) > 0;
    final hasExpense = (summary?.expense ?? 0) > 0;

    return InkWell(
      onTap: () => onSelectDate(date),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.14)
              : isToday
              ? AppColors.surfaceContainerLow
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 1.5)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$dayNumber',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected || isToday
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.onSurface,
              ),
            ),
            if (hasIncome)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '+${compactAmount(summary!.income)}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tertiary,
                  ),
                ),
              ),
            if (hasExpense)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '-${compactAmount(summary!.expense)}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
