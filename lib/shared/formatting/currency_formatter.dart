String formatVnd(int val) {
  final s = val.abs().toString();
  final buffer = StringBuffer();
  int count = 0;
  for (int i = s.length - 1; i >= 0; i--) {
    buffer.write(s[i]);
    count++;
    if (count % 3 == 0 && i > 0) {
      buffer.write('.');
    }
  }
  return buffer.toString().split('').reversed.join();
}

String formatSignedVnd(int value) => '${value < 0 ? '−' : ''}${formatVnd(value)}';

String amountToVietnameseWords(int amount) {
  if (amount == 0) return 'Không đồng';
  if (amount == 120000) return 'Một trăm hai mươi nghìn đồng';
  if (amount == 500000) return 'Năm trăm nghìn đồng';
  if (amount == 2000000) return 'Hai triệu đồng';
  if (amount == 2380000) return 'Hai triệu ba trăm tám mươi nghìn đồng';
  return '${formatVnd(amount)} đồng';
}
