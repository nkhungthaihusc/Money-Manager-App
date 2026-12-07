import 'package:flutter/foundation.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/app/data/budget_store.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';

class AppState extends ChangeNotifier {
  AppState({BudgetStore? store}) : _store = store {
    if (store == null) return;

    _initialBalance = store.initialBalance;
    _transactions.addAll(store.transactions);
    _transactions.sort(_newestFirst);
    for (final category in store.customCategories) {
      _categoriesFor(category).add(category);
    }
    _budgets.addEntries(store.budgets.map((item) => MapEntry(item.key, item)));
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
  Future<void> _pendingWrite = Future<void>.value();
  final Map<String, CategoryBudget> _budgets = {};
  int _restoreRevision = 0;
  bool _disposed = false;

  int get initialBalance => _initialBalance;
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);
  List<CategoryItem> get expenseCategories =>
      List.unmodifiable(_expenseCategories);
  List<CategoryItem> get incomeCategories =>
      List.unmodifiable(_incomeCategories);

  int get totalIncome {
    return _transactions
        .where((t) => !t.isExpense)
        .fold(0, (sum, t) => sum + t.amount);
  }

  int get totalExpense {
    return _transactions
        .where((t) => t.isExpense)
        .fold(0, (sum, t) => sum + t.amount);
  }

  int get currentBalance {
    return _initialBalance + totalIncome - totalExpense;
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
    return true;
  });

  Future<void> addTransaction(TransactionItem item) => _write(() async {
    if (_transactions.any((transaction) => transaction.id == item.id)) {
      throw StateError('Duplicate transaction ID');
    }
    await _store?.saveTransaction(item);
    _transactions.add(item);
    _transactions.sort(_newestFirst);
    return true;
  });

  Future<void> updateTransaction(TransactionItem item) => _write(() async {
    final index = _transactions.indexWhere((entry) => entry.id == item.id);
    if (index == -1) return false;
    await _store?.saveTransaction(item);
    _transactions[index] = item;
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
      .fold(0, (sum, item) => sum + item.amount);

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
      initialBalance: _initialBalance,
      transactions: transactions,
      categories: [
        ..._expenseCategories,
        ..._incomeCategories,
      ].where((item) => !defaults.contains(item.id)).toList(),
      budgets: _budgets.values.toList(),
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
    for (final category in backup.categories) {
      _categoriesFor(category).add(category);
    }
    _budgets
      ..clear()
      ..addEntries(backup.budgets.map((item) => MapEntry(item.key, item)));
    return true;
  });

  List<CategoryItem> _categoriesFor(CategoryItem category) =>
      category.isExpense ? _expenseCategories : _incomeCategories;

  static int _newestFirst(TransactionItem first, TransactionItem second) {
    final dateOrder = second.dateTime.compareTo(first.dateTime);
    return dateOrder == 0 ? second.id.compareTo(first.id) : dateOrder;
  }

  // Serialize writes and keep the queue usable when one write fails.
  Future<void> _write(Future<bool> Function() change) {
    final write = _pendingWrite.then((_) async {
      if (await change() && !_disposed) notifyListeners();
    });
    _pendingWrite = write.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return write;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
