import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';

class CsvExporter {
  static const utf8Bom = '\uFEFF';

  static String escapeField(String value) {
    final normalized = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (normalized.contains(',') ||
        normalized.contains('"') ||
        normalized.contains('\r')) {
      return '"${normalized.replaceAll('"', '""')}"';
    }
    return normalized;
  }

  static String _formatDateTime(DateTime dt) {
    String pad2(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${pad2(dt.month)}-${pad2(dt.day)} '
        '${pad2(dt.hour)}:${pad2(dt.minute)}';
  }

  static String export(AppState state) {
    final buffer = StringBuffer(utf8Bom);
    buffer.writeln(
      'Loại,Ngày,Tiêu đề,Số tiền,Tiền tệ,Danh mục,Ví,Hình thức,Ghi chú',
    );

    for (final tx in state.transactions) {
      final wallet = state.walletById(state.resolvedWalletId(tx));
      final currencyCode = wallet?.currencyCode ?? 'VND';
      final row = [
        tx.isExpense ? 'Chi tiêu' : 'Thu nhập',
        _formatDateTime(tx.dateTime),
        tx.title,
        formatCurrencyCsvNumber(tx.amount, currencyCode),
        currencyCode,
        tx.category,
        wallet?.name ?? state.defaultWallet.name,
        tx.paymentMethod,
        tx.note ?? '',
      ].map(escapeField).join(',');
      buffer.writeln(row);
    }

    for (final tr in state.transfers) {
      final fromWallet = state.walletById(tr.fromWalletId);
      final toWallet = state.walletById(tr.toWalletId);
      final fromName = fromWallet?.name ?? tr.fromWalletId;
      final toName = toWallet?.name ?? tr.toWalletId;
      final currencyCode = fromWallet?.currencyCode ?? 'VND';
      final feeNote = tr.fee > 0
          ? 'Phí: ${formatCurrencyAmount(tr.fee, currencyCode)}'
          : '';
      final combinedNote = [
        if (feeNote.isNotEmpty) feeNote,
        if (tr.note != null && tr.note!.trim().isNotEmpty) tr.note!.trim(),
      ].join('; ');
      final row = [
        'Chuyển khoản',
        _formatDateTime(tr.dateTime),
        '$fromName -> $toName',
        formatCurrencyCsvNumber(tr.amount, currencyCode),
        currencyCode,
        'Chuyển tiền nội bộ',
        '$fromName -> $toName',
        'Nội bộ',
        combinedNote,
      ].map(escapeField).join(',');
      buffer.writeln(row);
    }

    return buffer.toString();
  }
}
