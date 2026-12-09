import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/currencies/data/default_currencies.dart';
import 'package:money_manager_app/features/currencies/models/currency_info.dart';
import 'package:money_manager_app/shared/formatting/currency_formatter.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class CurrencySettingsScreen extends StatelessWidget {
  const CurrencySettingsScreen({super.key, required this.state});

  final AppState state;

  String _formatRate(double rate) {
    if (rate == rate.roundToDouble()) {
      return formatVnd(rate.toInt());
    }
    return rate.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final prefs = state.preferences;
        final rates = state.effectiveExchangeRates;

        return Scaffold(
          appBar: AppBar(title: const Text('Tiền tệ & Tỷ giá')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Đồng tiền chính (hiển thị & quy đổi toàn ứng dụng)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Số dư ví, giao dịch, hạn mức và báo cáo được tự động quy đổi sang đơn vị này theo bảng tỷ giá bên dưới.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final currency in CurrencyRegistry.defaultCurrencies)
                          ChoiceChip(
                            label: Text('${currency.code} (${currency.symbol})'),
                            selected: prefs.baseCurrencyCode == currency.code,
                            onSelected: (_) => state.updatePreferences(
                              prefs.copyWith(baseCurrencyCode: currency.code),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Bảng tỷ giá quy đổi (so với VND)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (prefs.exchangeRatesToVnd.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              await state.updatePreferences(
                                prefs.copyWith(exchangeRatesToVnd: const {}),
                              );
                              if (context.mounted) {
                                TopNoticeHost.show(
                                  context,
                                  'Đã khôi phục toàn bộ tỷ giá mặc định.',
                                );
                              }
                            },
                            child: const Text('Đặt lại mặc định'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final currency in CurrencyRegistry.defaultCurrencies)
                      if (currency.code != 'VND') ...[
                        const Divider(height: 16),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      '${currency.code} • ${currency.name}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    if (prefs.exchangeRatesToVnd.containsKey(
                                      currency.code,
                                    ))
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryFixed,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          'Tùy chỉnh',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Text(
                                  '1 ${currency.code} = ${_formatRate(rates[currency.code] ?? currency.defaultRateToVnd)} ₫',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () => _editRate(
                                context,
                                currency,
                                rates[currency.code] ?? currency.defaultRateToVnd,
                              ),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Sửa tỷ giá'),
                            ),
                          ],
                        ),
                      ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editRate(
    BuildContext context,
    CurrencyInfo currency,
    double currentRate,
  ) => showDialog<void>(
    context: context,
    builder: (ctx) => _EditRateDialog(
      state: state,
      currency: currency,
      currentRate: currentRate,
    ),
  );
}

class _EditRateDialog extends StatefulWidget {
  const _EditRateDialog({
    required this.state,
    required this.currency,
    required this.currentRate,
  });

  final AppState state;
  final CurrencyInfo currency;
  final double currentRate;

  @override
  State<_EditRateDialog> createState() => _EditRateDialogState();
}

class _EditRateDialogState extends State<_EditRateDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.currentRate == widget.currentRate.roundToDouble()
        ? widget.currentRate.toInt().toString()
        : widget.currentRate.toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? _parseRate(String raw) {
    var normalized = raw.replaceAll(' ', '').trim();
    if (RegExp(r'^[0-9]{1,3}(?:\.[0-9]{3})+$').hasMatch(normalized) &&
        (normalized.split('.').length > 2 || widget.currentRate >= 100)) {
      normalized = normalized.replaceAll('.', '');
    } else {
      normalized = normalized.replaceAll(',', '.');
    }
    final value = double.tryParse(normalized);
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Tỷ giá ${widget.currency.code} → VND'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: '1 ${widget.currency.code} bằng bao nhiêu VND',
            border: const OutlineInputBorder(),
            suffixText: '₫',
          ),
          validator: (v) =>
              _parseRate(v ?? '') == null ? 'Nhập tỷ giá lớn hơn 0.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final nextRates = Map<String, double>.from(
              widget.state.preferences.exchangeRatesToVnd,
            )..remove(widget.currency.code);
            await widget.state.updatePreferences(
              widget.state.preferences.copyWith(exchangeRatesToVnd: nextRates),
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Mặc định'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final rate = _parseRate(_controller.text)!;
            final nextRates = Map<String, double>.from(
              widget.state.preferences.exchangeRatesToVnd,
            )..[widget.currency.code] = rate;
            await widget.state.updatePreferences(
              widget.state.preferences.copyWith(exchangeRatesToVnd: nextRates),
            );
            if (context.mounted) {
              Navigator.of(context).pop();
              TopNoticeHost.show(
                context,
                'Đã cập nhật tỷ giá ${widget.currency.code}.',
              );
            }
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
