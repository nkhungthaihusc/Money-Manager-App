import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/currency_settings_screen.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/security/app_lock_screen.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/settings/backup_screen.dart';
import 'package:money_manager_app/features/settings/category_budgets_screen.dart';
import 'package:money_manager_app/features/settings/log_viewer_screen.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/user_guide_screen.dart';
import 'package:money_manager_app/features/settings/widgets/balance_edit_dialog.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/theme/app_theme.dart';
import 'package:money_manager_app/shared/theme/theme_transition_host.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;
  final AppLockService? lockService;
  final NotificationService? notificationService;

  const SettingsScreen({
    super.key,
    required this.state,
    this.lockService,
    this.notificationService,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExpenseTab = true;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) => _buildSettings(context),
  );

  Widget _buildSettings(BuildContext context) {
    final state = widget.state;
    final categories = _isExpenseTab ? state.expenseCategories : state.incomeCategories;
    final totalCategories = state.expenseCategories.length + state.incomeCategories.length;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Cài đặt'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionLabel('QUẢN LÝ & DỮ LIỆU'),
            const SizedBox(height: 6),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.savings_outlined),
                    title: const Text('Ngân sách theo danh mục'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => CategoryBudgetsScreen(state: state),
                    )),
                  ),
                  _tileDivider(),
                  ListTile(
                    leading: const Icon(Icons.currency_exchange),
                    title: const Text('Tiền tệ & Tỷ giá'),
                    subtitle: Text('Đồng tiền chính: ${state.baseCurrencyCode}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => CurrencySettingsScreen(state: state),
                    )),
                  ),
                  _tileDivider(),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Sao lưu và khôi phục'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => BackupScreen(state: state),
                    )),
                  ),
                  _tileDivider(),
                  ListTile(
                    leading: const Icon(Icons.article_outlined),
                    title: const Text('Nhật ký ứng dụng (Logs)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => const LogViewerScreen(),
                    )),
                  ),
                  _tileDivider(),
                  ListTile(
                    leading: const Icon(Icons.help_outline),
                    title: const Text('Hướng dẫn sử dụng'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const UserGuideScreen(),
                      ),
                    ),
                  ),
                  _tileDivider(),
                  ListTile(
                    leading: Icon(Icons.delete_forever_outlined, color: AppColors.error),
                    title: Text(
                      'Xóa toàn bộ dữ liệu',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => confirmAndClearAllData(context, state),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Section 1: Initial Balance
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'TÀI CHÍNH KHỞI ĐẦU',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified, size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        'Đã kích hoạt',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.savings, color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.wallets.length > 1
                                      ? 'Số dư ban đầu (${state.defaultWallet.name})'
                                      : 'Số dư ban đầu',
                                  style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                                ),
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 3,
                                  children: [
                                    Text(
                                      formatCurrencyAmount(
                                        state.defaultWallet.currencyCode ==
                                                state.baseCurrencyCode
                                            ? state.defaultWallet.initialBalance
                                            : state.convertToBase(
                                                state.defaultWallet
                                                    .initialBalance,
                                                state.defaultWallet
                                                    .currencyCode,
                                              ),
                                        state.baseCurrencyCode,
                                        signed: true,
                                        includeSymbol: false,
                                      ),
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    Text(
                                      CurrencyRegistry.byCode(
                                        state.baseCurrencyCode,
                                      ).symbol,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (state.defaultWallet.currencyCode !=
                                    state.baseCurrencyCode)
                                  Text(
                                    'Gốc ví: ${formatCurrencyAmount(state.defaultWallet.initialBalance, state.defaultWallet.currencyCode, signed: true)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          BalanceEditDialog.show(
                            context,
                            currentBalance: state.defaultWallet.initialBalance,
                            currencyCode: state.defaultWallet.currencyCode,
                            onSave: (newBal) => state.updateInitialBalance(newBal),
                          );
                        },
                        icon: const Icon(Icons.edit, size: 14),
                        label: const Text('Sửa'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.surfaceContainerHigh),
                          backgroundColor: AppColors.surfaceContainer,
                          minimumSize: const Size(64, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Formula Explanation Banner
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calculate, size: 15, color: AppColors.primary),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Công thức kết chuyển số dư',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: AppColors.onSurfaceVariant,
                            ),
                            children: [
                              const TextSpan(text: 'Tổng số dư hiện tại = '),
                              TextSpan(
                                text: formatCurrencyAmount(
                                  state.initialBalance,
                                  state.baseCurrencyCode,
                                  signed: true,
                                ),
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
                              ),
                              const TextSpan(text: ' (gốc) + '),
                              TextSpan(
                                text: formatCurrencyAmount(
                                  state.totalIncome,
                                  state.baseCurrencyCode,
                                ),
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.tertiary),
                              ),
                              const TextSpan(text: ' (thu) − '),
                              TextSpan(
                                text: formatCurrencyAmount(
                                  state.totalExpense,
                                  state.baseCurrencyCode,
                                ),
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.secondary),
                              ),
                              const TextSpan(text: ' (chi) = '),
                              TextSpan(
                                text: formatCurrencyAmount(
                                  state.currentBalance,
                                  state.baseCurrencyCode,
                                  signed: true,
                                ),
                                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildSectionLabel('GIAO DIỆN & TIỆN ÍCH'),
            const SizedBox(height: 6),
            _buildAppearanceCard(state),
            if (widget.lockService != null) ...[
              const SizedBox(height: 12),
              _buildSecurityCard(context, widget.lockService!),
            ],
            const SizedBox(height: 12),
            _buildRemindersCard(context, state),
            const SizedBox(height: 24),

            // Section 2: Category Management
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quản lý danh mục',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Phân bổ chi tiêu & thu nhập rõ ràng',
                      style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$totalCategories danh mục',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimaryFixed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Category Tab Selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isExpenseTab = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _isExpenseTab ? AppColors.surfaceContainerLowest : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _isExpenseTab
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  )
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.arrow_circle_down,
                              size: 16,
                              color: _isExpenseTab ? AppColors.secondary : AppColors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Danh mục Chi (${state.expenseCategories.length})',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _isExpenseTab ? AppColors.secondary : AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isExpenseTab = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: !_isExpenseTab ? AppColors.surfaceContainerLowest : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: !_isExpenseTab
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  )
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.arrow_circle_up,
                              size: 16,
                              color: !_isExpenseTab ? AppColors.tertiary : AppColors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Danh mục Thu (${state.incomeCategories.length})',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: !_isExpenseTab ? AppColors.tertiary : AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Categories List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: cat.backgroundColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(cat.icon, size: 20, color: cat.iconColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              cat.subtitle,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _showCategoryOptions(context, cat),
                        tooltip: 'Tùy chỉnh danh mục ${cat.name}',
                        icon: Icon(Icons.more_vert, size: 20, color: AppColors.outline),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            // Add Category Action Button
            ElevatedButton.icon(
              onPressed: () {
                _showAddCategoryDialog(context);
              },
              icon: const Icon(Icons.add_circle, size: 18),
              label: const Text('Thêm danh mục mới'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.surfaceContainerLow,
                foregroundColor: AppColors.primary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 20),

            // Section 3: Privacy, Storage & Device Guarantee
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: AppColors.primaryFixed,
                        child: Icon(Icons.lock, size: 14, color: AppColors.primary),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bảo mật thiết bị & Lưu trữ',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Dữ liệu được lưu trữ an toàn trực tiếp trên thiết bị của bạn. Không cần tài khoản hoặc liên kết ngân hàng.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.offline_pin, size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Hoạt động ngoại tuyến 100%',
                              style: TextStyle(fontSize: 11, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.storage, size: 14, color: AppColors.onSurfaceVariant),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Lưu trên thiết bị',
                              style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCategoryOptions(BuildContext context, CategoryItem category) async {
    final isDefault = widget.state.isDefaultCategory(category.id);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: category.backgroundColor,
                child: Icon(category.icon, color: category.iconColor, size: 20),
              ),
              title: Text(
                category.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                isDefault
                    ? 'Danh mục mặc định (không thể sửa tên hoặc xóa)'
                    : category.subtitle,
              ),
            ),
            const Divider(height: 1),
            if (!isDefault) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Đổi tên danh mục'),
                onTap: () => Navigator.of(ctx).pop('rename'),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: AppColors.error),
                title: Text(
                  'Xóa danh mục',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => Navigator.of(ctx).pop('delete'),
              ),
            ] else if (category.isExpense)
              ListTile(
                leading: const Icon(Icons.savings_outlined),
                title: const Text('Đặt hạn mức ngân sách'),
                onTap: () => Navigator.of(ctx).pop('budget'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) {
      return;
    }
    if (action == 'rename') {
      await _renameCategory(context, category);
    } else if (action == 'delete') {
      await _deleteCategory(context, category);
    } else if (action == 'budget') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (ctx) => CategoryBudgetsScreen(state: widget.state),
        ),
      );
    }
  }

  Future<void> _renameCategory(BuildContext context, CategoryItem category) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenameCategoryDialog(initialName: category.name),
    );
    if (result == null || !context.mounted) {
      return;
    }

    try {
      await widget.state.updateCategory(
        CategoryItem(
          id: category.id,
          name: result,
          subtitle: category.subtitle,
          icon: category.icon,
          backgroundColor: category.backgroundColor,
          iconColor: category.iconColor,
          isExpense: category.isExpense,
        ),
      );
      if (context.mounted) {
        TopNoticeHost.show(context, 'Đã cập nhật danh mục.');
      }
    } on StateError {
      if (context.mounted) {
        TopNoticeHost.show(context, 'Tên danh mục đã tồn tại.', isError: true);
      }
    } catch (_) {
      if (context.mounted) {
        TopNoticeHost.show(
          context,
          'Không thể cập nhật danh mục. Vui lòng thử lại.',
          isError: true,
        );
      }
    }
  }

  Future<void> _deleteCategory(BuildContext context, CategoryItem category) async {
    final txCount = widget.state.transactions
        .where((tx) => tx.isExpense == category.isExpense && tx.category == category.name)
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xóa danh mục?', style: TextStyle(fontSize: 16)),
        content: Text(
          txCount > 0
              ? 'Danh mục "${category.name}" đang có $txCount giao dịch. Các giao dịch cũ vẫn được giữ lại nhưng hạn mức ngân sách của danh mục này sẽ bị xóa.'
              : 'Bạn có chắc muốn xóa danh mục "${category.name}"? Hạn mức ngân sách liên quan (nếu có) cũng sẽ bị xóa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await widget.state.deleteCategory(category.id);
      if (context.mounted) {
        TopNoticeHost.show(context, 'Đã xóa danh mục.');
      }
    } catch (_) {
      if (context.mounted) {
        TopNoticeHost.show(
          context,
          'Không thể xóa danh mục. Vui lòng thử lại.',
          isError: true,
        );
      }
    }
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _tileDivider() {
    return Divider(
      height: 1,
      indent: 52,
      color: AppColors.surfaceContainerLow,
    );
  }

  Widget _buildAppearanceCard(AppState state) {
    final prefs = state.preferences;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Giao diện, Lịch & Hiển thị',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Màu chủ đề',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final palette in AppTheme.palettes)
                ChoiceChip(
                  avatar: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: palette.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.outlineVariant,
                        width: 1.2,
                      ),
                    ),
                  ),
                  label: Text(palette.label),
                  selected: prefs.themePaletteId == palette.id,
                  onSelected: (_) => ThemeTransitionHost.run(
                    context,
                    () => state.updatePreferences(
                      prefs.copyWith(themePaletteId: palette.id),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Cỡ chữ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final option in const [
                (scale: 0.9, label: 'Nhỏ'),
                (scale: 1.0, label: 'Chuẩn'),
                (scale: 1.15, label: 'Lớn'),
              ])
                ChoiceChip(
                  label: Text(option.label),
                  selected: (prefs.textScale - option.scale).abs() < 0.01,
                  onSelected: (_) => state.updatePreferences(
                    prefs.copyWith(textScale: option.scale),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Ngày bắt đầu tuần (Lịch tháng)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Thứ 2'),
                selected: prefs.weekStartDay == DateTime.monday,
                onSelected: (_) => state.updatePreferences(
                  prefs.copyWith(weekStartDay: DateTime.monday),
                ),
              ),
              ChoiceChip(
                label: const Text('Chủ nhật'),
                selected: prefs.weekStartDay == DateTime.sunday,
                onSelected: (_) => state.updatePreferences(
                  prefs.copyWith(weekStartDay: DateTime.sunday),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Chế độ tối',
                    style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                  ),
                  value: prefs.darkMode,
                  onChanged: (value) => ThemeTransitionHost.run(
                    context,
                    () => state.updatePreferences(
                      prefs.copyWith(darkMode: value),
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Ẩn số dư ngoài Tổng quan',
                    style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                  ),
                  value: prefs.hideTotalBalance,
                  onChanged: (value) => state.updatePreferences(
                    prefs.copyWith(hideTotalBalance: value),
                  ),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard(BuildContext context, AppLockService lockService) {
    return ListenableBuilder(
      listenable: lockService,
      builder: (context, _) {
        final pinEnabled = lockService.isPinEnabled;
        final bioEnabled = lockService.isBiometricEnabled;
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Bảo mật & Khóa ứng dụng',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Material(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Khóa bằng mã PIN',
                        style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                      ),
                      subtitle: Text(
                        pinEnabled
                            ? 'Đang bật PIN ${lockService.pinLength} số'
                            : 'Yêu cầu mã PIN khi mở ứng dụng',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      value: pinEnabled,
                      onChanged: (value) async {
                        if (value) {
                          final ok = await AppLockScreen.showSetupDialog(
                            context,
                            lockService: lockService,
                          );
                          if (ok && context.mounted) {
                            TopNoticeHost.show(context, 'Đã bật khóa bằng mã PIN.');
                          }
                        } else {
                          final ok = await AppLockScreen.showVerifyToDisable(
                            context,
                            lockService: lockService,
                          );
                          if (ok && context.mounted) {
                            TopNoticeHost.show(context, 'Đã tắt khóa mã PIN.');
                          }
                        }
                      },
                    ),
                    if (pinEnabled) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await AppLockScreen.showSetupDialog(
                              context,
                              lockService: lockService,
                            );
                            if (ok && context.mounted) {
                              TopNoticeHost.show(context, 'Đã cập nhật mã PIN mới.');
                            }
                          },
                          icon: const Icon(Icons.password, size: 16),
                          label: const Text('Đổi mã PIN'),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Mở khóa sinh trắc học',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          'Vân tay hoặc nhận diện khuôn mặt',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        value: bioEnabled,
                        onChanged: (value) async {
                          if (!value) {
                            await lockService.setBiometricEnabled(false);
                            return;
                          }
                          final available = await lockService.canUseBiometrics();
                          if (!available) {
                            if (context.mounted) {
                              TopNoticeHost.show(
                                context,
                                'Thiết bị chưa bật sinh trắc học.',
                                isError: true,
                              );
                            }
                            return;
                          }
                          await lockService.setBiometricEnabled(true);
                          if (context.mounted) {
                            TopNoticeHost.show(
                              context,
                              'Đã bật mở khóa sinh trắc học.',
                            );
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRemindersCard(BuildContext context, AppState state) {
    final prefs = state.preferences;
    final dueCount = state.dueRecurringItems().length;
    final timeStr =
        '${prefs.reminderHour.toString().padLeft(2, '0')}:${prefs.reminderMinute.toString().padLeft(2, '0')}';

    Future<void> ensureNotifyPermissionIfTurningOn(bool enabling) async {
      if (!enabling || widget.notificationService == null) return;
      await widget.notificationService!.requestPermission();
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Nhắc nhở & Thanh thông báo',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Nhắc ghi chép hàng ngày',
                    style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                  ),
                  subtitle: Text(
                    prefs.dailyReminderEnabled
                        ? 'Nhắc lúc $timeStr mỗi ngày'
                        : 'Chưa bật nhắc hàng ngày',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  value: prefs.dailyReminderEnabled,
                  onChanged: (value) async {
                    await ensureNotifyPermissionIfTurningOn(value);
                    await state.updatePreferences(
                      prefs.copyWith(dailyReminderEnabled: value),
                    );
                    await widget.notificationService?.syncWithState(state);
                  },
                ),
                if (prefs.dailyReminderEnabled)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: prefs.reminderHour,
                            minute: prefs.reminderMinute,
                          ),
                        );
                        if (picked == null) return;
                        await state.updatePreferences(
                          prefs.copyWith(
                            reminderHour: picked.hour,
                            reminderMinute: picked.minute,
                          ),
                        );
                        await widget.notificationService?.syncWithState(state);
                      },
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text('Giờ nhắc: $timeStr'),
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Nhắc khoản định kỳ đến hạn',
                    style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                  ),
                  subtitle: Text(
                    dueCount > 0
                        ? 'Hiện có $dueCount khoản đến hạn'
                        : 'Thông báo lúc 09:00 khi có khoản đến hạn',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  value: prefs.recurringReminderEnabled,
                  onChanged: (value) async {
                    await ensureNotifyPermissionIfTurningOn(value);
                    await state.updatePreferences(
                      prefs.copyWith(recurringReminderEnabled: value),
                    );
                    await widget.notificationService?.syncWithState(state);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Ghim lối tắt trên thanh thông báo',
                    style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                  ),
                  subtitle: Text(
                    'Hiện nút + Chi tiêu / + Thu nhập nhanh trên thanh thông báo',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  value: prefs.persistentShortcutEnabled,
                  onChanged: (value) async {
                    await ensureNotifyPermissionIfTurningOn(value);
                    await state.updatePreferences(
                      prefs.copyWith(persistentShortcutEnabled: value),
                    );
                    await widget.notificationService?.syncWithState(state);
                  },
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final isExpense = _isExpenseTab;
    String name = '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Thêm danh mục mới', style: TextStyle(fontSize: 16)),
        content: TextField(
          onChanged: (value) => name = value.trim(),
          decoration: const InputDecoration(
            hintText: 'Tên danh mục (ví dụ: Học tập, Sức khỏe)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              if (name.isEmpty) return;
              Navigator.of(ctx).pop(name);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    if (result == null || !context.mounted) return;

    try {
      await widget.state.addCategory(CategoryItem.custom(
        id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
        name: result,
        isExpense: isExpense,
      ));
    } on StateError {
      if (context.mounted) {
        TopNoticeHost.show(context, 'Tên danh mục đã tồn tại.', isError: true);
      }
    } catch (_) {
      if (context.mounted) {
        TopNoticeHost.show(context, 'Không thể lưu danh mục. Vui lòng thử lại.', isError: true);
      }
    }
  }
}

class _RenameCategoryDialog extends StatefulWidget {
  const _RenameCategoryDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameCategoryDialog> createState() => _RenameCategoryDialogState();
}

class _RenameCategoryDialogState extends State<_RenameCategoryDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên danh mục.');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Đổi tên danh mục', style: TextStyle(fontSize: 16)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_error != null) {
            setState(() => _error = null);
          }
        },
        decoration: InputDecoration(
          hintText: 'Nhập tên danh mục mới',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
