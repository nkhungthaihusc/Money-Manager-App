import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/app/models/app_preferences.dart';
import 'package:money_manager_app/features/debts/models/debt_record.dart';
import 'package:money_manager_app/features/garden/models/lucky_garden_state.dart';
import 'package:money_manager_app/features/recurring/models/recurring_item.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/wallets/models/wallet.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:path_provider/path_provider.dart';

class BudgetStore {
  BudgetStore(this._box)
    : _namespace = _box.get(_namespaceKey, defaultValue: '') as String;

  static const boxName = 'budget';
  static const _namespaceKey = 'active_namespace';
  static const _balanceKey = 'initial_balance';
  static const _transactionPrefix = 'transaction/';
  static const _categoryPrefix = 'category/';
  static const _budgetPrefix = 'category_budget/';
  static const _walletPrefix = 'wallet/';
  static const _transferPrefix = 'transfer/';
  static const _debtPrefix = 'debt/';
  static const _recurringPrefix = 'recurring/';
  static const _preferencesKey = 'app_preferences';
  static const _gardenKey = 'lucky_garden';
  final Box<dynamic> _box;
  String _namespace;

  static Future<BudgetStore> open() async {
    if (!kIsWeb) {
      final directory = await getApplicationDocumentsDirectory();
      Hive.init(directory.path);
    }
    return BudgetStore(await Hive.openBox<dynamic>(boxName));
  }

  int get initialBalance =>
      _box.get('$_namespace$_balanceKey', defaultValue: 0) as int;
  Iterable<TransactionItem> get transactions =>
      _records(_transactionPrefix).map(BudgetBackup.readTransaction);
  Iterable<CategoryItem> get customCategories =>
      _records(_categoryPrefix).map(BudgetBackup.readCategory);
  Iterable<CategoryBudget> get budgets =>
      _records(_budgetPrefix).map(BudgetBackup.readBudget);
  Iterable<Wallet> get wallets =>
      _records(_walletPrefix).map(BudgetBackup.readWallet);
  Iterable<WalletTransfer> get transfers =>
      _records(_transferPrefix).map(BudgetBackup.readTransfer);
  Iterable<DebtRecord> get debts =>
      _records(_debtPrefix).map(BudgetBackup.readDebt);
  Iterable<RecurringItem> get recurringItems =>
      _records(_recurringPrefix).map(BudgetBackup.readRecurring);
  AppPreferences get preferences {
    final raw = _box.get('$_namespace$_preferencesKey');
    return raw is Map ? AppPreferences.fromMap(raw) : const AppPreferences();
  }

  LuckyGardenState get garden {
    final raw = _box.get('$_namespace$_gardenKey');
    return raw is Map ? LuckyGardenState.fromMap(raw) : const LuckyGardenState();
  }

  Iterable<Map> _records(String prefix) => _box.keys
      .whereType<String>()
      .where((key) => key.startsWith('$_namespace$prefix'))
      .map((key) => _box.get(key) as Map);

  Future<void> saveBalance(int amount) =>
      _box.put('$_namespace$_balanceKey', amount);
  Future<void> saveTransaction(TransactionItem item) => _box.put(
    '$_namespace$_transactionPrefix${item.id}',
    BudgetBackup.transactionRecord(item),
  );
  Future<void> deleteTransaction(String id) =>
      _box.delete('$_namespace$_transactionPrefix$id');
  Future<void> saveCategory(CategoryItem item) => _box.put(
    '$_namespace$_categoryPrefix${item.id}',
    BudgetBackup.categoryRecord(item),
  );
  Future<void> deleteCategory(String id) =>
      _box.delete('$_namespace$_categoryPrefix$id');
  Future<void> saveBudget(CategoryBudget item) => _box.put(
    '$_namespace$_budgetPrefix${item.key}',
    BudgetBackup.budgetRecord(item),
  );
  Future<void> deleteBudget(String key) =>
      _box.delete('$_namespace$_budgetPrefix$key');
  Future<void> saveWallet(Wallet item) => _box.put(
    '$_namespace$_walletPrefix${item.id}',
    BudgetBackup.walletRecord(item),
  );
  Future<void> deleteWallet(String id) =>
      _box.delete('$_namespace$_walletPrefix$id');
  Future<void> saveTransfer(WalletTransfer item) => _box.put(
    '$_namespace$_transferPrefix${item.id}',
    BudgetBackup.transferRecord(item),
  );
  Future<void> deleteTransfer(String id) =>
      _box.delete('$_namespace$_transferPrefix$id');
  Future<void> saveDebt(DebtRecord item) => _box.put(
    '$_namespace$_debtPrefix${item.id}',
    BudgetBackup.debtRecord(item),
  );
  Future<void> deleteDebt(String id) =>
      _box.delete('$_namespace$_debtPrefix$id');
  Future<void> saveRecurring(RecurringItem item) => _box.put(
    '$_namespace$_recurringPrefix${item.id}',
    BudgetBackup.recurringRecord(item),
  );
  Future<void> deleteRecurring(String id) =>
      _box.delete('$_namespace$_recurringPrefix$id');
  Future<void> savePreferences(AppPreferences item) =>
      _box.put('$_namespace$_preferencesKey', item.toMap());
  Future<void> saveGarden(LuckyGardenState item) =>
      _box.put('$_namespace$_gardenKey', item.toMap());

  Future<void> restore(BudgetBackup backup) async {
    var revision = DateTime.now().microsecondsSinceEpoch;
    var next = 'restore/$revision/';
    while (_box.containsKey('$next$_balanceKey')) {
      next = 'restore/${++revision}/';
    }
    final records = <String, Object?>{
      '$next$_balanceKey': backup.initialBalance,
      for (final item in backup.transactions)
        '$next$_transactionPrefix${item.id}': BudgetBackup.transactionRecord(
          item,
        ),
      for (final item in backup.categories)
        '$next$_categoryPrefix${item.id}': BudgetBackup.categoryRecord(item),
      for (final item in backup.budgets)
        '$next$_budgetPrefix${item.key}': BudgetBackup.budgetRecord(item),
      for (final item in backup.wallets)
        '$next$_walletPrefix${item.id}': BudgetBackup.walletRecord(item),
      for (final item in backup.transfers)
        '$next$_transferPrefix${item.id}': BudgetBackup.transferRecord(item),
      for (final item in backup.debts)
        '$next$_debtPrefix${item.id}': BudgetBackup.debtRecord(item),
      for (final item in backup.recurringItems)
        '$next$_recurringPrefix${item.id}': BudgetBackup.recurringRecord(item),
      '$next$_preferencesKey': backup.preferences.toMap(),
      '$next$_gardenKey': backup.garden.toMap(),
    };
    // Stage the imported data before switching the active database records.
    await _box.putAll(records);
    await _box.put(_namespaceKey, next);
    _namespace = next;
    final obsolete = _box.keys
        .whereType<String>()
        .where(
          (key) =>
              !key.startsWith(next) &&
              (key == _balanceKey ||
                  key == _preferencesKey ||
                  key == _gardenKey ||
                  key.startsWith(_transactionPrefix) ||
                  key.startsWith(_categoryPrefix) ||
                  key.startsWith(_budgetPrefix) ||
                  key.startsWith(_walletPrefix) ||
                  key.startsWith(_transferPrefix) ||
                  key.startsWith(_debtPrefix) ||
                  key.startsWith(_recurringPrefix) ||
                  key.startsWith('restore/')),
        )
        .toList();
    try {
      await _box.deleteAll(obsolete);
    } catch (error) {
      debugPrint('Could not clean up old backup records: $error');
    }
  }

  Future<void> clearAll() async {
    await _box.clear();
    _namespace = '';
  }
}
