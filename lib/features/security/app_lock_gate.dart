import 'package:flutter/material.dart';
import 'package:money_manager_app/features/security/app_lock_screen.dart';
import 'package:money_manager_app/features/security/app_lock_service.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({
    super.key,
    required this.lockService,
    required this.child,
  });

  final AppLockService lockService;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  late bool _locked = widget.lockService.isPinEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.lockService.addListener(_onServiceChanged);
  }

  @override
  void didUpdateWidget(covariant AppLockGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lockService != widget.lockService) {
      oldWidget.lockService.removeListener(_onServiceChanged);
      widget.lockService.addListener(_onServiceChanged);
      _locked = widget.lockService.isPinEnabled;
    }
  }

  @override
  void dispose() {
    widget.lockService.removeListener(_onServiceChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted) return;
    if (!widget.lockService.isPinEnabled && _locked) {
      setState(() => _locked = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        widget.lockService.isPinEnabled &&
        !widget.lockService.isAuthInProgress &&
        !_locked) {
      setState(() => _locked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: _locked,
          child: AbsorbPointer(absorbing: _locked, child: widget.child),
        ),
        if (_locked)
          Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => AppLockScreen(
                  key: const ValueKey('app_lock_overlay'),
                  lockService: widget.lockService,
                  mode: AppLockMode.unlock,
                  onUnlocked: () {
                    if (mounted) setState(() => _locked = false);
                  },
                ),
              ),
            ],
          ),
      ],
    );
  }
}
