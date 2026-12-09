import 'package:flutter/material.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class BalanceEditDialog extends StatefulWidget {
  final int currentBalance;
  final String currencyCode;
  final Future<void> Function(int) onSave;

  const BalanceEditDialog({
    super.key,
    required this.currentBalance,
    this.currencyCode = 'VND',
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required int currentBalance,
    String currencyCode = 'VND',
    required Future<void> Function(int) onSave,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => BalanceEditDialog(
        currentBalance: currentBalance,
        currencyCode: currencyCode,
        onSave: onSave,
      ),
    );
  }

  @override
  State<BalanceEditDialog> createState() => _BalanceEditDialogState();
}

class _BalanceEditDialogState extends State<BalanceEditDialog> {
  bool _isSaving = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentBalance < 0
          ? '-${formatCurrencyInput(widget.currentBalance.abs(), widget.currencyCode)}'
          : formatCurrencyInput(widget.currentBalance, widget.currencyCode),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final amount = parseCurrencyMinorUnits(
      _controller.text,
      widget.currencyCode,
      allowNegative: true,
    );
    if (amount == null) {
      TopNoticeHost.show(context, 'Vui lòng nhập số dư hợp lệ.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.onSave(amount);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      TopNoticeHost.show(context, 'Không thể lưu số dư. Vui lòng thử lại.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: AppColors.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.savings, color: AppColors.primary, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Sửa số dư ban đầu',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Số tiền khả dụng ban đầu (${CurrencyRegistry.byCode(widget.currencyCode).symbol})',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      keyboardType: TextInputType.numberWithOptions(
                        signed: true,
                        decimal:
                            CurrencyRegistry.byCode(widget.currencyCode)
                                .decimalDigits >
                            0,
                      ),
                      inputFormatters: [
                        CurrencyAmountInputFormatter(
                          decimalDigits:
                              CurrencyRegistry.byCode(widget.currencyCode)
                                  .decimalDigits,
                          allowNegative: true,
                        ),
                      ],
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Nhập số tiền...',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    CurrencyRegistry.byCode(widget.currencyCode).symbol,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Hủy',
                      style: TextStyle(color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Lưu thay đổi'),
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
