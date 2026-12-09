import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class CategoryBudgetsScreen extends StatefulWidget {
  const CategoryBudgetsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CategoryBudgetsScreen> createState() => _CategoryBudgetsScreenState();
}

class _CategoryBudgetsScreenState extends State<CategoryBudgetsScreen> {
  DateTime? _month;
  DateTime get _activeMonth => _month ?? DateTime.now();
  bool _busy = false;

  Future<void> _edit(CategoryItem category, {required bool recurring}) async {
    if (_busy) return;
    final month = DateTime(_activeMonth.year, _activeMonth.month);
    final existing = widget.state.budgetFor(
      category.id,
      month,
      recurring: recurring,
    );
    final result = await showDialog<int>(
      context: context,
      builder: (context) => _BudgetDialog(
        category: category.name,
        period: recurring
            ? 'Lặp mỗi tháng'
            : 'Tháng ${month.month}/${month.year}',
        currencyCode: widget.state.baseCurrencyCode,
        initialLimitInBase: existing == null
            ? null
            : widget.state.budgetLimitInBase(existing),
        existing: existing,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    try {
      if (result == 0 && existing != null) {
        await widget.state.deleteBudget(existing);
      } else {
        await widget.state.saveBudget(
          CategoryBudget(
            categoryId: category.id,
            limit: result,
            month: recurring ? null : month,
            currencyCode: widget.state.baseCurrencyCode,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        TopNoticeHost.show(
          context,
          'Không thể cập nhật ngân sách.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _moveMonth(int offset) => setState(
    () => _month = DateTime(_activeMonth.year, _activeMonth.month + offset),
  );

  @override
  Widget build(BuildContext context) {
    final month = _activeMonth;
    final state = widget.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Ngân sách theo danh mục')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) => Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Tháng trước',
                  onPressed: () => _moveMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Tháng ${month.month}/${month.year}'),
                IconButton(
                  tooltip: 'Tháng sau',
                  onPressed: () => _moveMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  const Text(
                    'Hạn mức riêng của tháng được ưu tiên. Ngân sách lặp áp dụng tự động mỗi tháng.',
                  ),
                  const SizedBox(height: 8),
                  for (final category in state.expenseCategories)
                    _categoryCard(category, month),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryCard(CategoryItem category, DateTime month) {
    final budget = widget.state.effectiveBudget(category.id, month);
    final spent = widget.state.spentForCategory(category.name, month);
    final limitInBase = budget == null
        ? 0
        : widget.state.budgetLimitInBase(budget);
    final remaining = budget == null ? 0 : limitInBase - spent;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(category.icon, size: 20, color: category.iconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Đã chi ${formatCurrencyAmount(spent, widget.state.baseCurrencyCode)}',
            ),
            if (budget == null)
              const Text('Chưa đặt hạn mức')
            else ...[
              Text(
                'Hạn mức ${formatCurrencyAmount(limitInBase, widget.state.baseCurrencyCode)} · ${budget.month == null ? 'Lặp mỗi tháng' : 'Riêng tháng này'}',
              ),
              Text(
                remaining < 0
                    ? 'Vượt ${formatCurrencyAmount(remaining, widget.state.baseCurrencyCode)}'
                    : 'Còn ${formatCurrencyAmount(remaining, widget.state.baseCurrencyCode)}',
              ),
              LinearProgressIndicator(
                value: (spent / (limitInBase <= 0 ? 1 : limitInBase)).clamp(
                  0.0,
                  1.0,
                ),
              ),
            ],
            Wrap(
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _edit(category, recurring: false),
                  child: const Text('Riêng tháng này'),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _edit(category, recurring: true),
                  child: const Text('Lặp mỗi tháng'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({
    required this.category,
    required this.period,
    this.currencyCode = 'VND',
    this.initialLimitInBase,
    this.existing,
  });

  final String category;
  final String period;
  final String currencyCode;
  final int? initialLimitInBase;
  final CategoryBudget? existing;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _form = GlobalKey<FormState>();
  int? _amount;

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final currency = CurrencyRegistry.byCode(widget.currencyCode);
    final prefill = widget.initialLimitInBase ?? existing?.limit;
    return AlertDialog(
      title: Text(widget.category),
      content: Form(
        key: _form,
        child: TextFormField(
          autofocus: true,
          initialValue: prefill == null
              ? ''
              : formatCurrencyInput(prefill, widget.currencyCode),
          keyboardType: TextInputType.numberWithOptions(
            decimal: currency.decimalDigits > 0,
          ),
          inputFormatters: [
            CurrencyAmountInputFormatter(
              decimalDigits: currency.decimalDigits,
            ),
          ],
          decoration: InputDecoration(
            labelText: 'Hạn mức (${currency.code})',
            suffixText: currency.symbol,
            helperText: widget.period,
          ),
          validator: (value) {
            _amount = parseCurrencyMinorUnits(value ?? '', widget.currencyCode);
            return (_amount ?? 0) <= 0 ? 'Nhập số tiền lớn hơn 0.' : null;
          },
        ),
      ),
      actions: [
        if (existing != null)
          TextButton(
            onPressed: () => Navigator.pop(context, 0),
            child: const Text('Xóa hạn mức'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) Navigator.pop(context, _amount);
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
