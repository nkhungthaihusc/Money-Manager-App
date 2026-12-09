import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum QuickLaunchAction { addExpense, addIncome, recurring }

abstract class NotificationBackend {
  Future<bool> initialize(
    void Function(String? actionId, String? payload) onResponse,
  );
  Future<bool> requestPermission();
  Future<String?> getLaunchAction();
  Future<void> showPersistentShortcut();
  Future<void> cancelPersistentShortcut();
  Future<void> scheduleDaily({required int hour, required int minute});
  Future<void> cancelDaily();
  Future<void> scheduleRecurring({required int dueCount, String? sampleTitle});
  Future<void> cancelRecurring();
}

class NoopNotificationBackend implements NotificationBackend {
  @override
  Future<bool> initialize(
    void Function(String? actionId, String? payload) onResponse,
  ) async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<String?> getLaunchAction() async => null;

  @override
  Future<void> showPersistentShortcut() async {}

  @override
  Future<void> cancelPersistentShortcut() async {}

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {}

  @override
  Future<void> cancelDaily() async {}

  @override
  Future<void> scheduleRecurring({
    required int dueCount,
    String? sampleTitle,
  }) async {}

  @override
  Future<void> cancelRecurring() async {}
}

class AndroidNotificationBackend implements NotificationBackend {
  AndroidNotificationBackend({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int dailyId = 1001;
  static const int recurringId = 1002;
  static const int shortcutId = 1003;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _tzReady = false;

  void _ensureTimeZone() {
    if (_tzReady) return;
    tz_data.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;
    tz.Location chosen = tz.getLocation('Asia/Ho_Chi_Minh');
    if (chosen.currentTimeZone.offset != offset) {
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offset) {
          chosen = loc;
          break;
        }
      }
    }
    tz.setLocalLocation(chosen);
    _tzReady = true;
  }

  tz.TZDateTime _nextDailyTime(int hour, int minute) {
    _ensureTimeZone();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  @override
  Future<bool> initialize(
    void Function(String? actionId, String? payload) onResponse,
  ) async {
    _ensureTimeZone();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    final initialized = await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        onResponse(response.actionId, response.payload);
      },
    );
    return initialized ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  @override
  Future<String?> getLaunchAction() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final response = details.notificationResponse;
    final actionId = response?.actionId;
    if (actionId != null && actionId.isNotEmpty) return actionId;
    return response?.payload;
  }

  @override
  Future<void> showPersistentShortcut() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'quick_shortcut',
        'Lối tắt ghi nhanh',
        channelDescription: 'Ghim nút ghi chi tiêu / thu nhập trên thanh thông báo',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        silent: true,
        actions: [
          AndroidNotificationAction(
            'quick_add_expense',
            '+ Chi tiêu',
            showsUserInterface: true,
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            'quick_add_income',
            '+ Thu nhập',
            showsUserInterface: true,
            cancelNotification: false,
          ),
        ],
      ),
    );
    await _plugin.show(
      id: shortcutId,
      title: 'Sổ Thu Chi — Ghi nhanh',
      body: 'Chạm để mở nhanh màn hình ghi thu chi',
      notificationDetails: details,
      payload: 'quick_add:expense',
    );
  }

  @override
  Future<void> cancelPersistentShortcut() => _plugin.cancel(id: shortcutId);

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_reminder',
        'Nhắc ghi chép hàng ngày',
        channelDescription: 'Nhắc nhở ghi chép thu chi mỗi ngày',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    await _plugin.zonedSchedule(
      id: dailyId,
      title: 'Đừng quên ghi chép hôm nay',
      body: 'Dành 30 giây cập nhật thu chi để ví luôn chính xác nhé!',
      scheduledDate: _nextDailyTime(hour, minute),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'quick_add:expense',
    );
  }

  @override
  Future<void> cancelDaily() => _plugin.cancel(id: dailyId);

  @override
  Future<void> scheduleRecurring({
    required int dueCount,
    String? sampleTitle,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'recurring_reminder',
        'Nhắc khoản định kỳ',
        channelDescription: 'Thông báo khi có khoản định kỳ đến hạn',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    final body = dueCount == 1 && sampleTitle != null
        ? '"$sampleTitle" đã đến hạn ghi nhận hôm nay.'
        : 'Bạn có $dueCount khoản định kỳ đến hạn cần xác nhận.';
    await _plugin.zonedSchedule(
      id: recurringId,
      title: 'Khoản định kỳ đến hạn',
      body: body,
      scheduledDate: _nextDailyTime(9, 0),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'recurring',
    );
  }

  @override
  Future<void> cancelRecurring() => _plugin.cancel(id: recurringId);
}

class NotificationService {
  NotificationService({
    NotificationBackend? backend,
    MethodChannel? actionChannel,
  }) : _backend = backend ?? _defaultBackend(),
       _actionChannel =
           actionChannel ?? const MethodChannel('app.apporo.budgetmanager/actions');

  static NotificationBackend _defaultBackend() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidNotificationBackend();
    }
    return NoopNotificationBackend();
  }

  final NotificationBackend _backend;
  final MethodChannel _actionChannel;
  final ValueNotifier<QuickLaunchAction?> pendingAction =
      ValueNotifier<QuickLaunchAction?>(null);

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _backend.initialize(_handleNotificationResponse);
      final launchToken = await _backend.getLaunchAction();
      if (launchToken != null) {
        _dispatchToken(launchToken);
      }
    } catch (err) {
      AppLogger.warn('Notify', 'Khởi tạo thông báo thất bại: $err');
    }

    try {
      _actionChannel.setMethodCallHandler((call) async {
        if (call.method == 'openQuickAdd' && call.arguments is String) {
          _dispatchToken(call.arguments as String);
        }
      });
    } catch (_) {
      // Ignore in headless unit tests where ServicesBinding is not initialized.
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final initial = await _actionChannel.invokeMethod<String>(
          'getInitialAction',
        );
        if (initial != null) {
          _dispatchToken(initial);
        }
      } on MissingPluginException {
        // Ignore in headless unit tests or non-Android hosts.
      } catch (err) {
        AppLogger.warn('Notify', 'Không đọc được action khởi động: $err');
      }
    }
  }

  void _handleNotificationResponse(String? actionId, String? payload) {
    final token = (actionId != null && actionId.isNotEmpty)
        ? actionId
        : payload;
    if (token != null) {
      _dispatchToken(token);
    }
  }

  void handleExternalToken(String token) => _dispatchToken(token);

  void _dispatchToken(String token) {
    final action = parseActionToken(token);
    if (action == null) return;
    AppLogger.info('Notify', 'Nhận lối tắt điều hướng: $token -> $action');
    pendingAction.value = action;
  }

  static QuickLaunchAction? parseActionToken(String raw) {
    switch (raw.trim()) {
      case 'quick_add_expense':
      case 'quick_add:expense':
        return QuickLaunchAction.addExpense;
      case 'quick_add_income':
      case 'quick_add:income':
        return QuickLaunchAction.addIncome;
      case 'recurring':
        return QuickLaunchAction.recurring;
      default:
        return null;
    }
  }

  QuickLaunchAction? consumePendingAction() {
    final current = pendingAction.value;
    pendingAction.value = null;
    return current;
  }

  Future<bool> requestPermission() async {
    try {
      return await _backend.requestPermission();
    } catch (err) {
      AppLogger.warn('Notify', 'Xin quyền thông báo thất bại: $err');
      return false;
    }
  }

  Future<void> syncWithState(AppState state) async {
    await init();
    final prefs = state.preferences;
    try {
      if (prefs.dailyReminderEnabled) {
        await _backend.scheduleDaily(
          hour: prefs.reminderHour,
          minute: prefs.reminderMinute,
        );
      } else {
        await _backend.cancelDaily();
      }

      final due = state.dueRecurringItems();
      if (prefs.recurringReminderEnabled && due.isNotEmpty) {
        await _backend.scheduleRecurring(
          dueCount: due.length,
          sampleTitle: due.first.title,
        );
      } else {
        await _backend.cancelRecurring();
      }

      if (prefs.persistentShortcutEnabled) {
        await _backend.showPersistentShortcut();
      } else {
        await _backend.cancelPersistentShortcut();
      }
    } catch (err) {
      AppLogger.warn('Notify', 'Đồng bộ lịch thông báo thất bại: $err');
    }
  }

  void dispose() {
    pendingAction.dispose();
  }
}
