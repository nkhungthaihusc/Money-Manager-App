import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/transactions/widgets/edit_transaction_sheet.dart';
import 'package:money_manager_app/features/transactions/widgets/transaction_tile.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/day_selector.dart';

class HistoryScreen extends StatefulWidget {
  final AppState state;

  const HistoryScreen({super.key, required this.state});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _typeFilter = 'all'; // all, expense, income
  String _categoryFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  DateTime? _selectedDate;

  DateTime get _day => _selectedDate ?? DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TransactionItem> get _filteredTransactions {
    final date = _day;
    return widget.state.transactions.where((t) {
      if (!DateUtils.isSameDay(date, t.dateTime)) return false;
      if (_typeFilter == 'expense' && !t.isExpense) return false;
      if (_typeFilter == 'income' && t.isExpense) return false;
      if (_categoryFilter != 'all' && t.category != _categoryFilter)
        return false;
      final q = _searchController.text.trim().toLowerCase();
      if (q.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(q);
        final matchCategory = t.category.toLowerCase().contains(q);
        final matchAmount = t.amount.toString().contains(q);
        final matchNote = (t.note ?? '').toLowerCase().contains(q);
        if (!matchTitle && !matchCategory && !matchAmount && !matchNote) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final transactions = _filteredTransactions;
    final filteredExpense = transactions
        .where((item) => item.isExpense)
        .fold(0, (sum, item) => sum + item.amount);

    // Group transactions by date
    final Map<String, List<TransactionItem>> grouped = {};
    for (final tx in transactions) {
      final dateKey =
          '${tx.dateTime.year}-${tx.dateTime.month}-${tx.dateTime.day}';
      grouped.putIfAbsent(dateKey, () => []).add(tx);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.receipt_long,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SỔ CHI TIÊU',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Lịch sử',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (ctx) => SettingsScreen(state: widget.state),
                ),
              );
            },
            icon: const Icon(
              Icons.settings_outlined,
              color: AppColors.onSurfaceVariant,
            ),
            tooltip: 'Cài đặt',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DaySelector(
              date: _day,
              onChanged: (date) => setState(() => _selectedDate = date),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Search Filter Input Box
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          color: AppColors.outline,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Tìm theo tên món, số tiền, ghi chú...',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: AppColors.outline,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips Bar (Type: Tất cả / Chi tiêu / Thu nhập)
                  Row(
                    children: [
                      _buildTypeChip('all', 'Tất cả'),
                      const SizedBox(width: 8),
                      _buildTypeChip(
                        'expense',
                        'Chi tiêu',
                        dotColor: AppColors.secondary,
                      ),
                      const SizedBox(width: 8),
                      _buildTypeChip(
                        'income',
                        'Thu nhập',
                        dotColor: AppColors.tertiary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Category Chips Bar
                  SizedBox(
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(right: 6, top: 6),
                          child: Text(
                            'Mục:',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        _buildCategoryFilterChip('all', 'Tất cả'),
                        _buildCategoryFilterChip(
                          'Ăn uống',
                          'Ăn uống',
                          icon: Icons.restaurant,
                          iconColor: AppColors.secondary,
                        ),
                        _buildCategoryFilterChip(
                          'Thu nhập thêm',
                          'Thu nhập thêm',
                          icon: Icons.payments,
                          iconColor: AppColors.tertiary,
                        ),
                        _buildCategoryFilterChip(
                          'Đi lại',
                          'Đi lại',
                          icon: Icons.directions_bus,
                          iconColor: AppColors.primary,
                        ),
                        _buildCategoryFilterChip(
                          'Mua sắm',
                          'Mua sắm',
                          icon: Icons.shopping_bag,
                          iconColor: AppColors.outline,
                        ),
                        _buildCategoryFilterChip(
                          'Hóa đơn',
                          'Hóa đơn',
                          icon: Icons.bolt,
                          iconColor: AppColors.secondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Editorial Note / Interaction Hint Banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.touch_app,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Chạm vào giao dịch để xem hoặc sửa nhanh',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${transactions.length} giao dịch',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Grouped Transaction Cards
                  if (grouped.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 40,
                            color: AppColors.outline,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Không tìm thấy giao dịch nào',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...grouped.entries.map((entry) {
                      final dateList = entry.value;
                      final first = dateList.first;

                      // Title label for group
                      final dateFormatted = _formatDate(first.dateTime);
                      final dayLabel =
                          DateUtils.isSameDay(first.dateTime, today)
                          ? 'Hôm nay'
                          : DateUtils.isSameDay(first.dateTime, yesterday)
                          ? 'Hôm qua'
                          : null;

                      // Subtotal for the day
                      final dayTotalExpense = dateList
                          .where((t) => t.isExpense)
                          .fold(0, (s, t) => s + t.amount);
                      final dayTotalIncome = dateList
                          .where((t) => !t.isExpense)
                          .fold(0, (s, t) => s + t.amount);

                      final dayNet = dayTotalIncome - dayTotalExpense;
                      final dayNetStr = dayNet >= 0
                          ? '+${formatVnd(dayNet)} ₫'
                          : '−${formatVnd(dayNet.abs())} ₫';
                      final dayNetColor = dayNet >= 0
                          ? AppColors.tertiary
                          : AppColors.secondary;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Date Header & Subtotal
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        dayLabel ?? dateFormatted,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      if (dayLabel != null) ...[
                                        const SizedBox(width: 4),
                                        Text(
                                          '• $dateFormatted',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Text(
                                        'Tổng ngày: ',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        dayNetStr,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: dayNetColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Card with transactions
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.02),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: dateList.length,
                                separatorBuilder: (ctx, i) => const Divider(
                                  height: 1,
                                  indent: 68,
                                  color: AppColors.surfaceContainerLow,
                                ),
                                itemBuilder: (ctx, i) {
                                  final tx = dateList[i];
                                  return TransactionTile(
                                    transaction: tx,
                                    onTap: () {
                                      EditTransactionSheet.show(
                                        context,
                                        transaction: tx,
                                        onSave: (updated) => widget.state
                                            .updateTransaction(updated),
                                        onDelete: () => widget.state
                                            .deleteTransaction(tx.id),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 6),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Tổng chi theo bộ lọc: ${formatVnd(filteredExpense)} ₫',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(String type, String label, {Color? dotColor}) {
    final isSelected = _typeFilter == type;
    return GestureDetector(
      onTap: () {
        setState(() => _typeFilter = type);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              CircleAvatar(radius: 3.5, backgroundColor: dotColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilterChip(
    String category,
    String label, {
    IconData? icon,
    Color? iconColor,
  }) {
    final isSelected = _categoryFilter == category;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () {
          setState(() => _categoryFilter = category);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.surfaceContainerHigh
                : AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13,
                  color: iconColor ?? AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
