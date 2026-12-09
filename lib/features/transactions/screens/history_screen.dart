import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/settings/models/category.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/features/transactions/models/transaction.dart';
import 'package:money_manager_app/features/transactions/widgets/edit_transaction_sheet.dart';
import 'package:money_manager_app/features/transactions/widgets/month_calendar_view.dart';
import 'package:money_manager_app/features/transactions/widgets/transaction_tile.dart';
import 'package:money_manager_app/features/wallets/models/wallet_transfer.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/day_selector.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class HistoryScreen extends StatefulWidget {
  final AppState state;
  final int? navigationToken;
  final bool? initialShowAllDays;
  final AppLockService? lockService;
  final NotificationService? notificationService;

  const HistoryScreen({
    super.key,
    required this.state,
    this.navigationToken = 0,
    this.initialShowAllDays = false,
    this.lockService,
    this.notificationService,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _typeFilter = 'all'; // all, expense, income
  String _categoryFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  DateTime? _selectedDate;
  bool? _showAllDays;
  bool _showCalendar = false;
  DateTime? _calendarMonth;

  bool get _isShowingAllDays =>
      _showAllDays ?? (widget.initialShowAllDays ?? false);
  DateTime get _day => _selectedDate ?? DateUtils.dateOnly(DateTime.now());
  DateTime get _activeCalendarMonth =>
      _calendarMonth ?? DateTime(_day.year, _day.month);

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.navigationToken ?? 0) != (widget.navigationToken ?? 0)) {
      _selectedDate = null;
      _showAllDays = widget.initialShowAllDays ?? false;
      _showCalendar = false;
      _calendarMonth = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static final _searchReplacements = {
    RegExp('[àáảãạăằắẳẵặâầấẩẫậ]'): 'a',
    RegExp('[èéẻẽẹêềếểễệ]'): 'e',
    RegExp('[ìíỉĩị]'): 'i',
    RegExp('[òóỏõọôồốổỗộơờớởỡợ]'): 'o',
    RegExp('[ùúủũụưừứửữự]'): 'u',
    RegExp('[ỳýỷỹỵ]'): 'y',
    RegExp('đ'): 'd',
    RegExp(r'[\u0300-\u036f]'): '',
  };

  String _normalizeSearch(String value) {
    var normalized = value.toLowerCase();
    for (final entry in _searchReplacements.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }
    return normalized;
  }

  List<TransactionItem> get _filteredTransactions {
    final date = _day;
    final query = _normalizeSearch(_searchController.text.trim());
    return widget.state.transactions.where((t) {
      if (!_isShowingAllDays && !DateUtils.isSameDay(date, t.dateTime)) {
        return false;
      }
      if (_typeFilter == 'expense' && !t.isExpense) return false;
      if (_typeFilter == 'income' && t.isExpense) return false;
      if (_categoryFilter != 'all' && t.category != _categoryFilter) {
        return false;
      }
      return query.isEmpty ||
          [
            t.title,
            t.category,
            t.amount.toString(),
            t.note ?? '',
            t.paymentMethod,
          ].any((value) => _normalizeSearch(value).contains(query));
    }).toList();
  }

  List<WalletTransfer> get _filteredTransfers {
    if (_typeFilter == 'income' || _categoryFilter != 'all') {
      return const [];
    }
    final date = _day;
    final query = _normalizeSearch(_searchController.text.trim());
    return widget.state.transfers.where((tr) {
      if (!_isShowingAllDays && !DateUtils.isSameDay(date, tr.dateTime)) {
        return false;
      }
      if (query.isEmpty) return true;
      final fromName = widget.state.walletById(tr.fromWalletId)?.name ?? '';
      final toName = widget.state.walletById(tr.toWalletId)?.name ?? '';
      return [
        fromName,
        toName,
        tr.amount.toString(),
        tr.fee.toString(),
        tr.note ?? '',
        'chuyen tien',
      ].any((value) => _normalizeSearch(value).contains(query));
    }).toList();
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final transactions = _filteredTransactions;
    final transfers = _filteredTransfers;
    final baseCode = widget.state.baseCurrencyCode;
    final filteredExpense =
        transactions
            .where((item) => item.isExpense)
            .fold<int>(
              0,
              (sum, item) =>
                  sum +
                  widget.state.convertToBase(
                    item.amount,
                    widget.state.transactionCurrency(item),
                  ),
            ) +
        transfers.fold<int>(
          0,
          (sum, item) =>
              sum +
              widget.state.convertToBase(
                item.fee,
                widget.state.walletCurrency(item.fromWalletId),
              ),
        );

    // Group transactions by date
    final Map<String, List<TransactionItem>> grouped = {};
    for (final tx in transactions) {
      final dateKey =
          '${tx.dateTime.year}-${tx.dateTime.month}-${tx.dateTime.day}';
      grouped.putIfAbsent(dateKey, () => []).add(tx);
    }

    return Scaffold(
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
            Flexible(
              child: Column(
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
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _showCalendar = !_showCalendar;
                if (_showCalendar) {
                  _showAllDays = false;
                  _calendarMonth ??= DateTime(_day.year, _day.month);
                }
              });
            },
            icon: Icon(
              _showCalendar ? Icons.view_list_outlined : Icons.calendar_month,
              color: _showCalendar
                  ? AppColors.primary
                  : AppColors.onSurfaceVariant,
            ),
            tooltip: _showCalendar ? 'Xem theo ngày' : 'Lịch tháng',
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (ctx) => SettingsScreen(
                    state: widget.state,
                    lockService: widget.lockService,
                    notificationService: widget.notificationService,
                  ),
                ),
              );
            },
            icon: Icon(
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
          if (!_showCalendar)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isShowingAllDays)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_view_day,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Tất cả các ngày',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _showAllDays = false;
                              _selectedDate = null;
                            }),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: AppColors.primary,
                            ),
                            child: const Text('Theo ngày'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    DaySelector(
                      date: _day,
                      onChanged: (date) => setState(() => _selectedDate = date),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => setState(() {
                              _showCalendar = true;
                              _calendarMonth = DateTime(_day.year, _day.month);
                            }),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              foregroundColor: AppColors.primary,
                            ),
                            child: const Text(
                              'Lịch tháng',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _showAllDays = true),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              foregroundColor: AppColors.primary,
                            ),
                            child: const Text(
                              'Xem tất cả ngày',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showCalendar) ...[
                    MonthCalendarView(
                      month: _activeCalendarMonth,
                      selectedDate: _day,
                      weekStartDay: widget.state.preferences.weekStartDay,
                      transactions: widget.state.transactions,
                      transfers: widget.state.transfers,
                      onSelectDate: (date) => setState(() {
                        _selectedDate = date;
                        _showAllDays = false;
                      }),
                      onChangeMonth: (nextMonth) => setState(() {
                        _calendarMonth = nextMonth;
                        _selectedDate = DateTime(
                          nextMonth.year,
                          nextMonth.month,
                          1,
                        );
                        _showAllDays = false;
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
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
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search,
                          color: AppColors.outline,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Tìm theo tên món, số tiền, ghi chú...',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: AppColors.outline,
                              ),
                            ),
                            style: TextStyle(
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _buildTypeChip('all', 'Tất cả'),
                      _buildTypeChip(
                        'expense',
                        'Chi tiêu',
                        dotColor: AppColors.secondary,
                      ),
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
                        Padding(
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
                        for (final cat in [
                          if (_typeFilter != 'income')
                            ...widget.state.expenseCategories,
                          if (_typeFilter != 'expense')
                            ...widget.state.incomeCategories,
                        ])
                          _buildCategoryFilterChip(
                            cat.name,
                            cat.name,
                            icon: cat.icon,
                            iconColor: cat.iconColor,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  Text(
                    '${transactions.length} giao dịch',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  // Grouped Transaction Cards
                  if (grouped.isEmpty && transfers.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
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
                          .fold<int>(
                            0,
                            (s, t) =>
                                s +
                                widget.state.convertToBase(
                                  t.amount,
                                  widget.state.transactionCurrency(t),
                                ),
                          );
                      final dayTotalIncome = dateList
                          .where((t) => !t.isExpense)
                          .fold<int>(
                            0,
                            (s, t) =>
                                s +
                                widget.state.convertToBase(
                                  t.amount,
                                  widget.state.transactionCurrency(t),
                                ),
                          );

                      final dayNet = dayTotalIncome - dayTotalExpense;
                      final dayNetStr = dayNet >= 0
                          ? '+${formatCurrencyAmount(dayNet, baseCode)}'
                          : '−${formatCurrencyAmount(dayNet.abs(), baseCode)}';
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
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 4,
                                    runSpacing: 2,
                                    children: [
                                      Text(
                                        dayLabel ?? dateFormatted,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      if (dayLabel != null)
                                        Text(
                                          '• $dateFormatted',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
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
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: dateList.length,
                                separatorBuilder: (ctx, i) => Divider(
                                  height: 1,
                                  indent: 68,
                                  color: AppColors.surfaceContainerLow,
                                ),
                                itemBuilder: (ctx, i) {
                                  final tx = dateList[i];
                                  final nativeCode = widget.state
                                      .transactionCurrency(tx);
                                  return TransactionTile(
                                    transaction: tx,
                                    currencyCode: nativeCode,
                                    displayAmount: widget.state.convertToBase(
                                      tx.amount,
                                      nativeCode,
                                    ),
                                    displayCurrencyCode: baseCode,
                                    walletName: widget.state.wallets.length > 1
                                        ? widget.state
                                              .walletById(
                                                widget.state.resolvedWalletId(
                                                  tx,
                                                ),
                                              )
                                              ?.name
                                        : null,
                                    categoryIcon: CategoryItem.iconFor(
                                      tx.category,
                                      isExpense: tx.isExpense,
                                      categories: tx.isExpense
                                          ? widget.state.expenseCategories
                                          : widget.state.incomeCategories,
                                    ),
                                    onTap: () {
                                      EditTransactionSheet.show(
                                        context,
                                        transaction: tx,
                                        wallets: widget.state.wallets,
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
                  if (transfers.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Chuyển tiền nội bộ (${transfers.length})',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: transfers.length,
                        separatorBuilder: (ctx, i) => Divider(
                          height: 1,
                          indent: 68,
                          color: AppColors.surfaceContainerLow,
                        ),
                        itemBuilder: (ctx, i) {
                          final tr = transfers[i];
                          final fromWallet = widget.state.walletById(
                            tr.fromWalletId,
                          );
                          final toWallet = widget.state.walletById(
                            tr.toWalletId,
                          );
                          final fromName = fromWallet?.name ?? 'Ví';
                          final toName = toWallet?.name ?? 'Ví';
                          final fromCurrency =
                              fromWallet?.currencyCode ?? 'VND';
                          final toCurrency = toWallet?.currencyCode ?? 'VND';
                          final isForeignFrom = fromCurrency != baseCode;
                          final displayTransferAmount = isForeignFrom
                              ? widget.state.convertToBase(
                                  tr.amount,
                                  fromCurrency,
                                )
                              : tr.amount;
                          final dateLabel = _formatDate(tr.dateTime);
                          final originalFromNote = isForeignFrom
                              ? ' • Gốc ${formatCurrencyAmount(tr.amount, fromCurrency)}'
                              : '';
                          final feeLabel = tr.fee > 0
                              ? ' • Phí ${formatCurrencyAmount(tr.fee, fromCurrency)}'
                              : '';
                          final receivedNote =
                              tr.destinationAmount != null &&
                                  fromCurrency != toCurrency
                              ? ' • Nhận ${formatCurrencyAmount(tr.receivedAmount, toCurrency)}'
                              : '';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.primaryFixed,
                              child: Icon(
                                Icons.swap_horiz,
                                color: AppColors.primary,
                              ),
                            ),
                            title: Text(
                              '$fromName → $toName',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '$dateLabel$originalFromNote$feeLabel$receivedNote${(tr.note ?? '').isEmpty ? '' : ' • ${tr.note}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatCurrencyAmount(
                                    displayTransferAmount,
                                    baseCode,
                                  ),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: AppColors.outline,
                                  ),
                                  tooltip: 'Xóa chuyển tiền',
                                  onPressed: () async {
                                    final undo = await widget.state
                                        .deleteTransfer(tr.id);
                                    if (!context.mounted || undo == null) {
                                      return;
                                    }
                                    TopNoticeHost.show(
                                      context,
                                      'Đã xóa giao dịch chuyển tiền.',
                                      actionLabel: 'Hoàn tác',
                                      onAction: undo,
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Tổng chi theo bộ lọc: ${formatCurrencyAmount(filteredExpense, baseCode)}',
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
              color: Colors.black.withValues(alpha: 0.02),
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
