import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/wallets/models/wallet.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class WalletFormDialog extends StatefulWidget {
  final AppState state;
  final Wallet? existing;

  const WalletFormDialog({
    super.key,
    required this.state,
    this.existing,
  });

  static Future<void> show(
    BuildContext context, {
    required AppState state,
    Wallet? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => WalletFormDialog(state: state, existing: existing),
    );
  }

  @override
  State<WalletFormDialog> createState() => _WalletFormDialogState();
}

class _WalletFormDialogState extends State<WalletFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late WalletType _type;
  late String _currencyCode;
  late int _snapshotBalanceMinor;
  late String _snapshotCurrencyCode;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _currencyCode = existing?.currencyCode ?? widget.state.baseCurrencyCode;
    final initial = existing?.initialBalance ?? 0;
    final hasValidSource =
        existing != null &&
        existing.sourceCurrencyCode != null &&
        existing.sourceInitialBalance != null &&
        CurrencyRegistry.convert(
              minorAmount: existing.sourceInitialBalance!,
              fromCode: existing.sourceCurrencyCode!,
              toCode: _currencyCode,
              customRates: widget.state.preferences.exchangeRatesToVnd,
            ) ==
            initial;
    _snapshotBalanceMinor = hasValidSource
        ? existing.sourceInitialBalance!
        : initial;
    _snapshotCurrencyCode = hasValidSource
        ? existing.sourceCurrencyCode!
        : _currencyCode;
    _balanceController = TextEditingController(
      text: formatCurrencyInput(initial, _currencyCode),
    );
    _type = existing?.type ?? WalletType.bank;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final balance =
        parseCurrencyMinorUnits(
          _balanceController.text,
          _currencyCode,
          allowNegative: true,
        ) ??
        0;
    final name = _nameController.text.trim();

    setState(() => _isSaving = true);
    try {
      final existing = widget.existing;
      final keepSource = _currencyCode != _snapshotCurrencyCode;
      if (existing == null) {
        await widget.state.addWallet(
          Wallet(
            id: 'wallet_${DateTime.now().microsecondsSinceEpoch}',
            name: name,
            type: _type,
            initialBalance: balance,
            currencyCode: _currencyCode,
            sourceInitialBalance: keepSource ? _snapshotBalanceMinor : null,
            sourceCurrencyCode: keepSource ? _snapshotCurrencyCode : null,
          ),
        );
      } else {
        await widget.state.updateWallet(
          existing.copyWith(
            name: name,
            type: _type,
            initialBalance: balance,
            currencyCode: _currencyCode,
            sourceInitialBalance: keepSource ? _snapshotBalanceMinor : null,
            sourceCurrencyCode: keepSource ? _snapshotCurrencyCode : null,
            clearSource: !keepSource,
          ),
        );
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final isDuplicate = error.message.startsWith('Duplicate');
      TopNoticeHost.show(
        context,
        isDuplicate
            ? 'Tên ví đã tồn tại.'
            : 'Không thể lưu ví. Vui lòng thử lại.',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      TopNoticeHost.show(
        context,
        'Không thể lưu ví. Vui lòng thử lại.',
        isError: true,
      );
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.state.deleteWallet(existing.id);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } on StateError {
      if (!mounted) return;
      setState(() => _isSaving = false);
      TopNoticeHost.show(
        context,
        'Không thể xóa ví đang có giao dịch hoặc chuyển tiền.',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      TopNoticeHost.show(context, 'Không thể xóa ví.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final isDefault = widget.existing?.isDefault ?? false;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        isEditing ? 'Chỉnh sửa ví' : 'Thêm ví mới',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: 'Tên ví',
                  hintText: 'Ví dụ: Vietcombank, MoMo, Tiền mặt',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Vui lòng nhập tên ví.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Loại ví',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final type in WalletType.values)
                    ChoiceChip(
                      avatar: Icon(type.icon, size: 16),
                      label: Text(type.label),
                      selected: _type == type,
                      onSelected: _isSaving
                          ? null
                          : (_) => setState(() => _type = type),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Đơn vị tiền tệ',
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
                  for (final currency in CurrencyRegistry.defaultCurrencies)
                    ChoiceChip(
                      label: Text('${currency.code} (${currency.symbol})'),
                      selected: _currencyCode == currency.code,
                      onSelected: _isSaving
                          ? null
                          : (_) {
                              if (_currencyCode == currency.code) return;
                              final converted = CurrencyRegistry.convert(
                                minorAmount: _snapshotBalanceMinor,
                                fromCode: _snapshotCurrencyCode,
                                toCode: currency.code,
                                customRates:
                                    widget.state.preferences.exchangeRatesToVnd,
                              );
                              setState(() {
                                _currencyCode = currency.code;
                                _balanceController.text = formatCurrencyInput(
                                  converted,
                                  currency.code,
                                );
                              });
                            },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (context) {
                  final currencyInfo = CurrencyRegistry.byCode(_currencyCode);
                  return TextFormField(
                    controller: _balanceController,
                    enabled: !_isSaving,
                    onChanged: (value) {
                      final parsed = parseCurrencyMinorUnits(
                        value,
                        _currencyCode,
                        allowNegative: true,
                      );
                      _snapshotBalanceMinor = parsed ?? 0;
                      _snapshotCurrencyCode = _currencyCode;
                    },
                    keyboardType: TextInputType.numberWithOptions(
                      signed: true,
                      decimal: currencyInfo.decimalDigits > 0,
                    ),
                    inputFormatters: [
                      CurrencyAmountInputFormatter(
                        decimalDigits: currencyInfo.decimalDigits,
                        allowNegative: true,
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Số dư ban đầu (${currencyInfo.symbol})',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (parseCurrencyMinorUnits(
                            value ?? '',
                            _currencyCode,
                            allowNegative: true,
                          ) ==
                          null) {
                        return 'Nhập số tiền hợp lệ.';
                      }
                      return null;
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (isEditing && !isDefault)
          TextButton(
            onPressed: _isSaving ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Xóa ví'),
          ),
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(isEditing ? 'Lưu' : 'Thêm ví'),
        ),
      ],
    );
  }
}

class WalletTransferSheet extends StatefulWidget {
  final AppState state;

  const WalletTransferSheet({super.key, required this.state});

  static Future<void> show(BuildContext context, {required AppState state}) {
    if (state.wallets.length < 2) {
      TopNoticeHost.show(
        context,
        'Hãy thêm ít nhất 2 ví để chuyển tiền nội bộ.',
        actionLabel: 'Thêm ví',
        onAction: () => WalletFormDialog.show(context, state: state),
      );
      return Future<void>.value();
    }
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WalletTransferSheet(state: state),
    );
  }

  @override
  State<WalletTransferSheet> createState() => _WalletTransferSheetState();
}

class _WalletTransferSheetState extends State<WalletTransferSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _destinationController = TextEditingController();
  final _feeController = TextEditingController(text: '0');
  final _noteController = TextEditingController();
  late String _fromWalletId;
  late String _toWalletId;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final wallets = widget.state.wallets;
    _fromWalletId = wallets.first.id;
    _toWalletId = wallets.length > 1 ? wallets[1].id : wallets.first.id;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _destinationController.dispose();
    _feeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Wallet get _fromWallet =>
      widget.state.walletById(_fromWalletId) ?? widget.state.defaultWallet;
  Wallet get _toWallet =>
      widget.state.walletById(_toWalletId) ?? widget.state.defaultWallet;
  bool get _isCrossCurrency =>
      _fromWallet.currencyCode != _toWallet.currencyCode;

  void _syncConvertedDestination() {
    if (!_isCrossCurrency) {
      _destinationController.clear();
      return;
    }
    final amount =
        parseCurrencyMinorUnits(
          _amountController.text,
          _fromWallet.currencyCode,
        ) ??
        0;
    if (amount <= 0) {
      _destinationController.clear();
      return;
    }
    final converted = CurrencyRegistry.convert(
      minorAmount: amount,
      fromCode: _fromWallet.currencyCode,
      toCode: _toWallet.currencyCode,
      customRates: widget.state.preferences.exchangeRatesToVnd,
    );
    _destinationController.text = formatCurrencyInput(
      converted,
      _toWallet.currencyCode,
    );
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    if (_fromWalletId == _toWalletId) {
      TopNoticeHost.show(
        context,
        'Ví nguồn và ví đích phải khác nhau.',
        isError: true,
      );
      return;
    }
    final fromCurrency = _fromWallet.currencyCode;
    final toCurrency = _toWallet.currencyCode;
    final amount = parseCurrencyMinorUnits(_amountController.text, fromCurrency) ?? -1;
    final rawFee = _feeController.text.trim();
    final fee = rawFee.isEmpty
        ? 0
        : (parseCurrencyMinorUnits(rawFee, fromCurrency) ?? -1);
    final destinationAmount = _isCrossCurrency
        ? parseCurrencyMinorUnits(_destinationController.text, toCurrency)
        : null;
    if (amount <= 0 ||
        fee < 0 ||
        (_isCrossCurrency && (destinationAmount == null || destinationAmount <= 0))) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.state.addTransfer(
        WalletTransfer(
          id: 'tr_${DateTime.now().microsecondsSinceEpoch}',
          fromWalletId: _fromWalletId,
          toWalletId: _toWalletId,
          amount: amount,
          destinationAmount: destinationAmount,
          fee: fee,
          dateTime: _selectedDate,
          note: _noteController.text.trim(),
        ),
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
        TopNoticeHost.show(context, 'Đã ghi nhận chuyển tiền nội bộ!');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      TopNoticeHost.show(
        context,
        'Không thể lưu chuyển tiền. Vui lòng thử lại.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = widget.state.wallets;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.swap_horiz, color: AppColors.primary),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Chuyển tiền nội bộ',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Từ ví',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final wallet in wallets)
                      ChoiceChip(
                        avatar: Icon(wallet.type.icon, size: 16),
                        label: Text(wallet.name),
                        selected: _fromWalletId == wallet.id,
                        onSelected: _isSaving
                            ? null
                            : (_) => setState(() {
                                _fromWalletId = wallet.id;
                                if (_toWalletId == _fromWalletId) {
                                  final alt = wallets.firstWhere(
                                    (w) => w.id != _fromWalletId,
                                    orElse: () => wallet,
                                  );
                                  _toWalletId = alt.id;
                                }
                                _syncConvertedDestination();
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Đến ví',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final wallet in wallets)
                      ChoiceChip(
                        avatar: Icon(wallet.type.icon, size: 16),
                        label: Text(wallet.name),
                        selected: _toWalletId == wallet.id,
                        onSelected: _isSaving || wallet.id == _fromWalletId
                            ? null
                            : (_) => setState(() {
                                _toWalletId = wallet.id;
                                _syncConvertedDestination();
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Builder(
                  builder: (context) {
                    final fromInfo = CurrencyRegistry.byCode(
                      _fromWallet.currencyCode,
                    );
                    final toInfo = CurrencyRegistry.byCode(
                      _toWallet.currencyCode,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _amountController,
                          enabled: !_isSaving,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: fromInfo.decimalDigits > 0,
                          ),
                          inputFormatters: [
                            CurrencyAmountInputFormatter(
                              decimalDigits: fromInfo.decimalDigits,
                            ),
                          ],
                          onChanged: (_) => _syncConvertedDestination(),
                          decoration: InputDecoration(
                            labelText: 'Số tiền chuyển (${fromInfo.symbol})',
                            border: const OutlineInputBorder(),
                            suffixText: fromInfo.symbol,
                          ),
                          validator: (value) {
                            final parsed = parseCurrencyMinorUnits(
                              value ?? '',
                              fromInfo.code,
                            );
                            if (parsed == null || parsed <= 0) {
                              return 'Nhập số tiền chuyển lớn hơn 0.';
                            }
                            return null;
                          },
                        ),
                        if (_isCrossCurrency) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _destinationController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: toInfo.decimalDigits > 0,
                            ),
                            inputFormatters: [
                              CurrencyAmountInputFormatter(
                                decimalDigits: toInfo.decimalDigits,
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText:
                                  'Số tiền ví đích nhận (${toInfo.code})',
                              border: const OutlineInputBorder(),
                              suffixText: toInfo.symbol,
                            ),
                            validator: (value) {
                              if (!_isCrossCurrency) return null;
                              final parsed = parseCurrencyMinorUnits(
                                value ?? '',
                                toInfo.code,
                              );
                              if (parsed == null || parsed <= 0) {
                                return 'Nhập số tiền quy đổi lớn hơn 0.';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _feeController,
                          enabled: !_isSaving,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: fromInfo.decimalDigits > 0,
                          ),
                          inputFormatters: [
                            CurrencyAmountInputFormatter(
                              decimalDigits: fromInfo.decimalDigits,
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText:
                                'Phí chuyển (tùy chọn, tính vào chi tiêu)',
                            border: const OutlineInputBorder(),
                            suffixText: fromInfo.symbol,
                          ),
                          validator: (value) {
                            final raw = (value ?? '').trim();
                            if (raw.isEmpty) return null;
                            final parsed = parseCurrencyMinorUnits(
                              raw,
                              fromInfo.code,
                            );
                            if (parsed == null || parsed < 0) {
                              return 'Phí chuyển không hợp lệ.';
                            }
                            return null;
                          },
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _isSaving
                      ? null
                      : () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _selectedDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                _selectedDate.hour,
                                _selectedDate.minute,
                              );
                            });
                          }
                        },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ngày: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(Icons.expand_more, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteController,
                  enabled: !_isSaving,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (không bắt buộc)',
                    hintText: 'Ví dụ: Rút ATM về tiền mặt',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Xác nhận chuyển tiền',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
