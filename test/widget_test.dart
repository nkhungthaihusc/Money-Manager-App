import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/models/category_budget.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/features/settings/user_guide_screen.dart';
import 'package:money_manager_app/features/settings/widgets/balance_edit_dialog.dart';
import 'package:money_manager_app/features/transactions/screens/add_transaction_screen.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/transactions/widgets/edit_transaction_sheet.dart';
import 'package:money_manager_app/main.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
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

      await tester.tap(find.text('Tháng'));
      await tester.pumpAndSettle();
      expect(find.text('Tháng ${now.month}/${now.year}'), findsWidgets);
      expect(find.text('Vượt 50.000 ₫'), findsOneWidget);
      expect(find.text('Cảnh báo vượt hạn mức'), findsOneWidget);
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
