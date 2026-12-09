import 'package:flutter/material.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class TransactionTile extends StatelessWidget {
  final TransactionItem transaction;
  final VoidCallback? onTap;
  final bool showDate;
  final IconData? categoryIcon;
  final String? walletName;
  final String currencyCode;
  final int? displayAmount;
  final String? displayCurrencyCode;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showDate = false,
    this.categoryIcon,
    this.walletName,
    this.currencyCode = 'VND',
    this.displayAmount,
    this.displayCurrencyCode,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.isExpense;
    final resolvedIcon =
        categoryIcon ??
        CategoryItem.iconFor(transaction.category, isExpense: isExpense);
    final amountColor = isExpense ? AppColors.secondary : AppColors.tertiary;
    final iconBgColor = isExpense
        ? AppColors.secondaryFixed.withValues(alpha: 0.6)
        : AppColors.tertiaryFixed.withValues(alpha: 0.6);
    final iconColor = isExpense ? AppColors.secondary : AppColors.tertiary;

    final hour = transaction.dateTime.hour.toString().padLeft(2, '0');
    final minute = transaction.dateTime.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute';
    final dateStr =
        '${transaction.dateTime.day}/${transaction.dateTime.month}/${transaction.dateTime.year}';
    final dateTimeLabel = showDate ? '$dateStr • $timeStr' : timeStr;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // Category Icon Circle
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                resolvedIcon,
                color: iconColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            // Title & Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        transaction.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isExpense
                              ? AppColors.surfaceContainerHigh
                              : AppColors.tertiaryFixed.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          transaction.category,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: isExpense ? AppColors.onSurfaceVariant : AppColors.tertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (walletName != null && walletName!.isNotEmpty)
                        walletName!,
                      if (transaction.paymentMethod.isNotEmpty)
                        transaction.paymentMethod,
                      dateTimeLabel,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Amount & Currency
            Builder(
              builder: (context) {
                final shownCode = displayCurrencyCode ?? currencyCode;
                final shownAmount = displayAmount ?? transaction.amount;
                final showOriginal =
                    displayCurrencyCode != null &&
                    displayCurrencyCode != currencyCode;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${transaction.isExpense ? '−' : '+'}${formatCurrencyAmount(shownAmount, shownCode)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: amountColor,
                      ),
                    ),
                    if (showOriginal)
                      Text(
                        formatCurrencyAmount(transaction.amount, currencyCode),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
