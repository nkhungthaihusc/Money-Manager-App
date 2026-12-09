import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/currencies/models/currency_info.dart';
import 'package:money_manager_app/features/debts/models/debt_record.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class AddTransactionScreen extends StatefulWidget {
  final AppState state;
  final bool initialIsExpense;

  const AddTransactionScreen({
    super.key,
    required this.state,
    this.initialIsExpense = true,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late bool _isExpense = widget.initialIsExpense;
  String _rawAmount = '0';
  late String _selectedCategory = widget.initialIsExpense
      ? widget.state.expenseCategories.first.name
      : widget.state.incomeCategories.first.name;
  String _selectedPaymentMethod = TransactionItem.defaultPaymentMethods.first;
  late String _selectedWalletId = widget.state.defaultWallet.id;
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _debtCounterpartyController =
      TextEditingController();
  bool _trackDebt = false;
  DebtDirection _debtDirection = DebtDirection.lend;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _noteController.dispose();
    _debtCounterpartyController.dispose();
    super.dispose();
  }

  CurrencyInfo get _currencyInfo {
    final wallet =
        widget.state.walletById(_selectedWalletId) ??
        widget.state.defaultWallet;
    return CurrencyRegistry.byCode(wallet.currencyCode);
  }

  int get _amountInt {
    if (_currencyInfo.decimalDigits == 0) {
      return int.tryParse(_rawAmount) ?? 0;
    }
    return parseCurrencyMinorUnits(_rawAmount, _currencyInfo.code) ?? 0;
  }

  String get _formattedAmount {
    final info = _currencyInfo;
    if (info.decimalDigits == 0) {
      if (_amountInt == 0) return '0';
      return formatVnd(_amountInt);
    }
    if (_rawAmount.contains('.')) {
      final parts = _rawAmount.split('.');
      final majorVal = int.tryParse(parts[0]) ?? 0;
      final majorStr = formatDigitsWithSeparator(
        majorVal.toString(),
        separator: ',',
      );
      return '$majorStr.${parts[1]}';
    }
    final val = int.tryParse(_rawAmount) ?? 0;
    if (val == 0) return '0';
    return formatDigitsWithSeparator(val.toString(), separator: ',');
  }

  String get _amountInWords {
    return amountToVietnameseWords(
      _amountInt,
      currencyCode: _currencyInfo.code,
    );
  }

  void _onKeyPress(String key) {
    final info = _currencyInfo;
    setState(() {
      if (key == '.') {
        if (info.decimalDigits > 0 && !_rawAmount.contains('.')) {
          _rawAmount = '$_rawAmount.';
        }
        return;
      }
      if (key == '000') {
        if (_rawAmount != '0' && _rawAmount.length + 3 <= 11) {
          _rawAmount += '000';
        }
      } else if (_rawAmount.contains('.')) {
        final frac = _rawAmount.split('.')[1];
        if (frac.length < info.decimalDigits) {
          _rawAmount += key;
        }
      } else {
        if (_rawAmount == '0') {
          _rawAmount = key;
        } else if (_rawAmount.length < 11) {
          _rawAmount += key;
        }
      }
    });
  }

  void _onBackspace() {
    setState(() {
      if (_rawAmount.length <= 1) {
        _rawAmount = '0';
      } else {
        _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1);
      }
    });
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    if (_amountInt == 0) {
      TopNoticeHost.show(
        context,
        'Vui lòng nhập số tiền lớn hơn 0',
        isError: true,
      );
      return;
    }
    if (_trackDebt && _debtCounterpartyController.text.trim().isEmpty) {
      TopNoticeHost.show(
        context,
        'Vui lòng nhập tên đối tác để theo dõi công nợ',
        isError: true,
      );
      return;
    }

    final categories = _isExpense
        ? widget.state.expenseCategories
        : widget.state.incomeCategories;
    final category = categories.firstWhere(
      (c) => c.name == _selectedCategory,
      orElse: () => categories.first,
    );

    setState(() => _isSaving = true);
    final newTx = TransactionItem(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: _noteController.text.trim().isEmpty ? category.name : _noteController.text.trim(),
      amount: _amountInt,
      isExpense: _isExpense,
      category: category.name,
      categoryId: category.id,
      paymentMethod: _selectedPaymentMethod,
      walletId: _selectedWalletId,
      dateTime: _selectedDate,
      note: _noteController.text.trim(),
    );

    try {
      await widget.state.addTransaction(newTx);
      if (_trackDebt) {
        await widget.state.addDebt(
          DebtRecord(
            id: 'debt_${DateTime.now().microsecondsSinceEpoch}',
            counterparty: _debtCounterpartyController.text.trim(),
            direction: _debtDirection,
            totalAmount: _amountInt,
            walletId: _selectedWalletId,
            dateTime: _selectedDate,
            note: _noteController.text.trim(),
            sourceTransactionId: newTx.id,
            affectsWallet: false,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      TopNoticeHost.show(context, 'Không thể lưu giao dịch. Vui lòng thử lại.', isError: true);
      return;
    }
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) {
      setState(() => _isSaving = false);
      return;
    }
    TopNoticeHost.show(context, 'Đã ghi vào sổ chi tiêu thành công!');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _isExpense ? AppColors.secondary : AppColors.tertiary;
    final categories = _isExpense
        ? widget.state.expenseCategories
        : widget.state.incomeCategories;
    final selectedCategory = categories.any((c) => c.name == _selectedCategory)
        ? _selectedCategory
        : categories.first.name;

    String? budgetHint;
    if (_isExpense) {
      for (final category in categories) {
        if (category.name != selectedCategory) continue;
        final budget = widget.state.effectiveBudget(category.id, _selectedDate);
        if (budget == null) break;
        final spent = widget.state.spentForCategory(category.name, _selectedDate);
        final txConverted = widget.state.convertToBase(
          _amountInt,
          _currencyInfo.code,
        );
        final limitInBase = widget.state.budgetLimitInBase(budget);
        final remaining = limitInBase - spent - txConverted;
        budgetHint = remaining < 0
            ? 'Sau khoản này sẽ vượt hạn mức ${formatCurrencyAmount(remaining, widget.state.baseCurrencyCode)}.'
            : 'Sau khoản này còn ${formatCurrencyAmount(remaining, widget.state.baseCurrencyCode)} trong hạn mức tháng.';
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Thêm giao dịch'),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Screen Context Sub-header Banner
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.edit_note, size: 18, color: AppColors.primary),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Thêm giao dịch mới',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              'Sổ chi tiêu gia đình',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _selectedPaymentMethod,
                      style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Segmented Switcher (Chi tiêu / Thu nhập)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isExpense = true;
                            _selectedCategory = 'Ăn uống';
                            _debtDirection = DebtDirection.lend;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _isExpense ? AppColors.secondary : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: _isExpense
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    )
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_downward,
                                size: 16,
                                color: _isExpense ? Colors.white : AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Chi tiêu',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _isExpense ? Colors.white : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isExpense = false;
                            _selectedCategory = 'Thu nhập thêm';
                            _debtDirection = DebtDirection.borrow;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: !_isExpense ? AppColors.tertiaryContainer : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: !_isExpense
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    )
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_upward,
                                size: 16,
                                color: !_isExpense ? Colors.white : AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Thu nhập',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: !_isExpense ? Colors.white : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Large Amount Display Box
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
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
                  children: [
                    Text(
                      'SỐ TIỀN GIAO DỊCH',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          _formattedAmount,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: activeColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _currencyInfo.symbol,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: activeColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _amountInWords,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    if (_currencyInfo.code != widget.state.baseCurrencyCode &&
                        _amountInt > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        '≈ ${formatCurrencyAmount(widget.state.convertToBase(_amountInt, _currencyInfo.code), widget.state.baseCurrencyCode)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Form Container
              Container(
                padding: const EdgeInsets.all(14),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Field 1: Ngày thực hiện
                    InkWell(
                      onTap: () async {
                        if (_isSaving) return;
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(DateTime.now().year + 5, 12, 31),
                        );
                        if (picked != null) {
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerHigh,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Thời gian',
                                    style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
                                  ),
                                  Text(
                                    '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.expand_more, color: AppColors.outline, size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Field 2: Danh mục Chips
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          children: [
                            Text(
                              'Danh mục',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '(Tùy chọn)',
                              style: TextStyle(fontSize: 11, color: AppColors.outline),
                            ),
                          ],
                        ),
                        Text(
                          '${categories.length} mục',
                          style: TextStyle(fontSize: 11, color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                        itemBuilder: (ctx, i) {
                          final cat = categories[i];
                          final isSelected = selectedCategory == cat.name;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedCategory = cat.name;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    cat.icon,
                                    size: 15,
                                    color: isSelected ? Colors.white : AppColors.onSurface,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    cat.name,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected ? Colors.white : AppColors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (widget.state.wallets.length > 1) ...[
                      // Field 3: Ví sử dụng
                      Text(
                        'Ví',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: widget.state.wallets.length,
                          separatorBuilder: (ctx, i) =>
                              const SizedBox(width: 8),
                          itemBuilder: (ctx, i) {
                            final wallet = widget.state.wallets[i];
                            final isSelected = _selectedWalletId == wallet.id;
                            return GestureDetector(
                              onTap: () {
                                final prevDigits = _currencyInfo.decimalDigits;
                                final nextDigits = CurrencyRegistry.byCode(
                                  wallet.currencyCode,
                                ).decimalDigits;
                                setState(() {
                                  _selectedWalletId = wallet.id;
                                  if (prevDigits != nextDigits) {
                                    _rawAmount = '0';
                                  }
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      wallet.type.icon,
                                      size: 14,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.onSurface,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      wallet.name,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Field 4: Phương thức thanh toán
                    Text(
                      'Phương thức',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: TransactionItem.defaultPaymentMethods.length,
                        separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                        itemBuilder: (ctx, i) {
                          final method =
                              TransactionItem.defaultPaymentMethods[i];
                          final isSelected = _selectedPaymentMethod == method;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedPaymentMethod = method;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                method,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.onSurface,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Field 4: Ghi chú
                    Text(
                      'Ghi chú',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 17, color: AppColors.outline),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _noteController,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Ghi chú thêm (không bắt buộc)...',
                                hintStyle: TextStyle(fontSize: 13, color: AppColors.outline),
                              ),
                              style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Field 5: Theo dõi công nợ
                    Material(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              'Theo dõi công nợ',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              'Ghi lại đối tác & số còn lại khi trả từng phần',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            value: _trackDebt,
                            onChanged: _isSaving
                                ? null
                                : (val) => setState(() => _trackDebt = val),
                          ),
                          if (_trackDebt) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final dir in DebtDirection.values)
                                  ChoiceChip(
                                    label: Text(dir.label),
                                    selected: _debtDirection == dir,
                                    onSelected: _isSaving
                                        ? null
                                        : (_) => setState(
                                            () => _debtDirection = dir,
                                          ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _debtCounterpartyController,
                              enabled: !_isSaving,
                              decoration: const InputDecoration(
                                labelText: 'Đối tác',
                                hintText: 'Ví dụ: An',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (budgetHint != null)
                      Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              budgetHint,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Numeric Keypad
              Container(
                padding: const EdgeInsets.all(10),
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
                  children: [
                    _buildKeypadRow(['1', '2', '3']),
                    const SizedBox(height: 6),
                    _buildKeypadRow(['4', '5', '6']),
                    const SizedBox(height: 6),
                    _buildKeypadRow(['7', '8', '9']),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (_currencyInfo.decimalDigits > 0)
                          _buildKeypadButton(
                            '.',
                            isAccent: true,
                            onTap: () => _onKeyPress('.'),
                          )
                        else
                          _buildKeypadButton(
                            '.000',
                            isAccent: true,
                            onTap: () => _onKeyPress('000'),
                          ),
                        const SizedBox(width: 6),
                        _buildKeypadButton('0', onTap: () => _onKeyPress('0')),
                        const SizedBox(width: 6),
                        _buildKeypadButton('', isBackspace: true, onTap: _onBackspace),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Primary CTA Button: Lưu giao dịch
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _handleSave,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle, size: 20),
                label: Text(
                  _isSaving ? 'Đang lưu...' : 'Lưu giao dịch',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return Row(
      children: [
        for (int i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          _buildKeypadButton(keys[i], onTap: () => _onKeyPress(keys[i])),
        ],
      ],
    );
  }

  Widget _buildKeypadButton(
    String label, {
    bool isAccent = false,
    bool isBackspace = false,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            child: isBackspace
                ? Icon(Icons.backspace_outlined, size: 19, color: AppColors.secondary)
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isAccent ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
