class TransactionItem {
  static const List<String> defaultPaymentMethods = [
    'Tiền mặt',
    'Chuyển khoản',
    'Thẻ',
    'Ví điện tử',
  ];

  final String id;
  final String title;
  final int amount;
  final bool isExpense;
  final String category;
  final String? categoryId;
  final String paymentMethod;
  final DateTime dateTime;
  final String? note;

  const TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.isExpense,
    required this.category,
    this.categoryId,
    this.paymentMethod = 'Tiền mặt',
    required this.dateTime,
    this.note,
  });

  TransactionItem copyWith({
    String? id,
    String? title,
    int? amount,
    bool? isExpense,
    String? category,
    String? categoryId,
    String? paymentMethod,
    DateTime? dateTime,
    String? note,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      isExpense: isExpense ?? this.isExpense,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      dateTime: dateTime ?? this.dateTime,
      note: note ?? this.note,
    );
  }
}
