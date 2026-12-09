import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/features/settings/data/csv_exporter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

Future<bool> confirmAndClearAllData(
  BuildContext context,
  AppState state,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Xóa toàn bộ dữ liệu?'),
      content: const Text(
        'Thao tác này sẽ xóa vĩnh viễn toàn bộ giao dịch, ví tự tạo, chuyển tiền, công nợ, khoản định kỳ, ngân sách, khu vườn và khôi phục cài đặt tiền tệ về mặc định. Bạn nên xuất bản sao lưu JSON trước.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Xóa hết'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  await state.clearAllData();
  if (context.mounted) {
    TopNoticeHost.show(context, 'Đã xóa toàn bộ dữ liệu ứng dụng.');
  }
  return true;
}

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.state});

  final AppState state;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException {
      if (mounted) {
        TopNoticeHost.show(
          context,
          'Tệp sao lưu JSON không hợp lệ.',
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        TopNoticeHost.show(
          context,
          'Không thể xử lý tệp sao lưu.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() async {
    final backup = await widget.state.exportBackup();
    if (!mounted) return;
    final day = DateTime.now().toIso8601String().split('T').first;
    final result = await FilePicker.saveFile(
      fileName: 'so-thu-chi-$day.json',
      mimeType: 'application/json',
      bytes: utf8.encode(backup.encode()),
    );
    if (mounted && (result != null || kIsWeb)) {
      TopNoticeHost.show(context, 'Đã xuất bản sao lưu JSON.');
    }
  }

  Future<void> _exportCsv() async {
    final csv = CsvExporter.export(widget.state);
    final day = DateTime.now().toIso8601String().split('T').first;
    final result = await FilePicker.saveFile(
      fileName: 'so-thu-chi-$day.csv',
      mimeType: 'text/csv',
      bytes: utf8.encode(csv),
    );
    if (mounted && (result != null || kIsWeb)) {
      TopNoticeHost.show(context, 'Đã xuất bảng tính CSV.');
    }
  }

  Future<void> _restore() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    final backup = BudgetBackup.decode(utf8.decode(bytes));
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Khôi phục sổ thu chi?'),
        content: Text(
          'Tệp có ${backup.transactions.length} giao dịch, '
          '${backup.categories.length} danh mục tự tạo và ${backup.budgets.length} ngân sách. '
          'Khôi phục sẽ thay toàn bộ dữ liệu hiện tại bằng dữ liệu trong tệp.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await widget.state.restoreBackup(backup);
    if (mounted) TopNoticeHost.show(context, 'Đã khôi phục sổ thu chi.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sao lưu và khôi phục')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Bản sao JSON gồm giao dịch, số dư ban đầu, danh mục tự tạo và ngân sách. Tệp có dữ liệu tài chính, hãy lưu ở nơi bạn tin cậy.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(_export),
            icon: const Icon(Icons.download_outlined),
            label: const Text('Xuất bản sao JSON'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(_exportCsv),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('Xuất bảng tính CSV'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(_restore),
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Khôi phục từ JSON'),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _run(() => confirmAndClearAllData(context, widget.state)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: BorderSide(color: AppColors.error.withValues(alpha: 0.45)),
            ),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Xóa toàn bộ dữ liệu'),
          ),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
