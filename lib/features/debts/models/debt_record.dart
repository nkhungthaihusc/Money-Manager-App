enum DebtDirection {
  lend('Cho vay'),
  borrow('Đi vay');

  const DebtDirection(this.label);

  final String label;

  static DebtDirection fromName(String? raw) {
    for (final value in DebtDirection.values) {
      if (value.name == raw) return value;
    }
    return DebtDirection.lend;
  }
}

class DebtPayment {
  final String id;
  final int amount;
  final String walletId;
  final DateTime dateTime;
  final String? note;

  const DebtPayment({
    required this.id,
    required this.amount,
    required this.walletId,
    required this.dateTime,
    this.note,
  });
}

class DebtRecord {
  final String id;
  final String counterparty;
  final DebtDirection direction;
  final int totalAmount;
  final String walletId;
  final DateTime dateTime;
  final String? note;
  final String? sourceTransactionId;
  final bool affectsWallet;
  final List<DebtPayment> payments;

  const DebtRecord({
    required this.id,
    required this.counterparty,
    required this.direction,
    required this.totalAmount,
    required this.walletId,
    required this.dateTime,
    this.note,
    this.sourceTransactionId,
    this.affectsWallet = true,
    this.payments = const [],
  });

  int get paidAmount =>
      payments.fold<int>(0, (sum, payment) => sum + payment.amount);

  int get remainingAmount {
    final rem = totalAmount - paidAmount;
    return rem < 0 ? 0 : rem;
  }

  bool get isSettled => remainingAmount == 0;

  DebtRecord copyWith({
    String? id,
    String? counterparty,
    DebtDirection? direction,
    int? totalAmount,
    String? walletId,
    DateTime? dateTime,
    String? note,
    String? sourceTransactionId,
    bool? affectsWallet,
    List<DebtPayment>? payments,
  }) {
    return DebtRecord(
      id: id ?? this.id,
      counterparty: counterparty ?? this.counterparty,
      direction: direction ?? this.direction,
      totalAmount: totalAmount ?? this.totalAmount,
      walletId: walletId ?? this.walletId,
      dateTime: dateTime ?? this.dateTime,
      note: note ?? this.note,
      sourceTransactionId: sourceTransactionId ?? this.sourceTransactionId,
      affectsWallet: affectsWallet ?? this.affectsWallet,
      payments: payments ?? this.payments,
    );
  }
}
