import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import 'fit_tokens.dart';

/// Shared page transition theme: short upward slide + fade, bypassed when
/// [MediaQuery.disableAnimationsOf] is true.
PageTransitionsTheme fitPageTransitionsTheme() {
  const builder = FitPageTransitionsBuilder();
  return const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: builder,
      TargetPlatform.iOS: builder,
      TargetPlatform.windows: builder,
      TargetPlatform.macOS: builder,
      TargetPlatform.linux: builder,
      TargetPlatform.fuchsia: builder,
    },
  );
}

class FitPageTransitionsBuilder extends PageTransitionsBuilder {
  const FitPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final curved = animation.drive(CurveTween(curve: FitMotion.curve));
    final slide = animation.drive(
      Tween<Offset>(
        begin: const Offset(0, 0.04),
        end: Offset.zero,
      ).chain(CurveTween(curve: FitMotion.curve)),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(position: slide, child: child),
    );
  }
}

/// Finite press feedback (subtle scale + pressed state for background tint).
/// Scales down to 1.0 immediately when [MediaQuery.disableAnimationsOf] is true.
class FitPressEffect extends StatefulWidget {
  const FitPressEffect({
    super.key,
    required this.enabled,
    required this.builder,
    this.onTap,
    this.scale = 0.98,
  });

  final bool enabled;
  final VoidCallback? onTap;
  final double scale;
  final Widget Function(BuildContext context, bool pressed) builder;

  @override
  State<FitPressEffect> createState() => _FitPressEffectState();
}

class _FitPressEffectState extends State<FitPressEffect> {
  bool _pressed = false;

  @override
  void didUpdateWidget(covariant FitPressEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : FitMotion.press;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => _setPressed(true) : null,
      onTapCancel: () => _setPressed(false),
      onTapUp: widget.enabled ? (_) => _setPressed(false) : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? widget.scale : 1,
        duration: duration,
        curve: FitMotion.curve,
        child: widget.builder(context, _pressed),
      ),
    );
  }
}

/// Finite entrance reveal for cards or headers. Runs once and stops so
/// [WidgetTester.pumpAndSettle] never hangs.
class FitEntrance extends StatefulWidget {
  const FitEntrance({super.key, required this.child, this.offsetY = 12});

  final Widget child;
  final double offsetY;

  @override
  State<FitEntrance> createState() => _FitEntranceState();
}

class _FitEntranceState extends State<FitEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: FitMotion.enter);
    _curved = CurvedAnimation(parent: _controller, curve: FitMotion.curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curved.value,
        child: Transform.translate(
          offset: Offset(0, widget.offsetY * (1 - _curved.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Finite completion indicator for finished workouts, records, or check-ins.
/// Jumps straight to completed state when [MediaQuery.disableAnimationsOf] is true.
class FitCompletionBurst extends StatefulWidget {
  const FitCompletionBurst({
    super.key,
    this.size = 64,
    this.color = FitColors.positive,
    this.softColor = FitColors.positiveSoft,
    this.label,
    this.onCompleted,
  });

  final double size;
  final Color color;
  final Color softColor;
  final String? label;
  final VoidCallback? onCompleted;

  @override
  State<FitCompletionBurst> createState() => _FitCompletionBurstState();
}

class _FitCompletionBurstState extends State<FitCompletionBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _curved = CurvedAnimation(parent: _controller, curve: FitMotion.curve);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_reported) {
        _reported = true;
        widget.onCompleted?.call();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      if (!_reported) {
        _reported = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onCompleted?.call();
        });
      }
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _curved,
          builder: (context, _) {
            final t = _curved.value;
            final scale = 0.75 + 0.25 * t;
            return Transform.scale(
              scale: scale,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: widget.softColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.color,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Opacity(
                  opacity: t,
                  child: Icon(
                    LucideIcons300.check,
                    size: widget.size * 0.45,
                    color: widget.color,
                  ),
                ),
              ),
            );
          },
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 12),
          Text(
            widget.label!,
            style: FitText.section15.copyWith(color: FitColors.t1),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

/// Staggered entrance reveal using a single [AnimationController] with an
/// [Interval] so there are no pending timers and [WidgetTester.pumpAndSettle]
/// always completes cleanly.
class FitStaggerEntrance extends StatefulWidget {
  const FitStaggerEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 12,
    this.stepDelayMs = 45,
  });

  final Widget child;
  final int index;
  final double offsetY;
  final int stepDelayMs;

  @override
  State<FitStaggerEntrance> createState() => _FitStaggerEntranceState();
}

class _FitStaggerEntranceState extends State<FitStaggerEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, 6);
    final delayMs = clampedIndex * widget.stepDelayMs;
    final enterMs = FitMotion.enter.inMilliseconds;
    final totalMs = enterMs + delayMs;
    final start = totalMs == 0 ? 0.0 : delayMs / totalMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: FitMotion.curve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curved.value,
        child: Transform.translate(
          offset: Offset(0, widget.offsetY * (1 - _curved.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Press feedback with [FitPressEffect] and [HapticFeedback.lightImpact].
/// Haptics and scale animation are skipped when [MediaQuery.disableAnimationsOf]
/// is true.
class FitHapticPress extends StatelessWidget {
  const FitHapticPress({
    super.key,
    required this.enabled,
    required this.builder,
    this.onTap,
    this.scale = 0.97,
  });

  final bool enabled;
  final VoidCallback? onTap;
  final double scale;
  final Widget Function(BuildContext context, bool pressed) builder;

  @override
  Widget build(BuildContext context) => FitPressEffect(
    enabled: enabled,
    scale: scale,
    onTap: onTap == null
        ? null
        : () {
            if (!MediaQuery.disableAnimationsOf(context)) {
              HapticFeedback.lightImpact();
            }
            onTap!();
          },
    builder: builder,
  );
}

/// Animated circular progress ring with rounded stroke caps.
/// Jumps straight to [progress] when [MediaQuery.disableAnimationsOf] is true.
class FitProgressRing extends StatelessWidget {
  const FitProgressRing({
    super.key,
    required this.progress,
    this.size = 56,
    this.strokeWidth = 6,
    this.color = FitColors.accent,
    this.trackColor = FitColors.raised,
    this.child,
    this.semanticsLabel,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Widget? child;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ring = SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: target),
        duration: reduceMotion ? Duration.zero : FitMotion.enter,
        curve: FitMotion.curve,
        builder: (context, value, child) => CustomPaint(
          painter: _FitProgressRingPainter(
            progress: value,
            strokeWidth: strokeWidth,
            color: color,
            trackColor: trackColor,
          ),
          child: Center(child: child),
        ),
        child: child,
      ),
    );
    if (semanticsLabel == null) return ring;
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: ring,
    );
  }
}

class _FitProgressRingPainter extends CustomPainter {
  const _FitProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FitProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

/// Smooth state switcher that disables transitions when
/// [MediaQuery.disableAnimationsOf] is true.
class FitStateSwitcher extends StatelessWidget {
  const FitStateSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : duration,
      switchInCurve: FitMotion.curve,
      switchOutCurve: FitMotion.curve,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}
