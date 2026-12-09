import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/app/data/app_logger.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';

abstract class WidgetSyncBackend {
  Future<void> updateWidgets(String snapshotJson);
  Future<bool?> consumePendingHideBalance();
  void setOnWidgetHideChanged(void Function(bool hidden)? onChanged) {}
}

class NoopWidgetSyncBackend implements WidgetSyncBackend {
  const NoopWidgetSyncBackend();

  @override
  Future<void> updateWidgets(String snapshotJson) async {}

  @override
  Future<bool?> consumePendingHideBalance() async => null;

  @override
  void setOnWidgetHideChanged(void Function(bool hidden)? onChanged) {}
}

class MethodChannelWidgetSyncBackend implements WidgetSyncBackend {
  MethodChannelWidgetSyncBackend({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(WidgetSyncService.channelName);

  final MethodChannel _channel;

  @override
  void setOnWidgetHideChanged(void Function(bool hidden)? onChanged) {
    try {
      if (onChanged == null) {
        _channel.setMethodCallHandler(null);
        return;
      }
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onWidgetHideChanged' && call.arguments is bool) {
          onChanged(call.arguments as bool);
        }
      });
    } catch (_) {
      // Ignore in headless unit tests where ServicesBinding is not initialized.
    }
  }

  @override
  Future<void> updateWidgets(String snapshotJson) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('updateWidgets', snapshotJson);
    } on MissingPluginException {
      // Ignore in widget tests or non-Android hosts without registered plugin.
    } catch (err) {
      AppLogger.warn('Widget', 'Đồng bộ Home Widget thất bại: $err');
    }
  }

  @override
  Future<bool?> consumePendingHideBalance() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel.invokeMethod<bool>('consumePendingHideBalance');
    } on MissingPluginException {
      return null;
    } catch (err) {
      AppLogger.warn('Widget', 'Đọc trạng thái ẩn số dư từ Widget thất bại: $err');
      return null;
    }
  }
}

class WidgetSyncService {
  WidgetSyncService({WidgetSyncBackend? backend})
    : _backend = backend ?? MethodChannelWidgetSyncBackend();

  static const String channelName = 'app.apporo.budgetmanager/widgets';

  final WidgetSyncBackend _backend;
  String? _lastSnapshotJson;
  Future<void> _queue = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() task) {
    final next = _queue.then((_) => task());
    _queue = next.catchError((Object err, StackTrace stack) {
      AppLogger.warn('Widget', 'Lỗi hàng đợi đồng bộ Widget: $err');
    });
    return next;
  }

  void listenWidgetChanges(AppState state) {
    _backend.setOnWidgetHideChanged((hidden) {
      _enqueue(() => _applyExternalHideToggle(state, hidden, consumeNative: true));
    });
  }

  void stopListeningWidgetChanges() {
    _backend.setOnWidgetHideChanged(null);
  }

  static Map<String, Object?> buildSnapshot(
    AppState state, {
    DateTime? now,
  }) {
    final target = now ?? DateTime.now();
    final baseCode = state.baseCurrencyCode;
    final baseInfo = CurrencyRegistry.byCode(baseCode);
    final hideBalance = state.preferences.hideTotalBalance;

    var monthlyIncome = 0;
    var monthlyExpense = 0;
    for (final item in state.transactions) {
      if (item.dateTime.year != target.year ||
          item.dateTime.month != target.month) {
        continue;
      }
      final converted = state.convertToBase(
        item.amount,
        state.transactionCurrency(item),
      );
      if (item.isExpense) {
        monthlyExpense += converted;
      } else {
        monthlyIncome += converted;
      }
    }
    for (final transfer in state.transfers) {
      if (transfer.dateTime.year == target.year &&
          transfer.dateTime.month == target.month) {
        monthlyExpense += state.convertToBase(
          transfer.fee,
          state.walletCurrency(transfer.fromWalletId),
        );
      }
    }

    final surplusPercentage = monthlyIncome == 0
        ? 0
        : ((monthlyIncome - monthlyExpense) / monthlyIncome * 100)
              .round()
              .clamp(0, 100);

    final maskedBase = '•••••• ${baseInfo.symbol}';
    final rawBalanceText = formatCurrencyAmount(
      state.currentBalance,
      baseCode,
      signed: true,
    );
    final rawIncomeText = '+${formatCurrencyAmount(monthlyIncome, baseCode)}';
    final rawExpenseText =
        '−${formatCurrencyAmount(monthlyExpense, baseCode)}';

    final balanceText = hideBalance ? maskedBase : rawBalanceText;
    final incomeText = hideBalance ? '+$maskedBase' : rawIncomeText;
    final expenseText = hideBalance ? '−$maskedBase' : rawExpenseText;

    final topWallets = <Map<String, String>>[];
    final rawWallets = <Map<String, String>>[];
    for (final wallet in state.wallets.take(3)) {
      final symbol = CurrencyRegistry.byCode(wallet.currencyCode).symbol;
      final rawWalletBalance = formatCurrencyAmount(
        state.walletBalance(wallet.id),
        wallet.currencyCode,
        signed: true,
      );
      final maskedWalletBalance = '•••••• $symbol';
      topWallets.add({
        'name': wallet.name,
        'balance': hideBalance ? maskedWalletBalance : rawWalletBalance,
      });
      rawWallets.add({
        'name': wallet.name,
        'balance': rawWalletBalance,
        'maskedBalance': maskedWalletBalance,
      });
    }

    final hh = target.hour.toString().padLeft(2, '0');
    final mm = target.minute.toString().padLeft(2, '0');

    return {
      'balanceText': balanceText,
      'incomeText': incomeText,
      'expenseText': expenseText,
      'rawBalanceText': rawBalanceText,
      'rawIncomeText': rawIncomeText,
      'rawExpenseText': rawExpenseText,
      'maskedBaseText': maskedBase,
      'surplusPercentage': surplusPercentage,
      'monthLabel': 'Tháng ${target.month}/${target.year}',
      'currencyCode': baseCode,
      'hideBalance': hideBalance,
      'paletteId': state.preferences.themePaletteId,
      'darkMode': state.preferences.darkMode,
      'updatedAt': '$hh:$mm',
      'wallets': topWallets,
      'rawWallets': rawWallets,
    };
  }

  Future<void> syncWithState(
    AppState state, {
    DateTime? now,
    bool force = false,
  }) => _enqueue(() => _pushSnapshot(state, now: now, force: force));

  Future<void> pullHideBalanceFromWidget(AppState state) =>
      _enqueue(() => _pullAndApply(state, pushAfterPull: false));

  Future<void> syncOnStartupOrResume(
    AppState state, {
    DateTime? now,
  }) => _enqueue(() => _pullAndApply(state, pushAfterPull: true, now: now));

  Future<void> _pullAndApply(
    AppState state, {
    required bool pushAfterPull,
    DateTime? now,
  }) async {
    final widgetHidden = await _backend.consumePendingHideBalance();
    if (widgetHidden != null) {
      await _applyExternalHideToggle(
        state,
        widgetHidden,
        consumeNative: false,
        now: now,
      );
      return;
    }
    if (pushAfterPull) {
      await _pushSnapshot(state, now: now, force: true);
    }
  }

  Future<void> _applyExternalHideToggle(
    AppState state,
    bool widgetHidden, {
    required bool consumeNative,
    DateTime? now,
  }) async {
    if (consumeNative) {
      await _backend.consumePendingHideBalance();
    }
    _lastSnapshotJson = null;
    if (widgetHidden != state.preferences.hideTotalBalance) {
      await state.updatePreferences(
        state.preferences.copyWith(hideTotalBalance: widgetHidden),
      );
    }
    await _pushSnapshot(state, now: now, force: true);
  }

  Future<void> _pushSnapshot(
    AppState state, {
    DateTime? now,
    bool force = false,
  }) async {
    final encoded = jsonEncode(buildSnapshot(state, now: now));
    if (!force && encoded == _lastSnapshotJson) return;
    _lastSnapshotJson = encoded;
    await _backend.updateWidgets(encoded);
  }
}
