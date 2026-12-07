import 'package:flutter/material.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class EditTransactionSheet extends StatefulWidget {
  final TransactionItem transaction;
  final Future<void> Function(TransactionItem) onSave;
  final Future<Future<void> Function()?> Function() onDelete;

  const EditTransactionSheet({
    super.key,
    required this.transaction,
    required this.onSave,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required TransactionItem transaction,
    required Future<void> Function(TransactionItem) onSave,
    required Future<Future<void> Function()?> Function() onDelete,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EditTransactionSheet(
        transaction: transaction,
        onSave: onSave,
        onDelete: onDelete,
      ),
    );
  }

  @override
  State<EditTransactionSheet> createState() => _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<EditTransactionSheet> {
  static final _amountPattern = RegExp(
    r'^(?:[0-9]+|[0-9]{1,3}(?:\.[0-9]{3})+)$',
  );
  bool _isWriting = false;
  String? _amountError;

  void _save() {
    final input = _amountInput.text.trim();
    final amount = _amountPattern.hasMatch(input)
        ? int.tryParse(input.replaceAll('.', ''))
        : null;
    if (amount == null || amount <= 0) {
      setState(() => _amountError = 'Nhập số tiền nguyên lớn hơn 0.');
      return;
    }

    final title = _titleController.text.trim();
    final updated = widget.transaction.copyWith(
      amount: amount,
      title: title.isEmpty ? widget.transaction.title : title,
      paymentMethod: _selectedPaymentMethod,
      note: _noteController.text.trim(),
    );
    _submit(() => widget.onSave(updated));
  }

  Future<void> _submit(Future<void> Function() action) async {
    if (_isWriting) return;
    setState(() => _isWriting = true);
    try {
      await action();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isWriting = false);
      TopNoticeHost.show(
        context,
        'Không thể cập nhật giao dịch. Vui lòng thử lại.',
        isError: true,
      );
    }
  }

  Future<void> _delete() => _submit(() async {
    final undo = await widget.onDelete();
    if (!mounted || undo == null) return;
    TopNoticeHost.show(
      context,
      'Đã xóa giao dịch.',
      actionLabel: 'Hoàn tác',
      onAction: undo,
    );
  });

  TextEditingController? _amountController;
  TextEditingController get _amountInput => _amountController ??=
      TextEditingController(text: formatVnd(widget.transaction.amount));
  late TextEditingController _titleController;
  late final _paymentMethodController = TextEditingController(
    text: widget.transaction.paymentMethod,
  );
  late TextEditingController _noteController;
  late String _selectedPaymentMethod;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.transaction.title);
    _noteController = TextEditingController(
      text: widget.transaction.note ?? '',
    );
    _selectedPaymentMethod = widget.transaction.paymentMethod;
  }

  @override
  void dispose() {
    _amountController?.dispose();
    _titleController.dispose();
    _paymentMethodController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.transaction;
    final isExpense = t.isExpense;
    final color = isExpense ? AppColors.secondary : AppColors.tertiary;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sheet Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.edit_note, color: AppColors.primary, size: 24),
                      SizedBox(width: 8),
                      Text(
                        'Chi tiết giao dịch',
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
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Amount Input
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _amountInput,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [VndThousandsInputFormatter()],
                      enabled: !_isWriting,
                      onChanged: (_) {
                        if (_amountError != null) {
                          setState(() => _amountError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Số tiền giao dịch',
                        prefixText: isExpense ? '− ' : '+ ',
                        suffixText: '₫',
                        errorText: _amountError,
                        border: const OutlineInputBorder(),
                      ),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${t.category} • $_selectedPaymentMethod',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Title Input
              const Text(
                'Tên khoản thu chi',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Nhập tên khoản...',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Payment Method Picker
              const Text(
                'Phương thức thanh toán',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final method in {
                    ...TransactionItem.defaultPaymentMethods,
                    t.paymentMethod,
                  })
                    ChoiceChip(
                      label: Text(method),
                      selected: _selectedPaymentMethod == method,
                      onSelected: _isWriting
                          ? null
                          : (_) =>
                                setState(() => _selectedPaymentMethod = method),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Note Input
              const Text(
                'Ghi chú',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Thêm ghi chú...',
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Action Buttons
              Row(
                children: [
                  // Delete Button
                  ElevatedButton.icon(
                    onPressed: _isWriting ? null : _delete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    label: const Text('Xóa'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.errorContainer,
                      foregroundColor: AppColors.error,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Save Button
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isWriting ? null : _save,
                      icon: const Icon(Icons.check, size: 20),
                      label: const Text('Lưu thay đổi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
