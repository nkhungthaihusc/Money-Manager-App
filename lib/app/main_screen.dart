import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/overview/overview_screen.dart';
import 'package:money_manager_app/features/reports/report_screen.dart';
import 'package:money_manager_app/features/transactions/screens/add_transaction_screen.dart';
import 'package:money_manager_app/features/transactions/screens/history_screen.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class MainScreen extends StatefulWidget {
  final AppState state;

  const MainScreen({super.key, required this.state});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  void _navigateToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    final pages = [
      OverviewScreen(
        state: state,
        onNavigateToHistory: () => _navigateToTab(1),
      ),
      HistoryScreen(state: state),
      ReportScreen(state: state),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Current Page
          IndexedStack(index: _currentIndex, children: pages),

          // Floating Action Button ("Ghi thu chi")
          Positioned(
            right: 16,
            bottom: 8,
            child: FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => AddTransactionScreen(state: state),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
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
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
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
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Báo cáo'),
        ],
      ),
    );
  }
}
