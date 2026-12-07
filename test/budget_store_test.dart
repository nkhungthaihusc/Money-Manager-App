import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/app/data/budget_store.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';

void main() {
  test(
    'Legacy duplicate names do not consume either category budget',
    () async {
      final state = AppState();
      addTearDown(state.dispose);
      final month = DateTime(2026, 11);
      final legacy = TransactionItem(
        id: 'legacy',
        title: 'Ăn trưa',
        amount: 30000,
        isExpense: true,
        category: 'Ăn uống',
        dateTime: month,
      );
      final duplicate = CategoryItem.custom(
        id: 'other-food',
        name: 'Ăn uống',
        isExpense: true,
      );
      await expectLater(state.addCategory(duplicate), throwsArgumentError);
      final backup = BudgetBackup(
        initialBalance: 0,
        transactions: [
          legacy,
          legacy.copyWith(id: 'linked', categoryId: 'food'),
        ],
        categories: [duplicate],
        budgets: [],
      );
      await state.restoreBackup(BudgetBackup.decode(backup.encode()));
      expect(state.totalExpense, 60000);
      expect(state.spentForCategory('food', month), 30000);
      expect(state.spentForCategory('other-food', month), 0);
    },
  );

  test(
    'JSON restore replaces records and preserves recurring and monthly limits',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'budget_backup_test_',
      );
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });

      Future<AppState> openState() async => AppState(
        store: BudgetStore(await Hive.openBox<dynamic>(BudgetStore.boxName)),
      );
      final state = await openState();
      final month = DateTime(2026, 11);
      final later = DateTime(2026, 12);
      final expense = TransactionItem(
        id: 'test',
        title: 'Đi chợ',
        amount: 90000,
        isExpense: true,
        category: 'Ăn uống',
        dateTime: month,
      );
      await state.addTransaction(expense);
      await state.updateInitialBalance(200000);
      await state.addCategory(
        CategoryItem.custom(id: 'study', name: 'Học tập', isExpense: true),
      );
      await state.saveBudget(
        const CategoryBudget(categoryId: 'food', limit: 300000),
      );
      await state.saveBudget(
        CategoryBudget(categoryId: 'food', limit: 150000, month: month),
      );
      final json = (await state.exportBackup()).encode();
      expect(() => BudgetBackup.decode('{"version":2}'), throwsFormatException);
      expect(state.effectiveBudget('food', month)!.limit, 150000);
      expect(state.effectiveBudget('food', later)!.limit, 300000);
      expect(state.spentForCategory('food', month), 90000);
      expect(state.spentForCategory('food', later), 0);

      final undo = await state.deleteTransaction('test');
      await undo!();
      expect(state.transactions.single.amount, 90000);
      await state.deleteTransaction('test');
      await state.addTransaction(expense.copyWith(id: 'other'));
      await state.updateInitialBalance(1);
      await state.restoreBackup(BudgetBackup.decode(json));
      await expectLater(undo(), throwsStateError);
      state.dispose();
      await Hive.close();

      final restored = await openState();
      expect(restored.transactions.single.id, 'test');
      expect(restored.currentBalance, 110000);
      expect(restored.expenseCategories.last.name, 'Học tập');
      expect(restored.effectiveBudget('food', month)!.limit, 150000);
      expect(restored.effectiveBudget('food', later)!.limit, 300000);
      await restored.deleteBudget(restored.effectiveBudget('food', month)!);
      expect(restored.effectiveBudget('food', month)!.limit, 300000);
      restored.dispose();
    },
  );

  test(
    'Hive restores transaction edits, deletions, categories and balance',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'budget_store_test_',
      );
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });

      Future<AppState> openState() async => AppState(
        store: BudgetStore(await Hive.openBox<dynamic>(BudgetStore.boxName)),
      );

      final first = await openState();
      expect(first.initialBalance, 0);
      expect(first.transactions, isEmpty);
      final date = DateTime(2026, 11, 17, 8, 30);
      final expense = TransactionItem(
        id: 'expense',
        title: 'Bữa trưa',
        amount: 75000,
        isExpense: true,
        category: 'Ăn uống',
        paymentMethod: 'Chuyển khoản',
        dateTime: date,
        note: 'Thử lưu Hive',
      );
      final income = expense.copyWith(
        id: 'income',
        title: 'Thưởng',
        amount: 500000,
        isExpense: false,
        category: 'Tiền thưởng',
        dateTime: date.subtract(const Duration(days: 1)),
      );
      await Future.wait([
        first.addTransaction(expense),
        first.updateInitialBalance(2000000),
        first.addTransaction(income),
        first.updateTransaction(
          expense.copyWith(title: 'Ăn trưa', amount: 125000),
        ),
        first.addCategory(
          CategoryItem.custom(id: 'study', name: 'Học tập', isExpense: true),
        ),
        first.addCategory(
          CategoryItem.custom(
            id: 'refund',
            name: 'Hoàn tiền',
            isExpense: false,
          ),
        ),
      ]);
      first.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.initialBalance, 2000000);
      expect(reopened.currentBalance, 2375000);
      expect(reopened.transactions.map((item) => item.id), [
        'expense',
        'income',
      ]);
      final restored = reopened.transactions.first;
      expect(restored.title, 'Ăn trưa');
      expect(restored.amount, 125000);
      expect(restored.category, expense.category);
      expect(restored.paymentMethod, expense.paymentMethod);
      expect(restored.note, expense.note);
      expect(restored.dateTime, date);
      expect(reopened.expenseCategories.last.name, 'Học tập');
      expect(reopened.incomeCategories.last.name, 'Hoàn tiền');
      await reopened.deleteTransaction('expense');
      reopened.dispose();
      await Hive.close();

      final afterDelete = await openState();
      expect(afterDelete.transactions.single.id, 'income');
      expect(afterDelete.currentBalance, 2500000);
      afterDelete.dispose();
    },
  );
}
