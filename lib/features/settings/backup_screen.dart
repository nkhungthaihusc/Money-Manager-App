import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/budget_backup.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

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
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(_restore),
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Khôi phục từ JSON'),
          ),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
