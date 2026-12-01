import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/main_screen.dart';
import 'package:money_manager_app/shared/theme/app_theme.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class MoneyManagerApp extends StatefulWidget {
  const MoneyManagerApp({super.key, required this.state});

  final AppState state;

  @override
  State<MoneyManagerApp> createState() => _MoneyManagerAppState();
}

class _MoneyManagerAppState extends State<MoneyManagerApp> {
  @override
  void dispose() {
    widget.state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        return MaterialApp(
          title: 'Sổ Thu Chi',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('vi'), Locale('en')],
          builder: (context, child) => TopNoticeHost(child: child!),
          home: MainScreen(state: widget.state),
        );
      },
    );
  }
}
