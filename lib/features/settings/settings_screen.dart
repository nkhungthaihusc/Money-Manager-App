import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/settings/backup_screen.dart';
import 'package:money_manager_app/features/settings/category_budgets_screen.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/user_guide_screen.dart';
import 'package:money_manager_app/features/settings/widgets/balance_edit_dialog.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;

  const SettingsScreen({
    super.key,
    required this.state,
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Cài đặt'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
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
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Sao lưu và khôi phục'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => BackupScreen(state: state),
                    )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.help_outline, color: AppColors.primary),
                title: const Text('Hướng dẫn sử dụng'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const UserGuideScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Section 1: Initial Balance
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    children: [
                      Icon(Icons.verified, size: 14, color: AppColors.primary),
                      SizedBox(width: 4),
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
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.savings, color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Số dư ban đầu',
                                style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    formatSignedVnd(state.initialBalance),
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Text(
                                    '₫',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          BalanceEditDialog.show(
                            context,
                            currentBalance: state.initialBalance,
                            onSave: (newBal) => state.updateInitialBalance(newBal),
                          );
                        },
                        icon: const Icon(Icons.edit, size: 14),
                        label: const Text('Sửa'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.surfaceContainerHigh),
                          backgroundColor: AppColors.surfaceContainer,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          visualDensity: VisualDensity.compact,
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
                        const Row(
                          children: [
                            Icon(Icons.calculate, size: 15, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text(
                              'Công thức kết chuyển số dư',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: AppColors.onSurfaceVariant,
                            ),
                            children: [
                              const TextSpan(text: 'Tổng số dư hiện tại = '),
                              TextSpan(
                                text: '${formatSignedVnd(state.initialBalance)} ₫',
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
                              ),
                              const TextSpan(text: ' (gốc) + '),
                              TextSpan(
                                text: '${formatVnd(state.totalIncome)} ₫',
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.tertiary),
                              ),
                              const TextSpan(text: ' (thu) − '),
                              TextSpan(
                                text: '${formatVnd(state.totalExpense)} ₫',
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.secondary),
                              ),
                              const TextSpan(text: ' (chi) = '),
                              TextSpan(
                                text: '${formatSignedVnd(state.currentBalance)} ₫',
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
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
            const SizedBox(height: 20),

            // Section 2: Category Management
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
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
                    style: const TextStyle(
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
                            Text(
                              'Danh mục Chi (${state.expenseCategories.length})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _isExpenseTab ? AppColors.secondary : AppColors.onSurfaceVariant,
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
                            Text(
                              'Danh mục Thu (${state.incomeCategories.length})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: !_isExpenseTab ? AppColors.tertiary : AppColors.onSurfaceVariant,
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
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              cat.subtitle,
                              style: const TextStyle(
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
                        icon: const Icon(Icons.more_vert, size: 18, color: AppColors.outline),
                        visualDensity: VisualDensity.compact,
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
              child: const Column(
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
                      Text(
                        'Bảo mật thiết bị & Lưu trữ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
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
                  Row(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.offline_pin, size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text(
                            'Hoạt động ngoại tuyến 100%',
                            style: TextStyle(fontSize: 11, color: AppColors.primary),
                          ),
                        ],
                      ),
                      SizedBox(width: 8),
                      Text('•', style: TextStyle(color: AppColors.outlineVariant)),
                      SizedBox(width: 8),
                      Row(
                        children: [
                          Icon(Icons.storage, size: 14, color: AppColors.onSurfaceVariant),
                          SizedBox(width: 4),
                          Text(
                            'Lưu trên thiết bị',
                            style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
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
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text(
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
