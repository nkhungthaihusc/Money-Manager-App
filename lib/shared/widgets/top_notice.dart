import 'dart:async';

import 'package:flutter/material.dart';

class TopNoticeHost extends StatefulWidget {
  const TopNoticeHost({super.key, required this.child});

  final Widget child;

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    String? actionLabel,
    Future<void> Function()? onAction,
  }) {
    final host = context.findAncestorStateOfType<_TopNoticeHostState>();
    assert(host != null, 'TopNoticeHost must be above the app navigator.');
    host?._show(
      message,
      isError: isError,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  @override
  State<TopNoticeHost> createState() => _TopNoticeHostState();
}

class _TopNoticeHostState extends State<TopNoticeHost>
    with SingleTickerProviderStateMixin {
  static const _visibleDuration = Duration(seconds: 4);
  AnimationController? _controller;
  String? _message;
  bool _isError = false;
  String? _actionLabel;
  Future<void> Function()? _onAction;
  Timer? _dismissTimer;

  AnimationController get _animationController =>
      _controller ??= AnimationController(
        vsync: this,
        value: 1,
        duration: const Duration(milliseconds: 240),
        reverseDuration: const Duration(milliseconds: 180),
      );

  void _show(
    String message, {
    required bool isError,
    String? actionLabel,
    Future<void> Function()? onAction,
  }) {
    _dismissTimer?.cancel();
    setState(() {
      _message = message;
      _isError = isError;
      _actionLabel = actionLabel;
      _onAction = onAction;
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _animationController.value = 1;
    } else {
      _animationController.forward(from: 0);
    }
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _dismissTimer = Timer(
        onAction == null ? _visibleDuration : const Duration(seconds: 8),
        _dismiss,
      );
    }
  }

  void _dismiss() {
    _dismissTimer?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller?.stop();
      setState(_clearNotice);
      return;
    }
    final controller = _animationController;
    controller.reverse().then((_) {
      if (mounted && controller.isDismissed) {
        setState(_clearNotice);
      }
    });
  }

  void _clearNotice() {
    _message = null;
    _actionLabel = null;
    _onAction = null;
  }

  Future<void> _runAction() async {
    final action = _onAction;
    if (action == null) return;
    setState(() => _onAction = null);
    _dismiss();
    try {
      await action();
    } catch (_) {
      if (mounted) _show('Không thể hoàn tác giao dịch.', isError: true);
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final safeInsets = MediaQuery.paddingOf(context);
    final message = _message;
    final accent = _isError ? colors.error : colors.primary;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            left: false,
            right: false,
            bottom: false,
            child: widget.child,
          ),
          if (message != null)
            Positioned(
              top: safeInsets.top + 12,
              left: safeInsets.left + 16,
              right: safeInsets.right + 16,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      final progress = Curves.easeOutCubic.transform(
                        _animationController.value,
                      );
                      return Transform.translate(
                        offset: Offset(0, -16 * (1 - progress)),
                        child: Transform.scale(
                          scale: 0.96 + 0.04 * progress,
                          alignment: Alignment.topCenter,
                          child: Opacity(opacity: progress, child: child),
                        ),
                      );
                    },
                    child: Material(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? colors.surfaceContainerHigh
                          : Colors.white,
                      surfaceTintColor: Colors.transparent,
                      elevation: 6,
                      shadowColor: colors.shadow.withValues(alpha: 0.24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: Theme.of(context).brightness == Brightness.dark
                            ? BorderSide(color: colors.outlineVariant)
                            : BorderSide.none,
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 12,
                          end: 4,
                          top: 4,
                          bottom: 4,
                        ),
                        child: Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.10),
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  _isError
                                      ? Icons.error_outline_rounded
                                      : Icons.info_outline_rounded,
                                  color: accent,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    liveRegion: true,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Text(
                                        message,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: colors.onSurface,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ),
                                  if (_onAction != null && _actionLabel != null)
                                    TextButton(
                                      onPressed: _runAction,
                                      child: Text(_actionLabel!),
                                    ),
                                ],
                              ),
                            ),
                            Semantics(
                              label: 'Đóng thông báo',
                              child: IconButton(
                                onPressed: _dismiss,
                                color: colors.onSurfaceVariant,
                                icon: const Icon(Icons.close_rounded, size: 20),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
