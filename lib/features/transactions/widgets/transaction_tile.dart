import 'package:flutter/material.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class TransactionTile extends StatelessWidget {
  final TransactionItem transaction;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
  });

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'ăn uống':
        return Icons.shopping_basket;
      case 'đi lại':
        return Icons.directions_bus;
      case 'mua sắm':
        return Icons.shopping_bag;
      case 'hóa đơn':
        return Icons.bolt;
      case 'nhà cửa':
        return Icons.home;
      case 'thu nhập thêm':
        return Icons.account_balance_wallet;
      case 'lương':
        return Icons.payments;
      case 'tiền thưởng':
        return Icons.hotel_class;
      default:
        return transaction.isExpense ? Icons.local_mall : Icons.account_balance_wallet;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.isExpense;
    final amountColor = isExpense ? AppColors.secondary : AppColors.tertiary;
    final iconBgColor = isExpense
        ? AppColors.secondaryFixed.withValues(alpha: 0.6)
        : AppColors.tertiaryFixed.withValues(alpha: 0.6);
    final iconColor = isExpense ? AppColors.secondary : AppColors.tertiary;

    // Time formatting: e.g. 08:30 or Hôm nay, 08:30
    final hour = transaction.dateTime.hour.toString().padLeft(2, '0');
    final minute = transaction.dateTime.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute';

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
                _getCategoryIcon(transaction.category),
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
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
                    '${transaction.paymentMethod} • $timeStr',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Amount & Currency
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${transaction.isExpense ? '−' : '+'}${formatVnd(transaction.amount)} ₫',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  transaction.paymentMethod,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
