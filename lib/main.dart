import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/budget_store.dart';
import 'package:money_manager_app/app/money_manager_app.dart';

export 'package:money_manager_app/app/money_manager_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

class _BudgetStartupState extends State<_BudgetStartup> {
  late Future<AppState> _state = _loadState();

  Future<AppState> _loadState() async =>
      AppState(store: await BudgetStore.open());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppState>(
      future: _state,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return MoneyManagerApp(state: snapshot.requireData);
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
                              setState(() => _state = _loadState()),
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
