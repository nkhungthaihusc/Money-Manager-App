import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/debts/models/debt_record.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class DebtsScreen extends StatefulWidget {
  final AppState state;

  const DebtsScreen({super.key, required this.state});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  String _filter = 'active'; // active, settled, all

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final allDebts = widget.state.debts;
        final visible = switch (_filter) {
          'active' => allDebts.where((d) => !d.isSettled).toList(),
          'settled' => allDebts.where((d) => d.isSettled).toList(),
          _ => allDebts,
        };

        return Scaffold(
          appBar: AppBar(
            title: const Text('Quản lý công nợ'),
            actions: [
              TextButton.icon(
                onPressed: () => _showAddDebtDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Thêm'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SummaryBox(
                      label: 'Cho vay (còn thu)',
                      amount: widget.state.totalReceivable,
                      currencyCode: widget.state.baseCurrencyCode,
                      color: AppColors.tertiary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryBox(
                      label: 'Đi vay (còn trả)',
                      amount: widget.state.totalPayable,
                      currencyCode: widget.state.baseCurrencyCode,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Đang theo dõi'),
                    selected: _filter == 'active',
                    onSelected: (_) => setState(() => _filter = 'active'),
                  ),
                  ChoiceChip(
                    label: const Text('Đã tất toán'),
                    selected: _filter == 'settled',
                    onSelected: (_) => setState(() => _filter = 'settled'),
                  ),
                  ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: _filter == 'all',
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.handshake_outlined,
                        size: 38,
                        color: AppColors.outline,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Chưa có khoản công nợ nào trong mục này',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              else
                for (final debt in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _DebtCard(
                      state: widget.state,
                      debt: debt,
                      onAddPayment: () => _showPaymentDialog(context, debt),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAddDebtDialog(BuildContext context) => showDialog<void>(
    context: context,
    builder: (ctx) => _AddDebtDialog(state: widget.state),
  );

  Future<void> _showPaymentDialog(BuildContext context, DebtRecord debt) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => _DebtPaymentDialog(state: widget.state, debt: debt),
      );
}

class _AddDebtDialog extends StatefulWidget {
  final AppState state;

  const _AddDebtDialog({required this.state});

  @override
  State<_AddDebtDialog> createState() => _AddDebtDialogState();
}

class _AddDebtDialogState extends State<_AddDebtDialog> {
  final _formKey = GlobalKey<FormState>();
  final _counterpartyController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DebtDirection _direction = DebtDirection.lend;
  late String _walletId = widget.state.defaultWallet.id;
  bool _affectsWallet = true;

  @override
  void dispose() {
    _counterpartyController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = widget.state.walletCurrency(_walletId);
    final currency = CurrencyRegistry.byCode(currencyCode);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Thêm khoản công nợ'),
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
                  for (final dir in DebtDirection.values)
                    ChoiceChip(
                      label: Text(dir.label),
                      selected: _direction == dir,
                      onSelected: (_) => setState(() => _direction = dir),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _counterpartyController,
                decoration: const InputDecoration(
                  labelText: 'Đối tác',
                  hintText: 'Ví dụ: An',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Nhập tên đối tác.' : null,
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
                  labelText: 'Số tiền (${currency.symbol})',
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
                'Ví liên quan',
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
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Cập nhật số dư ví',
                  style: TextStyle(fontSize: 13),
                ),
                value: _affectsWallet,
                onChanged: (val) => setState(() => _affectsWallet = val),
              ),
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
            await widget.state.addDebt(
              DebtRecord(
                id: 'debt_${DateTime.now().microsecondsSinceEpoch}',
                counterparty: _counterpartyController.text.trim(),
                direction: _direction,
                totalAmount: amount,
                walletId: _walletId,
                dateTime: DateTime.now(),
                note: _noteController.text.trim(),
                affectsWallet: _affectsWallet,
              ),
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

class _DebtPaymentDialog extends StatefulWidget {
  final AppState state;
  final DebtRecord debt;

  const _DebtPaymentDialog({required this.state, required this.debt});

  @override
  State<_DebtPaymentDialog> createState() => _DebtPaymentDialogState();
}

class _DebtPaymentDialogState extends State<_DebtPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final String _debtCurrencyCode = widget.state.walletCurrency(
    widget.debt.walletId,
  );
  late final TextEditingController _amountController = TextEditingController(
    text: formatCurrencyInput(widget.debt.remainingAmount, _debtCurrencyCode),
  );
  final _noteController = TextEditingController();
  late String _walletId =
      widget.state.walletById(widget.debt.walletId)?.id ??
      widget.state.defaultWallet.id;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final debt = widget.debt;
    final currency = CurrencyRegistry.byCode(_debtCurrencyCode);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        debt.direction == DebtDirection.lend
            ? '${debt.counterparty} trả nợ'
            : 'Trả nợ ${debt.counterparty}',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Còn lại: ${formatCurrencyAmount(debt.remainingAmount, _debtCurrencyCode)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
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
                  labelText: 'Số tiền trả lần này (${currency.symbol})',
                  border: const OutlineInputBorder(),
                  suffixText: currency.symbol,
                ),
                validator: (v) {
                  final n = parseCurrencyMinorUnits(v ?? '', _debtCurrencyCode);
                  if (n == null || n <= 0) {
                    return 'Nhập số tiền lớn hơn 0.';
                  }
                  if (n > debt.remainingAmount) {
                    return 'Không vượt quá số còn lại (${formatCurrencyAmount(debt.remainingAmount, _debtCurrencyCode)}).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Text(
                debt.direction == DebtDirection.lend ? 'Ví nhận' : 'Ví trả',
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
                      label: Text(w.name),
                      selected: _walletId == w.id,
                      onSelected: (_) => setState(() => _walletId = w.id),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (tùy chọn)',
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
              _debtCurrencyCode,
            )!;
            await widget.state.addDebtPayment(
              debt.id,
              DebtPayment(
                id: 'dp_${DateTime.now().microsecondsSinceEpoch}',
                amount: amount,
                walletId: _walletId,
                dateTime: DateTime.now(),
                note: _noteController.text.trim(),
              ),
            );
            if (context.mounted) {
              Navigator.of(context).pop();
              TopNoticeHost.show(context, 'Đã cập nhật thanh toán công nợ!');
            }
          },
          child: const Text('Xác nhận'),
        ),
      ],
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final int amount;
  final String currencyCode;
  final Color color;

  const _SummaryBox({
    required this.label,
    required this.amount,
    this.currencyCode = 'VND',
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatCurrencyAmount(amount, currencyCode),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  final AppState state;
  final DebtRecord debt;
  final VoidCallback onAddPayment;

  const _DebtCard({
    required this.state,
    required this.debt,
    required this.onAddPayment,
  });

  @override
  Widget build(BuildContext context) {
    final isLend = debt.direction == DebtDirection.lend;
    final accent = isLend ? AppColors.tertiary : AppColors.secondary;
    final progress = debt.totalAmount == 0
        ? 0.0
        : (debt.paidAmount / debt.totalAmount).clamp(0.0, 1.0);
    final walletName = state.walletById(debt.walletId)?.name ?? 'Ví chính';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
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
                      debt.direction.label,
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
                      debt.counterparty,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: () => state.deleteDebt(debt.id),
                icon: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: AppColors.outline,
                ),
                tooltip: 'Xóa công nợ',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Builder(
            builder: (context) {
              final debtCurrency = state.walletCurrency(debt.walletId);
              final baseCode = state.baseCurrencyCode;
              final isForeign = debtCurrency != baseCode;
              final shownRemaining = isForeign
                  ? state.convertToBase(debt.remainingAmount, debtCurrency)
                  : debt.remainingAmount;
              final shownTotal = isForeign
                  ? state.convertToBase(debt.totalAmount, debtCurrency)
                  : debt.totalAmount;
              return Text(
                '${debt.counterparty} ${isLend ? 'còn nợ' : 'còn phải trả'}: ${formatCurrencyAmount(shownRemaining, baseCode)} / ${formatCurrencyAmount(shownTotal, baseCode)}${isForeign ? ' (${formatCurrencyAmount(debt.remainingAmount, debtCurrency)} gốc)' : ''}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: debt.isSettled ? AppColors.primary : accent,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            '$walletName • ${debt.dateTime.day}/${debt.dateTime.month}/${debt.dateTime.year}${(debt.note ?? '').isEmpty ? '' : ' • ${debt.note}'}',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          if (debt.payments.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Lịch sử trả từng phần',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            for (final payment in debt.payments)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final debtCurrency = state.walletCurrency(
                            debt.walletId,
                          );
                          final baseCode = state.baseCurrencyCode;
                          final isForeign = debtCurrency != baseCode;
                          final shownPayment = isForeign
                              ? state.convertToBase(
                                  payment.amount,
                                  debtCurrency,
                                )
                              : payment.amount;
                          return Text(
                            '${payment.dateTime.day}/${payment.dateTime.month}/${payment.dateTime.year} • ${state.walletById(payment.walletId)?.name ?? 'Ví'} • ${formatCurrencyAmount(shownPayment, baseCode)}${isForeign ? ' (${formatCurrencyAmount(payment.amount, debtCurrency)})' : ''}${(payment.note ?? '').isEmpty ? '' : ' (${payment.note})'}',
                            style: const TextStyle(fontSize: 12),
                          );
                        },
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.outline,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Xóa lần trả này',
                      onPressed: () =>
                          state.deleteDebtPayment(debt.id, payment.id),
                    ),
                  ],
                ),
              ),
          ],
          if (!debt.isSettled) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: onAddPayment,
                icon: const Icon(Icons.payments_outlined, size: 16),
                label: const Text('Ghi nhận trả'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
