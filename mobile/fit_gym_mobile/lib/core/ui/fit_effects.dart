import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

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
                  border: Border.all(color: widget.color, width: 2),
                ),
                alignment: Alignment.center,
                child: CustomPaint(
                  size: Size.square(widget.size * 0.5),
                  painter: FitCheckPainter(
                    Curves.easeOut.transform(_controller.value),
                    widget.color,
                    2,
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

/// Value that runs from [from] to [to] once, after [delay] seconds, and from where
/// it is to the new [to] after that.
class FitRun extends StatelessWidget {
  const FitRun({
    super.key,
    this.from = 0,
    required this.to,
    this.delay = 0,
    this.seconds = 0.5,
    this.curve = FitMotion.curve,
    required this.builder,
    this.child,
  });

  final double from, to, delay, seconds;
  final Curve curve;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: from, end: to),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ((delay + seconds) * 1000).round()),
    curve: Interval(delay / (delay + seconds), 1, curve: curve),
    builder: builder,
    child: child,
  );
}

/// Number that runs up from [from] the first time and to the new value after that.
/// Screen readers get the final value only.
class FitCountUp extends StatelessWidget {
  const FitCountUp(
    this.value, {
    super.key,
    this.from = 0,
    this.style,
    this.format = _whole,
    this.delay = 0,
    this.seconds = 0.8,
  });

  final num value, from;
  final TextStyle? style;
  final String Function(double value) format;
  final double delay, seconds;

  static String _whole(double v) => v.round().toString();

  @override
  Widget build(BuildContext context) {
    final end = value.toDouble();
    // On the way, no more decimals than the number itself needs.
    final step = end == end.roundToDouble() ? 1 : 10;
    return FitRun(
      from: from.toDouble(),
      to: end,
      delay: delay,
      seconds: seconds,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        format(v == end ? end : (v * step).round() / step),
        semanticsLabel: format(end),
        style: style,
      ),
    );
  }
}

/// Tells [builder] once its child has scrolled into view, so an effect below the
/// fold is not spent before anyone sees it.
class FitSeen extends StatefulWidget {
  const FitSeen({super.key, required this.builder});

  final Widget Function(BuildContext context, bool seen) builder;

  @override
  State<FitSeen> createState() => _FitSeenState();
}

class _FitSeenState extends State<FitSeen> with AutomaticKeepAliveClientMixin {
  bool _seen = false;
  ScrollPosition? _scroll;

  // Kept while off screen, or coming back would play it again.
  @override
  bool get wantKeepAlive => _seen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seen) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _seen = true;
      return;
    }
    _scroll?.removeListener(_check);
    _scroll = Scrollable.maybeOf(context)?.position?..addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    final box = mounted ? context.findRenderObject() : null;
    if (_seen || box is! RenderBox || !box.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (_scroll case final scroll? when viewport != null) {
      final top = viewport.getOffsetToReveal(box, 0).offset - scroll.pixels;
      // A third of it is enough, or 60 px of something very tall.
      final part = math.min(box.size.height / 3, 60);
      if (top > scroll.viewportDimension - part ||
          top + box.size.height < part) {
        return;
      }
    }
    _scroll?.removeListener(_check);
    setState(() => _seen = true);
    updateKeepAlive();
  }

  @override
  void dispose() {
    _scroll?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.builder(context, _seen);
  }
}

/// Text that rolls up to its new content, like a mechanical counter.
class FitRollText extends StatelessWidget {
  const FitRollText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FitMotion.enter,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: Offset(0, child.key == ValueKey(text) ? 0.5 : -0.5),
          end: Offset.zero,
        ).chain(CurveTween(curve: FitMotion.curve)).animate(animation),
        child: child,
      ),
    ),
    child: Text(text, key: ValueKey(text), style: style),
  );
}

/// Tick that draws itself once when it appears.
class FitDrawnCheck extends StatelessWidget {
  const FitDrawnCheck({
    super.key,
    this.size = 24,
    this.color = FitColors.onAccent,
    this.strokeWidth = 2,
  });

  final double size;
  final Color color;

  /// In the 24-unit icon grid, so it scales with [size].
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FitMotion.enter,
    curve: Curves.easeOut,
    builder: (context, p, _) => CustomPaint(
      size: Size.square(size),
      painter: FitCheckPainter(p, color, strokeWidth),
    ),
  );
}

/// The app's tick, drawn up to [progress].
class FitCheckPainter extends CustomPainter {
  const FitCheckPainter(this.progress, this.color, this.strokeWidth);

  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    canvas.scale(size.width / 24);
    final path = Path()
      ..moveTo(5, 12.5)
      ..relativeLineTo(4.5, 4.5)
      ..lineTo(19, 7.5);
    final metric = path.computeMetrics().single;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(FitCheckPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.strokeWidth != strokeWidth;
}

/// Picture that settles from [from] times its size, cropped to its own frame.
class FitZoomIn extends StatelessWidget {
  const FitZoomIn({
    super.key,
    required this.child,
    this.from = 1.25,
    this.radius = FitRadius.button,
  });

  final Widget child;
  final double from, radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 700),
      curve: FitMotion.curve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    ),
  );
}

/// Leaf turning around its top edge: the old child folds up, then the new one opens
/// down. A child with a new key turns the leaf, after [delay] seconds.
class FitFoldSwitcher extends StatelessWidget {
  const FitFoldSwitcher({super.key, required this.child, this.delay = 0});

  final Widget child;
  final double delay;

  static const _fold = 0.17, _open = 0.4;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ((delay + _fold + _open) * 1000).round()),
    // Takes the new leaf's height at once, gliding there, so nothing below jumps.
    layoutBuilder: (current, previous) => AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : FitMotion.enter,
      curve: FitMotion.curve,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final old in previous)
            Positioned(top: 0, left: 0, right: 0, child: old),
          ?current,
        ],
      ),
    ),
    transitionBuilder: (child, animation) {
      final entering = child.key == this.child.key;
      return AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final v = animation.value, total = delay + _fold + _open;
          final open = entering
              ? FitMotion.curve.transform(
                  ((v * total - delay - _fold) / _open).clamp(0, 1),
                )
              : 1 - (((1 - v) * total - delay) / _fold).clamp(0.0, 1.0);
          return Opacity(
            opacity: open == 0 ? 0 : 0.2 + 0.8 * open,
            child: fitHinged(-72 * (1 - open), child),
          );
        },
        child: child,
      );
    },
    child: child,
  );
}

/// [child] turned [degrees] around its top edge, with a little perspective.
Widget fitHinged(double degrees, Widget? child) => Transform(
  alignment: Alignment.topCenter,
  transform: Matrix4.identity()
    ..setEntry(3, 2, -1 / 700)
    ..rotateX(degrees * math.pi / 180),
  child: child,
);

/// Row on a hinge: swings open when it appears, folds away once [open] turns false.
class FitHinge extends StatefulWidget {
  const FitHinge({
    super.key,
    required this.child,
    this.open = true,
    this.appear = true,
    this.onClosed,
  });

  final Widget child;
  final bool open;

  /// False for rows that were already there, so they show without moving.
  final bool appear;
  final VoidCallback? onClosed;

  @override
  State<FitHinge> createState() => _FitHingeState();
}

class _FitHingeState extends State<FitHinge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 200),
    value: widget.appear && widget.open ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    _run.addStatusListener((status) {
      if (status != AnimationStatus.dismissed || widget.open) return;
      // With animations off this fires inside build, where the owner cannot rebuild.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onClosed?.call();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _move();
  }

  @override
  void didUpdateWidget(FitHinge old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) _move();
  }

  void _move() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _run.duration = _run.reverseDuration = Duration.zero;
    }
    widget.open ? _run.forward() : _run.reverse();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _run,
    builder: (context, child) {
      final p = _run.value;
      if (p == 1) return child!;
      // Opens past flat, then settles: -88°, 10°, 0°.
      final turn = !widget.open
          ? -88 * (1 - p)
          : p < 0.7
          ? -88 + 98 * p / 0.7
          : 10 * (1 - p) / 0.3;
      return Align(
        alignment: Alignment.topCenter,
        heightFactor: widget.open ? (p / 0.7).clamp(0, 1) : p,
        child: Opacity(opacity: p.clamp(0, 1), child: fitHinged(turn, child)),
      );
    },
    child: widget.child,
  );
}
