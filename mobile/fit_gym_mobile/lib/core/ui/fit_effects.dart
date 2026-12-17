import 'package:flutter/material.dart';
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
