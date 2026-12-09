import 'package:flutter/foundation.dart';

enum AppLogLevel {
  info('INFO'),
  warn('WARN'),
  error('ERR');

  const AppLogLevel(this.label);
  final String label;
}

class AppLogEntry {
  const AppLogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
  });

  final DateTime timestamp;
  final AppLogLevel level;
  final String tag;
  final String message;

  String get formattedTime {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    final ms = timestamp.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  String formatLine() {
    final date =
        '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}';
    return '[$date $formattedTime] [${level.label}] [$tag] $message';
  }
}

class AppLogger extends ChangeNotifier {
  AppLogger._();

  static final AppLogger instance = AppLogger._();
  static const int maxEntries = 500;

  final List<AppLogEntry> _entries = [];

  /// Newest entries first for direct display in UI lists.
  List<AppLogEntry> get entries => List.unmodifiable(_entries.reversed);

  static void info(String tag, String message) {
    instance._record(AppLogLevel.info, tag, message);
  }

  static void warn(String tag, String message) {
    instance._record(AppLogLevel.warn, tag, message);
  }

  static void error(
    String tag,
    String message, [
    Object? err,
    StackTrace? stackTrace,
  ]) {
    final detail = err == null ? message : '$message | $err';
    instance._record(AppLogLevel.error, tag, detail);
    if (kDebugMode && stackTrace != null) {
      debugPrint('[$tag] $detail\n$stackTrace');
    }
  }

  void _record(AppLogLevel level, String tag, String message) {
    final entry = AppLogEntry(
      timestamp: DateTime.now(),
      level: level,
      tag: tag,
      message: message,
    );
    _entries.add(entry);
    if (_entries.length > maxEntries) {
      _entries.removeRange(0, _entries.length - maxEntries);
    }
    if (kDebugMode) {
      debugPrint(entry.formatLine());
    }
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  String exportText() => _entries.map((entry) => entry.formatLine()).join('\n');
}
