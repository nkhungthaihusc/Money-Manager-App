import 'package:flutter/foundation.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/app/data/budget_store.dart';
import 'package:money_manager_app/app/models/app_preferences.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/debts/models/debt_record.dart';
import 'package:money_manager_app/features/garden/models/lucky_garden_state.dart';
import 'package:money_manager_app/features/recurring/models/recurring_item.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/wallets/models/wallet.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:money_manager_app/shared/theme/app_theme.dart';

class AppState extends ChangeNotifier {
  AppState({BudgetStore? store}) : _store = store {
    if (store == null) {
      AppTheme.syncColors(
        paletteId: _preferences.themePaletteId,
        darkMode: _preferences.darkMode,
      );
      _refreshCategoryColors();
      _wallets.add(Wallet.defaultWallet());
      return;
    }

    _preferences = store.preferences;
    AppTheme.syncColors(
      paletteId: _preferences.themePaletteId,
      darkMode: _preferences.darkMode,
    );
    _refreshCategoryColors();
    _initialBalance = store.initialBalance;
    _transactions.addAll(store.transactions);
    _transactions.sort(_newestFirst);
    for (final category in store.customCategories) {
      _categoriesFor(category).add(category);
    }
    _budgets.addEntries(store.budgets.map((item) => MapEntry(item.key, item)));
    _wallets.addAll(store.wallets);
    _ensureDefaultWallet(_initialBalance);
    _transfers.addAll(store.transfers);
    _transfers.sort(_newestTransferFirst);
    _debts.addAll(store.debts);
    _debts.sort(_newestDebtFirst);
    _recurringItems.addAll(store.recurringItems);
    _recurringItems.sort(_earliestRecurringFirst);
    _garden = store.garden;
    AppLogger.info(
      'Init',
      'Mở dữ liệu: ${_wallets.length} ví, ${_transactions.length} giao dịch, base=${_preferences.baseCurrencyCode}',
    );
  }

  final BudgetStore? _store;
  int _initialBalance = 0;
  final List<TransactionItem> _transactions = [];
  final List<CategoryItem> _expenseCategories = [
    ...CategoryItem.defaultExpenseCategories,
  ];
  final List<CategoryItem> _incomeCategories = [
    ...CategoryItem.defaultIncomeCategories,
  ];
  final List<Wallet> _wallets = [];
  final List<WalletTransfer> _transfers = [];
  final List<DebtRecord> _debts = [];
  final List<RecurringItem> _recurringItems = [];
  AppPreferences _preferences = const AppPreferences();
  LuckyGardenState _garden = const LuckyGardenState();
  Future<void> _pendingWrite = Future<void>.value();
  final Map<String, CategoryBudget> _budgets = {};
  int _restoreRevision = 0;
  bool _disposed = false;

  int get initialBalance => _wallets.fold(
    0,
    (sum, wallet) =>
        sum + convertToBase(wallet.initialBalance, wallet.currencyCode),
  );
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);
  List<CategoryItem> get expenseCategories =>
      List.unmodifiable(_expenseCategories);
  List<CategoryItem> get incomeCategories =>
      List.unmodifiable(_incomeCategories);
  List<Wallet> get wallets => List.unmodifiable(_wallets);
  List<WalletTransfer> get transfers => List.unmodifiable(_transfers);
  List<DebtRecord> get debts => List.unmodifiable(_debts);
  List<RecurringItem> get recurringItems => List.unmodifiable(_recurringItems);
  AppPreferences get preferences => _preferences;
  LuckyGardenState get garden => _garden;
  String get baseCurrencyCode => _preferences.baseCurrencyCode;
  Map<String, double> get effectiveExchangeRates =>
      CurrencyRegistry.mergedRates(_preferences.exchangeRatesToVnd);

  int convertToBase(int minorAmount, String fromCurrency) =>
      CurrencyRegistry.convert(
        minorAmount: minorAmount,
        fromCode: fromCurrency,
        toCode: baseCurrencyCode,
        customRates: _preferences.exchangeRatesToVnd,
      );

  int budgetLimitInBase(CategoryBudget budget) =>
      convertToBase(budget.limit, budget.currencyCode);

  String walletCurrency(String? walletId) =>
      walletById(walletId)?.currencyCode ??
      (_wallets.isEmpty ? 'VND' : defaultWallet.currencyCode);

  String transactionCurrency(TransactionItem item) =>
      walletCurrency(resolvedWalletId(item));

  List<RecurringItem> dueRecurringItems([DateTime? asOf]) {
    final target = asOf ?? DateTime.now();
    return _recurringItems.where((item) => item.isDueOn(target)).toList();
  }

  int get totalReceivable => _debts
      .where((debt) => debt.direction == DebtDirection.lend)
      .fold<int>(
        0,
        (sum, debt) =>
            sum + convertToBase(debt.remainingAmount, walletCurrency(debt.walletId)),
      );

  int get totalPayable => _debts
      .where((debt) => debt.direction == DebtDirection.borrow)
      .fold<int>(
        0,
        (sum, debt) =>
            sum + convertToBase(debt.remainingAmount, walletCurrency(debt.walletId)),
      );

  Wallet get defaultWallet {
    if (_wallets.isEmpty) {
      _ensureDefaultWallet(_initialBalance);
    }
    return _wallets.firstWhere(
      (wallet) => wallet.isDefault,
      orElse: () => _wallets.first,
    );
  }

  Wallet? walletById(String? id) {
    if (id == null) return null;
    for (final wallet in _wallets) {
      if (wallet.id == id) return wallet;
    }
    return null;
  }

  String resolvedWalletId(TransactionItem item) =>
      walletById(item.walletId)?.id ?? defaultWallet.id;

  int walletBalance(String walletId) {
    final wallet = walletById(walletId);
    if (wallet == null) return 0;
    var balance = wallet.initialBalance;
    for (final tx in _transactions) {
      if (resolvedWalletId(tx) != walletId) continue;
      balance += tx.isExpense ? -tx.amount : tx.amount;
    }
    for (final transfer in _transfers) {
      if (transfer.toWalletId == walletId) {
        balance += transfer.receivedAmount;
      }
      if (transfer.fromWalletId == walletId) {
        balance -= transfer.amount + transfer.fee;
      }
    }
    for (final debt in _debts) {
      if (debt.affectsWallet &&
          debt.sourceTransactionId == null &&
          (walletById(debt.walletId)?.id ?? defaultWallet.id) == walletId) {
        balance += debt.direction == DebtDirection.borrow
            ? debt.totalAmount
            : -debt.totalAmount;
      }
      for (final payment in debt.payments) {
        if ((walletById(payment.walletId)?.id ?? defaultWallet.id) ==
            walletId) {
          balance += debt.direction == DebtDirection.lend
              ? payment.amount
              : -payment.amount;
        }
      }
    }
    return balance;
  }

  int get totalIncome {
    return _transactions
        .where((t) => !t.isExpense)
        .fold(0, (sum, t) => sum + convertToBase(t.amount, transactionCurrency(t)));
  }

  int get totalTransferFees => _transfers.fold(
    0,
    (sum, transfer) =>
        sum + convertToBase(transfer.fee, walletCurrency(transfer.fromWalletId)),
  );

  int get totalExpense {
    return _transactions
            .where((t) => t.isExpense)
            .fold(
              0,
              (sum, t) => sum + convertToBase(t.amount, transactionCurrency(t)),
            ) +
        totalTransferFees;
  }

  int get currentBalance {
    return _wallets.fold(
      0,
      (sum, wallet) =>
          sum + convertToBase(walletBalance(wallet.id), wallet.currencyCode),
    );
  }

  int get surplus {
    return totalIncome - totalExpense;
  }

  int get surplusPercentage {
    if (totalIncome == 0) return 0;
    final pct = ((surplus / totalIncome) * 100).round();
    return pct.clamp(0, 100);
  }

  Future<void> updateInitialBalance(int newBalance) => _write(() async {
    await _store?.saveBalance(newBalance);
    _initialBalance = newBalance;
    final currentDefault = defaultWallet;
    final updatedDefault = currentDefault.copyWith(
      initialBalance: newBalance,
      clearSource: true,
    );
    await _store?.saveWallet(updatedDefault);
    final index = _wallets.indexWhere((w) => w.id == currentDefault.id);
    if (index != -1) {
      _wallets[index] = updatedDefault;
    }
    return true;
  });

  Future<void> addWallet(Wallet wallet) => _write(() async {
    _ensureDefaultWallet(_initialBalance);
    final trimmed = wallet.name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Wallet name must not be empty');
    }
    if (_wallets.any((w) => w.id == wallet.id) ||
        _wallets.any((w) => w.name.toLowerCase() == trimmed.toLowerCase())) {
      throw StateError('Duplicate wallet');
    }
    final normalized = wallet.copyWith(name: trimmed, isDefault: false);
    await _store?.saveWallet(defaultWallet);
    await _store?.saveWallet(normalized);
    _wallets.add(normalized);
    AppLogger.info(
      'Wallet',
      'Thêm ví "${normalized.name}" (${normalized.currencyCode}, gốc=${normalized.initialBalance})',
    );
    return true;
  });

  int _convertPositiveWalletAmount(int amount, String fromCode, String toCode) {
    final converted = CurrencyRegistry.convert(
      minorAmount: amount,
      fromCode: fromCode,
      toCode: toCode,
      customRates: _preferences.exchangeRatesToVnd,
    );
    return converted < 1 ? 1 : converted;
  }

  Future<void> updateWallet(Wallet updated) => _write(() async {
    final index = _wallets.indexWhere((w) => w.id == updated.id);
    if (index == -1) return false;
    final trimmed = updated.name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Wallet name must not be empty');
    }
    if (_wallets.any(
      (w) => w.id != updated.id && w.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw StateError('Duplicate wallet name');
    }
    final existing = _wallets[index];
    final normalized = updated.copyWith(
      name: trimmed,
      isDefault: existing.isDefault,
    );
    final oldCurrency = existing.currencyCode;
    final newCurrency = normalized.currencyCode;
    var convertedRecords = 0;

    if (oldCurrency != newCurrency) {
      for (var i = 0; i < _transactions.length; i++) {
        final tx = _transactions[i];
        if (resolvedWalletId(tx) != normalized.id) continue;
        final originCode = tx.sourceCurrencyCode ?? oldCurrency;
        final originAmount = tx.sourceAmount ?? tx.amount;
        final TransactionItem nextTx;
        if (newCurrency == originCode) {
          nextTx = tx.copyWith(amount: originAmount, clearSource: true);
        } else {
          nextTx = tx.copyWith(
            amount: _convertPositiveWalletAmount(
              originAmount,
              originCode,
              newCurrency,
            ),
            sourceAmount: originAmount,
            sourceCurrencyCode: originCode,
          );
        }
        await _store?.saveTransaction(nextTx);
        _transactions[i] = nextTx;
        convertedRecords++;
      }

      for (var i = 0; i < _transfers.length; i++) {
        final tr = _transfers[i];
        if (tr.fromWalletId == normalized.id) {
          final toWallet = walletById(tr.toWalletId);
          final nextAmount = _convertPositiveWalletAmount(
            tr.amount,
            oldCurrency,
            newCurrency,
          );
          final nextFee = tr.fee <= 0
              ? 0
              : CurrencyRegistry.convert(
                  minorAmount: tr.fee,
                  fromCode: oldCurrency,
                  toCode: newCurrency,
                  customRates: _preferences.exchangeRatesToVnd,
                );
          final nextDest =
              (toWallet != null && toWallet.currencyCode != newCurrency)
              ? tr.receivedAmount
              : null;
          final nextTr = WalletTransfer(
            id: tr.id,
            fromWalletId: tr.fromWalletId,
            toWalletId: tr.toWalletId,
            amount: nextAmount,
            destinationAmount: nextDest,
            fee: nextFee,
            dateTime: tr.dateTime,
            note: tr.note,
          );
          await _store?.saveTransfer(nextTr);
          _transfers[i] = nextTr;
          convertedRecords++;
        } else if (tr.toWalletId == normalized.id) {
          final nextDest = _convertPositiveWalletAmount(
            tr.receivedAmount,
            oldCurrency,
            newCurrency,
          );
          final nextTr = WalletTransfer(
            id: tr.id,
            fromWalletId: tr.fromWalletId,
            toWalletId: tr.toWalletId,
            amount: tr.amount,
            destinationAmount: nextDest,
            fee: tr.fee,
            dateTime: tr.dateTime,
            note: tr.note,
          );
          await _store?.saveTransfer(nextTr);
          _transfers[i] = nextTr;
          convertedRecords++;
        }
      }

      for (var i = 0; i < _debts.length; i++) {
        final debt = _debts[i];
        if (debt.walletId != normalized.id) continue;
        final nextDebt = debt.copyWith(
          totalAmount: _convertPositiveWalletAmount(
            debt.totalAmount,
            oldCurrency,
            newCurrency,
          ),
          payments: [
            for (final p in debt.payments)
              DebtPayment(
                id: p.id,
                amount: _convertPositiveWalletAmount(
                  p.amount,
                  oldCurrency,
                  newCurrency,
                ),
                walletId: p.walletId,
                dateTime: p.dateTime,
                note: p.note,
              ),
          ],
        );
        await _store?.saveDebt(nextDebt);
        _debts[i] = nextDebt;
        convertedRecords++;
      }

      for (var i = 0; i < _recurringItems.length; i++) {
        final rec = _recurringItems[i];
        if (rec.walletId != normalized.id) continue;
        final nextRec = rec.copyWith(
          expectedAmount: _convertPositiveWalletAmount(
            rec.expectedAmount,
            oldCurrency,
            newCurrency,
          ),
        );
        await _store?.saveRecurring(nextRec);
        _recurringItems[i] = nextRec;
        convertedRecords++;
      }
    }

    await _store?.saveWallet(defaultWallet);
    await _store?.saveWallet(normalized);
    _wallets[index] = normalized;
    if (existing.isDefault) {
      _initialBalance = normalized.initialBalance;
      await _store?.saveBalance(_initialBalance);
    }
    AppLogger.info(
      'Wallet',
      oldCurrency == newCurrency
          ? 'Cập nhật ví "${normalized.name}" ($newCurrency, gốc=${normalized.initialBalance})'
          : 'Đổi tiền tệ ví "${normalized.name}": $oldCurrency -> $newCurrency (đã quy đổi $convertedRecords bản ghi)',
    );
    return true;
  });

  Future<void> deleteWallet(String id) => _write(() async {
    final wallet = walletById(id);
    if (wallet == null) return false;
    if (wallet.isDefault || _wallets.length <= 1) {
      throw StateError('Default wallet cannot be deleted');
    }
    final inUse =
        _transactions.any((tx) => tx.walletId == id) ||
        _transfers.any((tr) => tr.fromWalletId == id || tr.toWalletId == id) ||
        _debts.any(
          (d) => d.walletId == id || d.payments.any((p) => p.walletId == id),
        ) ||
        _recurringItems.any((r) => r.walletId == id);
    if (inUse) {
      throw StateError('Wallet is referenced by existing records');
    }
    await _store?.deleteWallet(id);
    _wallets.removeWhere((w) => w.id == id);
    return true;
  });

  Future<void> addTransfer(WalletTransfer transfer) => _write(() async {
    if (transfer.amount <= 0 ||
        (transfer.destinationAmount != null &&
            transfer.destinationAmount! <= 0) ||
        transfer.fee < 0 ||
        transfer.fromWalletId == transfer.toWalletId ||
        walletById(transfer.fromWalletId) == null ||
        walletById(transfer.toWalletId) == null) {
      throw ArgumentError('Invalid wallet transfer');
    }
    if (_transfers.any((t) => t.id == transfer.id)) {
      throw StateError('Duplicate transfer ID');
    }
    await _store?.saveTransfer(transfer);
    _transfers.add(transfer);
    _transfers.sort(_newestTransferFirst);
    AppLogger.info(
      'Transfer',
      'Chuyển tiền ${transfer.fromWalletId} -> ${transfer.toWalletId}: ${transfer.amount}'
          '${transfer.destinationAmount != null ? ' (nhận=${transfer.destinationAmount})' : ''}',
    );
    return true;
  });

  Future<Future<void> Function()?> deleteTransfer(String id) async {
    Future<void> Function()? undo;
    await _write(() async {
      final index = _transfers.indexWhere((entry) => entry.id == id);
      if (index == -1) return false;
      await _store?.deleteTransfer(id);
      final deleted = _transfers.removeAt(index);
      final revision = _restoreRevision;
      undo = () => _write(() async {
        if (revision != _restoreRevision ||
            _transfers.any((item) => item.id == id)) {
          throw StateError('Deletion is no longer reversible');
        }
        await _store?.saveTransfer(deleted);
        _transfers.add(deleted);
        _transfers.sort(_newestTransferFirst);
        return true;
      });
      return true;
    });
    return undo;
  }

  Future<void> addDebt(DebtRecord debt) => _write(() async {
    final trimmed = debt.counterparty.trim();
    if (trimmed.isEmpty ||
        debt.totalAmount <= 0 ||
        walletById(debt.walletId) == null) {
      throw ArgumentError('Invalid debt record');
    }
    if (_debts.any((item) => item.id == debt.id)) {
      throw StateError('Duplicate debt ID');
    }
    final normalized = debt.copyWith(counterparty: trimmed);
    await _store?.saveDebt(normalized);
    _debts.add(normalized);
    _debts.sort(_newestDebtFirst);
    return true;
  });

  Future<void> addDebtPayment(String debtId, DebtPayment payment) =>
      _write(() async {
        final index = _debts.indexWhere((item) => item.id == debtId);
        if (index == -1) return false;
        final debt = _debts[index];
        if (payment.amount <= 0 ||
            payment.amount > debt.remainingAmount ||
            walletById(payment.walletId) == null) {
          throw ArgumentError('Invalid debt payment');
        }
        final updated = debt.copyWith(
          payments: [payment, ...debt.payments]
            ..sort((a, b) => b.dateTime.compareTo(a.dateTime)),
        );
        await _store?.saveDebt(updated);
        _debts[index] = updated;
        return true;
      });

  Future<void> deleteDebtPayment(String debtId, String paymentId) =>
      _write(() async {
        final index = _debts.indexWhere((item) => item.id == debtId);
        if (index == -1) return false;
        final debt = _debts[index];
        final nextPayments = debt.payments
            .where((item) => item.id != paymentId)
            .toList();
        if (nextPayments.length == debt.payments.length) return false;
        final updated = debt.copyWith(payments: nextPayments);
        await _store?.saveDebt(updated);
        _debts[index] = updated;
        return true;
      });

  Future<void> deleteDebt(String debtId) => _write(() async {
    final index = _debts.indexWhere((item) => item.id == debtId);
    if (index == -1) return false;
    await _store?.deleteDebt(debtId);
    _debts.removeAt(index);
    return true;
  });

  Future<void> addRecurring(RecurringItem item) => _write(() async {
    final trimmed = item.title.trim();
    if (trimmed.isEmpty ||
        item.expectedAmount <= 0 ||
        walletById(item.walletId) == null) {
      throw ArgumentError('Invalid recurring item');
    }
    if (_recurringItems.any((entry) => entry.id == item.id)) {
      throw StateError('Duplicate recurring ID');
    }
    final normalized = item.copyWith(title: trimmed);
    await _store?.saveRecurring(normalized);
    _recurringItems.add(normalized);
    _recurringItems.sort(_earliestRecurringFirst);
    return true;
  });

  Future<void> updateRecurring(RecurringItem item) => _write(() async {
    final index = _recurringItems.indexWhere((entry) => entry.id == item.id);
    if (index == -1) return false;
    final trimmed = item.title.trim();
    if (trimmed.isEmpty ||
        item.expectedAmount <= 0 ||
        walletById(item.walletId) == null) {
      throw ArgumentError('Invalid recurring item');
    }
    final normalized = item.copyWith(title: trimmed);
    await _store?.saveRecurring(normalized);
    _recurringItems[index] = normalized;
    _recurringItems.sort(_earliestRecurringFirst);
    return true;
  });

  Future<void> deleteRecurring(String id) => _write(() async {
    final index = _recurringItems.indexWhere((entry) => entry.id == id);
    if (index == -1) return false;
    await _store?.deleteRecurring(id);
    _recurringItems.removeAt(index);
    return true;
  });

  Future<TransactionItem?> confirmRecurring(
    String id, {
    int? actualAmount,
    String? walletId,
    DateTime? dateTime,
  }) async {
    TransactionItem? created;
    await _write(() async {
      final index = _recurringItems.indexWhere((entry) => entry.id == id);
      if (index == -1) return false;
      final item = _recurringItems[index];
      final amount = actualAmount ?? item.expectedAmount;
      final chosenWalletId = walletId ?? item.walletId;
      if (amount <= 0 || walletById(chosenWalletId) == null) {
        throw ArgumentError('Invalid recurring confirmation');
      }
      var txIdNum = DateTime.now().microsecondsSinceEpoch;
      var txId = 'rec_${item.id}_$txIdNum';
      while (_transactions.any((tx) => tx.id == txId)) {
        txIdNum++;
        txId = 'rec_${item.id}_$txIdNum';
      }
      final tx = TransactionItem(
        id: txId,
        title: item.title,
        amount: amount,
        isExpense: item.isExpense,
        category: item.category,
        categoryId: item.categoryId,
        paymentMethod: item.paymentMethod,
        walletId: chosenWalletId,
        dateTime: dateTime ?? DateTime.now(),
        note: item.note,
      );
      final nextItem = item.advanceCycle();
      final nextGarden = _garden.rewardForEntry(DateTime.now());
      await _store?.saveTransaction(tx);
      await _store?.saveRecurring(nextItem);
      await _store?.saveGarden(nextGarden);
      _transactions.add(tx);
      _transactions.sort(_newestFirst);
      _recurringItems[index] = nextItem;
      _recurringItems.sort(_earliestRecurringFirst);
      _garden = nextGarden;
      created = tx;
      return true;
    });
    return created;
  }

  Future<void> skipRecurring(String id) => _write(() async {
    final index = _recurringItems.indexWhere((entry) => entry.id == id);
    if (index == -1) return false;
    final nextItem = _recurringItems[index].advanceCycle();
    await _store?.saveRecurring(nextItem);
    _recurringItems[index] = nextItem;
    _recurringItems.sort(_earliestRecurringFirst);
    return true;
  });

  Future<void> linkRecurringTransaction(
    String recurringId,
    String transactionId,
  ) => _write(() async {
    final index = _recurringItems.indexWhere((entry) => entry.id == recurringId);
    if (index == -1) return false;
    if (!_transactions.any((tx) => tx.id == transactionId)) {
      throw ArgumentError('Linked transaction does not exist');
    }
    final nextItem = _recurringItems[index].advanceCycle();
    await _store?.saveRecurring(nextItem);
    _recurringItems[index] = nextItem;
    _recurringItems.sort(_earliestRecurringFirst);
    return true;
  });

  Future<void> addTransaction(TransactionItem item) => _write(() async {
    if (_transactions.any((transaction) => transaction.id == item.id)) {
      throw StateError('Duplicate transaction ID');
    }
    final nextGarden = _garden.rewardForEntry(DateTime.now());
    await _store?.saveTransaction(item);
    await _store?.saveGarden(nextGarden);
    _transactions.add(item);
    _transactions.sort(_newestFirst);
    _garden = nextGarden;
    AppLogger.info(
      'Tx',
      'Thêm ${item.isExpense ? "chi" : "thu"} "${item.title}": ${item.amount} (${transactionCurrency(item)})',
    );
    return true;
  });

  Future<void> updatePreferences(AppPreferences next) => _write(() async {
    final prevBase = _preferences.baseCurrencyCode;
    final prevRates = _preferences.exchangeRatesToVnd;
    await _store?.savePreferences(next);
    _preferences = next;
    AppTheme.syncColors(
      paletteId: _preferences.themePaletteId,
      darkMode: _preferences.darkMode,
    );
    _refreshCategoryColors();
    if (prevBase != next.baseCurrencyCode) {
      AppLogger.info(
        'Currency',
        'Đổi đồng tiền chính: $prevBase -> ${next.baseCurrencyCode}',
      );
    }
    if (!mapEquals(prevRates, next.exchangeRatesToVnd)) {
      AppLogger.info(
        'Currency',
        'Cập nhật tỷ giá tùy chỉnh: ${next.exchangeRatesToVnd}',
      );
    }
    return true;
  });

  Future<void> toggleHideTotalBalance() => updatePreferences(
    _preferences.copyWith(hideTotalBalance: !_preferences.hideTotalBalance),
  );

  Future<bool> waterGarden() async {
    var watered = false;
    await _write(() async {
      if (_garden.waterDrops <= 0) return false;
      final nextGarden = _garden.waterPlant();
      await _store?.saveGarden(nextGarden);
      _garden = nextGarden;
      watered = true;
      return true;
    });
    return watered;
  }

  Future<void> updateTransaction(TransactionItem item) => _write(() async {
    final index = _transactions.indexWhere((entry) => entry.id == item.id);
    if (index == -1) return false;
    final existing = _transactions[index];
    final editedAmountOrWallet =
        existing.amount != item.amount || existing.walletId != item.walletId;
    final normalized = editedAmountOrWallet
        ? item.copyWith(clearSource: true)
        : item;
    await _store?.saveTransaction(normalized);
    _transactions[index] = normalized;
    _transactions.sort(_newestFirst);
    return true;
  });

  Future<Future<void> Function()?> deleteTransaction(String id) async {
    Future<void> Function()? undo;
    await _write(() async {
      final index = _transactions.indexWhere((entry) => entry.id == id);
      if (index == -1) return false;
      await _store?.deleteTransaction(id);
      final deleted = _transactions.removeAt(index);
      final revision = _restoreRevision;
      undo = () => _write(() async {
        if (revision != _restoreRevision ||
            _transactions.any((item) => item.id == id)) {
          throw StateError('Deletion is no longer reversible');
        }
        await _store?.saveTransaction(deleted);
        _transactions.add(deleted);
        _transactions.sort(_newestFirst);
        return true;
      });
      return true;
    });
    return undo;
  }

  static final Set<String> _defaultCategoryIds = {
    ...CategoryItem.defaultExpenseCategories.map((item) => item.id),
    ...CategoryItem.defaultIncomeCategories.map((item) => item.id),
  };

  bool isDefaultCategory(String id) => _defaultCategoryIds.contains(id);

  Future<void> addCategory(CategoryItem category) => _write(() async {
    final trimmed = category.name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Category name must not be empty');
    }
    final list = _categoriesFor(category);
    final duplicate = list.any(
      (item) => item.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Duplicate category name');
    }
    final normalized = CategoryItem(
      id: category.id,
      name: trimmed,
      subtitle: category.subtitle,
      icon: category.icon,
      backgroundColor: category.backgroundColor,
      iconColor: category.iconColor,
      isExpense: category.isExpense,
    );
    await _store?.saveCategory(normalized);
    list.add(normalized);
    return true;
  });

  Future<void> updateCategory(CategoryItem updated) => _write(() async {
    if (isDefaultCategory(updated.id)) {
      throw StateError('Default categories cannot be modified');
    }
    final trimmed = updated.name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Category name must not be empty');
    }
    final list = _categoriesFor(updated);
    final index = list.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      return false;
    }
    final duplicate = list.any(
      (item) =>
          item.id != updated.id &&
          item.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Duplicate category name');
    }
    final previous = list[index];
    final normalized = CategoryItem(
      id: updated.id,
      name: trimmed,
      subtitle: updated.subtitle,
      icon: updated.icon,
      backgroundColor: updated.backgroundColor,
      iconColor: updated.iconColor,
      isExpense: updated.isExpense,
    );
    await _store?.saveCategory(normalized);
    list[index] = normalized;
    if (previous.name != trimmed) {
      for (var i = 0; i < _transactions.length; i++) {
        final tx = _transactions[i];
        if (tx.isExpense == previous.isExpense && tx.category == previous.name) {
          final renamedTx = tx.copyWith(category: trimmed);
          await _store?.saveTransaction(renamedTx);
          _transactions[i] = renamedTx;
        }
      }
      for (var i = 0; i < _recurringItems.length; i++) {
        final item = _recurringItems[i];
        if (item.isExpense == previous.isExpense &&
            item.category == previous.name) {
          final renamedRecurring = item.copyWith(category: trimmed);
          await _store?.saveRecurring(renamedRecurring);
          _recurringItems[i] = renamedRecurring;
        }
      }
    }
    return true;
  });

  Future<void> deleteCategory(String id) => _write(() async {
    if (isDefaultCategory(id)) {
      throw StateError('Default categories cannot be deleted');
    }
    var removed = false;
    for (final list in [_expenseCategories, _incomeCategories]) {
      final index = list.indexWhere((item) => item.id == id);
      if (index != -1) {
        await _store?.deleteCategory(id);
        list.removeAt(index);
        removed = true;
        break;
      }
    }
    if (!removed) {
      return false;
    }
    final relatedBudgetKeys = _budgets.entries
        .where((entry) => entry.value.categoryId == id)
        .map((entry) => entry.key)
        .toList();
    for (final key in relatedBudgetKeys) {
      await _store?.deleteBudget(key);
      _budgets.remove(key);
    }
    return true;
  });

  CategoryBudget? budgetFor(
    String categoryId,
    DateTime month, {
    required bool recurring,
  }) =>
      _budgets[CategoryBudget(
        categoryId: categoryId,
        limit: 0,
        month: recurring ? null : month,
      ).key];

  CategoryBudget? effectiveBudget(String categoryId, DateTime month) =>
      budgetFor(categoryId, month, recurring: false) ??
      budgetFor(categoryId, month, recurring: true);

  int spentForCategory(String name, DateTime month) => _transactions
      .where(
        (item) =>
            item.isExpense &&
            item.category == name &&
            item.dateTime.year == month.year &&
            item.dateTime.month == month.month,
      )
      .fold(
        0,
        (sum, item) => sum + convertToBase(item.amount, transactionCurrency(item)),
      );

  Future<void> saveBudget(CategoryBudget budget) => _write(() async {
    if (budget.limit <= 0 ||
        !_expenseCategories.any((item) => item.id == budget.categoryId)) {
      throw ArgumentError('Invalid category budget');
    }
    await _store?.saveBudget(budget);
    _budgets[budget.key] = budget;
    return true;
  });

  Future<void> deleteBudget(CategoryBudget budget) => _write(() async {
    await _store?.deleteBudget(budget.key);
    return _budgets.remove(budget.key) != null;
  });

  Future<BudgetBackup> exportBackup() async {
    await _pendingWrite;
    final defaults = {
      ...CategoryItem.defaultExpenseCategories.map((item) => item.id),
      ...CategoryItem.defaultIncomeCategories.map((item) => item.id),
    };
    return BudgetBackup(
      initialBalance: defaultWallet.initialBalance,
      transactions: transactions,
      categories: [
        ..._expenseCategories,
        ..._incomeCategories,
      ].where((item) => !defaults.contains(item.id)).toList(),
      budgets: _budgets.values.toList(),
      wallets: wallets,
      transfers: transfers,
      debts: debts,
      recurringItems: recurringItems,
      preferences: _preferences,
      garden: _garden,
    );
  }

  Future<void> restoreBackup(BudgetBackup backup) => _write(() async {
    await _store?.restore(backup);
    _restoreRevision++;
    _initialBalance = backup.initialBalance;
    _transactions
      ..clear()
      ..addAll(backup.transactions)
      ..sort(_newestFirst);
    _expenseCategories
      ..clear()
      ..addAll(CategoryItem.defaultExpenseCategories);
    _incomeCategories
      ..clear()
      ..addAll(CategoryItem.defaultIncomeCategories);
    _preferences = backup.preferences;
    AppTheme.syncColors(
      paletteId: _preferences.themePaletteId,
      darkMode: _preferences.darkMode,
    );
    _refreshCategoryColors();
    for (final category in backup.categories) {
      _categoriesFor(category).add(category);
    }
    _budgets
      ..clear()
      ..addEntries(backup.budgets.map((item) => MapEntry(item.key, item)));
    _wallets
      ..clear()
      ..addAll(backup.wallets);
    _ensureDefaultWallet(backup.initialBalance);
    _transfers
      ..clear()
      ..addAll(backup.transfers)
      ..sort(_newestTransferFirst);
    _debts
      ..clear()
      ..addAll(backup.debts)
      ..sort(_newestDebtFirst);
    _recurringItems
      ..clear()
      ..addAll(backup.recurringItems)
      ..sort(_earliestRecurringFirst);
    _preferences = backup.preferences;
    _garden = backup.garden;
    AppLogger.info(
      'Backup',
      'Khôi phục ${backup.transactions.length} giao dịch, ${backup.wallets.length} ví (base=${_preferences.baseCurrencyCode})',
    );
    return true;
  });

  Future<void> clearAllData() => _write(() async {
    await _store?.clearAll();
    _restoreRevision++;
    _initialBalance = 0;
    _transactions.clear();
    _expenseCategories
      ..clear()
      ..addAll(CategoryItem.defaultExpenseCategories);
    _incomeCategories
      ..clear()
      ..addAll(CategoryItem.defaultIncomeCategories);
    _budgets.clear();
    _wallets
      ..clear()
      ..add(Wallet.defaultWallet());
    _transfers.clear();
    _debts.clear();
    _recurringItems.clear();
    _preferences = const AppPreferences();
    _garden = const LuckyGardenState();
    AppTheme.syncColors(
      paletteId: _preferences.themePaletteId,
      darkMode: _preferences.darkMode,
    );
    _refreshCategoryColors();
    AppLogger.warn('Data', 'Đã xóa toàn bộ dữ liệu ứng dụng về mặc định');
    return true;
  });

  List<CategoryItem> _categoriesFor(CategoryItem category) =>
      category.isExpense ? _expenseCategories : _incomeCategories;

  void _refreshCategoryColors() {
    final defaults = {
      for (final item in CategoryItem.defaultExpenseCategories) item.id: item,
      for (final item in CategoryItem.defaultIncomeCategories) item.id: item,
    };
    for (final list in [_expenseCategories, _incomeCategories]) {
      for (var i = 0; i < list.length; i++) {
        final item = list[i];
        list[i] =
            defaults[item.id] ??
            CategoryItem.custom(
              id: item.id,
              name: item.name,
              isExpense: item.isExpense,
            );
      }
    }
  }

  void _ensureDefaultWallet(int fallbackInitialBalance) {
    final defaultIndex = _wallets.indexWhere(
      (w) => w.isDefault || w.id == Wallet.defaultWalletId,
    );
    if (defaultIndex == -1) {
      _wallets.insert(
        0,
        Wallet.defaultWallet(initialBalance: fallbackInitialBalance),
      );
      return;
    }
    final existing = _wallets.removeAt(defaultIndex);
    _wallets.insert(
      0,
      existing.isDefault ? existing : existing.copyWith(isDefault: true),
    );
  }

  static int _newestFirst(TransactionItem first, TransactionItem second) {
    final dateOrder = second.dateTime.compareTo(first.dateTime);
    return dateOrder == 0 ? second.id.compareTo(first.id) : dateOrder;
  }

  static int _newestTransferFirst(
    WalletTransfer first,
    WalletTransfer second,
  ) {
    final dateOrder = second.dateTime.compareTo(first.dateTime);
    return dateOrder == 0 ? second.id.compareTo(first.id) : dateOrder;
  }

  static int _newestDebtFirst(DebtRecord first, DebtRecord second) {
    final dateOrder = second.dateTime.compareTo(first.dateTime);
    return dateOrder == 0 ? second.id.compareTo(first.id) : dateOrder;
  }

  static int _earliestRecurringFirst(
    RecurringItem first,
    RecurringItem second,
  ) {
    final dateOrder = first.nextDueDate.compareTo(second.nextDueDate);
    return dateOrder == 0 ? first.id.compareTo(second.id) : dateOrder;
  }

  // Serialize writes and keep the queue usable when one write fails.
  Future<void> _write(Future<bool> Function() change) {
    final write = _pendingWrite.then((_) async {
      if (await change() && !_disposed) notifyListeners();
    });
    _pendingWrite = write.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        AppLogger.error('Storage', 'Lỗi ghi dữ liệu', error, stack);
      },
    );
    return write;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
