import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class MonthlyTrendPoint {
  final DateTime month;
  final int income;
  final int expense;

  const MonthlyTrendPoint({
    required this.month,
    required this.income,
    required this.expense,
  });

  int get net => income - expense;
}

List<MonthlyTrendPoint> buildMonthlyTrend(
  List<TransactionItem> transactions,
  DateTime anchorMonth, {
  List<WalletTransfer> transfers = const [],
  int monthCount = 6,
  int Function(TransactionItem tx)? convertTxAmount,
  int Function(WalletTransfer transfer)? convertTransferFee,
}) {
  final endMonth = DateTime(anchorMonth.year, anchorMonth.month);
  final startMonth = DateTime(endMonth.year, endMonth.month - monthCount + 1);

  final totals = <int, ({int income, int expense})>{};
  for (final tx in transactions) {
    final txMonth = DateTime(tx.dateTime.year, tx.dateTime.month);
    if (txMonth.isBefore(startMonth) || txMonth.isAfter(endMonth)) {
      continue;
    }
    final key = txMonth.year * 12 + txMonth.month;
    final current = totals[key] ?? (income: 0, expense: 0);
    final amount = convertTxAmount != null ? convertTxAmount(tx) : tx.amount;
    totals[key] = tx.isExpense
        ? (income: current.income, expense: current.expense + amount)
        : (income: current.income + amount, expense: current.expense);
  }
  for (final transfer in transfers) {
    if (transfer.fee <= 0) continue;
    final trMonth = DateTime(transfer.dateTime.year, transfer.dateTime.month);
    if (trMonth.isBefore(startMonth) || trMonth.isAfter(endMonth)) {
      continue;
    }
    final key = trMonth.year * 12 + trMonth.month;
    final current = totals[key] ?? (income: 0, expense: 0);
    final fee = convertTransferFee != null
        ? convertTransferFee(transfer)
        : transfer.fee;
    totals[key] = (income: current.income, expense: current.expense + fee);
  }

  return [
    for (int i = 0; i < monthCount; i++)
      () {
        final month = DateTime(startMonth.year, startMonth.month + i);
        final key = month.year * 12 + month.month;
        final entry = totals[key] ?? (income: 0, expense: 0);
        return MonthlyTrendPoint(
          month: month,
          income: entry.income,
          expense: entry.expense,
        );
      }(),
  ];
}

class MonthlyTrendChart extends StatefulWidget {
  final List<TransactionItem> transactions;
  final List<WalletTransfer> transfers;
  final DateTime anchorMonth;
  final String currencyCode;
  final int Function(TransactionItem tx)? convertTxAmount;
  final int Function(WalletTransfer transfer)? convertTransferFee;

  const MonthlyTrendChart({
    super.key,
    required this.transactions,
    this.transfers = const [],
    required this.anchorMonth,
    this.currencyCode = 'VND',
    this.convertTxAmount,
    this.convertTransferFee,
  });

  @override
  State<MonthlyTrendChart> createState() => _MonthlyTrendChartState();
}

class _MonthlyTrendChartState extends State<MonthlyTrendChart> {
  static const double _barMaxHeight = 112;
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant MonthlyTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anchorMonth.year != widget.anchorMonth.year ||
        oldWidget.anchorMonth.month != widget.anchorMonth.month) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = buildMonthlyTrend(
      widget.transactions,
      widget.anchorMonth,
      transfers: widget.transfers,
      convertTxAmount: widget.convertTxAmount,
      convertTransferFee: widget.convertTransferFee,
    );
    final activeIndex = (_selectedIndex ?? (points.length - 1)).clamp(
      0,
      points.length - 1,
    );
    final selected = points[activeIndex];
    final maxValue = points.fold<int>(
      0,
      (peak, item) => math.max(peak, math.max(item.income, item.expense)),
    );

    final netPrefix = selected.net > 0
        ? '+'
        : selected.net < 0
        ? '−'
        : '';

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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart_rounded, size: 17, color: AppColors.primary),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Thu – chi theo tháng',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  _LegendDot(
                    color: AppColors.tertiaryContainer,
                    label: 'Thu',
                  ),
                  _LegendDot(
                    color: AppColors.secondaryContainer,
                    label: 'Chi',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'T${selected.month.month}/${selected.month.year}:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  'Thu +${formatCurrencyAmount(selected.income, widget.currencyCode)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.tertiary,
                  ),
                ),
                Text(
                  'Chi −${formatCurrencyAmount(selected.expense, widget.currencyCode)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
                Text(
                  'Dư $netPrefix${formatCurrencyAmount(selected.net, widget.currencyCode)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected.net < 0
                        ? AppColors.secondary
                        : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (int i = 0; i < points.length; i++)
                Expanded(
                  child: _MonthBarColumn(
                    point: points[i],
                    maxValue: maxValue,
                    maxHeight: _barMaxHeight,
                    isSelected: i == activeIndex,
                    onTap: () => setState(() => _selectedIndex = i),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MonthBarColumn extends StatelessWidget {
  final MonthlyTrendPoint point;
  final int maxValue;
  final double maxHeight;
  final bool isSelected;
  final VoidCallback onTap;

  const _MonthBarColumn({
    required this.point,
    required this.maxValue,
    required this.maxHeight,
    required this.isSelected,
    required this.onTap,
  });

  double _barHeight(int value) {
    if (value <= 0 || maxValue <= 0) return 0;
    return math.max(8.0, (value / maxValue) * maxHeight);
  }

  @override
  Widget build(BuildContext context) {
    final label = 'T${point.month.month}';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _CapsuleTrackBar(
                  height: _barHeight(point.income),
                  maxHeight: maxHeight,
                  color: AppColors.tertiaryContainer,
                ),
                const SizedBox(width: 3),
                _CapsuleTrackBar(
                  height: _barHeight(point.expense),
                  maxHeight: maxHeight,
                  color: AppColors.secondaryContainer,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CapsuleTrackBar extends StatelessWidget {
  final double height;
  final double maxHeight;
  final Color color;

  const _CapsuleTrackBar({
    required this.height,
    required this.maxHeight,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: maxHeight,
      alignment: Alignment.bottomCenter,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(6),
      ),
      child: height > 0
          ? AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 10,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
            )
          : null,
    );
  }
}
