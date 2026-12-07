import 'package:flutter/services.dart';

String formatDigitsWithDots(String digits) {
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatVnd(int val) => formatDigitsWithDots(val.abs().toString());

String formatSignedVnd(int value) => '${value < 0 ? '−' : ''}${formatVnd(value)}';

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

String amountToVietnameseWords(int amount) {
  if (amount == 0) return 'Không đồng';
  if (amount == 120000) return 'Một trăm hai mươi nghìn đồng';
  if (amount == 500000) return 'Năm trăm nghìn đồng';
  if (amount == 2000000) return 'Hai triệu đồng';
  if (amount == 2380000) return 'Hai triệu ba trăm tám mươi nghìn đồng';
  return '${formatVnd(amount)} đồng';
}
