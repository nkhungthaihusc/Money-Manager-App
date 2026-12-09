import 'package:flutter/material.dart';

enum WalletType {
  cash('Tiền mặt', Icons.payments_outlined),
  bank('Ngân hàng', Icons.account_balance),
  ewallet('Ví điện tử', Icons.account_balance_wallet);

  const WalletType(this.label, this.icon);

  final String label;
  final IconData icon;

  static WalletType fromName(String? raw) {
    for (final value in WalletType.values) {
      if (value.name == raw) return value;
    }
    return WalletType.cash;
  }
}

class Wallet {
  static const String defaultWalletId = 'default_wallet';

  final String id;
  final String name;
  final WalletType type;
  final int initialBalance;
  final String currencyCode;
  final bool isDefault;
  final int? sourceInitialBalance;
  final String? sourceCurrencyCode;

  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    this.initialBalance = 0,
    this.currencyCode = 'VND',
    this.isDefault = false,
    this.sourceInitialBalance,
    this.sourceCurrencyCode,
  });

  factory Wallet.defaultWallet({int initialBalance = 0}) => Wallet(
    id: defaultWalletId,
    name: 'Ví chính',
    type: WalletType.cash,
    initialBalance: initialBalance,
    currencyCode: 'VND',
    isDefault: true,
  );

  Wallet copyWith({
    String? id,
    String? name,
    WalletType? type,
    int? initialBalance,
    String? currencyCode,
    bool? isDefault,
    int? sourceInitialBalance,
    String? sourceCurrencyCode,
    bool clearSource = false,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      currencyCode: currencyCode ?? this.currencyCode,
      isDefault: isDefault ?? this.isDefault,
      sourceInitialBalance: clearSource
          ? null
          : (sourceInitialBalance ?? this.sourceInitialBalance),
      sourceCurrencyCode: clearSource
          ? null
          : (sourceCurrencyCode ?? this.sourceCurrencyCode),
    );
  }
}
