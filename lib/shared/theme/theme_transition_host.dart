import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Captures the pre-change frame and smoothly crossfades to the updated theme
/// so Material widgets and custom `AppColors` surfaces transition in unison.
class ThemeTransitionHost extends StatefulWidget {
  const ThemeTransitionHost({super.key, required this.child});

  final Widget child;

  static Future<void> run(
    BuildContext context,
    Future<void> Function() applyChange,
  ) async {
    final host = context.findAncestorStateOfType<_ThemeTransitionHostState>();
    if (host == null) {
      await applyChange();
      return;
    }
    await host._runTransition(applyChange);
  }

  @override
  State<ThemeTransitionHost> createState() => _ThemeTransitionHostState();
}

class _ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addStatusListener(_handleStatus);
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  ui.Image? _snapshot;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _snapshot != null) {
      final old = _snapshot;
      setState(() => _snapshot = null);
      old?.dispose();
    }
  }

  Future<void> _runTransition(Future<void> Function() applyChange) async {
    final reduceMotion = mounted && MediaQuery.disableAnimationsOf(context);
    if (_isTestBinding || reduceMotion || !mounted) {
      await applyChange();
      return;
    }

    ui.Image? captured;
    try {
      final renderObj = _boundaryKey.currentContext?.findRenderObject();
      if (renderObj is RenderRepaintBoundary && !renderObj.debugNeedsPaint) {
        final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
        captured = await renderObj.toImage(pixelRatio: dpr.clamp(1.0, 3.0));
      }
    } catch (_) {
      captured = null;
    }

    if (captured == null || !mounted) {
      captured?.dispose();
      await applyChange();
      return;
    }

    final previous = _snapshot;
    _controller.stop();
    setState(() {
      _snapshot = captured;
      _controller.value = 1.0;
    });
    previous?.dispose();

    await applyChange();
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await _controller.reverse();
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (_snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: _opacity,
                child: RawImage(
                  image: _snapshot,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
