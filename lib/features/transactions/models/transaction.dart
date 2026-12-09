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
  final String? walletId;
  final DateTime dateTime;
  final String? note;
  final int? sourceAmount;
  final String? sourceCurrencyCode;

  const TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.isExpense,
    required this.category,
    this.categoryId,
    this.paymentMethod = 'Tiền mặt',
    this.walletId,
    required this.dateTime,
    this.note,
    this.sourceAmount,
    this.sourceCurrencyCode,
  });

  TransactionItem copyWith({
    String? id,
    String? title,
    int? amount,
    bool? isExpense,
    String? category,
    String? categoryId,
    String? paymentMethod,
    String? walletId,
    DateTime? dateTime,
    String? note,
    int? sourceAmount,
    String? sourceCurrencyCode,
    bool clearSource = false,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      isExpense: isExpense ?? this.isExpense,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      walletId: walletId ?? this.walletId,
      dateTime: dateTime ?? this.dateTime,
      note: note ?? this.note,
      sourceAmount: clearSource ? null : (sourceAmount ?? this.sourceAmount),
      sourceCurrencyCode: clearSource
          ? null
          : (sourceCurrencyCode ?? this.sourceCurrencyCode),
    );
  }
}
