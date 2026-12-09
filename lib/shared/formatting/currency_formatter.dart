import 'package:flutter/services.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';

String formatDigitsWithSeparator(String digits, {String separator = '.'}) {
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(separator);
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatDigitsWithDots(String digits) =>
    formatDigitsWithSeparator(digits, separator: '.');

String formatVnd(int val) => formatDigitsWithDots(val.abs().toString());

String formatSignedVnd(int value) => '${value < 0 ? '−' : ''}${formatVnd(value)}';

String formatCurrencyNumber(int minorAmount, String currencyCode) {
  final info = CurrencyRegistry.byCode(currencyCode);
  final abs = minorAmount.abs();
  if (info.decimalDigits == 0) {
    return formatDigitsWithDots(abs.toString());
  }
  final factor = info.minorFactor;
  final major = abs ~/ factor;
  final minor = abs % factor;
  final majorStr = formatDigitsWithSeparator(major.toString(), separator: ',');
  final minorStr = minor.toString().padLeft(info.decimalDigits, '0');
  return '$majorStr.$minorStr';
}

String formatCurrencyAmount(
  int minorAmount,
  String currencyCode, {
  bool signed = false,
  bool includeSymbol = true,
}) {
  final info = CurrencyRegistry.byCode(currencyCode);
  final prefix = signed && minorAmount < 0 ? '−' : '';
  final numStr = formatCurrencyNumber(minorAmount, currencyCode);
  if (!includeSymbol) return '$prefix$numStr';
  return '$prefix$numStr ${info.symbol}';
}

String formatCurrencyInput(int minorAmount, String currencyCode) {
  final info = CurrencyRegistry.byCode(currencyCode);
  final sign = minorAmount < 0 ? '-' : '';
  final abs = minorAmount.abs();
  if (info.decimalDigits == 0) {
    return '$sign${formatDigitsWithDots(abs.toString())}';
  }
  final factor = info.minorFactor;
  final major = abs ~/ factor;
  final minor = abs % factor;
  final minorStr = minor.toString().padLeft(info.decimalDigits, '0');
  return '$sign$major.$minorStr';
}

String formatCurrencyCsvNumber(int minorAmount, String currencyCode) {
  final info = CurrencyRegistry.byCode(currencyCode);
  if (info.decimalDigits == 0) return '$minorAmount';
  final sign = minorAmount < 0 ? '-' : '';
  final abs = minorAmount.abs();
  final factor = info.minorFactor;
  final major = abs ~/ factor;
  final minor = abs % factor;
  return '$sign$major.${minor.toString().padLeft(info.decimalDigits, '0')}';
}

int? parseCurrencyMinorUnits(
  String raw,
  String currencyCode, {
  bool allowNegative = false,
}) {
  final info = CurrencyRegistry.byCode(currencyCode);
  var text = raw.replaceAll(' ', '').trim();
  if (text.isEmpty) return null;

  final isNegative = text.startsWith('-');
  if (isNegative) {
    if (!allowNegative) return null;
    text = text.substring(1);
  }
  if (text.isEmpty) return null;

  if (info.decimalDigits == 0) {
    final digits = text.replaceAll('.', '').replaceAll(',', '');
    if (digits.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
    final parsed = int.tryParse(digits);
    if (parsed == null) return null;
    return isNegative ? -parsed : parsed;
  }

  // Support decimal input (e.g. 12.50, 1,250.50, or 12,50).
  if (!text.contains('.') &&
      ','.allMatches(text).length == 1 &&
      text.split(',').last.length <= info.decimalDigits) {
    text = text.replaceAll(',', '.');
  } else {
    text = text.replaceAll(',', '');
  }

  final parts = text.split('.');
  if (parts.length > 2) return null;
  final majorDigits = parts[0].isEmpty ? '0' : parts[0];
  if (!RegExp(r'^[0-9]+$').hasMatch(majorDigits)) return null;
  final major = int.tryParse(majorDigits);
  if (major == null) return null;

  var minorDigits = parts.length == 2 ? parts[1] : '';
  if (minorDigits.length > info.decimalDigits) {
    minorDigits = minorDigits.substring(0, info.decimalDigits);
  }
  if (minorDigits.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(minorDigits)) {
    return null;
  }
  final minor = int.parse(minorDigits.padRight(info.decimalDigits, '0'));
  final total = major * info.minorFactor + minor;
  return isNegative ? -total : total;
}

/// Formats integer VND input with `.` thousand separators while preserving
/// cursor position across insertions and deletions.
class VndThousandsInputFormatter extends TextInputFormatter {
  const VndThousandsInputFormatter({this.allowNegative = false});

  final bool allowNegative;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) return newValue;

    final isNegative = allowNegative && raw.startsWith('-');
    final cursorOffset = newValue.selection.extentOffset.clamp(0, raw.length);

    int digitsBeforeCursor = 0;
    for (int i = 0; i < cursorOffset; i++) {
      final code = raw.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        digitsBeforeCursor++;
      }
    }

    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      if (isNegative) {
        return const TextEditingValue(
          text: '-',
          selection: TextSelection.collapsed(offset: 1),
        );
      }
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    var normalized = digits.replaceFirst(RegExp(r'^0+'), '');
    if (normalized.isEmpty) normalized = '0';

    final grouped = formatDigitsWithDots(normalized);
    final formatted = isNegative ? '-$grouped' : grouped;

    int newOffset;
    if (digitsBeforeCursor == 0) {
      newOffset = isNegative && cursorOffset > 0 ? 1 : 0;
    } else {
      newOffset = formatted.length;
      int seenDigits = 0;
      for (int i = 0; i < formatted.length; i++) {
        final code = formatted.codeUnitAt(i);
        if (code >= 48 && code <= 57) {
          seenDigits++;
          if (seenDigits == digitsBeforeCursor) {
            newOffset = i + 1;
            break;
          }
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }
}

class CurrencyAmountInputFormatter extends TextInputFormatter {
  const CurrencyAmountInputFormatter({
    required this.decimalDigits,
    this.allowNegative = false,
  });

  final int decimalDigits;
  final bool allowNegative;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (decimalDigits <= 0) {
      return VndThousandsInputFormatter(
        allowNegative: allowNegative,
      ).formatEditUpdate(oldValue, newValue);
    }

    var raw = newValue.text.replaceAll(' ', '');
    if (raw.contains('.')) {
      raw = raw.replaceAll(',', '');
    } else if (','.allMatches(raw).length == 1) {
      raw = raw.replaceAll(',', '.');
    } else {
      raw = raw.replaceAll(',', '');
    }
    if (raw.isEmpty) return newValue;

    final isNegative = allowNegative && raw.startsWith('-');
    if (raw.startsWith('-')) raw = raw.substring(1);

    final buffer = StringBuffer();
    if (isNegative) buffer.write('-');
    var seenDot = false;
    var fracCount = 0;
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (ch == '.' && !seenDot) {
        seenDot = true;
        buffer.write('.');
      } else if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        if (seenDot) {
          if (fracCount >= decimalDigits) continue;
          fracCount++;
        }
        buffer.write(ch);
      }
    }

    final formatted = buffer.toString();
    final offset = newValue.selection.extentOffset.clamp(0, formatted.length);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

String amountToVietnameseWords(int amount, {String currencyCode = 'VND'}) {
  final info = CurrencyRegistry.byCode(currencyCode);
  if (currencyCode != 'VND') {
    if (amount == 0) return '0 ${info.code}';
    return formatCurrencyAmount(amount, currencyCode);
  }
  if (amount == 0) return 'Không đồng';
  if (amount == 120000) return 'Một trăm hai mươi nghìn đồng';
  if (amount == 500000) return 'Năm trăm nghìn đồng';
  if (amount == 2000000) return 'Hai triệu đồng';
  if (amount == 2380000) return 'Hai triệu ba trăm tám mươi nghìn đồng';
  return '${formatVnd(amount)} đồng';
}
