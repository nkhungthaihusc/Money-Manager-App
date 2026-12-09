import 'package:money_manager_app/features/currencies/models/currency_info.dart';

class CurrencyRegistry {
  static const List<CurrencyInfo> defaultCurrencies = [
    CurrencyInfo(
      code: 'VND',
      name: 'Việt Nam Đồng',
      symbol: '₫',
      decimalDigits: 0,
      defaultRateToVnd: 1.0,
    ),
    CurrencyInfo(
      code: 'USD',
      name: 'Đô la Mỹ',
      symbol: '\$',
      decimalDigits: 2,
      defaultRateToVnd: 25450.0,
    ),
    CurrencyInfo(
      code: 'EUR',
      name: 'Euro',
      symbol: '€',
      decimalDigits: 2,
      defaultRateToVnd: 27500.0,
    ),
    CurrencyInfo(
      code: 'JPY',
      name: 'Yên Nhật',
      symbol: '¥',
      decimalDigits: 0,
      defaultRateToVnd: 165.0,
    ),
    CurrencyInfo(
      code: 'KRW',
      name: 'Won Hàn Quốc',
      symbol: '₩',
      decimalDigits: 0,
      defaultRateToVnd: 18.5,
    ),
    CurrencyInfo(
      code: 'GBP',
      name: 'Bảng Anh',
      symbol: '£',
      decimalDigits: 2,
      defaultRateToVnd: 32200.0,
    ),
    CurrencyInfo(
      code: 'SGD',
      name: 'Đô la Singapore',
      symbol: 'S\$',
      decimalDigits: 2,
      defaultRateToVnd: 19000.0,
    ),
    CurrencyInfo(
      code: 'CNY',
      name: 'Nhân dân tệ',
      symbol: 'CN¥',
      decimalDigits: 2,
      defaultRateToVnd: 3520.0,
    ),
    CurrencyInfo(
      code: 'THB',
      name: 'Baht Thái',
      symbol: '฿',
      decimalDigits: 2,
      defaultRateToVnd: 730.0,
    ),
    CurrencyInfo(
      code: 'AUD',
      name: 'Đô la Úc',
      symbol: 'A\$',
      decimalDigits: 2,
      defaultRateToVnd: 16600.0,
    ),
    CurrencyInfo(
      code: 'CAD',
      name: 'Đô la Canada',
      symbol: 'C\$',
      decimalDigits: 2,
      defaultRateToVnd: 18400.0,
    ),
    CurrencyInfo(
      code: 'TWD',
      name: 'Đài tệ mới',
      symbol: 'NT\$',
      decimalDigits: 0,
      defaultRateToVnd: 790.0,
    ),
  ];

  static CurrencyInfo byCode(String code) {
    final upper = code.toUpperCase();
    for (final currency in defaultCurrencies) {
      if (currency.code == upper) return currency;
    }
    return defaultCurrencies.first;
  }

  static Map<String, double> defaultRatesMap() => {
    for (final c in defaultCurrencies) c.code: c.defaultRateToVnd,
  };

  static Map<String, double> mergedRates(Map<String, double> overrides) {
    final merged = defaultRatesMap();
    for (final entry in overrides.entries) {
      final code = entry.key.toUpperCase();
      if (entry.value > 0 && merged.containsKey(code)) {
        merged[code] = entry.value;
      }
    }
    return merged;
  }

  static double rateToVnd(String code, Map<String, double> customRates) {
    final upper = code.toUpperCase();
    if (upper == 'VND') return 1.0;
    final override = customRates[upper];
    if (override != null && override > 0) return override;
    return byCode(upper).defaultRateToVnd;
  }

  static int convert({
    required int minorAmount,
    required String fromCode,
    required String toCode,
    Map<String, double> customRates = const {},
  }) {
    final fromUpper = fromCode.toUpperCase();
    final toUpper = toCode.toUpperCase();
    if (fromUpper == toUpper || minorAmount == 0) {
      return minorAmount;
    }
    final fromInfo = byCode(fromUpper);
    final toInfo = byCode(toUpper);
    final fromRate = rateToVnd(fromUpper, customRates);
    final toRate = rateToVnd(toUpper, customRates);
    if (toRate <= 0) return minorAmount;

    final majorFrom = minorAmount / fromInfo.minorFactor;
    final vndValue = majorFrom * fromRate;
    final majorTo = vndValue / toRate;
    return (majorTo * toInfo.minorFactor).round();
  }
}
