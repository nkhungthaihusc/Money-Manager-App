import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/main_screen.dart';
import 'package:money_manager_app/app/services/widget_sync_service.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/security/app_lock_gate.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/theme/app_theme.dart';
import 'package:money_manager_app/shared/theme/theme_transition_host.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class MoneyManagerApp extends StatefulWidget {
  const MoneyManagerApp({
    super.key,
    required this.state,
    this.lockService,
    this.notificationService,
    this.widgetSyncService,
  });

  final AppState state;
  final AppLockService? lockService;
  final NotificationService? notificationService;
  final WidgetSyncService? widgetSyncService;

  @override
  State<MoneyManagerApp> createState() => _MoneyManagerAppState();
}

class _MoneyManagerAppState extends State<MoneyManagerApp>
    with WidgetsBindingObserver {
  late final AppLockService _lockService =
      widget.lockService ?? AppLockService();
  late final NotificationService _notificationService =
      widget.notificationService ?? NotificationService();
  late final WidgetSyncService _widgetSyncService =
      widget.widgetSyncService ?? WidgetSyncService();
  String _lastNotifySignature = '';
  bool? _lastSystemDarkMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.addListener(_onStateChanged);
    _lastNotifySignature = _notifySignature();
    _widgetSyncService.listenWidgetChanges(widget.state);
    _widgetSyncService.syncOnStartupOrResume(widget.state);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _widgetSyncService.syncOnStartupOrResume(widget.state);
    }
  }

  String _notifySignature() {
    final p = widget.state.preferences;
    final due = widget.state.dueRecurringItems().length;
    return '${p.dailyReminderEnabled}|${p.reminderHour}:${p.reminderMinute}|'
        '${p.recurringReminderEnabled}|${p.persistentShortcutEnabled}|$due';
  }

  void _onStateChanged() {
    final nextSig = _notifySignature();
    if (nextSig != _lastNotifySignature) {
      _lastNotifySignature = nextSig;
      _notificationService.syncWithState(widget.state);
    }
    _widgetSyncService.syncWithState(widget.state);
  }

  void _syncSystemUi(bool darkMode) {
    if (_lastSystemDarkMode == darkMode) return;
    _lastSystemDarkMode = darkMode;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            darkMode ? Brightness.light : Brightness.dark,
        statusBarBrightness: darkMode ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: AppColors.surfaceContainerLowest,
        systemNavigationBarIconBrightness:
            darkMode ? Brightness.light : Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.state.removeListener(_onStateChanged);
    _widgetSyncService.stopListeningWidgetChanges();
    widget.state.dispose();
    if (widget.lockService == null) _lockService.dispose();
    if (widget.notificationService == null) _notificationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ThemeTransitionHost(
        child: ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            final prefs = widget.state.preferences;
            final theme = AppTheme.buildTheme(
              paletteId: prefs.themePaletteId,
              darkMode: prefs.darkMode,
            );
            _syncSystemUi(prefs.darkMode);
            return MaterialApp(
              title: 'Sổ Thu Chi',
              debugShowCheckedModeBanner: false,
              theme: theme,
              themeAnimationDuration: Duration.zero,
              scrollBehavior: const _NoStretchScrollBehavior(),
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: const [Locale('vi'), Locale('en')],
              builder: (context, child) {
                final media = MediaQuery.of(context);
                final userScale = widget.state.preferences.textScale;
                final scaled = userScale == 1.0
                    ? media.textScaler
                    : TextScaler.linear(
                        media.textScaler.scale(1.0) * userScale,
                      );
                return MediaQuery(
                  data: media.copyWith(textScaler: scaled),
                  child: TopNoticeHost(
                    child: AppLockGate(
                      lockService: _lockService,
                      child: child!,
                    ),
                  ),
                );
              },
              home: MainScreen(
                state: widget.state,
                lockService: _lockService,
                notificationService: _notificationService,
              ),
              onUnknownRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => MainScreen(
                  state: widget.state,
                  lockService: _lockService,
                  notificationService: _notificationService,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
