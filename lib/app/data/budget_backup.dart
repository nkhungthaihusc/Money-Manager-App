import 'dart:convert';

import 'package:money_manager_app/app/models/app_preferences.dart';
import 'package:money_manager_app/features/debts/models/debt_record.dart';
import 'package:money_manager_app/features/garden/models/lucky_garden_state.dart';
import 'package:money_manager_app/features/recurring/models/recurring_item.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/wallets/models/wallet.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';

class BudgetBackup {
  const BudgetBackup({
    required this.initialBalance,
    required this.transactions,
    required this.categories,
    required this.budgets,
    this.wallets = const [],
    this.transfers = const [],
    this.debts = const [],
    this.recurringItems = const [],
    this.preferences = const AppPreferences(),
    this.garden = const LuckyGardenState(),
  });

  final int initialBalance;
  final List<TransactionItem> transactions;
  final List<CategoryItem> categories;
  final List<CategoryBudget> budgets;
  final List<Wallet> wallets;
  final List<WalletTransfer> transfers;
  final List<DebtRecord> debts;
  final List<RecurringItem> recurringItems;
  final AppPreferences preferences;
  final LuckyGardenState garden;

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'format': 'app.apporo.budgetmanager',
    'version': 1,
    'initialBalance': initialBalance,
    'transactions': transactions.map(transactionRecord).toList(),
    'categories': categories.map(categoryRecord).toList(),
    'budgets': budgets.map(budgetRecord).toList(),
    if (wallets.isNotEmpty) 'wallets': wallets.map(walletRecord).toList(),
    if (transfers.isNotEmpty)
      'transfers': transfers.map(transferRecord).toList(),
    if (debts.isNotEmpty) 'debts': debts.map(debtRecord).toList(),
    if (recurringItems.isNotEmpty)
      'recurringItems': recurringItems.map(recurringRecord).toList(),
    'preferences': preferences.toMap(),
    'garden': garden.toMap(),
  });

  static BudgetBackup decode(String source) {
    try {
      final data = jsonDecode(source) as Map<String, dynamic>;
      if (data['format'] != 'app.apporo.budgetmanager' ||
          data['version'] != 1) {
        throw const FormatException('Unsupported backup');
      }
      final transactions = (data['transactions'] as List)
          .map((item) => readTransaction(item as Map))
          .toList(growable: false);
      final categories = (data['categories'] as List)
          .map((item) => readCategory(item as Map))
          .toList(growable: false);
      final budgets = (data['budgets'] as List)
          .map((item) => readBudget(item as Map))
          .toList(growable: false);
      final rawWallets = data['wallets'] as List?;
      final wallets = rawWallets == null
          ? const <Wallet>[]
          : rawWallets
                .map((item) => readWallet(item as Map))
                .toList(growable: false);
      final rawTransfers = data['transfers'] as List?;
      final transfers = rawTransfers == null
          ? const <WalletTransfer>[]
          : rawTransfers
                .map((item) => readTransfer(item as Map))
                .toList(growable: false);
      final rawDebts = data['debts'] as List?;
      final debts = rawDebts == null
          ? const <DebtRecord>[]
          : rawDebts.map((item) => readDebt(item as Map)).toList(growable: false);
      final rawRecurring = data['recurringItems'] as List?;
      final recurringItems = rawRecurring == null
          ? const <RecurringItem>[]
          : rawRecurring
                .map((item) => readRecurring(item as Map))
                .toList(growable: false);
      final defaults = [
        ...CategoryItem.defaultExpenseCategories,
        ...CategoryItem.defaultIncomeCategories,
      ];
      final categoryIds = defaults.map((item) => item.id).toSet();
      final expenseIds = {
        ...CategoryItem.defaultExpenseCategories.map((item) => item.id),
        ...categories.where((item) => item.isExpense).map((item) => item.id),
      };
      final transactionIds = <String>{};
      final budgetKeys = <String>{};
      final walletIds = <String>{};
      final transferIds = <String>{};
      final debtIds = <String>{};
      final recurringIds = <String>{};
      if (transactions.any(
            (item) =>
                item.id.isEmpty ||
                item.amount <= 0 ||
                !transactionIds.add(item.id),
          ) ||
          categories.any(
            (item) =>
                item.id.isEmpty ||
                item.name.trim().isEmpty ||
                !categoryIds.add(item.id),
          ) ||
          budgets.any(
            (item) =>
                item.limit <= 0 ||
                !expenseIds.contains(item.categoryId) ||
                !budgetKeys.add(item.key),
          ) ||
          wallets.any(
            (item) =>
                item.id.isEmpty ||
                item.name.trim().isEmpty ||
                !walletIds.add(item.id),
          ) ||
          transfers.any(
            (item) =>
                item.id.isEmpty ||
                item.amount <= 0 ||
                (item.destinationAmount != null &&
                    item.destinationAmount! <= 0) ||
                item.fee < 0 ||
                item.fromWalletId == item.toWalletId ||
                !transferIds.add(item.id),
          ) ||
          debts.any(
            (item) =>
                item.id.isEmpty ||
                item.counterparty.trim().isEmpty ||
                item.totalAmount <= 0 ||
                !debtIds.add(item.id) ||
                item.payments.any((p) => p.id.isEmpty || p.amount <= 0),
          ) ||
          recurringItems.any(
            (item) =>
                item.id.isEmpty ||
                item.title.trim().isEmpty ||
                item.expectedAmount <= 0 ||
                !recurringIds.add(item.id),
          )) {
        throw const FormatException('Invalid backup records');
      }
      final rawPref = data['preferences'] as Map?;
      final preferences = rawPref == null
          ? const AppPreferences()
          : AppPreferences.fromMap(rawPref);
      final rawGarden = data['garden'] as Map?;
      final garden = rawGarden == null
          ? const LuckyGardenState()
          : LuckyGardenState.fromMap(rawGarden);
      return BudgetBackup(
        initialBalance: data['initialBalance'] as int,
        transactions: transactions,
        categories: categories,
        budgets: budgets,
        wallets: wallets,
        transfers: transfers,
        debts: debts,
        recurringItems: recurringItems,
        preferences: preferences,
        garden: garden,
      );
    } on TypeError {
      throw const FormatException('Invalid backup records');
    }
  }

  static Map<String, Object?> transactionRecord(TransactionItem item) => {
    'id': item.id,
    'title': item.title,
    'amount': item.amount,
    'isExpense': item.isExpense,
    'category': item.category,
    if (item.categoryId != null) 'categoryId': item.categoryId,
    'paymentMethod': item.paymentMethod,
    if (item.walletId != null) 'walletId': item.walletId,
    'dateTime': item.dateTime.toIso8601String(),
    'note': item.note,
    if (item.sourceAmount != null) 'sourceAmount': item.sourceAmount,
    if (item.sourceCurrencyCode != null)
      'sourceCurrencyCode': item.sourceCurrencyCode,
  };

  static TransactionItem readTransaction(Map data) {
    final rawDate = data['dateTime'] as String;
    final date = DateTime.parse(rawDate);
    if (date.toIso8601String() != rawDate) {
      throw const FormatException('Invalid transaction date');
    }
    return TransactionItem(
      id: data['id'] as String,
      title: data['title'] as String,
      amount: data['amount'] as int,
      isExpense: data['isExpense'] as bool,
      category: data['category'] as String,
      categoryId: data['categoryId'] as String?,
      paymentMethod: data['paymentMethod'] as String,
      walletId: data['walletId'] as String?,
      dateTime: date,
      note: data['note'] as String?,
      sourceAmount: data['sourceAmount'] as int?,
      sourceCurrencyCode: data['sourceCurrencyCode'] as String?,
    );
  }

  static Map<String, Object?> categoryRecord(CategoryItem item) => {
    'id': item.id,
    'name': item.name,
    'isExpense': item.isExpense,
  };

  static CategoryItem readCategory(Map data) => CategoryItem.custom(
    id: data['id'] as String,
    name: data['name'] as String,
    isExpense: data['isExpense'] as bool,
  );

  static Map<String, Object?> budgetRecord(CategoryBudget item) => {
    'categoryId': item.categoryId,
    'limit': item.limit,
    'month': item.month?.toIso8601String(),
    if (item.currencyCode != 'VND') 'currencyCode': item.currencyCode,
  };

  static CategoryBudget readBudget(Map data) {
    final rawMonth = data['month'] as String?;
    final month = rawMonth == null ? null : DateTime.parse(rawMonth);
    if (month != null &&
        DateTime(month.year, month.month).toIso8601String() != rawMonth) {
      throw const FormatException('Invalid budget month');
    }
    return CategoryBudget(
      categoryId: data['categoryId'] as String,
      limit: data['limit'] as int,
      month: month,
      currencyCode: (data['currencyCode'] as String?) ?? 'VND',
    );
  }

  static Map<String, Object?> walletRecord(Wallet item) => {
    'id': item.id,
    'name': item.name,
    'type': item.type.name,
    'initialBalance': item.initialBalance,
    'currencyCode': item.currencyCode,
    'isDefault': item.isDefault,
    if (item.sourceInitialBalance != null)
      'sourceInitialBalance': item.sourceInitialBalance,
    if (item.sourceCurrencyCode != null)
      'sourceCurrencyCode': item.sourceCurrencyCode,
  };

  static Wallet readWallet(Map data) => Wallet(
    id: data['id'] as String,
    name: data['name'] as String,
    type: WalletType.fromName(data['type'] as String?),
    initialBalance: data['initialBalance'] as int,
    currencyCode: (data['currencyCode'] as String?) ?? 'VND',
    isDefault: (data['isDefault'] as bool?) ?? false,
    sourceInitialBalance: data['sourceInitialBalance'] as int?,
    sourceCurrencyCode: data['sourceCurrencyCode'] as String?,
  );

  static Map<String, Object?> transferRecord(WalletTransfer item) => {
    'id': item.id,
    'fromWalletId': item.fromWalletId,
    'toWalletId': item.toWalletId,
    'amount': item.amount,
    if (item.destinationAmount != null)
      'destinationAmount': item.destinationAmount,
    'fee': item.fee,
    'dateTime': item.dateTime.toIso8601String(),
    'note': item.note,
  };

  static WalletTransfer readTransfer(Map data) {
    final rawDate = data['dateTime'] as String;
    final date = DateTime.parse(rawDate);
    if (date.toIso8601String() != rawDate) {
      throw const FormatException('Invalid transfer date');
    }
    return WalletTransfer(
      id: data['id'] as String,
      fromWalletId: data['fromWalletId'] as String,
      toWalletId: data['toWalletId'] as String,
      amount: data['amount'] as int,
      destinationAmount: data['destinationAmount'] as int?,
      fee: (data['fee'] as int?) ?? 0,
      dateTime: date,
      note: data['note'] as String?,
    );
  }

  static Map<String, Object?> debtRecord(DebtRecord item) => {
    'id': item.id,
    'counterparty': item.counterparty,
    'direction': item.direction.name,
    'totalAmount': item.totalAmount,
    'walletId': item.walletId,
    'dateTime': item.dateTime.toIso8601String(),
    'note': item.note,
    if (item.sourceTransactionId != null)
      'sourceTransactionId': item.sourceTransactionId,
    'affectsWallet': item.affectsWallet,
    'payments': item.payments.map(debtPaymentRecord).toList(),
  };

  static Map<String, Object?> debtPaymentRecord(DebtPayment payment) => {
    'id': payment.id,
    'amount': payment.amount,
    'walletId': payment.walletId,
    'dateTime': payment.dateTime.toIso8601String(),
    'note': payment.note,
  };

  static DebtRecord readDebt(Map data) {
    final rawDate = data['dateTime'] as String;
    final date = DateTime.parse(rawDate);
    if (date.toIso8601String() != rawDate) {
      throw const FormatException('Invalid debt date');
    }
    final rawPayments = data['payments'] as List? ?? const [];
    return DebtRecord(
      id: data['id'] as String,
      counterparty: data['counterparty'] as String,
      direction: DebtDirection.fromName(data['direction'] as String?),
      totalAmount: data['totalAmount'] as int,
      walletId: data['walletId'] as String,
      dateTime: date,
      note: data['note'] as String?,
      sourceTransactionId: data['sourceTransactionId'] as String?,
      affectsWallet: (data['affectsWallet'] as bool?) ?? true,
      payments: rawPayments
          .map((item) => readDebtPayment(item as Map))
          .toList(growable: false),
    );
  }

  static DebtPayment readDebtPayment(Map data) {
    final rawDate = data['dateTime'] as String;
    final date = DateTime.parse(rawDate);
    if (date.toIso8601String() != rawDate) {
      throw const FormatException('Invalid debt payment date');
    }
    return DebtPayment(
      id: data['id'] as String,
      amount: data['amount'] as int,
      walletId: data['walletId'] as String,
      dateTime: date,
      note: data['note'] as String?,
    );
  }

  static Map<String, Object?> recurringRecord(RecurringItem item) => {
    'id': item.id,
    'title': item.title,
    'expectedAmount': item.expectedAmount,
    'isExpense': item.isExpense,
    'category': item.category,
    if (item.categoryId != null) 'categoryId': item.categoryId,
    'walletId': item.walletId,
    'paymentMethod': item.paymentMethod,
    'frequency': item.frequency.name,
    'nextDueDate': item.nextDueDate.toIso8601String(),
    'note': item.note,
  };

  static RecurringItem readRecurring(Map data) {
    final rawDate = data['nextDueDate'] as String;
    final date = DateTime.parse(rawDate);
    if (date.toIso8601String() != rawDate) {
      throw const FormatException('Invalid recurring due date');
    }
    return RecurringItem(
      id: data['id'] as String,
      title: data['title'] as String,
      expectedAmount: data['expectedAmount'] as int,
      isExpense: data['isExpense'] as bool,
      category: data['category'] as String,
      categoryId: data['categoryId'] as String?,
      walletId: data['walletId'] as String,
      paymentMethod: data['paymentMethod'] as String,
      frequency: RecurringFrequency.fromName(data['frequency'] as String?),
      nextDueDate: date,
      note: data['note'] as String?,
    );
  }
}
