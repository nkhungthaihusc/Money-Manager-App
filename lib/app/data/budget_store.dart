import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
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
                  key.startsWith(_transactionPrefix) ||
                  key.startsWith(_categoryPrefix) ||
                  key.startsWith(_budgetPrefix) ||
                  key.startsWith('restore/')),
        )
        .toList();
    try {
      await _box.deleteAll(obsolete);
    } catch (error) {
      debugPrint('Could not clean up old backup records: $error');
    }
  }
}
