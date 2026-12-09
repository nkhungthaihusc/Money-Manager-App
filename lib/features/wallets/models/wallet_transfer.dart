class WalletTransfer {
  final String id;
  final String fromWalletId;
  final String toWalletId;
  final int amount;
  final int? destinationAmount;
  final int fee;
  final DateTime dateTime;
  final String? note;

  const WalletTransfer({
    required this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    this.destinationAmount,
    this.fee = 0,
    required this.dateTime,
    this.note,
  });

  int get receivedAmount => destinationAmount ?? amount;

  WalletTransfer copyWith({
    String? id,
    String? fromWalletId,
    String? toWalletId,
    int? amount,
    int? destinationAmount,
    int? fee,
    DateTime? dateTime,
    String? note,
  }) {
    return WalletTransfer(
      id: id ?? this.id,
      fromWalletId: fromWalletId ?? this.fromWalletId,
      toWalletId: toWalletId ?? this.toWalletId,
      amount: amount ?? this.amount,
      destinationAmount: destinationAmount ?? this.destinationAmount,
      fee: fee ?? this.fee,
      dateTime: dateTime ?? this.dateTime,
      note: note ?? this.note,
    );
  }
}
