import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class LogViewerScreen extends StatefulWidget {
  const LogViewerScreen({super.key});

  @override
  State<LogViewerScreen> createState() => _LogViewerScreenState();
}

class _LogViewerScreenState extends State<LogViewerScreen> {
  AppLogLevel? _levelFilter;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AppLogEntry> _filteredEntries() {
    final query = _searchController.text.trim().toLowerCase();
    return AppLogger.instance.entries.where((entry) {
      if (_levelFilter != null && entry.level != _levelFilter) return false;
      if (query.isEmpty) return true;
      return entry.tag.toLowerCase().contains(query) ||
          entry.message.toLowerCase().contains(query);
    }).toList();
  }

  Color _levelColor(AppLogLevel level) => switch (level) {
    AppLogLevel.info => AppColors.primary,
    AppLogLevel.warn => const Color(0xFFD97706),
    AppLogLevel.error => AppColors.error,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLogger.instance,
      builder: (context, _) {
        final entries = _filteredEntries();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Nhật ký ứng dụng'),
            actions: [
              IconButton(
                tooltip: 'Sao chép log',
                icon: const Icon(Icons.copy_outlined),
                onPressed: entries.isEmpty
                    ? null
                    : () async {
                        final text = entries.reversed
                            .map((e) => e.formatLine())
                            .join('\n');
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) {
                          TopNoticeHost.show(
                            context,
                            'Đã sao chép ${entries.length} dòng log.',
                          );
                        }
                      },
              ),
              IconButton(
                tooltip: 'Xóa log',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: AppLogger.instance.entries.isEmpty
                    ? null
                    : () {
                        AppLogger.instance.clear();
                        TopNoticeHost.show(context, 'Đã xóa nhật ký tạm.');
                      },
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Lọc theo tag hoặc nội dung...',
                        prefixIcon: const Icon(Icons.search, size: 18),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: const Text('Tất cả'),
                          selected: _levelFilter == null,
                          onSelected: (_) =>
                              setState(() => _levelFilter = null),
                        ),
                        for (final level in AppLogLevel.values)
                          ChoiceChip(
                            label: Text(level.label),
                            selected: _levelFilter == level,
                            onSelected: (_) =>
                                setState(() => _levelFilter = level),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Text(
                          'Chưa có nhật ký nào.',
                          style: TextStyle(color: AppColors.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final badgeColor = _levelColor(entry.level);
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeColor.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        entry.level.label,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: badgeColor,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '[${entry.tag}]',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    Text(
                                      entry.formattedTime,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                SelectableText(
                                  entry.message,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
