import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:money_manager_app/features/currencies/currency_settings_screen.dart';
import 'package:money_manager_app/features/garden/lucky_garden_screen.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/recurring/models/recurring_item.dart';
import 'package:money_manager_app/features/recurring/recurring_screen.dart';
import 'package:money_manager_app/features/security/app_lock_screen.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/settings/log_viewer_screen.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/transactions/widgets/month_calendar_view.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/features/settings/user_guide_screen.dart';
import 'package:money_manager_app/features/settings/widgets/balance_edit_dialog.dart';
import 'package:money_manager_app/features/transactions/screens/add_transaction_screen.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/transactions/widgets/edit_transaction_sheet.dart';
import 'package:money_manager_app/features/reports/widgets/monthly_trend_chart.dart';
import 'package:money_manager_app/features/wallets/models/wallet.dart';
import 'package:money_manager_app/main.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/theme/app_theme.dart';
import 'package:money_manager_app/shared/widgets/day_selector.dart';

void main() {
  testWidgets('Main screens fit a narrow viewport with larger text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MoneyManagerApp(state: AppState()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final label in ['Lịch sử', 'Báo cáo', 'Ghi thu chi']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('App smoke test - verifies initial screen loads', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MoneyManagerApp(state: AppState()));
    await tester.pumpAndSettle();

    expect(find.text('Tổng quan'), findsWidgets);
    expect(find.text('Ghi thu chi'), findsWidgets);

    await tester.tap(find.text('Báo cáo'));
    await tester.pumpAndSettle();
    expect(find.byType(DaySelector), findsOneWidget);
    expect(find.text('0 ₫'), findsWidgets);

    await tester.tap(find.text('Ghi thu chi'));
    await tester.pumpAndSettle();
    expect(find.text('Lưu giao dịch'), findsOneWidget);
  });

  testWidgets('Save feedback floats above the screen without moving it', (
    tester,
  ) async {
    const statusBarHeight = 32.0;
    tester.view.padding = FakeViewPadding(
      top: statusBarHeight * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetPadding);

    final state = AppState();
    await tester.pumpWidget(MoneyManagerApp(state: state));
    await tester.pumpAndSettle();

    final overviewHeader = find.text('SỔ CHI TIÊU').first;
    final initialHeaderPosition = tester.getTopLeft(overviewHeader);
    final navigation = find.text('Ghi thu chi');
    await tester.tap(navigation);
    await tester.pumpAndSettle();

    final save = find.text('Lưu giao dịch');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập số tiền lớn hơn 0'), findsOneWidget);
    expect(find.byType(AddTransactionScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    final method = find.text('Chuyển khoản');
    await tester.ensureVisible(method);
    await tester.tap(method);
    await tester.pumpAndSettle();

    final digit = find.descendant(
      of: find.byType(AddTransactionScreen),
      matching: find.text('1'),
    );
    await tester.ensureVisible(digit);
    await tester.tap(digit);
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();

    final notice = find.text('Đã ghi vào sổ chi tiêu thành công!');
    final card = find
        .ancestor(of: notice, matching: find.byType(Material))
        .first;
    final enteringTop = tester.getTopLeft(card).dy;
    await tester.pumpAndSettle();
    expect(save, findsNothing);
    expect(state.transactions.single.paymentMethod, 'Chuyển khoản');
    expect(state.transactions.single.categoryId, 'food');
    expect(tester.widget<Material>(card).color, Colors.white);
    expect(tester.widget<Material>(card).surfaceTintColor, Colors.transparent);
    expect(tester.getTopLeft(card).dy, closeTo(statusBarHeight + 12, 0.1));
    expect(enteringTop, lessThan(tester.getTopLeft(card).dy));
    expect(tester.getSize(card).width, lessThan(450));
    expect(tester.getTopLeft(overviewHeader), initialHeaderPosition);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 100));
    expect(notice, findsOneWidget);
    expect(tester.getTopLeft(card).dy, lessThan(statusBarHeight + 12));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);
    expect(tester.getTopLeft(overviewHeader), initialHeaderPosition);
  });

  testWidgets('History searches, filters, edits and deletes a transaction', (
    tester,
  ) async {
    final state = AppState();
    await state.addTransaction(
      TransactionItem(
        id: 'test',
        title: 'Bữa trưa',
        amount: 75000,
        isExpense: true,
        category: 'Ăn uống',
        dateTime: DateTime.now(),
      ),
    );
    await tester.pumpWidget(MoneyManagerApp(state: state));
    await tester.tap(find.text('Lịch sử'));
    await tester.pumpAndSettle();

    final transaction = find.text('Bữa trưa');
    await tester.tap(find.text('Thu nhập'));
    await tester.pumpAndSettle();
    expect(transaction, findsNothing);
    await tester.tap(find.text('Chi tiêu'));
    await tester.pumpAndSettle();
    expect(transaction, findsOneWidget);

    final search = find.byType(TextField);
    await tester.enterText(search, 'bua trua');
    await tester.pumpAndSettle();
    expect(transaction, findsOneWidget);
    await tester.enterText(search, '999');
    await tester.pumpAndSettle();
    expect(transaction, findsNothing);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();

    await tester.ensureVisible(transaction);
    await tester.tap(transaction);
    await tester.pumpAndSettle();
    final sheet = find.byType(EditTransactionSheet);
    final title = find.widgetWithText(TextField, 'Nhập tên khoản...');
    final amount = find.widgetWithText(TextField, 'Số tiền giao dịch');
    expect(tester.widget<TextField>(amount).controller!.text, '75.000');
    await tester.enterText(amount, '0');
    final saveChanges = find.text('Lưu thay đổi');
    await tester.ensureVisible(saveChanges);
    await tester.tap(saveChanges);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    expect(find.text('Nhập số tiền nguyên lớn hơn 0.'), findsOneWidget);
    expect(state.transactions.single.amount, 75000);

    await tester.enterText(amount, '125.000');
    await tester.enterText(title, 'Ăn trưa');
    await tester.ensureVisible(saveChanges);
    await tester.tap(saveChanges);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(state.transactions.single.amount, 125000);
    expect(state.totalExpense, 125000);
    expect(state.currentBalance, -125000);
    expect(find.text('−125.000 ₫'), findsWidgets);
    final updated = find.text('Ăn trưa');
    expect(updated, findsOneWidget);

    await tester.ensureVisible(updated);
    await tester.tap(updated);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(updated, findsNothing);
    expect(state.transactions, isEmpty);
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(updated, findsOneWidget);
    expect(state.transactions.single.amount, 125000);
  });

  testWidgets(
    'History and reports switch days, and history keeps search visible',
    (tester) async {
      final today = DateTime.now();
      final state = AppState();
      final transaction = TransactionItem(
        id: 'today',
        title: 'Ăn trưa hôm nay',
        amount: 40000,
        isExpense: true,
        category: 'Ăn uống',
        dateTime: today,
      );
      await state.addTransaction(transaction);
      await state.addTransaction(
        transaction.copyWith(
          id: 'yesterday',
          title: 'Ăn tối hôm qua',
          amount: 50000,
          dateTime: DateTime(today.year, today.month, today.day - 1),
        ),
      );

      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.tap(find.text('Lịch sử'));
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      expect(search, findsOneWidget);
      expect(find.byIcon(Icons.tune), findsNothing);
      expect(find.text('Ăn trưa hôm nay'), findsOneWidget);
      expect(find.text('Ăn tối hôm qua'), findsNothing);

      final todayLabel = find.descendant(
        of: find.byType(DaySelector),
        matching: find.text(
          'Hôm nay, ${today.day}/${today.month}/${today.year}',
        ),
      );
      await tester.tap(todayLabel);
      await tester.pumpAndSettle();
      final picker = find.byType(DatePickerDialog);
      expect(picker, findsOneWidget);
      final localizations = MaterialLocalizations.of(tester.element(picker));
      await tester.tap(find.text(localizations.okButtonLabel));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      expect(find.text('Ăn trưa hôm nay'), findsOneWidget);
      expect(find.text('Ăn tối hôm qua'), findsNothing);
      expect(search, findsOneWidget);

      await tester.enterText(search, 'Ăn tối');
      await tester.pumpAndSettle();
      expect(find.text('Ăn trưa hôm nay'), findsNothing);
      expect(find.text('Ăn tối hôm qua'), findsNothing);
      await tester.tap(find.byTooltip('Ngày trước'));
      await tester.pumpAndSettle();
      expect(find.text('Ăn tối hôm qua'), findsOneWidget);
      expect(find.text('Ăn trưa hôm nay'), findsNothing);
      await tester.tap(find.byTooltip('Ngày sau'));
      await tester.pumpAndSettle();
      expect(todayLabel, findsOneWidget);
      expect(find.text('Ăn tối hôm qua'), findsNothing);

      await tester.tap(find.text('Báo cáo'));
      await tester.pumpAndSettle();
      expect(todayLabel, findsOneWidget);
      expect(find.text('Tổng chi: 40.000 ₫'), findsOneWidget);
      expect(find.byIcon(Icons.tune), findsNothing);
      await tester.tap(find.byTooltip('Ngày trước'));
      await tester.pumpAndSettle();
      expect(find.text('Tổng chi: 50.000 ₫'), findsOneWidget);
      await tester.tap(find.byTooltip('Ngày sau'));
      await tester.pumpAndSettle();
      expect(find.text('Tổng chi: 40.000 ₫'), findsOneWidget);

      final dayBar = find.byType(DaySelector);
      final beforeScroll = tester.getTopLeft(dayBar);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -480),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(dayBar), beforeScroll);

      await tester.tap(find.text('Tháng'));
      await tester.pumpAndSettle();
      final monthTotal = today.day == 1 ? '40.000' : '90.000';
      expect(find.text('Tổng chi: $monthTotal ₫'), findsOneWidget);
      await tester.tap(find.byTooltip('Tháng trước'));
      await tester.pumpAndSettle();
      final previousTotal = today.day == 1 ? '50.000' : '0';
      expect(find.text('Tổng chi: $previousTotal ₫'), findsOneWidget);

      await tester.tap(find.text('Khoảng ngày'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn khoảng ngày'));
      await tester.pumpAndSettle();
      final rangePicker = find.byType(DateRangePickerDialog);
      expect(rangePicker, findsOneWidget);
      final rangeLocalizations = MaterialLocalizations.of(
        tester.element(rangePicker),
      );
      await tester.tap(
        find.byTooltip(rangeLocalizations.inputDateModeButtonLabel),
      );
      await tester.pumpAndSettle();
      final rangeFields = find.descendant(
        of: rangePicker,
        matching: find.byType(TextField),
      );
      await tester.enterText(
        rangeFields.first,
        rangeLocalizations.formatCompactDate(
          DateTime(today.year, today.month, today.day - 1),
        ),
      );
      await tester.enterText(
        rangeFields.last,
        rangeLocalizations.formatCompactDate(today),
      );
      await tester.tap(find.text(rangeLocalizations.okButtonLabel));
      await tester.pumpAndSettle();
      expect(find.text('Tổng chi: 90.000 ₫'), findsOneWidget);
    },
  );

  testWidgets('JSON export and restore require confirmation', (tester) async {
    final originalPicker = FilePickerPlatform.instance;
    final picker = _BackupFilePicker();
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = originalPicker);
    final state = AppState();
    await state.updateInitialBalance(200000);
    await tester.pumpWidget(MoneyManagerApp(state: state));
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sao lưu và khôi phục'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xuất bản sao JSON'));
    await tester.pumpAndSettle();
    expect(jsonDecode(utf8.decode(picker.exported!))['initialBalance'], 200000);
    await state.updateInitialBalance(10);
    final importButton = find.text('Khôi phục từ JSON');
    await tester.tap(importButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Khôi phục sổ thu chi?'), findsOneWidget);
    expect(state.initialBalance, 10);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(state.initialBalance, 10);
    await tester.tap(importButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Khôi phục'));
    await tester.pumpAndSettle();
    expect(state.initialBalance, 200000);
  });

  testWidgets('Budgets can be created for the current month and repeated', (
    tester,
  ) async {
    final state = AppState();
    await tester.pumpWidget(MoneyManagerApp(state: state));
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ngân sách theo danh mục'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lặp mỗi tháng').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '500.000');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(state.effectiveBudget('food', DateTime.now())?.limit, 500000);
    await tester.tap(find.text('Riêng tháng này').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '300000');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(state.effectiveBudget('food', DateTime.now())?.limit, 300000);
    await tester.tap(find.byTooltip('Tháng sau'));
    await tester.pumpAndSettle();
    expect(find.text('Còn 500.000 ₫'), findsOneWidget);
  });

  testWidgets('Settings opens the user guide and returns to settings', (
    tester,
  ) async {
    await tester.pumpWidget(MoneyManagerApp(state: AppState()));
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hướng dẫn sử dụng'));
    await tester.pumpAndSettle();
    expect(find.byType(UserGuideScreen), findsOneWidget);
    expect(find.text('Ghi một khoản thu hoặc chi'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(UserGuideScreen), findsNothing);
  });

  testWidgets('Settings validates and saves balance and creates a category', (
    tester,
  ) async {
    final state = AppState();
    await tester.pumpWidget(MoneyManagerApp(state: state));
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    final settings = find.byType(SettingsScreen);
    expect(settings, findsOneWidget);

    await tester.tap(find.text('Sửa'));
    await tester.pumpAndSettle();
    final dialog = find.byType(BalanceEditDialog);
    final balance = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    await tester.enterText(balance, 'abc');
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    expect(find.text('Vui lòng nhập số dư hợp lệ.'), findsOneWidget);
    await tester.enterText(balance, '2.000.000');
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(state.initialBalance, 2000000);
    expect(find.text('2.000.000'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    final add = find.text('Thêm danh mục mới');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Học tập');
    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();
    expect(state.expenseCategories.last.name, 'Học tập');
    expect(find.text('Học tập'), findsOneWidget);
  });

  testWidgets('Money inputs format numbers with dot separators while typing', (
    tester,
  ) async {
    const formatter = VndThousandsInputFormatter();
    final formatted = formatter.formatEditUpdate(
      const TextEditingValue(text: ''),
      const TextEditingValue(
        text: '1000000000',
        selection: TextSelection.collapsed(offset: 10),
      ),
    );
    expect(formatted.text, '1.000.000.000');
    expect(formatted.selection.baseOffset, formatted.text.length);

    const negFormatter = VndThousandsInputFormatter(allowNegative: true);
    final negFormatted = negFormatter.formatEditUpdate(
      const TextEditingValue(text: ''),
      const TextEditingValue(
        text: '-500000',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(negFormatted.text, '-500.000');

    int? savedBalance;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => BalanceEditDialog.show(
                  context,
                  currentBalance: 0,
                  onSave: (value) async => savedBalance = value,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    await tester.enterText(field, '1000000000');
    await tester.pump();
    expect(find.text('1.000.000.000'), findsOneWidget);

    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();
    expect(savedBalance, 1000000000);
  });

  testWidgets(
    'Transactions support selecting and editing payment method',
    (tester) async {
      final state = AppState();
      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ghi thu chi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chuyển khoản'));
      await tester.pumpAndSettle();

      final digit = find.descendant(
        of: find.byType(AddTransactionScreen),
        matching: find.text('5'),
      );
      await tester.ensureVisible(digit);
      await tester.tap(digit);
      await tester.pumpAndSettle();

      final save = find.text('Lưu giao dịch');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(state.transactions.single.paymentMethod, 'Chuyển khoản');

      await tester.tap(find.text('Lịch sử'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ăn uống').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Thẻ'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lưu thay đổi'));
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();

      expect(state.transactions.single.paymentMethod, 'Thẻ');
    },
  );

  testWidgets(
    'Custom categories can be renamed and deleted from settings',
    (tester) async {
      final state = AppState();
      await state.addCategory(
        CategoryItem.custom(id: 'study', name: 'Học tập', isExpense: true),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'tx_study',
          title: 'Sách',
          amount: 50000,
          isExpense: true,
          category: 'Học tập',
          dateTime: DateTime.now(),
        ),
      );

      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();

      final moreButton = find.byTooltip('Tùy chỉnh danh mục Học tập');
      await tester.ensureVisible(moreButton);
      await tester.tap(moreButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đổi tên danh mục'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Khóa học');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      expect(state.expenseCategories.last.name, 'Khóa học');
      expect(state.transactions.single.category, 'Khóa học');

      final renamedMore = find.byTooltip('Tùy chỉnh danh mục Khóa học');
      await tester.ensureVisible(renamedMore);
      await tester.tap(renamedMore);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xóa danh mục'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
      await tester.pumpAndSettle();

      expect(state.expenseCategories.any((c) => c.id == 'study'), isFalse);
    },
  );

  testWidgets(
    'Overview and reports show budgets, dynamic period label, and no PDF/Share',
    (tester) async {
      final now = DateTime.now();
      final state = AppState();
      await state.saveBudget(
        const CategoryBudget(categoryId: 'food', limit: 100000),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'over',
          title: 'Tiệc',
          amount: 150000,
          isExpense: true,
          category: 'Ăn uống',
          dateTime: now,
        ),
      );

      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      expect(find.text('Ngân sách tháng ${now.month}'), findsOneWidget);
      expect(find.text('Vượt 50.000 ₫'), findsOneWidget);

      await tester.tap(find.text('Báo cáo'));
      await tester.pumpAndSettle();

      expect(find.text('01/10 - 31/10'), findsNothing);
      expect(find.text('${now.day}/${now.month}/${now.year}'), findsOneWidget);
      expect(find.text('Xuất báo cáo PDF'), findsNothing);
      expect(find.text('Chia sẻ'), findsNothing);
      expect(find.byType(MonthlyTrendChart), findsNothing);

      await tester.tap(find.text('Tháng'));
      await tester.pumpAndSettle();
      expect(find.text('Tháng ${now.month}/${now.year}'), findsWidgets);
      expect(find.text('Vượt 50.000 ₫'), findsOneWidget);
      expect(find.text('Cảnh báo vượt hạn mức'), findsOneWidget);
      expect(find.byType(MonthlyTrendChart), findsOneWidget);
    },
  );

  testWidgets('MonthlyTrendChart aggregates 6 months and updates on tap', (
    tester,
  ) async {
    final anchor = DateTime(2026, 12, 8);
    final txs = [
      TransactionItem(
        id: 't1',
        title: 'Lương T11',
        amount: 15000000,
        isExpense: false,
        category: 'Lương',
        dateTime: DateTime(2026, 11, 5),
      ),
      TransactionItem(
        id: 't2',
        title: 'Ăn uống T11',
        amount: 4500000,
        isExpense: true,
        category: 'Ăn uống',
        dateTime: DateTime(2026, 11, 10),
      ),
      TransactionItem(
        id: 't3',
        title: 'Chi T12',
        amount: 2000000,
        isExpense: true,
        category: 'Mua sắm',
        dateTime: DateTime(2026, 12, 2),
      ),
    ];

    final points = buildMonthlyTrend(txs, anchor);
    expect(points.length, 6);
    expect(points[4].month, DateTime(2026, 11));
    expect(points[4].income, 15000000);
    expect(points[4].expense, 4500000);
    expect(points[5].expense, 2000000);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthlyTrendChart(transactions: txs, anchorMonth: anchor),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('T12/2026:'), findsOneWidget);
    expect(find.text('Chi −2.000.000 ₫'), findsOneWidget);
    for (final m in ['T7', 'T8', 'T9', 'T10', 'T11', 'T12']) {
      expect(find.text(m), findsOneWidget);
    }

    await tester.tap(find.text('T11'));
    await tester.pumpAndSettle();

    expect(find.text('T11/2026:'), findsOneWidget);
    expect(find.text('Thu +15.000.000 ₫'), findsOneWidget);
    expect(find.text('Chi −4.500.000 ₫'), findsOneWidget);
    expect(find.text('Dư +10.500.000 ₫'), findsOneWidget);
  });

  testWidgets(
    'Overview shows transaction dates, Xem tất cả shows all days, and History tab resets to today',
    (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 11, 44);
      final yesterday = DateTime(now.year, now.month, now.day - 1, 12, 23);
      final state = AppState();
      await state.addTransaction(
        TransactionItem(
          id: 'tx_today',
          title: 'Cà phê sáng',
          amount: 25000,
          isExpense: true,
          category: 'Ăn uống',
          paymentMethod: 'Tiền mặt',
          dateTime: today,
        ),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'tx_yesterday',
          title: 'Siêu thị hôm qua',
          amount: 120000,
          isExpense: true,
          category: 'Mua sắm',
          paymentMethod: '',
          dateTime: yesterday,
        ),
      );

      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      // Overview recent transactions include dates alongside times
      expect(
        find.text(
          'Tiền mặt • ${today.day}/${today.month}/${today.year} • 11:44',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          '${yesterday.day}/${yesterday.month}/${yesterday.year} • 12:23',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.restaurant), findsOneWidget);
      expect(find.byIcon(Icons.shopping_basket), findsNothing);

      // Tapping "Xem tất cả" from Overview opens History with all days visible
      final viewAll = find.text('Xem tất cả');
      await tester.ensureVisible(viewAll);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();

      expect(find.text('Tất cả các ngày'), findsOneWidget);
      expect(find.text('Cà phê sáng'), findsOneWidget);
      expect(find.text('Siêu thị hôm qua'), findsOneWidget);

      // Switching away and tapping "Lịch sử" in bottom nav resets to today
      await tester.tap(find.text('Tổng quan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lịch sử'));
      await tester.pumpAndSettle();

      expect(find.text('Tất cả các ngày'), findsNothing);
      expect(find.text('Cà phê sáng'), findsOneWidget);
      expect(find.text('Siêu thị hôm qua'), findsNothing);

      // Changing day in History, switching tabs, and tapping "Lịch sử" resets to today
      await tester.tap(find.byTooltip('Ngày trước'));
      await tester.pumpAndSettle();
      expect(find.text('Siêu thị hôm qua'), findsOneWidget);
      expect(find.text('Cà phê sáng'), findsNothing);

      await tester.tap(find.text('Báo cáo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lịch sử'));
      await tester.pumpAndSettle();

      expect(find.text('Cà phê sáng'), findsOneWidget);
      expect(find.text('Siêu thị hôm qua'), findsNothing);
    },
  );

  testWidgets(
    'Overview supports adding wallets and transferring with fee reported only as expense',
    (tester) async {
      final state = AppState();
      await state.updateInitialBalance(500000);
      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      expect(find.text('Ví của tôi'), findsOneWidget);
      expect(find.text('Ví chính'), findsOneWidget);

      final addWallet = find.text('Thêm ví');
      await tester.ensureVisible(addWallet);
      await tester.tap(addWallet);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tên ví'),
        'Ngân hàng VCB',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số dư ban đầu (₫)'),
        '2000000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Thêm ví'));
      await tester.pumpAndSettle();

      expect(find.text('Ngân hàng VCB'), findsOneWidget);
      expect(find.text('2.000.000 ₫'), findsWidgets);

      final transferBtn = find.text('Chuyển tiền');
      await tester.ensureVisible(transferBtn);
      await tester.tap(transferBtn);
      await tester.pumpAndSettle();

      // Switch From wallet to Ngân hàng VCB, To wallet becomes Ví chính
      await tester.tap(find.widgetWithText(ChoiceChip, 'Ngân hàng VCB').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Ví chính').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số tiền chuyển (₫)'),
        '1000000',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Phí chuyển (tùy chọn, tính vào chi tiêu)',
        ),
        '3000',
      );
      final confirmTransfer = find.text('Xác nhận chuyển tiền');
      await tester.ensureVisible(confirmTransfer);
      await tester.tap(confirmTransfer);
      await tester.pumpAndSettle();

      final bankWallet = state.wallets.firstWhere(
        (w) => w.name == 'Ngân hàng VCB',
      );
      expect(state.walletBalance(bankWallet.id), 997000);
      expect(state.walletBalance(state.defaultWallet.id), 1500000);
      expect(state.totalExpense, 3000);
      expect(state.currentBalance, 2497000);
    },
  );

  testWidgets(
    'AddTransaction tracks debt and DebtsScreen records partial repayment updating wallet',
    (tester) async {
      final state = AppState();
      await state.addWallet(
        const Wallet(
          id: 'bank',
          name: 'Ngân hàng',
          type: WalletType.bank,
          initialBalance: 1000000,
        ),
      );
      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ghi thu chi'));
      await tester.pumpAndSettle();

      final bankChip = find.descendant(
        of: find.byType(AddTransactionScreen),
        matching: find.text('Ngân hàng'),
      );
      await tester.ensureVisible(bankChip);
      await tester.tap(bankChip);
      await tester.pumpAndSettle();

      final toggle = find.text('Theo dõi công nợ');
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      final counterparty = find.widgetWithText(TextField, 'Đối tác');
      await tester.ensureVisible(counterparty);
      await tester.enterText(counterparty, 'An');
      await tester.pumpAndSettle();

      final key5 = find.descendant(
        of: find.byType(AddTransactionScreen),
        matching: find.text('5'),
      );
      await tester.ensureVisible(key5);
      await tester.tap(key5);
      final key00 = find
          .descendant(
            of: find.byType(AddTransactionScreen),
            matching: find.text('0'),
          )
          .last;
      await tester.ensureVisible(key00);
      await tester.tap(key00);
      await tester.tap(key00);
      final key000 = find.descendant(
        of: find.byType(AddTransactionScreen),
        matching: find.text('.000'),
      );
      await tester.tap(key000);
      await tester.pumpAndSettle();

      final save = find.text('Lưu giao dịch');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(state.walletBalance('bank'), 500000);
      expect(state.debts.single.counterparty, 'An');
      expect(state.debts.single.remainingAmount, 500000);

      // Open DebtsScreen from Overview
      final debtsCard = find
          .ancestor(of: find.text('Công nợ'), matching: find.byType(Column))
          .first;
      final manageDebts = find.descendant(
        of: debtsCard,
        matching: find.text('Quản lý'),
      );
      await tester.ensureVisible(manageDebts);
      await tester.tap(manageDebts);
      await tester.pumpAndSettle();

      expect(find.text('An còn nợ: 500.000 ₫ / 500.000 ₫'), findsOneWidget);

      await tester.tap(find.text('Ghi nhận trả'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số tiền trả lần này (₫)'),
        '200000',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Xác nhận'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('An còn nợ: 300.000 ₫ / 500.000 ₫'), findsOneWidget);
      expect(state.walletBalance('bank'), 700000);
    },
  );

  testWidgets(
    'Overview and RecurringScreen confirm with edited amount, skip, and link existing transaction without overflow on narrow viewport',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      final now = DateTime.now();
      await state.updateInitialBalance(10000000);
      await state.addTransaction(
        TransactionItem(
          id: 'tx_existing_net',
          title: 'Đã trả tiền mạng',
          amount: 250000,
          isExpense: true,
          category: 'Hóa đơn',
          categoryId: 'bills',
          paymentMethod: 'Chuyển khoản',
          dateTime: now,
        ),
      );
      await state.addRecurring(
        RecurringItem(
          id: 'rec_rent',
          title: 'Tiền nhà',
          expectedAmount: 3000000,
          isExpense: true,
          category: 'Hóa đơn',
          categoryId: 'bills',
          walletId: state.defaultWallet.id,
          paymentMethod: 'Chuyển khoản',
          frequency: RecurringFrequency.monthly,
          nextDueDate: DateTime(now.year, now.month, now.day),
        ),
      );

      final hostScale = ValueNotifier<double>(1.3);
      addTearDown(hostScale.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<double>(
          valueListenable: hostScale,
          builder: (context, scale, child) => MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          child: MoneyManagerApp(state: state),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khoản định kỳ'), findsOneWidget);
      expect(find.text('1 đến hạn'), findsOneWidget);

      final recurringCard = find
          .ancestor(
            of: find.text('Khoản định kỳ'),
            matching: find.byType(Column),
          )
          .first;
      final manageRecurring = find.descendant(
        of: recurringCard,
        matching: find.text('Quản lý'),
      );
      await tester.ensureVisible(manageRecurring);
      await tester.tap(manageRecurring);
      await tester.pumpAndSettle();

      expect(find.byType(RecurringScreen), findsOneWidget);
      expect(find.text('Đến hạn xác nhận'), findsOneWidget);

      // Edit actual amount on confirmation
      await tester.tap(find.text('Sửa số thực'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số tiền thực tế (₫)'),
        '3200000',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Xác nhận'),
        ),
      );
      await tester.pumpAndSettle();

      expect(state.transactions.length, 2);
      expect(state.transactions.first.amount, 3200000);
      expect(state.dueRecurringItems(now), isEmpty);
      expect(find.text('Lịch định kỳ sắp tới'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Add another due recurring item and link it with the existing transaction
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tên khoản định kỳ'),
        'Tiền mạng',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số tiền dự kiến (₫)'),
        '250000',
      );
      final saveRecurring = find.widgetWithText(FilledButton, 'Lưu');
      await tester.ensureVisible(saveRecurring);
      await tester.tap(saveRecurring);
      await tester.pumpAndSettle();

      expect(find.text('Tiền mạng'), findsOneWidget);
      final linkBtn = find.text('Liên kết giao dịch').first;
      await tester.ensureVisible(linkBtn);
      await tester.tap(linkBtn);
      await tester.pumpAndSettle();

      final existingTxOption = find.text('Đã trả tiền mạng');
      await tester.ensureVisible(existingTxOption);
      await tester.tap(existingTxOption);
      await tester.pumpAndSettle();

      // Linking advances cycle without duplicating transactions
      expect(state.transactions.length, 2);
      expect(state.dueRecurringItems(now), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Phase 1 balance masking, LuckyGarden watering, MonthCalendar week start, theme/textScale, and CSV export work on narrow viewport',
    (tester) async {
      final originalPicker = FilePickerPlatform.instance;
      final picker = _BackupFilePicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = originalPicker);

      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      await state.updateInitialBalance(1500000);
      await state.addTransaction(
        TransactionItem(
          id: 'tx_phase1',
          title: 'Bữa sáng',
          amount: 45000,
          isExpense: true,
          category: 'Ăn uống',
          paymentMethod: 'Tiền mặt',
          dateTime: DateTime.now(),
        ),
      );

      final hostScale = ValueNotifier<double>(1.3);
      addTearDown(hostScale.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<double>(
          valueListenable: hostScale,
          builder: (context, scale, child) => MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          child: MoneyManagerApp(state: state),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Toggle hide total balance on Overview
      expect(find.text('1.455.000'), findsOneWidget);
      await tester.tap(find.byTooltip('Ẩn số dư'));
      await tester.pumpAndSettle();
      expect(state.preferences.hideTotalBalance, isTrue);
      expect(find.text('••••••'), findsOneWidget);
      expect(find.text('•••••• ₫'), findsOneWidget);
      expect(find.text('+•••••• ₫'), findsOneWidget);
      expect(find.text('−•••••• ₫'), findsOneWidget);

      // 2. Open LuckyGarden and water the plant
      final openGarden = find.text('Mở vườn');
      await tester.ensureVisible(openGarden);
      await tester.tap(openGarden);
      await tester.pumpAndSettle();
      expect(find.byType(LuckyGardenScreen), findsOneWidget);
      expect(find.text('15 xu'), findsOneWidget);
      await tester.tap(find.text('Tưới cây (+25 XP)'));
      await tester.pumpAndSettle();
      expect(state.garden.plantXp, 25);
      expect(find.text('25 / 50 XP'), findsOneWidget);

      // Wait out toast before popping back
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Configure theme palette, dark mode, text scale, and Sunday week start in Settings
      hostScale.value = 1.0;
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.tap(find.byTooltip('Cài đặt').first);
      await tester.pumpAndSettle();

      final oceanChip = find.text('Xanh dương');
      await tester.ensureVisible(oceanChip);
      await tester.tap(oceanChip);
      await tester.pumpAndSettle();
      expect(state.preferences.themePaletteId, 'ocean');
      final chipTheme = Theme.of(tester.element(oceanChip)).chipTheme;
      expect(
        chipTheme.labelStyle?.color?.computeLuminance(),
        lessThan(0.2),
      );
      expect(chipTheme.secondaryLabelStyle?.color, Colors.white);

      final largeTextChip = find.text('Lớn');
      await tester.ensureVisible(largeTextChip);
      await tester.tap(largeTextChip);
      await tester.pumpAndSettle();
      expect(state.preferences.textScale, 1.15);

      final sundayChip = find.text('Chủ nhật');
      await tester.ensureVisible(sundayChip);
      await tester.tap(sundayChip);
      await tester.pumpAndSettle();
      expect(state.preferences.weekStartDay, DateTime.sunday);

      final darkSwitch = find.text('Chế độ tối');
      await tester.ensureVisible(darkSwitch);
      await tester.tap(darkSwitch);
      await tester.pumpAndSettle();
      expect(state.preferences.darkMode, isTrue);
      expect(AppColors.surfaceContainerLowest, isNot(Colors.white));
      expect(AppColors.surfaceContainerLowest.computeLuminance() < 0.2, isTrue);
      expect(AppColors.onSurface.computeLuminance() > 0.5, isTrue);

      // 4. Open BackupScreen from Settings and export CSV
      final backupTile = find.text('Sao lưu và khôi phục');
      await tester.ensureVisible(backupTile);
      await tester.tap(backupTile);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xuất bảng tính CSV'));
      await tester.pumpAndSettle();
      expect(picker.exported, isNotNull);
      final csvText = utf8.decode(picker.exported!);
      expect(csvText, contains('Bữa sáng'));
      expect(csvText, contains('45000'));

      // Return to Overview and switch to History -> MonthCalendarView on narrow viewport
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.binding.setSurfaceSize(const Size(320, 640));
      await tester.tap(find.text('Lịch sử'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Lịch tháng'));
      await tester.pumpAndSettle();
      expect(find.byType(MonthCalendarView), findsOneWidget);
      // Verify Sunday starts first column after switching weekStartDay
      final cnX = tester.getTopLeft(find.text('CN').first).dx;
      final t2X = tester.getTopLeft(find.text('T2').first).dx;
      expect(cnX < t2X, isTrue);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Multi-currency wallets, FX settings, USD decimal keypad, and cross-currency transfers fit narrow viewports',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final state = AppState();
      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      // 1. Open Settings -> CurrencySettingsScreen and customize USD rate to 26000
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();
      final fxTile = find.text('Tiền tệ & Tỷ giá');
      await tester.ensureVisible(fxTile);
      await tester.tap(fxTile);
      await tester.pumpAndSettle();
      expect(find.byType(CurrencySettingsScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('USD • Đô la Mỹ'),
        200,
        scrollable: find.descendant(
          of: find.byType(CurrencySettingsScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.drag(
        find.descendant(
          of: find.byType(CurrencySettingsScreen),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sửa tỷ giá').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '26000');
      await tester.tap(find.widgetWithText(FilledButton, 'Lưu'));
      await tester.pumpAndSettle();
      expect(state.preferences.exchangeRatesToVnd['USD'], 26000);
      expect(find.text('Tùy chỉnh'), findsWidgets);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 2. Create a USD wallet on Overview with $100.00 (10000 minor units)
      final addWalletBtn = find.text('Thêm ví').first;
      await tester.ensureVisible(addWalletBtn);
      await tester.tap(addWalletBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tên ví'),
        'US Bank',
      );
      final usdChip = find.widgetWithText(ChoiceChip, 'USD (\$)');
      await tester.ensureVisible(usdChip);
      await tester.tap(usdChip);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số dư ban đầu (\$)'),
        '100.00',
      );
      final saveWalletBtn = find.widgetWithText(FilledButton, 'Thêm ví');
      await tester.ensureVisible(saveWalletBtn);
      await tester.tap(saveWalletBtn);
      await tester.pumpAndSettle();

      final usdWallet = state.wallets.firstWhere((w) => w.name == 'US Bank');
      expect(usdWallet.currencyCode, 'USD');
      expect(usdWallet.initialBalance, 10000);
      // Converted overview balance: $100.00 * 26000 = 2.600.000 ₫
      expect(state.currentBalance, 2600000);
      expect(find.text('2.600.000'), findsWidgets);

      // 3. Record a $12.50 expense using the USD decimal keypad
      await tester.tap(find.text('Ghi thu chi'));
      await tester.pumpAndSettle();

      final usBankChip = find.text('US Bank').last;
      await Scrollable.ensureVisible(
        tester.element(usBankChip),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(usBankChip);
      await tester.pumpAndSettle();

      for (final key in ['1', '2', '.', '5']) {
        final keyFinder = find.descendant(
          of: find.byType(AddTransactionScreen),
          matching: find.text(key),
        );
        await tester.ensureVisible(keyFinder);
        await tester.tap(keyFinder);
        await tester.pumpAndSettle();
      }
      final saveTx = find.text('Lưu giao dịch');
      await tester.ensureVisible(saveTx);
      await tester.tap(saveTx);
      await tester.pumpAndSettle();

      expect(state.transactions.single.amount, 1250); // $12.50
      expect(state.walletBalance(usdWallet.id), 8750); // $87.50
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // 4. Perform cross-currency transfer (US Bank $10.00 -> Ví chính 260.000 ₫)
      final transferBtn = find.text('Chuyển tiền').first;
      await tester.ensureVisible(transferBtn);
      await tester.tap(transferBtn);
      await tester.pumpAndSettle();

      final fromUsd = find.widgetWithText(ChoiceChip, 'US Bank').first;
      await tester.ensureVisible(fromUsd);
      await tester.tap(fromUsd);
      await tester.pumpAndSettle();

      final amountField = find.widgetWithText(
        TextFormField,
        'Số tiền chuyển (\$)',
      );
      await tester.ensureVisible(amountField);
      await tester.enterText(amountField, '10.00');
      await tester.pumpAndSettle();
      // Auto-converted destination amount = 260.000 VND
      final destField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Số tiền ví đích nhận (VND)'),
      );
      expect(destField.controller?.text, '260.000');

      final confirmTransfer = find.text('Xác nhận chuyển tiền');
      await tester.ensureVisible(confirmTransfer);
      await tester.tap(confirmTransfer);
      await tester.pumpAndSettle();

      expect(state.transfers.single.amount, 1000);
      expect(state.transfers.single.destinationAmount, 260000);
      expect(state.walletBalance(usdWallet.id), 7750); // $77.50

      // 5. Switch base currency to USD and verify wallet cards & transactions show USD
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();
      final fxTile2 = find.text('Tiền tệ & Tỷ giá');
      await tester.ensureVisible(fxTile2);
      await tester.tap(fxTile2);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'USD (\$)') );
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      // US Bank ($87.50 - $10.00 = $77.50) + Ví chính (260,000 / 26000 = $10.00) -> $87.50
      expect(find.text('10.00 \$'), findsWidgets);
      expect(find.text('−12.50 \$'), findsWidgets);

      // 6. Verify History and Reports render converted multi-currency data cleanly
      for (final tab in ['Lịch sử', 'Báo cáo']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Wallet currency roundtrip has no drift, FX parser handles 26.000, LogViewerScreen and Clear All Data work on narrow viewport',
    (tester) async {
      AppLogger.instance.clear();
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final state = AppState();
      await state.updateInitialBalance(10000000);
      await state.addTransaction(
        TransactionItem(
          id: 'tx_clear',
          title: 'Cà phê',
          amount: 50000,
          isExpense: true,
          category: 'Ăn uống',
          dateTime: DateTime.now(),
        ),
      );
      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      // 1. Open Ví chính dialog and switch VND -> USD -> JPY -> VND without drift,
      // AND persist as USD, reopen, and switch back to VND verifying exact 10.000.000 & 50.000 tx
      final mainWalletCard = find.text('Ví chính').first;
      await tester.ensureVisible(mainWalletCard);
      await tester.tap(mainWalletCard);
      await tester.pumpAndSettle();

      for (final code in ['USD (\$)', 'JPY (¥)', 'VND (₫)', 'USD (\$)']) {
        final chip = find.widgetWithText(ChoiceChip, code);
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }
      final saveUsdBtn = find.widgetWithText(FilledButton, 'Lưu');
      await tester.ensureVisible(saveUsdBtn);
      await tester.tap(saveUsdBtn);
      await tester.pumpAndSettle();
      expect(state.defaultWallet.currencyCode, 'USD');

      // Reopen Ví chính and convert back to VND -> exact 10.000.000 (not 10.000.069)
      final mainWalletAfter = find.text('Ví chính').first;
      await tester.ensureVisible(mainWalletAfter);
      await tester.tap(mainWalletAfter);
      await tester.pumpAndSettle();

      final backToVndChip = find.widgetWithText(ChoiceChip, 'VND (₫)');
      await tester.ensureVisible(backToVndChip);
      await tester.tap(backToVndChip);
      await tester.pumpAndSettle();

      final vndField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Số dư ban đầu (₫)'),
      );
      expect(vndField.controller?.text, '10.000.000');
      final saveVndBtn = find.widgetWithText(FilledButton, 'Lưu');
      await tester.ensureVisible(saveVndBtn);
      await tester.tap(saveVndBtn);
      await tester.pumpAndSettle();
      expect(state.defaultWallet.initialBalance, 10000000);
      expect(state.transactions.single.amount, 50000);

      // 2. Edit USD FX rate using Vietnamese dot separator '26.000' -> 26000
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();
      final fxTile = find.text('Tiền tệ & Tỷ giá');
      await tester.ensureVisible(fxTile);
      await tester.tap(fxTile);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('USD • Đô la Mỹ'),
        200,
        scrollable: find.descendant(
          of: find.byType(CurrencySettingsScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.drag(
        find.descendant(
          of: find.byType(CurrencySettingsScreen),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sửa tỷ giá').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '26.000');
      await tester.tap(find.widgetWithText(FilledButton, 'Lưu'));
      await tester.pumpAndSettle();
      expect(state.preferences.exchangeRatesToVnd['USD'], 26000);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Open LogViewerScreen from Settings
      final logTile = find.text('Nhật ký ứng dụng (Logs)');
      await tester.ensureVisible(logTile);
      await tester.tap(logTile);
      await tester.pumpAndSettle();
      expect(find.byType(LogViewerScreen), findsOneWidget);
      expect(find.textContaining('Currency'), findsWidgets);
      await tester.tap(find.widgetWithText(ChoiceChip, 'INFO'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 4. Clear all data from Settings
      final clearTile = find.text('Xóa toàn bộ dữ liệu');
      await tester.ensureVisible(clearTile);
      await tester.tap(clearTile);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa hết'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(state.transactions, isEmpty);
      expect(state.wallets.length, 1);
      expect(state.currentBalance, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AppLockGate locks on pause and unlocks via keypad, Settings security and reminders fit 320x640 at 1.3x scale',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final state = AppState();
      final lockService = AppLockService(storage: MemorySecurityStorage());
      final notifyService = NotificationService(
        backend: NoopNotificationBackend(),
      );
      addTearDown(() {
        lockService.dispose();
        notifyService.dispose();
      });

      await tester.pumpWidget(
        MoneyManagerApp(
          state: state,
          lockService: lockService,
          notificationService: notifyService,
        ),
      );
      await tester.pumpAndSettle();

      Future<void> enterDigits(String digits) async {
        for (final ch in digits.split('')) {
          final keyFinder = find.descendant(
            of: find.byType(AppLockScreen),
            matching: find.text(ch),
          );
          await tester.ensureVisible(keyFinder.last);
          await tester.tap(keyFinder.last);
          await tester.pumpAndSettle();
        }
      }

      // Open Settings and enable 4-digit PIN
      await tester.tap(find.byTooltip('Cài đặt'));
      await tester.pumpAndSettle();

      final pinSwitch = find.widgetWithText(SwitchListTile, 'Khóa bằng mã PIN');
      await tester.ensureVisible(pinSwitch);
      await tester.tap(pinSwitch);
      await tester.pumpAndSettle();

      expect(find.byType(AppLockScreen), findsOneWidget);
      await enterDigits('1234');
      await enterDigits('1234');

      expect(lockService.isPinEnabled, isTrue);
      expect(find.widgetWithText(OutlinedButton, 'Đổi mã PIN'), findsOneWidget);
      expect(
        find.widgetWithText(SwitchListTile, 'Mở khóa sinh trắc học'),
        findsOneWidget,
      );

      // Toggle notification controls on narrow viewport
      for (final label in [
        'Nhắc ghi chép hàng ngày',
        'Nhắc khoản định kỳ đến hạn',
        'Ghim lối tắt trên thanh thông báo',
      ]) {
        final tile = find.widgetWithText(SwitchListTile, label);
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }
      expect(state.preferences.dailyReminderEnabled, isTrue);
      expect(state.preferences.recurringReminderEnabled, isTrue);
      expect(state.preferences.persistentShortcutEnabled, isTrue);
      expect(find.textContaining('Giờ nhắc:'), findsOneWidget);

      // Simulate app backgrounded and resumed -> AppLockGate shows lock overlay
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app_lock_overlay')), findsOneWidget);

      // Wrong PIN keeps overlay and shows error
      await enterDigits('9999');
      expect(find.byKey(const ValueKey('app_lock_overlay')), findsOneWidget);
      expect(find.textContaining('Mã PIN không đúng'), findsOneWidget);

      // Correct PIN unlocks overlay
      await enterDigits('1234');
      expect(find.byKey(const ValueKey('app_lock_overlay')), findsNothing);

      // Disable PIN after verifying current PIN
      await tester.ensureVisible(pinSwitch);
      await tester.tap(pinSwitch);
      await tester.pumpAndSettle();
      await enterDigits('1234');
      expect(lockService.isPinEnabled, isFalse);

      // Drain TopNotice timer
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Notification quick_add_income action opens AddTransactionScreen pre-selected to Thu nhập',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final state = AppState();
      final lockService = AppLockService(storage: MemorySecurityStorage());
      final notifyService = NotificationService(
        backend: NoopNotificationBackend(),
      );
      addTearDown(() {
        lockService.dispose();
        notifyService.dispose();
      });

      await tester.pumpWidget(
        MoneyManagerApp(
          state: state,
          lockService: lockService,
          notificationService: notifyService,
        ),
      );
      await tester.pumpAndSettle();

      notifyService.handleExternalToken('quick_add_income');
      await tester.pumpAndSettle();

      expect(find.byType(AddTransactionScreen), findsOneWidget);
      final screen = tester.widget<AddTransactionScreen>(
        find.byType(AddTransactionScreen),
      );
      expect(screen.initialIsExpense, isFalse);
      expect(find.text('Lương'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'UI audit fixes: WCAG contrast across dark palettes, 48dp targets, TopNotice dark surface, and adaptive NavigationRail',
    (tester) async {
      // 1. Contrast check >= 4.5:1 across all palettes in Light and Dark Mode
      double contrast(Color a, Color b) {
        final la = a.computeLuminance();
        final lb = b.computeLuminance();
        final hi = la > lb ? la : lb;
        final lo = la > lb ? lb : la;
        return (hi + 0.05) / (lo + 0.05);
      }

      for (final palette in AppTheme.palettes) {
        for (final dark in [false, true]) {
          final theme = AppTheme.buildTheme(
            paletteId: palette.id,
            darkMode: dark,
          );
          final ratio = contrast(
            theme.colorScheme.onPrimary,
            theme.colorScheme.primary,
          );
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: 'Palette ${palette.id} dark=$dark primary contrast $ratio',
          );
          expect(theme.textTheme.bodyMedium?.fontFamily, 'Be Vietnam Pro');
        }
      }

      // 2. Adaptive navigation switches between NavigationBar (<600) and NavigationRail (>=600)
      final state = AppState();
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MoneyManagerApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byIcon(Icons.person), findsNothing);
      expect(find.text('Ghi nhanh chi tiêu'), findsNothing);

      // Balance toggle button meets 48x48 minimum touch target
      final hideBtn = find.byTooltip('Ẩn số dư');
      final hideSize = tester.getSize(hideBtn);
      expect(hideSize.width, greaterThanOrEqualTo(48));
      expect(hideSize.height, greaterThanOrEqualTo(48));

      // Giao dịch gần đây appears above Ngân sách tháng
      final recentY = tester.getTopLeft(find.text('Giao dịch gần đây')).dy;
      final now = DateTime.now();
      final budgetY =
          tester.getTopLeft(find.text('Ngân sách tháng ${now.month}')).dy;
      expect(recentY, lessThan(budgetY));

      // 3. Resize to tablet breakpoint -> NavigationRail active
      await tester.binding.setSurfaceSize(const Size(720, 720));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // 4. AddTransactionScreen keypad >= 48dp & TopNotice uses dark surface in Dark Mode
      await state.updatePreferences(state.preferences.copyWith(darkMode: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ghi thu chi'));
      await tester.pumpAndSettle();

      final keypadKey = find.ancestor(
        of: find.text('.000'),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(keypadKey).height, greaterThanOrEqualTo(48));

      final saveBtn = find.text('Lưu giao dịch');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();
      final noticeText = find.text('Vui lòng nhập số tiền lớn hơn 0');
      final noticeMaterial = tester
          .widget<Material>(
            find.ancestor(of: noticeText, matching: find.byType(Material)).first,
          );
      expect(noticeMaterial.color, isNot(Colors.white));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );
}

class _BackupFilePicker extends FilePickerPlatform {
  Uint8List? exported;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    exported = bytes;
    return Uri.file(fileName);
  }

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _BackupFile(exported!);
}

final class _BackupFile extends PlatformFile {
  _BackupFile(this.bytes);
  final Uint8List bytes;

  @override
  String get name => 'backup.json';

  @override
  Uri get uri => Uri.file(name);

  @override
  int lengthSync() => bytes.length;

  @override
  Future<int> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);

  @override
  Never get xFile => throw UnsupportedError('Not used by backup');
}
