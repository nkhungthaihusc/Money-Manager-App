import 'dart:convert';

import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';

class BudgetBackup {
  const BudgetBackup({
    required this.initialBalance,
    required this.transactions,
    required this.categories,
    required this.budgets,
  });

  final int initialBalance;
  final List<TransactionItem> transactions;
  final List<CategoryItem> categories;
  final List<CategoryBudget> budgets;

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'format': 'app.apporo.budgetmanager',
    'version': 1,
    'initialBalance': initialBalance,
    'transactions': transactions.map(transactionRecord).toList(),
    'categories': categories.map(categoryRecord).toList(),
    'budgets': budgets.map(budgetRecord).toList(),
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
          )) {
        throw const FormatException('Invalid backup records');
      }
      return BudgetBackup(
        initialBalance: data['initialBalance'] as int,
        transactions: transactions,
        categories: categories,
        budgets: budgets,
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
    'dateTime': item.dateTime.toIso8601String(),
    'note': item.note,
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
      dateTime: date,
      note: data['note'] as String?,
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
    );
  }
}
