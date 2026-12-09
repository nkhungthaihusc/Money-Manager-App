class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
    required this.decimalDigits,
    required this.defaultRateToVnd,
  });

  final String code;
  final String name;
  final String symbol;
  final int decimalDigits;

  /// Giá trị 1 đơn vị chính của tiền tệ này quy đổi sang VND.
  final double defaultRateToVnd;

  int get minorFactor {
    var factor = 1;
    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }
    return factor;
  }
}
