import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/app/data/budget_store.dart';
import 'package:money_manager_app/app/models/app_preferences.dart';
import 'package:money_manager_app/app/services/widget_sync_service.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/debts/models/debt_record.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/recurring/models/recurring_item.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/settings/data/csv_exporter.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/wallets/models/wallet.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';

void main() {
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
      expect(state.spentForCategory('Ăn uống', month), 90000);
      expect(state.spentForCategory('Ăn uống', later), 0);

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

  test(
    'Hive persists custom category rename with transactions and delete cleans budgets',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'category_crud_test_',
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
      final study = CategoryItem.custom(
        id: 'study',
        name: 'Học tập',
        isExpense: true,
      );
      await state.addCategory(study);
      await state.addTransaction(
        TransactionItem(
          id: 'tx1',
          title: 'Mua sách',
          amount: 120000,
          isExpense: true,
          category: 'Học tập',
          dateTime: DateTime(2026, 12, 1),
        ),
      );
      await state.saveBudget(
        const CategoryBudget(categoryId: 'study', limit: 500000),
      );

      await expectLater(
        state.updateCategory(CategoryItem.defaultExpenseCategories.first),
        throwsStateError,
      );
      await expectLater(state.deleteCategory('food'), throwsStateError);

      await state.updateCategory(
        CategoryItem.custom(
          id: 'study',
          name: 'Đào tạo',
          isExpense: true,
        ),
      );
      expect(state.transactions.single.category, 'Đào tạo');
      expect(state.spentForCategory('Đào tạo', DateTime(2026, 12)), 120000);

      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.expenseCategories.last.name, 'Đào tạo');
      expect(reopened.transactions.single.category, 'Đào tạo');
      expect(reopened.effectiveBudget('study', DateTime(2026, 12))?.limit, 500000);

      await reopened.deleteCategory('study');
      reopened.dispose();
      await Hive.close();

      final afterDelete = await openState();
      expect(
        afterDelete.expenseCategories.any((item) => item.id == 'study'),
        isFalse,
      );
      expect(afterDelete.effectiveBudget('study', DateTime(2026, 12)), isNull);
      expect(afterDelete.transactions.single.category, 'Đào tạo');
      afterDelete.dispose();
    },
  );

  test(
    'Wallets and internal transfers persist in Hive and JSON backup with fees in expenses',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'wallet_transfer_test_',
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
      await state.updateInitialBalance(500000);
      final bank = Wallet(
        id: 'bank_vcb',
        name: 'Vietcombank',
        type: WalletType.bank,
        initialBalance: 3000000,
      );
      await state.addWallet(bank);
      await state.addTransaction(
        TransactionItem(
          id: 'tx_cash',
          title: 'Bún bò',
          amount: 50000,
          isExpense: true,
          category: 'Ăn uống',
          dateTime: DateTime(2026, 12, 8, 9),
        ),
      );
      await state.addTransfer(
        WalletTransfer(
          id: 'tr_atm',
          fromWalletId: 'bank_vcb',
          toWalletId: Wallet.defaultWalletId,
          amount: 1000000,
          fee: 3000,
          dateTime: DateTime(2026, 12, 8, 10),
          note: 'Rút ATM',
        ),
      );

      expect(state.walletBalance('bank_vcb'), 1997000);
      expect(state.walletBalance(Wallet.defaultWalletId), 1450000);
      expect(state.totalExpense, 53000);
      expect(state.currentBalance, 3447000);

      final json = (await state.exportBackup()).encode();
      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.wallets.length, 2);
      expect(reopened.walletBalance('bank_vcb'), 1997000);
      expect(reopened.walletBalance(Wallet.defaultWalletId), 1450000);
      expect(reopened.transfers.single.fee, 3000);

      final undo = await reopened.deleteTransfer('tr_atm');
      expect(reopened.walletBalance('bank_vcb'), 3000000);
      expect(reopened.walletBalance(Wallet.defaultWalletId), 450000);
      expect(reopened.totalExpense, 50000);

      await undo!();
      expect(reopened.walletBalance('bank_vcb'), 1997000);
      expect(reopened.totalExpense, 53000);

      await reopened.restoreBackup(BudgetBackup.decode(json));
      expect(reopened.wallets.length, 2);
      expect(reopened.walletBalance('bank_vcb'), 1997000);
      expect(reopened.walletBalance(Wallet.defaultWalletId), 1450000);
      reopened.dispose();
    },
  );

  test(
    'Debts and partial repayments update wallet balances and persist in Hive and JSON backup',
    () async {
      final directory = await Directory.systemTemp.createTemp('debt_store_test_');
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });

      Future<AppState> openState() async => AppState(
        store: BudgetStore(await Hive.openBox<dynamic>(BudgetStore.boxName)),
      );

      final state = await openState();
      await state.addWallet(
        const Wallet(
          id: 'bank',
          name: 'Ngân hàng',
          type: WalletType.bank,
          initialBalance: 2000000,
        ),
      );
      await state.addDebt(
        DebtRecord(
          id: 'debt_an',
          counterparty: 'An',
          direction: DebtDirection.lend,
          totalAmount: 500000,
          walletId: 'bank',
          dateTime: DateTime(2026, 12, 8),
        ),
      );

      expect(state.walletBalance('bank'), 1500000);
      expect(state.totalReceivable, 500000);

      await state.addDebtPayment(
        'debt_an',
        DebtPayment(
          id: 'dp1',
          amount: 200000,
          walletId: 'bank',
          dateTime: DateTime(2026, 12, 9),
        ),
      );

      expect(state.walletBalance('bank'), 1700000);
      expect(state.debts.single.remainingAmount, 300000);
      expect(state.totalReceivable, 300000);

      final json = (await state.exportBackup()).encode();
      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.walletBalance('bank'), 1700000);
      expect(reopened.debts.single.remainingAmount, 300000);
      expect(reopened.debts.single.payments.single.amount, 200000);

      await reopened.deleteDebtPayment('debt_an', 'dp1');
      expect(reopened.walletBalance('bank'), 1500000);
      expect(reopened.debts.single.remainingAmount, 500000);

      await reopened.restoreBackup(BudgetBackup.decode(json));
      expect(reopened.walletBalance('bank'), 1700000);
      expect(reopened.debts.single.remainingAmount, 300000);
      reopened.dispose();
    },
  );

  test(
    'Recurring items confirm with actual amount, skip cycle, link existing transaction without duplicate, and persist in Hive and JSON backup',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'recurring_store_test_',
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
      await state.addWallet(
        const Wallet(
          id: 'bank',
          name: 'Ngân hàng',
          type: WalletType.bank,
          initialBalance: 5000000,
        ),
      );
      await state.addRecurring(
        RecurringItem(
          id: 'rec_electric',
          title: 'Tiền điện',
          expectedAmount: 400000,
          isExpense: true,
          category: 'Hóa đơn',
          categoryId: 'bills',
          walletId: 'bank',
          paymentMethod: 'Chuyển khoản',
          frequency: RecurringFrequency.monthly,
          nextDueDate: DateTime(2026, 1, 31),
        ),
      );

      expect(state.dueRecurringItems(DateTime(2026, 1, 31)).length, 1);
      expect(state.dueRecurringItems(DateTime(2026, 1, 30)), isEmpty);

      // Confirm with edited actual amount and verify month-end clamping Jan 31 -> Feb 28
      final created = await state.confirmRecurring(
        'rec_electric',
        actualAmount: 450000,
        dateTime: DateTime(2026, 1, 31, 10, 0),
      );
      expect(created, isNotNull);
      expect(created!.amount, 450000);
      expect(state.walletBalance('bank'), 4550000);
      expect(state.transactions.length, 1);
      expect(state.recurringItems.single.nextDueDate, DateTime(2026, 2, 28));

      // Skip cycle advances without creating a transaction
      await state.skipRecurring('rec_electric');
      expect(state.transactions.length, 1);
      expect(state.recurringItems.single.nextDueDate, DateTime(2026, 3, 28));

      // Link already-entered transaction advances without creating a duplicate
      final preEntered = TransactionItem(
        id: 'tx_pre_electric',
        title: 'Tiền điện tháng 3',
        amount: 380000,
        isExpense: true,
        category: 'Hóa đơn',
        categoryId: 'bills',
        paymentMethod: 'Chuyển khoản',
        walletId: 'bank',
        dateTime: DateTime(2026, 3, 25),
      );
      await state.addTransaction(preEntered);
      await state.linkRecurringTransaction('rec_electric', 'tx_pre_electric');
      expect(state.transactions.length, 2);
      expect(state.walletBalance('bank'), 4170000);
      expect(state.recurringItems.single.nextDueDate, DateTime(2026, 4, 28));

      final json = (await state.exportBackup()).encode();
      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.recurringItems.length, 1);
      expect(reopened.recurringItems.single.nextDueDate, DateTime(2026, 4, 28));
      expect(reopened.transactions.length, 2);

      await reopened.deleteRecurring('rec_electric');
      expect(reopened.recurringItems, isEmpty);

      await reopened.restoreBackup(BudgetBackup.decode(json));
      expect(reopened.recurringItems.length, 1);
      expect(reopened.recurringItems.single.nextDueDate, DateTime(2026, 4, 28));
      reopened.dispose();
    },
  );

  test(
    'Adding a first custom wallet keeps default wallet and prevents legacy transactions from merging into the new wallet on restart',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'wallet_restart_test_',
      );
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });

      Future<AppState> openState() async => AppState(
        store: BudgetStore(await Hive.openBox<dynamic>(BudgetStore.boxName)),
      );

      final initial = await openState();
      await initial.addTransaction(
        TransactionItem(
          id: 'legacy_inc',
          title: 'Thu nhập thêm',
          amount: 2000000,
          isExpense: false,
          category: 'Thu nhập thêm',
          paymentMethod: 'Tiền mặt',
          dateTime: DateTime(2026, 12, 2),
        ),
      );
      await initial.addTransaction(
        TransactionItem(
          id: 'legacy_exp',
          title: 'Ăn uống',
          amount: 12000,
          isExpense: true,
          category: 'Ăn uống',
          paymentMethod: 'Tiền mặt',
          dateTime: DateTime(2026, 12, 8),
        ),
      );
      await initial.addWallet(
        const Wallet(
          id: 'momo',
          name: 'Momo',
          type: WalletType.ewallet,
          initialBalance: 1000000,
        ),
      );
      initial.dispose();
      await Hive.close();

      // Reopen app: Ví chính stays at index 0 with 1.988.000 ₫; Momo stays at 1.000.000 ₫
      final reopened = await openState();
      expect(reopened.wallets.length, 2);
      expect(reopened.defaultWallet.id, Wallet.defaultWalletId);
      expect(reopened.defaultWallet.isDefault, isTrue);
      expect(reopened.walletBalance(Wallet.defaultWalletId), 1988000);
      expect(reopened.walletBalance('momo'), 1000000);
      expect(reopened.currentBalance, 2988000);
      reopened.dispose();
      await Hive.close();

      // Also simulate a pre-fix Hive box containing ONLY Momo without default_wallet stored
      final preFixStore = BudgetStore(
        await Hive.openBox<dynamic>(BudgetStore.boxName),
      );
      await preFixStore.deleteWallet(Wallet.defaultWalletId);
      await Hive.close();

      final healed = await openState();
      expect(healed.wallets.length, 2);
      expect(healed.defaultWallet.id, Wallet.defaultWalletId);
      expect(healed.walletBalance(Wallet.defaultWalletId), 1988000);
      expect(healed.walletBalance('momo'), 1000000);

      // Deleting Momo keeps default wallet intact so adding Momo again succeeds
      await healed.deleteWallet('momo');
      expect(healed.wallets.length, 1);
      await healed.addWallet(
        const Wallet(
          id: 'momo_new',
          name: 'Momo',
          type: WalletType.ewallet,
          initialBalance: 1000000,
        ),
      );
      expect(healed.wallets.length, 2);
      expect(healed.walletBalance('momo_new'), 1000000);
      healed.dispose();
    },
  );

  test(
    'Phase 1 preferences, LuckyGarden rewards/watering, and CSV export persist in Hive and JSON backup',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'phase1_store_test_',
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
      await state.updatePreferences(
        const AppPreferences(
          hideTotalBalance: true,
          weekStartDay: DateTime.sunday,
          themePaletteId: 'ocean',
          darkMode: true,
          textScale: 1.15,
        ),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'tx_1',
          title: 'Cà phê, sáng',
          amount: 35000,
          isExpense: true,
          category: 'Ăn uống',
          paymentMethod: 'Tiền mặt',
          dateTime: DateTime(2026, 12, 8, 9, 0),
          note: 'Uống "đá"',
        ),
      );
      expect(state.garden.coins, 15);
      expect(state.garden.waterDrops, 1);
      expect(state.garden.streakDays, 1);

      await state.addTransaction(
        TransactionItem(
          id: 'tx_2',
          title: 'Lương',
          amount: 5000000,
          isExpense: false,
          category: 'Lương',
          paymentMethod: 'Chuyển khoản',
          dateTime: DateTime(2026, 12, 8, 10, 0),
        ),
      );
      // Same-day second transaction adds +5 coins, keeping waterDrops at 1
      expect(state.garden.coins, 20);
      expect(state.garden.waterDrops, 1);

      expect(await state.waterGarden(), isTrue);
      expect(state.garden.waterDrops, 0);
      expect(state.garden.plantXp, 25);
      expect(state.garden.coins, 30);
      expect(await state.waterGarden(), isFalse);

      // Verify streak increments across consecutive days
      final nextDayGarden = state.garden.rewardForEntry(
        DateTime.now().add(const Duration(days: 1)),
      );
      expect(nextDayGarden.streakDays, 2);

      // Verify CSV export with BOM, RFC-4180 escaping, and transfers
      await state.addWallet(
        const Wallet(id: 'vcb', name: 'VCB', type: WalletType.bank),
      );
      await state.addTransfer(
        WalletTransfer(
          id: 'tr_1',
          fromWalletId: Wallet.defaultWalletId,
          toWalletId: 'vcb',
          amount: 100000,
          fee: 1000,
          dateTime: DateTime(2026, 12, 8, 12, 0),
        ),
      );
      final csv = CsvExporter.export(state);
      expect(csv.startsWith(CsvExporter.utf8Bom), isTrue);
      expect(csv, contains('"Cà phê, sáng"'));
      expect(csv, contains('"Uống ""đá"""'));
      expect(csv, contains('Chuyển khoản'));

      final json = (await state.exportBackup()).encode();
      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.preferences.hideTotalBalance, isTrue);
      expect(reopened.preferences.weekStartDay, DateTime.sunday);
      expect(reopened.preferences.themePaletteId, 'ocean');
      expect(reopened.preferences.darkMode, isTrue);
      expect(reopened.preferences.textScale, 1.15);
      expect(reopened.garden.plantXp, 25);
      expect(reopened.garden.coins, 30);

      await reopened.updatePreferences(const AppPreferences());
      await reopened.restoreBackup(BudgetBackup.decode(json));
      expect(reopened.preferences.hideTotalBalance, isTrue);
      expect(reopened.preferences.weekStartDay, DateTime.sunday);
      expect(reopened.garden.plantXp, 25);
      reopened.dispose();
    },
  );

  test(
    'Multi-currency conversion, minor units, cross-currency transfers, CSV export, and Hive + JSON backup persistence',
    () async {
      // Formatting & parsing minor units
      expect(formatCurrencyAmount(1250, 'USD'), '12.50 \$');
      expect(formatCurrencyAmount(250000, 'VND'), '250.000 ₫');
      expect(parseCurrencyMinorUnits('12.50', 'USD'), 1250);
      expect(parseCurrencyMinorUnits('12,5', 'USD'), 1250);
      expect(parseCurrencyMinorUnits('250.000', 'VND'), 250000);

      // Registry conversions with default and custom FX rates (USD default = 25,450)
      expect(
        CurrencyRegistry.convert(
          minorAmount: 1250,
          fromCode: 'USD',
          toCode: 'VND',
        ),
        318125,
      );
      expect(
        CurrencyRegistry.convert(
          minorAmount: 260000,
          fromCode: 'VND',
          toCode: 'USD',
          customRates: const {'USD': 26000},
        ),
        1000,
      );
      expect(
        CurrencyRegistry.convert(
          minorAmount: 1250,
          fromCode: 'USD',
          toCode: 'USD',
        ),
        1250,
      );

      final directory = await Directory.systemTemp.createTemp(
        'multi_currency_test_',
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
      await state.addWallet(
        const Wallet(
          id: 'usd_wallet',
          name: 'US Bank',
          type: WalletType.bank,
          initialBalance: 10000, // $100.00
          currencyCode: 'USD',
        ),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'tx_usd',
          title: 'Lunch',
          amount: 1250, // $12.50
          isExpense: true,
          category: 'Ăn uống',
          walletId: 'usd_wallet',
          dateTime: DateTime(2026, 12, 8, 12, 0),
        ),
      );
      expect(state.walletBalance('usd_wallet'), 8750); // $87.50
      // Default base currency is VND: $87.50 * 25450 = 2,226,875 VND
      expect(state.currentBalance, 2226875);

      // Cross-currency internal transfer: send $10.00 (+ $0.50 fee) to VND wallet receiving 260,000 VND
      await state.addTransfer(
        WalletTransfer(
          id: 'tr_fx',
          fromWalletId: 'usd_wallet',
          toWalletId: Wallet.defaultWalletId,
          amount: 1000,
          destinationAmount: 260000,
          fee: 50,
          dateTime: DateTime(2026, 12, 8, 13, 0),
        ),
      );
      expect(state.walletBalance('usd_wallet'), 7700); // $77.00
      expect(state.walletBalance(Wallet.defaultWalletId), 260000);

      // Custom USD rate + switching base currency to USD
      await state.updatePreferences(
        const AppPreferences(
          baseCurrencyCode: 'USD',
          exchangeRatesToVnd: {'USD': 26000},
        ),
      );
      // USD wallet: $77.00 (7700) + VND wallet: 260,000 / 26000 = $10.00 (1000) -> $87.00 (8700)
      expect(state.currentBalance, 8700);

      // CSV export formats 2-decimal currency as 12.50 instead of 1250
      final csv = CsvExporter.export(state);
      expect(csv, contains('12.50'));
      expect(csv, contains('USD'));

      final json = (await state.exportBackup()).encode();
      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.baseCurrencyCode, 'USD');
      expect(reopened.preferences.exchangeRatesToVnd['USD'], 26000);
      expect(reopened.walletBalance('usd_wallet'), 7700);
      expect(reopened.transfers.single.receivedAmount, 260000);
      expect(reopened.currentBalance, 8700);

      await reopened.updatePreferences(const AppPreferences());
      await reopened.restoreBackup(BudgetBackup.decode(json));
      expect(reopened.baseCurrencyCode, 'USD');
      expect(reopened.walletBalance('usd_wallet'), 7700);
      expect(reopened.transfers.single.destinationAmount, 260000);
      reopened.dispose();
    },
  );

  test(
    'Updating wallet currency migrates linked records, budgets convert across currencies, and clearAllData resets Hive and state',
    () async {
      AppLogger.instance.clear();
      final directory = await Directory.systemTemp.createTemp(
        'clear_and_migrate_test_',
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
      await state.updateInitialBalance(2545000); // 2,545,000 VND = $100.00
      await state.addTransaction(
        TransactionItem(
          id: 'tx_vnd',
          title: 'Chi tiêu',
          amount: 254500, // $10.00
          isExpense: true,
          category: 'Ăn uống',
          dateTime: DateTime(2026, 12, 8),
        ),
      );
      await state.saveBudget(
        const CategoryBudget(
          categoryId: 'food',
          limit: 2545000, // VND budget
          currencyCode: 'VND',
        ),
      );

      // Budget converts accurately when switching baseCurrencyCode to USD and back
      final foodBudget = state.effectiveBudget('food', DateTime(2026, 12, 8))!;
      await state.updatePreferences(
        const AppPreferences(baseCurrencyCode: 'USD'),
      );
      expect(state.budgetLimitInBase(foodBudget), 10000);
      await state.updatePreferences(
        const AppPreferences(baseCurrencyCode: 'VND'),
      );
      expect(state.budgetLimitInBase(foodBudget), 2545000);

      // Changing default wallet from VND to USD converts linked tx cleanly
      final convertedInitial = CurrencyRegistry.convert(
        minorAmount: state.defaultWallet.initialBalance,
        fromCode: 'VND',
        toCode: 'USD',
      );
      await state.updateWallet(
        state.defaultWallet.copyWith(
          currencyCode: 'USD',
          initialBalance: convertedInitial,
        ),
      );
      expect(state.defaultWallet.currencyCode, 'USD');
      expect(state.transactions.single.amount, 1000); // $10.00 (not 254500!)
      expect(state.walletBalance(state.defaultWallet.id), 9000); // $90.00
      expect(AppLogger.instance.entries, isNotEmpty);

      // Clear all data wipes Hive & resets everything to default
      await state.clearAllData();
      expect(state.wallets.length, 1);
      expect(state.defaultWallet.currencyCode, 'VND');
      expect(state.defaultWallet.initialBalance, 0);
      expect(state.transactions, isEmpty);
      expect(state.baseCurrencyCode, 'VND');
      expect(state.garden.coins, 0);
      state.dispose();
      await Hive.close();

      final reopened = await openState();
      expect(reopened.wallets.length, 1);
      expect(reopened.transactions, isEmpty);
      expect(reopened.currentBalance, 0);
      expect(reopened.baseCurrencyCode, 'VND');
      reopened.dispose();
    },
  );

  test(
    'AppLockService validates, hashes with salt, enforces lockout, and persists in Hive separately from backup',
    () async {
      expect(AppLockService.isValidPinFormat('123'), isFalse);
      expect(AppLockService.isValidPinFormat('1234'), isTrue);
      expect(AppLockService.isValidPinFormat('123456'), isTrue);
      expect(AppLockService.isValidPinFormat('1234567'), isFalse);
      expect(AppLockService.isValidPinFormat('12a4'), isFalse);

      var clock = DateTime(2026, 12, 8, 17, 0);
      final memoryLock = AppLockService(
        storage: MemorySecurityStorage(),
        now: () => clock,
      );

      await expectLater(
        () => memoryLock.setBiometricEnabled(true),
        throwsStateError,
      );

      await memoryLock.setPin('2580');
      expect(memoryLock.isPinEnabled, isTrue);
      expect(memoryLock.pinLength, 4);
      await memoryLock.setBiometricEnabled(true);
      expect(memoryLock.isBiometricEnabled, isTrue);
      expect(await memoryLock.verifyPin('2580'), isTrue);

      for (var i = 0; i < AppLockService.maxFailedAttempts; i++) {
        expect(await memoryLock.verifyPin('0000'), isFalse);
      }
      expect(memoryLock.isLockedOut, isTrue);
      expect(memoryLock.remainingLockoutSeconds, greaterThan(0));
      expect(await memoryLock.verifyPin('2580'), isFalse);

      clock = clock.add(const Duration(seconds: 31));
      expect(memoryLock.isLockedOut, isFalse);
      expect(await memoryLock.verifyPin('2580'), isTrue);
      expect(memoryLock.failedAttempts, 0);

      // Verify HiveSecurityStorage persistence & isolation from BudgetBackup
      final directory = await Directory.systemTemp.createTemp(
        'budget_lock_test_',
      );
      addTearDown(() async {
        await Hive.close();
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });

      Hive.init(directory.path);
      final box = await Hive.openBox<dynamic>(AppLockService.boxName);
      final hiveLock = AppLockService(storage: HiveSecurityStorage(box));
      await hiveLock.setPin('135790');
      await hiveLock.setBiometricEnabled(true);
      await Hive.close();

      final reopenedBox = await Hive.openBox<dynamic>(AppLockService.boxName);
      final reopenedLock = AppLockService(
        storage: HiveSecurityStorage(reopenedBox),
      );
      expect(reopenedLock.isPinEnabled, isTrue);
      expect(reopenedLock.pinLength, 6);
      expect(reopenedLock.isBiometricEnabled, isTrue);
      expect(await reopenedLock.verifyPin('135790'), isTrue);

      final store = BudgetStore(await Hive.openBox<dynamic>(BudgetStore.boxName));
      final state = AppState(store: store);
      final backupJson = (await state.exportBackup()).encode();
      expect(backupJson.contains('pin_hash'), isFalse);
      expect(backupJson.contains('pin_salt'), isFalse);
      expect(backupJson.contains('135790'), isFalse);

      await reopenedLock.disablePin();
      expect(reopenedLock.isPinEnabled, isFalse);
      expect(reopenedLock.isBiometricEnabled, isFalse);
      state.dispose();
    },
  );

  test(
    'NotificationService parses action tokens and syncs schedules with AppState',
    () async {
      expect(
        NotificationService.parseActionToken('quick_add_expense'),
        QuickLaunchAction.addExpense,
      );
      expect(
        NotificationService.parseActionToken('quick_add:expense'),
        QuickLaunchAction.addExpense,
      );
      expect(
        NotificationService.parseActionToken('quick_add_income'),
        QuickLaunchAction.addIncome,
      );
      expect(
        NotificationService.parseActionToken('quick_add:income'),
        QuickLaunchAction.addIncome,
      );
      expect(
        NotificationService.parseActionToken('recurring'),
        QuickLaunchAction.recurring,
      );
      expect(NotificationService.parseActionToken('unknown'), isNull);

      final backend = _FakeNotificationBackend();
      final service = NotificationService(backend: backend);
      service.handleExternalToken('quick_add_income');
      expect(service.pendingAction.value, QuickLaunchAction.addIncome);
      expect(service.consumePendingAction(), QuickLaunchAction.addIncome);
      expect(service.pendingAction.value, isNull);

      final directory = await Directory.systemTemp.createTemp(
        'budget_notify_test_',
      );
      addTearDown(() async {
        await Hive.close();
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });
      Hive.init(directory.path);
      final store = BudgetStore(await Hive.openBox<dynamic>(BudgetStore.boxName));
      final state = AppState(store: store);

      await state.updatePreferences(
        state.preferences.copyWith(
          dailyReminderEnabled: true,
          reminderHour: 21,
          reminderMinute: 15,
          recurringReminderEnabled: true,
          persistentShortcutEnabled: true,
        ),
      );
      await service.syncWithState(state);

      expect(backend.dailyScheduled, (21, 15));
      expect(backend.shortcutShown, isTrue);
      expect(backend.recurringDueCount, isNull); // 0 due items -> cancelled

      await state.addRecurring(
        RecurringItem(
          id: 'rec-due',
          title: 'Tiền internet',
          expectedAmount: 250000,
          isExpense: true,
          category: 'Hóa đơn',
          categoryId: 'bills',
          walletId: state.defaultWallet.id,
          paymentMethod: 'Tiền mặt',
          frequency: RecurringFrequency.monthly,
          nextDueDate: DateTime(2020, 1, 1),
        ),
      );
      await service.syncWithState(state);
      expect(backend.recurringDueCount, 1);
      expect(backend.recurringSampleTitle, 'Tiền internet');

      await state.updatePreferences(
        state.preferences.copyWith(
          dailyReminderEnabled: false,
          recurringReminderEnabled: false,
          persistentShortcutEnabled: false,
        ),
      );
      await service.syncWithState(state);
      expect(backend.dailyScheduled, isNull);
      expect(backend.shortcutShown, isFalse);
      expect(backend.recurringDueCount, isNull);

      service.dispose();
      state.dispose();
    },
  );

  test(
    'WidgetSyncService builds multi-currency snapshot, masks hidden balance, and deduplicates pushes',
    () async {
      final state = AppState();
      await state.updateInitialBalance(1000000);
      await state.addWallet(
        const Wallet(
          id: 'vcb',
          name: 'Vietcombank',
          type: WalletType.bank,
          initialBalance: 500000,
        ),
      );
      final fixedNow = DateTime(2026, 12, 9, 10, 45);
      await state.addTransaction(
        TransactionItem(
          id: 'w_inc',
          title: 'Thưởng',
          amount: 400000,
          isExpense: false,
          category: 'Thưởng',
          dateTime: fixedNow,
        ),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'w_exp',
          title: 'Ăn trưa',
          amount: 95000,
          isExpense: true,
          category: 'Ăn uống',
          dateTime: fixedNow,
        ),
      );
      await state.addTransfer(
        WalletTransfer(
          id: 'w_tr',
          fromWalletId: 'vcb',
          toWalletId: Wallet.defaultWalletId,
          amount: 100000,
          fee: 5000,
          dateTime: fixedNow,
        ),
      );

      final backend = _FakeWidgetSyncBackend();
      final sync = WidgetSyncService(backend: backend);

      await sync.syncWithState(state, now: fixedNow);
      expect(backend.calls.length, 1);
      final first = jsonDecode(backend.calls.single) as Map<String, dynamic>;
      expect(first['balanceText'], '1.800.000 ₫');
      expect(first['incomeText'], '+400.000 ₫');
      expect(first['expenseText'], '−100.000 ₫');
      expect(first['surplusPercentage'], 75);
      expect(first['monthLabel'], 'Tháng 12/2026');
      expect(first['hideBalance'], isFalse);
      expect(first['updatedAt'], '10:45');
      expect((first['wallets'] as List).length, 2);

      // Identical snapshot is deduplicated
      await sync.syncWithState(state, now: fixedNow);
      expect(backend.calls.length, 1);

      // Enabling hideTotalBalance masks all amounts
      await state.toggleHideTotalBalance();
      await sync.syncWithState(state, now: fixedNow);
      expect(backend.calls.length, 2);
      final masked = jsonDecode(backend.calls.last) as Map<String, dynamic>;
      expect(masked['hideBalance'], isTrue);
      expect(masked['balanceText'], '•••••• ₫');
      expect(masked['rawBalanceText'], '1.800.000 ₫');
      expect(masked['maskedBaseText'], '•••••• ₫');
      expect(masked['incomeText'], '+•••••• ₫');
      expect(masked['expenseText'], '−•••••• ₫');
      expect((masked['wallets'] as List).first['balance'], '•••••• ₫');

      // Widget-side external toggle syncs back to AppState and pushes back clean state
      backend.pendingHideOverride = false;
      await sync.syncOnStartupOrResume(state, now: fixedNow);
      expect(state.preferences.hideTotalBalance, isFalse);
      expect((jsonDecode(backend.calls.last) as Map)['hideBalance'], isFalse);

      // Even when toggled twice outside (false -> true -> false), resume still clears pending flag via push
      backend.pendingHideOverride = false;
      final callsBefore = backend.calls.length;
      await sync.syncOnStartupOrResume(state, now: fixedNow);
      expect(backend.calls.length, callsBefore + 1);

      // Live onWidgetHideChanged listener updates AppState immediately
      sync.listenWidgetChanges(state);
      backend.pendingHideOverride = true;
      backend.emitHideChanged(true);
      await sync.syncWithState(state, now: fixedNow);
      expect(state.preferences.hideTotalBalance, isTrue);
      sync.stopListeningWidgetChanges();

      state.dispose();
    },
  );
}

class _FakeNotificationBackend implements NotificationBackend {
  (int, int)? dailyScheduled;
  int? recurringDueCount;
  String? recurringSampleTitle;
  bool shortcutShown = false;

  @override
  Future<bool> initialize(
    void Function(String? actionId, String? payload) onResponse,
  ) async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<String?> getLaunchAction() async => null;

  @override
  Future<void> showPersistentShortcut() async {
    shortcutShown = true;
  }

  @override
  Future<void> cancelPersistentShortcut() async {
    shortcutShown = false;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    dailyScheduled = (hour, minute);
  }

  @override
  Future<void> cancelDaily() async {
    dailyScheduled = null;
  }

  @override
  Future<void> scheduleRecurring({
    required int dueCount,
    String? sampleTitle,
  }) async {
    recurringDueCount = dueCount;
    recurringSampleTitle = sampleTitle;
  }

  @override
  Future<void> cancelRecurring() async {
    recurringDueCount = null;
    recurringSampleTitle = null;
  }
}

class _FakeWidgetSyncBackend implements WidgetSyncBackend {
  final List<String> calls = [];
  bool? pendingHideOverride;
  void Function(bool hidden)? _listener;

  @override
  void setOnWidgetHideChanged(void Function(bool hidden)? onChanged) {
    _listener = onChanged;
  }

  void emitHideChanged(bool hidden) {
    _listener?.call(hidden);
  }

  @override
  Future<void> updateWidgets(String snapshotJson) async {
    calls.add(snapshotJson);
  }

  @override
  Future<bool?> consumePendingHideBalance() async {
    final value = pendingHideOverride;
    pendingHideOverride = null;
    return value;
  }
}
