import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:money_manager_app/app/data/budget_store.dart';
import 'package:money_manager_app/app/money_manager_app.dart';
import 'package:money_manager_app/app/services/widget_sync_service.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';

export 'package:money_manager_app/app/money_manager_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    AppLogger.error(
      'Flutter',
      details.exceptionAsString(),
      null,
      details.stack,
    );
    previousOnError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('Uncaught', 'Lỗi hệ thống chưa bắt', error, stack);
    return false;
  };
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const _BudgetStartup());
}

class _BudgetStartup extends StatefulWidget {
  const _BudgetStartup();

  @override
  State<_BudgetStartup> createState() => _BudgetStartupState();
}

class _StartupServices {
  const _StartupServices({
    required this.state,
    required this.lockService,
    required this.notificationService,
    required this.widgetSyncService,
  });

  final AppState state;
  final AppLockService lockService;
  final NotificationService notificationService;
  final WidgetSyncService widgetSyncService;
}

class _BudgetStartupState extends State<_BudgetStartup> {
  late Future<_StartupServices> _services = _loadServices();

  Future<_StartupServices> _loadServices() async {
    final store = await BudgetStore.open();
    final lockService = await AppLockService.open();
    final notificationService = NotificationService();
    await notificationService.init();
    final state = AppState(store: store);
    await notificationService.syncWithState(state);
    final widgetSyncService = WidgetSyncService();
    await widgetSyncService.syncOnStartupOrResume(state);
    return _StartupServices(
      state: state,
      lockService: lockService,
      notificationService: notificationService,
      widgetSyncService: widgetSyncService,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_StartupServices>(
      future: _services,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final data = snapshot.requireData;
          return MoneyManagerApp(
            state: data.state,
            lockService: data.lockService,
            notificationService: data.notificationService,
            widgetSyncService: data.widgetSyncService,
          );
        }
        final failed =
            snapshot.connectionState == ConnectionState.done &&
            snapshot.hasError;
        return MaterialApp(
          title: 'Sổ Thu Chi',
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: Center(
              child: failed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Không thể mở dữ liệu Sổ Thu Chi.'),
                        TextButton(
                          onPressed: () =>
                              setState(() => _services = _loadServices()),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
      },
    );
  }
}
