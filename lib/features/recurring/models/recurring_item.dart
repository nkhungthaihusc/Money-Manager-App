enum RecurringFrequency {
  weekly('Hàng tuần'),
  monthly('Hàng tháng'),
  yearly('Hàng năm');

  const RecurringFrequency(this.label);

  final String label;

  static RecurringFrequency fromName(String? name) {
    return RecurringFrequency.values.firstWhere(
      (value) => value.name == name,
      orElse: () => RecurringFrequency.monthly,
    );
  }

  DateTime nextDate(DateTime from) {
    switch (this) {
      case RecurringFrequency.weekly:
        return DateTime(from.year, from.month, from.day + 7);
      case RecurringFrequency.monthly:
        final targetMonthStart = DateTime(from.year, from.month + 1, 1);
        final lastDay = DateTime(
          targetMonthStart.year,
          targetMonthStart.month + 1,
          0,
        ).day;
        final day = from.day <= lastDay ? from.day : lastDay;
        return DateTime(targetMonthStart.year, targetMonthStart.month, day);
      case RecurringFrequency.yearly:
        final targetYear = from.year + 1;
        final lastDay = DateTime(targetYear, from.month + 1, 0).day;
        final day = from.day <= lastDay ? from.day : lastDay;
        return DateTime(targetYear, from.month, day);
    }
  }
}

class RecurringItem {
  const RecurringItem({
    required this.id,
    required this.title,
    required this.expectedAmount,
    required this.isExpense,
    required this.category,
    this.categoryId,
    required this.walletId,
    required this.paymentMethod,
    required this.frequency,
    required this.nextDueDate,
    this.note,
  });

  final String id;
  final String title;
  final int expectedAmount;
  final bool isExpense;
  final String category;
  final String? categoryId;
  final String walletId;
  final String paymentMethod;
  final RecurringFrequency frequency;
  final DateTime nextDueDate;
  final String? note;

  bool isDueOn(DateTime date) {
    final dueDay = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    final checkDay = DateTime(date.year, date.month, date.day);
    return !dueDay.isAfter(checkDay);
  }

  DateTime get followingDueDate => frequency.nextDate(nextDueDate);

  RecurringItem advanceCycle() => copyWith(nextDueDate: followingDueDate);

  RecurringItem copyWith({
    String? id,
    String? title,
    int? expectedAmount,
    bool? isExpense,
    String? category,
    String? categoryId,
    String? walletId,
    String? paymentMethod,
    RecurringFrequency? frequency,
    DateTime? nextDueDate,
    String? note,
  }) {
    return RecurringItem(
      id: id ?? this.id,
      title: title ?? this.title,
      expectedAmount: expectedAmount ?? this.expectedAmount,
      isExpense: isExpense ?? this.isExpense,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      frequency: frequency ?? this.frequency,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      note: note ?? this.note,
    );
  }
}
