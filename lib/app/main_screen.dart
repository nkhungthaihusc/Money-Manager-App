import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/notifications/notification_service.dart';
import 'package:money_manager_app/features/overview/overview_screen.dart';
import 'package:money_manager_app/features/recurring/recurring_screen.dart';
import 'package:money_manager_app/features/reports/report_screen.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/features/transactions/screens/add_transaction_screen.dart';
import 'package:money_manager_app/features/transactions/screens/history_screen.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class MainScreen extends StatefulWidget {
  final AppState state;
  final AppLockService? lockService;
  final NotificationService? notificationService;

  const MainScreen({
    super.key,
    required this.state,
    this.lockService,
    this.notificationService,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  int? _historyNavigationToken;
  bool? _historyShowAllDays;

  @override
  void initState() {
    super.initState();
    widget.notificationService?.pendingAction.addListener(_onPendingAction);
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumeQuickAction());
  }

  @override
  void didUpdateWidget(covariant MainScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notificationService != widget.notificationService) {
      oldWidget.notificationService?.pendingAction.removeListener(
        _onPendingAction,
      );
      widget.notificationService?.pendingAction.addListener(_onPendingAction);
    }
  }

  @override
  void dispose() {
    widget.notificationService?.pendingAction.removeListener(_onPendingAction);
    super.dispose();
  }

  void _onPendingAction() {
    if (!mounted) return;
    _consumeQuickAction();
  }

  void _consumeQuickAction() {
    final action = widget.notificationService?.consumePendingAction();
    if (action == null || !mounted) return;
    switch (action) {
      case QuickLaunchAction.addExpense:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (ctx) => AddTransactionScreen(
              state: widget.state,
              initialIsExpense: true,
            ),
          ),
        );
      case QuickLaunchAction.addIncome:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (ctx) => AddTransactionScreen(
              state: widget.state,
              initialIsExpense: false,
            ),
          ),
        );
      case QuickLaunchAction.recurring:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (ctx) => RecurringScreen(state: widget.state),
          ),
        );
    }
  }

  void _navigateToTab(int index) {
    setState(() {
      if (index == 1 && _currentIndex != 1) {
        _historyShowAllDays = false;
        _historyNavigationToken = (_historyNavigationToken ?? 0) + 1;
      }
      _currentIndex = index;
    });
  }

  void _openAllHistory() {
    setState(() {
      _historyShowAllDays = true;
      _historyNavigationToken = (_historyNavigationToken ?? 0) + 1;
      _currentIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    final pages = [
      OverviewScreen(
        state: state,
        onNavigateToHistory: _openAllHistory,
        lockService: widget.lockService,
        notificationService: widget.notificationService,
      ),
      HistoryScreen(
        state: state,
        navigationToken: _historyNavigationToken ?? 0,
        initialShowAllDays: _historyShowAllDays ?? false,
        lockService: widget.lockService,
        notificationService: widget.notificationService,
      ),
      ReportScreen(
        state: state,
        lockService: widget.lockService,
        notificationService: widget.notificationService,
      ),
    ];

    final content = IndexedStack(index: _currentIndex, children: pages);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 600;
        return Scaffold(
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _currentIndex,
                      onDestinationSelected: _navigateToTab,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: AppColors.surfaceContainerLowest,
                      indicatorColor: Theme.of(context).colorScheme.primary
                          .withValues(
                            alpha: Theme.of(context).brightness == Brightness.dark
                                ? 0.28
                                : 0.14,
                          ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.auto_stories),
                          label: Text('Tổng quan'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.receipt_long),
                          label: Text('Lịch sử'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.bar_chart),
                          label: Text('Báo cáo'),
                        ),
                      ],
                    ),
                    VerticalDivider(width: 1, color: AppColors.outlineVariant),
                    Expanded(child: content),
                  ],
                )
              : content,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (ctx) => AddTransactionScreen(state: state),
                ),
              );
            },
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: AppColors.onPrimary,
            elevation: 4,
            icon: const Icon(Icons.add, size: 20),
            label: const Text(
              'Ghi thu chi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: _navigateToTab,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.auto_stories),
                      label: 'Tổng quan',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long),
                      label: 'Lịch sử',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart),
                      label: 'Báo cáo',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
