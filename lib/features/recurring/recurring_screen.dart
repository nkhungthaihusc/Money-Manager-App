import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/recurring/models/recurring_item.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

class RecurringScreen extends StatelessWidget {
  final AppState state;

  const RecurringScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final now = DateTime.now();
        final all = state.recurringItems;
        final due = all.where((item) => item.isDueOn(now)).toList();
        final upcoming = all.where((item) => !item.isDueOn(now)).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Khoản định kỳ'),
            actions: [
              TextButton.icon(
                onPressed: () => _showFormDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Thêm'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Cần xác nhận: ${due.length}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: due.isEmpty
                            ? AppColors.primary
                            : AppColors.secondary,
                      ),
                    ),
                    Text(
                      'Sắp tới: ${upcoming.length}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (all.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_repeat_outlined,
                        size: 38,
                        color: AppColors.outline,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Chưa có khoản thu/chi định kỳ nào.\nThêm tiền nhà, tiền điện, học phí hoặc lương để xác nhận mỗi kỳ.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _showFormDialog(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Thêm khoản định kỳ'),
                      ),
                    ],
                  ),
                ),
              if (due.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Đến hạn xác nhận',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                for (final item in due)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RecurringCard(
                      state: state,
                      item: item,
                      isDue: true,
                      onEdit: () => _showFormDialog(context, existing: item),
                      onConfirmExact: () => _confirmExact(context, item),
                      onConfirmEdited: () => _showConfirmDialog(context, item),
                      onSkip: () => _skipCycle(context, item),
                      onLink: () => _showLinkDialog(context, item),
                    ),
                  ),
              ],
              if (upcoming.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.only(top: due.isEmpty ? 0 : 6, bottom: 8),
                  child: Text(
                    'Lịch định kỳ sắp tới',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                for (final item in upcoming)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RecurringCard(
                      state: state,
                      item: item,
                      isDue: false,
                      onEdit: () => _showFormDialog(context, existing: item),
                      onConfirmExact: () => _confirmExact(context, item),
                      onConfirmEdited: () => _showConfirmDialog(context, item),
                      onSkip: () => _skipCycle(context, item),
                      onLink: () => _showLinkDialog(context, item),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showFormDialog(
    BuildContext context, {
    RecurringItem? existing,
  }) => showDialog<void>(
    context: context,
    builder: (ctx) => _RecurringFormDialog(state: state, existing: existing),
  );

  Future<void> _showConfirmDialog(BuildContext context, RecurringItem item) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => _ConfirmRecurringDialog(state: state, item: item),
      );

  Future<void> _showLinkDialog(BuildContext context, RecurringItem item) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => _LinkTransactionDialog(state: state, item: item),
      );

  Future<void> _confirmExact(BuildContext context, RecurringItem item) async {
    await state.confirmRecurring(item.id);
    if (context.mounted) {
      TopNoticeHost.show(context, 'Đã xác nhận "${item.title}"!');
    }
  }

  Future<void> _skipCycle(BuildContext context, RecurringItem item) async {
    await state.skipRecurring(item.id);
    if (context.mounted) {
      TopNoticeHost.show(context, 'Đã bỏ qua kỳ hiện tại của "${item.title}".');
    }
  }
}

class _RecurringCard extends StatelessWidget {
  final AppState state;
  final RecurringItem item;
  final bool isDue;
  final VoidCallback onEdit;
  final VoidCallback onConfirmExact;
  final VoidCallback onConfirmEdited;
  final VoidCallback onSkip;
  final VoidCallback onLink;

  const _RecurringCard({
    required this.state,
    required this.item,
    required this.isDue,
    required this.onEdit,
    required this.onConfirmExact,
    required this.onConfirmEdited,
    required this.onSkip,
    required this.onLink,
  });

  @override
  Widget build(BuildContext context) {
    final accent = item.isExpense ? AppColors.secondary : AppColors.tertiary;
    final walletName = state.walletById(item.walletId)?.name ?? 'Ví chính';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: isDue
            ? Border.all(
                color: AppColors.secondary.withValues(alpha: 0.35),
                width: 1,
              )
            : null,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.frequency.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onEdit,
                    tooltip: 'Chỉnh sửa',
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    onPressed: () => state.deleteRecurring(item.id),
                    tooltip: 'Xóa',
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.outline,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Builder(
                builder: (context) {
                  final nativeCode = state.walletCurrency(item.walletId);
                  final baseCode = state.baseCurrencyCode;
                  final isForeign = nativeCode != baseCode;
                  final shown = isForeign
                      ? state.convertToBase(item.expectedAmount, nativeCode)
                      : item.expectedAmount;
                  return Text(
                    '${item.isExpense ? '-' : '+'}${formatCurrencyAmount(shown, baseCode)}${isForeign ? ' (${formatCurrencyAmount(item.expectedAmount, nativeCode)})' : ''}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  );
                },
              ),
              Text(
                'Kỳ tới: ${_formatDate(item.nextDueDate)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isDue ? FontWeight.w700 : FontWeight.w500,
                  color: isDue ? AppColors.secondary : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.category} • $walletName • ${item.paymentMethod}',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          if (item.note != null && item.note!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.note!,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton(
                onPressed: onConfirmExact,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Xác nhận'),
              ),
              OutlinedButton(
                onPressed: onConfirmEdited,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Sửa số thực'),
              ),
              TextButton(
                onPressed: onLink,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Liên kết giao dịch'),
              ),
              TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.onSurfaceVariant,
                ),
                child: const Text('Bỏ qua kỳ'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecurringFormDialog extends StatefulWidget {
  final AppState state;
  final RecurringItem? existing;

  const _RecurringFormDialog({required this.state, this.existing});

  @override
  State<_RecurringFormDialog> createState() => _RecurringFormDialogState();
}

class _RecurringFormDialogState extends State<_RecurringFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late String _walletId =
      widget.state.walletById(widget.existing?.walletId)?.id ??
      widget.state.defaultWallet.id;
  late final TextEditingController _amountController = TextEditingController(
    text: widget.existing == null
        ? ''
        : formatCurrencyInput(
            widget.existing!.expectedAmount,
            widget.state.walletCurrency(_walletId),
          ),
  );
  late final TextEditingController _noteController = TextEditingController(
    text: widget.existing?.note ?? '',
  );
  late bool _isExpense = widget.existing?.isExpense ?? true;
  late RecurringFrequency _frequency =
      widget.existing?.frequency ?? RecurringFrequency.monthly;
  late String _paymentMethod =
      widget.existing?.paymentMethod ??
      TransactionItem.defaultPaymentMethods.first;
  late DateTime _nextDueDate = widget.existing?.nextDueDate ?? DateTime.now();
  late String _categoryName =
      widget.existing?.category ??
      widget.state.expenseCategories.first.name;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<CategoryItem> get _availableCategories => _isExpense
      ? widget.state.expenseCategories
      : widget.state.incomeCategories;

  void _toggleType(bool isExpense) {
    if (_isExpense == isExpense) return;
    setState(() {
      _isExpense = isExpense;
      final list = isExpense
          ? widget.state.expenseCategories
          : widget.state.incomeCategories;
      _categoryName = list.first.name;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _nextDueDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _availableCategories;
    if (!categories.any((c) => c.name == _categoryName)) {
      _categoryName = categories.first.name;
    }
    final currencyCode = widget.state.walletCurrency(_walletId);
    final currency = CurrencyRegistry.byCode(currencyCode);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.existing == null ? 'Thêm khoản định kỳ' : 'Sửa khoản định kỳ',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Chi tiêu'),
                    selected: _isExpense,
                    onSelected: (_) => _toggleType(true),
                  ),
                  ChoiceChip(
                    label: const Text('Thu nhập'),
                    selected: !_isExpense,
                    onSelected: (_) => _toggleType(false),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Tên khoản định kỳ',
                  hintText: 'Ví dụ: Tiền nhà, Lương, Tiền điện',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Nhập tên khoản định kỳ.' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.decimalDigits > 0,
                ),
                inputFormatters: [
                  CurrencyAmountInputFormatter(
                    decimalDigits: currency.decimalDigits,
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Số tiền dự kiến (${currency.symbol})',
                  border: const OutlineInputBorder(),
                  suffixText: currency.symbol,
                ),
                validator: (v) {
                  final n = parseCurrencyMinorUnits(v ?? '', currencyCode);
                  return (n ?? 0) <= 0 ? 'Nhập số tiền lớn hơn 0.' : null;
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Chu kỳ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final freq in RecurringFrequency.values)
                    ChoiceChip(
                      label: Text(freq.label),
                      selected: _frequency == freq,
                      onSelected: (_) => setState(() => _frequency = freq),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text('Ngày đến hạn: ${_formatDate(_nextDueDate)}'),
              ),
              const SizedBox(height: 10),
              Text(
                'Danh mục',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final cat in categories)
                    ChoiceChip(
                      label: Text(cat.name),
                      selected: _categoryName == cat.name,
                      onSelected: (_) =>
                          setState(() => _categoryName = cat.name),
                    ),
                ],
              ),
              if (widget.state.wallets.length > 1) ...[
                const SizedBox(height: 10),
                Text(
                  'Ví thường dùng',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final w in widget.state.wallets)
                      ChoiceChip(
                        label: Text('${w.name} (${w.currencyCode})'),
                        selected: _walletId == w.id,
                        onSelected: (_) => setState(() {
                          if (CurrencyRegistry.byCode(w.currencyCode)
                                  .decimalDigits !=
                              currency.decimalDigits) {
                            _amountController.clear();
                          }
                          _walletId = w.id;
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                'Hình thức',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final method in TransactionItem.defaultPaymentMethods)
                    ChoiceChip(
                      label: Text(method),
                      selected: _paymentMethod == method,
                      onSelected: (_) =>
                          setState(() => _paymentMethod = method),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final amount = parseCurrencyMinorUnits(
              _amountController.text,
              currencyCode,
            )!;
            final selectedCategory = categories.firstWhere(
              (c) => c.name == _categoryName,
              orElse: () => categories.first,
            );
            final noteText = _noteController.text.trim();
            final record = RecurringItem(
              id:
                  widget.existing?.id ??
                  'rec_cfg_${DateTime.now().microsecondsSinceEpoch}',
              title: _titleController.text.trim(),
              expectedAmount: amount,
              isExpense: _isExpense,
              category: selectedCategory.name,
              categoryId: selectedCategory.id,
              walletId: _walletId,
              paymentMethod: _paymentMethod,
              frequency: _frequency,
              nextDueDate: _nextDueDate,
              note: noteText.isEmpty ? null : noteText,
            );
            if (widget.existing == null) {
              await widget.state.addRecurring(record);
            } else {
              await widget.state.updateRecurring(record);
            }
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

class _ConfirmRecurringDialog extends StatefulWidget {
  final AppState state;
  final RecurringItem item;

  const _ConfirmRecurringDialog({required this.state, required this.item});

  @override
  State<_ConfirmRecurringDialog> createState() =>
      _ConfirmRecurringDialogState();
}

class _ConfirmRecurringDialogState extends State<_ConfirmRecurringDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _walletId =
      widget.state.walletById(widget.item.walletId)?.id ??
      widget.state.defaultWallet.id;
  late final TextEditingController _amountController = TextEditingController(
    text: formatCurrencyInput(
      widget.item.expectedAmount,
      widget.state.walletCurrency(_walletId),
    ),
  );
  DateTime _txDate = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _txDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _txDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = widget.state.walletCurrency(_walletId);
    final currency = CurrencyRegistry.byCode(currencyCode);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Xác nhận "${widget.item.title}"'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.decimalDigits > 0,
                ),
                inputFormatters: [
                  CurrencyAmountInputFormatter(
                    decimalDigits: currency.decimalDigits,
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Số tiền thực tế (${currency.symbol})',
                  border: const OutlineInputBorder(),
                  suffixText: currency.symbol,
                ),
                validator: (v) {
                  final n = parseCurrencyMinorUnits(v ?? '', currencyCode);
                  return (n ?? 0) <= 0 ? 'Nhập số tiền lớn hơn 0.' : null;
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text('Ngày ghi nhận: ${_formatDate(_txDate)}'),
              ),
              if (widget.state.wallets.length > 1) ...[
                const SizedBox(height: 10),
                Text(
                  'Ví thực hiện',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final w in widget.state.wallets)
                      ChoiceChip(
                        label: Text('${w.name} (${w.currencyCode})'),
                        selected: _walletId == w.id,
                        onSelected: (_) => setState(() {
                          if (CurrencyRegistry.byCode(w.currencyCode)
                                  .decimalDigits !=
                              currency.decimalDigits) {
                            _amountController.clear();
                          }
                          _walletId = w.id;
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final amount = parseCurrencyMinorUnits(
              _amountController.text,
              currencyCode,
            )!;
            await widget.state.confirmRecurring(
              widget.item.id,
              actualAmount: amount,
              walletId: _walletId,
              dateTime: _txDate,
            );
            if (context.mounted) {
              Navigator.of(context).pop();
              TopNoticeHost.show(
                context,
                'Đã ghi nhận "${widget.item.title}" ${formatCurrencyAmount(amount, currencyCode)}!',
              );
            }
          },
          child: const Text('Xác nhận'),
        ),
      ],
    );
  }
}

class _LinkTransactionDialog extends StatelessWidget {
  final AppState state;
  final RecurringItem item;

  const _LinkTransactionDialog({required this.state, required this.item});

  @override
  Widget build(BuildContext context) {
    final candidates = state.transactions
        .where((tx) => tx.isExpense == item.isExpense)
        .take(20)
        .toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Liên kết giao dịch cho "${item.title}"'),
      content: candidates.isEmpty
          ? const Text(
              'Chưa có giao dịch phù hợp để liên kết. Bạn có thể bấm "Xác nhận" để tự tạo giao dịch mới hoặc "Bỏ qua kỳ".',
              style: TextStyle(fontSize: 13),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Chọn giao dịch bạn đã nhập trước đó để đánh dấu xong kỳ này (không tạo trùng giao dịch):',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final tx in candidates)
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        await state.linkRecurringTransaction(item.id, tx.id);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          TopNoticeHost.show(
                            context,
                            'Đã liên kết kỳ này với "${tx.title}"!',
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 2,
                              children: [
                                Text(
                                  tx.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Builder(
                                  builder: (context) {
                                    final nativeCode = state.transactionCurrency(
                                      tx,
                                    );
                                    final baseCode = state.baseCurrencyCode;
                                    final shown = nativeCode == baseCode
                                        ? tx.amount
                                        : state.convertToBase(
                                            tx.amount,
                                            nativeCode,
                                          );
                                    return Text(
                                      '${tx.isExpense ? '-' : '+'}${formatCurrencyAmount(shown, baseCode)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: tx.isExpense
                                            ? AppColors.secondary
                                            : AppColors.tertiary,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatDate(tx.dateTime)} • ${tx.category}',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}
