import 'package:flutter/material.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class DaySelector extends StatelessWidget {
  const DaySelector({super.key, required this.date, required this.onChanged});

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pickDate(
    BuildContext context,
    DateTime firstDate,
    DateTime lastDate,
  ) async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('vi'),
      initialDate: date,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (context.mounted && picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final firstDate = DateTime(1900);
    final lastDate = DateTime(2100, 12, 31);
    final dateText = '${date.day}/${date.month}/${date.year}';
    final label = DateUtils.isSameDay(date, DateTime.now())
        ? 'Hôm nay, $dateText'
        : dateText;

    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Ngày trước',
              onPressed: date.isAfter(firstDate)
                  ? () => onChanged(DateUtils.addDaysToDate(date, -1))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () => _pickDate(context, firstDate, lastDate),
                icon: const Icon(Icons.calendar_month, size: 20),
                label: Text(label, textAlign: TextAlign.center),
                style: TextButton.styleFrom(
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Ngày sau',
              onPressed: date.isBefore(lastDate)
                  ? () => onChanged(DateUtils.addDaysToDate(date, 1))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}
