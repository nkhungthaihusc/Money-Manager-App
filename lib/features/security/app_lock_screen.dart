import 'dart:async';

import 'package:flutter/material.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

enum AppLockMode { unlock, setup, verifyToDisable }

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({
    super.key,
    required this.lockService,
    required this.mode,
    this.onUnlocked,
    this.onCompleted,
  });

  final AppLockService lockService;
  final AppLockMode mode;
  final VoidCallback? onUnlocked;
  final VoidCallback? onCompleted;

  static Future<bool> showSetupDialog(
    BuildContext context, {
    required AppLockService lockService,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (ctx) => AppLockScreen(
          lockService: lockService,
          mode: AppLockMode.setup,
          onCompleted: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    return result == true;
  }

  static Future<bool> showVerifyToDisable(
    BuildContext context, {
    required AppLockService lockService,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (ctx) => AppLockScreen(
          lockService: lockService,
          mode: AppLockMode.verifyToDisable,
          onCompleted: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _input = '';
  String? _firstSetupPin;
  int _setupLength = 4;
  String? _errorText;
  bool _busy = false;
  Timer? _lockoutTimer;

  int get _targetLength =>
      widget.mode == AppLockMode.setup ? _setupLength : widget.lockService.pinLength;

  @override
  void initState() {
    super.initState();
    if (widget.mode == AppLockMode.unlock &&
        widget.lockService.isBiometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometrics());
    }
    _syncLockoutTimer();
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    super.dispose();
  }

  void _syncLockoutTimer() {
    _lockoutTimer?.cancel();
    if (widget.lockService.isLockedOut) {
      _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (!widget.lockService.isLockedOut) {
          _lockoutTimer?.cancel();
        }
        setState(() {});
      });
    }
  }

  Future<void> _tryBiometrics() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await widget.lockService.authenticateWithBiometrics();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onUnlocked?.call();
      widget.onCompleted?.call();
    }
  }

  Future<void> _onDigitPressed(String digit) async {
    if (_busy || widget.lockService.isLockedOut) return;
    if (_input.length >= _targetLength) return;
    setState(() {
      _input += digit;
      _errorText = null;
    });
    if (_input.length == _targetLength) {
      await _submitPin(_input);
    }
  }

  void _onBackspace() {
    if (_busy || _input.isEmpty) return;
    setState(() {
      _input = _input.substring(0, _input.length - 1);
      _errorText = null;
    });
  }

  Future<void> _submitPin(String pin) async {
    setState(() => _busy = true);
    try {
      switch (widget.mode) {
        case AppLockMode.unlock:
        case AppLockMode.verifyToDisable:
          final ok = await widget.lockService.verifyPin(pin);
          if (!mounted) return;
          if (ok) {
            if (widget.mode == AppLockMode.verifyToDisable) {
              await widget.lockService.disablePin();
            }
            if (!mounted) return;
            widget.onUnlocked?.call();
            widget.onCompleted?.call();
          } else {
            _syncLockoutTimer();
            setState(() {
              _input = '';
              final waitSec = widget.lockService.remainingLockoutSeconds;
              _errorText = waitSec > 0
                  ? 'Nhập sai quá ${AppLockService.maxFailedAttempts} lần. Thử lại sau ${waitSec}s.'
                  : 'Mã PIN không đúng.';
            });
          }
        case AppLockMode.setup:
          if (_firstSetupPin == null) {
            setState(() {
              _firstSetupPin = pin;
              _input = '';
              _errorText = null;
            });
          } else if (_firstSetupPin != pin) {
            setState(() {
              _firstSetupPin = null;
              _input = '';
              _errorText = 'Mã PIN xác nhận không khớp. Hãy nhập lại.';
            });
          } else {
            await widget.lockService.setPin(pin);
            if (!mounted) return;
            widget.onCompleted?.call();
          }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _title => switch (widget.mode) {
    AppLockMode.unlock => 'Mở khóa Sổ Thu Chi',
    AppLockMode.setup =>
      _firstSetupPin == null ? 'Tạo mã PIN mới' : 'Xác nhận mã PIN',
    AppLockMode.verifyToDisable => 'Nhập mã PIN hiện tại để tắt khóa',
  };

  @override
  Widget build(BuildContext context) {
    final lockoutSec = widget.lockService.remainingLockoutSeconds;
    final showBioButton =
        widget.mode != AppLockMode.setup &&
        widget.lockService.isBiometricEnabled;

    return Scaffold(
      appBar: widget.mode == AppLockMode.unlock
          ? null
          : AppBar(title: Text(_title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primaryFixed,
                    child: Icon(
                      Icons.lock_outline,
                      size: 28,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (widget.mode == AppLockMode.setup &&
                      _firstSetupPin == null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final len in [4, 6])
                          ChoiceChip(
                            label: Text('$len số'),
                            selected: _setupLength == len,
                            onSelected: (_) => setState(() {
                              _setupLength = len;
                              _input = '';
                              _errorText = null;
                            }),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < _targetLength; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _input.length
                                ? AppColors.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: i < _input.length
                                  ? AppColors.primary
                                  : AppColors.outline,
                              width: 1.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (lockoutSec > 0)
                    Text(
                      'Tạm khóa thêm ${lockoutSec}s...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    )
                  else if (_errorText != null)
                    Text(
                      _errorText!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    )
                  else
                    const SizedBox(height: 16),
                  const SizedBox(height: 16),
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ]) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final digit in row) _buildPadButton(digit),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 68,
                        height: 54,
                        child: showBioButton
                            ? IconButton(
                                tooltip: 'Sinh trắc học',
                                onPressed: _busy ? null : _tryBiometrics,
                                icon: Icon(
                                  Icons.fingerprint,
                                  size: 28,
                                  color: AppColors.primary,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      _buildPadButton('0'),
                      SizedBox(
                        width: 68,
                        height: 54,
                        child: IconButton(
                          tooltip: 'Xóa số',
                          onPressed: _busy ? null : _onBackspace,
                          icon: const Icon(Icons.backspace_outlined),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPadButton(String digit) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: AppColors.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _busy ? null : () => _onDigitPressed(digit),
          child: SizedBox(
            width: 56,
            height: 56,
            child: Center(
              child: Text(
                digit,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
