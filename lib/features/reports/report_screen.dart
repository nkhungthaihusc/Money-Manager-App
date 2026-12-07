import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/reports/widgets/donut_chart_painter.dart';
import 'package:money_manager_app/features/settings/settings_screen.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/day_selector.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class ReportScreen extends StatefulWidget {
  final AppState state;

  const ReportScreen({super.key, required this.state});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

enum _ReportPeriod { day, month, range }

class _ReportScreenState extends State<ReportScreen> {
  DateTime? _selectedDate;
  DateTime? _selectedMonth;
  DateTimeRange? _selectedRange;
  _ReportPeriod _period = _ReportPeriod.day;
  DateTime get _day => _selectedDate ?? DateUtils.dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final month = _selectedMonth ?? _day;
    final firstDay = switch (_period) {
      _ReportPeriod.day => _day,
      _ReportPeriod.month => DateTime(month.year, month.month),
      _ReportPeriod.range => _selectedRange?.start ?? _day,
    };
    final lastDay = switch (_period) {
      _ReportPeriod.day => _day,
      _ReportPeriod.month => DateTime(month.year, month.month + 1, 0),
      _ReportPeriod.range => _selectedRange?.end ?? _day,
    };
    final endExclusive = DateUtils.addDaysToDate(lastDay, 1);
    var totalIncome = 0;
    var totalExpense = 0;
    var incomeCount = 0;
    var expenseCount = 0;
    final expenseByCategory = <({String? id, String? legacyName}), int>{};
    for (final transaction in state.transactions) {
      final transactionDay = DateUtils.dateOnly(transaction.dateTime);
      if (transactionDay.isBefore(firstDay) ||
          !transactionDay.isBefore(endExclusive))
        continue;
      if (transaction.isExpense) {
        totalExpense += transaction.amount;
        expenseCount++;
        final categoryId = state.categoryIdFor(transaction);
        expenseByCategory.update(
          (
            id: categoryId,
            legacyName: categoryId == null ? transaction.category : null,
          ),
          (amount) => amount + transaction.amount,
          ifAbsent: () => transaction.amount,
        );
      } else {
        totalIncome += transaction.amount;
        incomeCount++;
      }
    }
    final surplus = totalIncome - totalExpense;
    final surplusText = '${surplus < 0 ? '−' : ''}${formatVnd(surplus)} ₫';
    final surplusPct = totalIncome > 0
        ? (surplus / totalIncome * 100).round().clamp(0, 100)
        : 0;
    final expensePct = totalIncome == 0 && totalExpense == 0
        ? 0
        : 100 - surplusPct;
    final sortedExpenses = expenseByCategory.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    final categories = {
      for (final item in state.expenseCategories) item.id: item,
    };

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
              child: const Icon(Icons.bar_chart, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SỔ CHI TIÊU',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Báo cáo',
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
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (ctx) => SettingsScreen(state: state),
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
            child: _buildPeriodSelector(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 24,
                        runSpacing: 16,
                        children: [
                          _metric(
                            context,
                            'Tổng thu',
                            '${formatVnd(totalIncome)} ₫',
                            '$incomeCount khoản',
                          ),
                          _metric(
                            context,
                            'Tổng chi',
                            '${formatVnd(totalExpense)} ₫',
                            '$expenseCount khoản',
                          ),
                          _metric(context, 'Chênh lệch', surplusText),
                        ],
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cơ cấu dòng tiền',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ExcludeSemantics(
                                child: CustomPaint(
                                  size: const Size.square(100),
                                  painter: DonutChartPainter(
                                    surplusPercentage: surplusPct.toDouble(),
                                    expensePercentage: expensePct.toDouble(),
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _legend(
                                    'Đã chi tiêu · $expensePct%',
                                    AppColors.secondary,
                                  ),
                                  _legend(
                                    'Tiền dư · $surplusPct%',
                                    AppColors.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Spending by Category (Chi theo danh mục)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            const Wrap(
                              children: [
                                Icon(
                                  Icons.equalizer,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Chi theo danh mục',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Tổng chi: ${formatVnd(totalExpense)} ₫',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (sortedExpenses.isEmpty)
                          const Text('Không có khoản chi trong kỳ.')
                        else
                          for (final entry in sortedExpenses)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _buildCategoryBar(
                                icon:
                                    categories[entry.key.id]?.icon ??
                                    Icons.category,
                                name:
                                    categories[entry.key.id]?.name ??
                                    entry.key.legacyName ??
                                    'Danh mục cũ',
                                subtitle:
                                    categories[entry.key.id]?.subtitle ?? '',
                                amount: entry.value,
                                percentage: entry.value / totalExpense,
                                percentLabel:
                                    '${(entry.value / totalExpense * 100).round()}%',
                                isActive: true,
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Family Ledger Mindful Tip & Export Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHigh.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Wrap(
                          spacing: 8,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.primaryContainer,
                              child: Icon(
                                Icons.lightbulb,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Gợi ý cho tuần tới',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Mức chi tiêu của bạn đang được tối ưu rất xuất sắc. Bạn có thể dự trù thêm ngân sách mua sắm hoặc chuẩn bị quỹ dự phòng khẩn cấp cho gia đình.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () {
                                TopNoticeHost.show(
                                  context,
                                  'Tính năng xuất PDF đang được chuẩn bị',
                                );
                              },
                              icon: const Icon(Icons.file_download, size: 16),
                              label: const Text('Xuất báo cáo PDF'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    AppColors.surfaceContainerLowest,
                                foregroundColor: AppColors.primary,
                                elevation: 1,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: () {
                                TopNoticeHost.show(
                                  context,
                                  'Chia sẻ báo cáo tài chính gia đình',
                                );
                              },
                              icon: const Icon(Icons.share, size: 16),
                              label: const Text('Chia sẻ'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.onSurfaceVariant,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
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

  Future<void> _pickRange() async {
    final selected = await showDateRangePicker(
      context: context,
      locale: const Locale('vi'),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _selectedRange ?? DateTimeRange(start: _day, end: _day),
    );
    if (mounted && selected != null) {
      setState(() => _selectedRange = selected);
    }
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';

  Widget _buildPeriodSelector() {
    final month = _selectedMonth ?? _day;
    final range = _selectedRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_ReportPeriod>(
          segments: const [
            ButtonSegment(value: _ReportPeriod.day, label: Text('Ngày')),
            ButtonSegment(value: _ReportPeriod.month, label: Text('Tháng')),
            ButtonSegment(
              value: _ReportPeriod.range,
              label: Text('Khoảng ngày'),
            ),
          ],
          showSelectedIcon: false,
          selected: {_period},
          onSelectionChanged: (value) => setState(() => _period = value.single),
        ),
        const SizedBox(height: 8),
        if (_period == _ReportPeriod.day)
          DaySelector(
            date: _day,
            onChanged: (date) => setState(() => _selectedDate = date),
          )
        else if (_period == _ReportPeriod.month)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Tháng trước',
                onPressed: () => setState(
                  () => _selectedMonth = DateTime(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Tháng ${month.month}/${month.year}'),
              IconButton(
                tooltip: 'Tháng sau',
                onPressed: () => setState(
                  () => _selectedMonth = DateTime(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          )
        else
          OutlinedButton.icon(
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range),
            label: Text(
              range == null
                  ? 'Chọn khoảng ngày'
                  : '${_dateLabel(range.start)} – ${_dateLabel(range.end)}',
            ),
          ),
      ],
    );
  }

  Widget _legend(String label, Color color) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      ExcludeSemantics(child: Icon(Icons.circle, size: 10, color: color)),
      Text(label),
    ],
  );

  Widget _metric(
    BuildContext context,
    String label,
    String amount, [
    String? detail,
  ]) {
    final style = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: style.bodyMedium),
        Text(amount, style: style.titleMedium),
        if (detail != null) Text(detail, style: style.bodySmall),
      ],
    );
  }

  Widget _buildCategoryBar({
    required IconData icon,
    required String name,
    required String subtitle,
    required int amount,
    required double percentage,
    required String percentLabel,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isActive ? AppColors.surfaceContainerLow : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.secondaryFixed
                      : AppColors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isActive
                      ? AppColors.secondary
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? AppColors.onSurface
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${formatVnd(amount)} ₫',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isActive
                          ? AppColors.secondary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    percentLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isActive
                          ? AppColors.secondary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 5,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(
                isActive ? AppColors.secondary : AppColors.outlineVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
