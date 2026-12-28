import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'fit_tokens.dart';

/// Draws one frame of a function's illustration on a 334×148 board.
/// [t] is seconds since it started, [v] is the value it follows (hours slept, days frozen…).
typedef FitArtScene = void Function(Canvas canvas, double t, double v);

/// Curves shared by every illustration.
class ArtCurve {
  const ArtCurve._();

  /// Things falling and landing.
  static const fall = Cubic(0.5, 0, 0.75, 0.6);

  /// Things moving from one place to another.
  static const move = Cubic(0.45, 0, 0.1, 1);
}

/// 0 → 1 for a step that starts at second [at] and lasts [len] seconds.
double artStep(
  double t,
  double at,
  double len, [
  Curve curve = FitMotion.curve,
]) => curve.transform(((t - at) / len).clamp(0.0, 1.0));

/// Value between keyframes `(offset, value)`, offsets rising from 0 to 1.
double artKeys(double p, List<(double, double)> keys) {
  for (var i = 1; i < keys.length; i++) {
    final (o0, v0) = keys[i - 1];
    final (o1, v1) = keys[i];
    if (p <= o1) return v0 + (v1 - v0) * ((p - o0) / (o1 - o0)).clamp(0, 1);
  }
  return keys.last.$2;
}

/// Runs [draw] with the canvas moved, turned and scaled around [origin].
void artAt(
  Canvas c,
  Offset origin,
  VoidCallback draw, {
  Offset shift = Offset.zero,
  double turn = 0,
  double scaleX = 1,
  double scaleY = 1,
  double opacity = 1,
}) {
  if (opacity <= 0) return;
  opacity < 1
      ? c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity))
      : c.save();
  c.translate(origin.dx + shift.dx, origin.dy + shift.dy);
  if (turn != 0) c.rotate(turn * math.pi / 180);
  if (scaleX != 1 || scaleY != 1) c.scale(scaleX, scaleY);
  c.translate(-origin.dx, -origin.dy);
  draw();
  c.restore();
}

Paint artFill(Color color) => Paint()..color = color;

Paint artStroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Rounded rectangle from its corner, like SVG `rect`.
void artRect(
  Canvas c,
  double x,
  double y,
  double w,
  double h,
  double radius,
  Color color,
) => c.drawRRect(
  RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(radius)),
  artFill(color),
);

/// The part of [path] already drawn at progress [p]; also reports the pen tip.
void artTrace(
  Canvas c,
  Path path,
  double p,
  Paint paint, {
  void Function(Offset tip)? onTip,
}) {
  final metrics = path.computeMetrics().toList();
  var left = metrics.fold<double>(0, (sum, m) => sum + m.length) * p;
  Offset? tip;
  for (final m in metrics) {
    if (left <= 0) break;
    final end = math.min(left, m.length);
    c.drawPath(m.extractPath(0, end), paint);
    tip = m.getTangentForOffset(end)?.position;
    left -= m.length;
  }
  if (tip != null) onTip?.call(tip);
}

/// Text centred on [x] (or ending there) with its baseline at [y], like SVG `text`.
/// Longer than [maxWidth], it shrinks a little and is then cut.
void artText(
  Canvas c,
  String text,
  double x,
  double y, {
  required double size,
  required Color color,
  bool number = false,
  bool toEnd = false,
  FontWeight weight = FontWeight.w400,
  double maxWidth = double.infinity,
}) {
  TextPainter lay(double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: number ? FitText.numbers : FitText.ui,
        fontWeight: number ? FontWeight.w600 : weight,
        fontSize: size,
        height: 1,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  var painter = lay(size);
  // Too long: a smaller size first, then cut.
  if (painter.didExceedMaxLines) {
    painter.dispose();
    painter = lay(size * 0.78);
  }
  painter.paint(
    c,
    Offset(
      toEnd ? x - painter.width : x - painter.width / 2,
      y - painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
    ),
  );
  painter.dispose();
}

final _paths = <String, Path>{};

/// Reads SVG path data (`d`), so the shapes stay identical to the approved mock-up.
Path svgPath(String d) => _paths[d] ??= _readPath(d);

Path _readPath(String d) {
  final tokens = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)')
      .allMatches(d)
      .map((m) => m[0]!)
      .toList();
  final path = Path();
  var i = 0;
  var command = '';
  var at = Offset.zero, start = Offset.zero;
  Offset? control;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    final from = relative ? at : Offset.zero;
    Offset point() => from + Offset(next(), next());
    Offset? lastControl;
    switch (command.toUpperCase()) {
      case 'M':
        at = start = point();
        path.moveTo(at.dx, at.dy);
        command = relative ? 'l' : 'L'; // further pairs are lines
      case 'L':
        at = point();
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = Offset(from.dx + next(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = Offset(at.dx, from.dy + next());
        path.lineTo(at.dx, at.dy);
      case 'C' || 'S':
        final smooth = command.toUpperCase() == 'S';
        final a = smooth ? at * 2 - (control ?? at) : point();
        final b = lastControl = point();
        at = point();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, at.dx, at.dy);
      case 'Q':
        final a = point();
        at = point();
        path.quadraticBezierTo(a.dx, a.dy, at.dx, at.dy);
      case 'A':
        final radius = Radius.elliptical(next(), next());
        final turn = next();
        final large = next() == 1, sweep = next() == 1;
        at = point();
        path.arcToPoint(
          at,
          radius: radius,
          rotation: turn,
          largeArc: large,
          clockwise: sweep,
        );
      case 'Z':
        path.close();
        at = start;
      default:
        throw FormatException('Lệnh vẽ không đọc được: $command', d);
    }
    control = lastControl;
  }
  return path;
}

/// Waits for a drawing of [seconds] to finish; at once when animations are off.
Future<void> artDone(BuildContext context, double seconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Future.value()
    : Future.delayed(Duration(milliseconds: (seconds * 1000).round()));

/// Dark board that plays [scene] once, then stays on its last frame.
/// Changing [value] moves the drawing to the new value; changing [replay] plays it again.
class FitArt extends StatefulWidget {
  const FitArt(
    this.scene, {
    super.key,
    this.seconds = 1,
    this.value = 0,
    double? from,
    this.valueSeconds = 0.5,
    this.valueCurve = Curves.easeInOutCubic,
    this.replay,
    this.stripe = true,
    this.board = const Size(334, 148),
    this.bare = false,
    this.child,
  }) : from = from ?? value;

  final FitArtScene scene;
  final double seconds;
  final double value;

  /// Value shown first; the board then moves to [value].
  final double from;
  final double valueSeconds;
  final Curve valueCurve;
  final Object? replay;

  /// The slanted cobalt band behind the drawing.
  final bool stripe;

  /// Size of the canvas the scene was drawn on.
  final Size board;

  /// Only the drawing, scaled to the parent, without the dark board.
  final bool bare;

  /// Pictures laid over the drawing, on the same board and clock.
  final Widget Function(BuildContext context, double t)? child;

  @override
  State<FitArt> createState() => _FitArtState();
}

class _FitArtState extends State<FitArt> with TickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: _seconds(widget.seconds),
  );
  late final AnimationController _follow = AnimationController(
    vsync: this,
    duration: _seconds(widget.valueSeconds),
  );
  late double _from = widget.from, _to = widget.value;

  static Duration _seconds(double s) =>
      Duration(milliseconds: (s * 1000).round());

  double get _value =>
      _from + (_to - _from) * widget.valueCurve.transform(_follow.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _run.value = 1;
      _follow.value = 1;
    } else if (_run.status == AnimationStatus.dismissed) {
      _run.forward();
      _follow.forward();
    }
  }

  @override
  void didUpdateWidget(FitArt old) {
    super.didUpdateWidget(old);
    final still = MediaQuery.disableAnimationsOf(context);
    if (old.value != widget.value) {
      _from = _value;
      _to = widget.value;
      _follow.duration = _seconds(widget.valueSeconds);
      still ? _follow.value = 1 : _follow.forward(from: 0);
    }
    if (old.replay != widget.replay && !still) _run.forward(from: 0);
  }

  @override
  void dispose() {
    _run.dispose();
    _follow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drawing = RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _BoardPainter(
          art: widget,
          run: _run,
          value: () => _value,
          follow: _follow,
        ),
      ),
    );
    final Widget board = switch (widget.child) {
      null => drawing,
      final child => Stack(
        fit: StackFit.expand,
        children: [
          drawing,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox.fromSize(
              size: widget.board,
              child: AnimatedBuilder(
                animation: _run,
                builder: (context, _) =>
                    child(context, _run.value * widget.seconds),
              ),
            ),
          ),
        ],
      ),
    };
    return ExcludeSemantics(
      child: widget.bare
          ? board
          : ClipRRect(
              borderRadius: BorderRadius.circular(FitRadius.card),
              child: SizedBox(
                height: widget.board.height,
                width: double.infinity,
                child: board,
              ),
            ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.art,
    required this.run,
    required this.value,
    required Animation<double> follow,
  }) : super(repaint: Listenable.merge([run, follow]));

  final FitArt art;
  final Animation<double> run;
  final double Function() value;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = art.board;
    // Never enlarged: a wide window only shows more of the board around the drawing.
    final scale = math.min(
      1.0,
      math.min(size.width / width, size.height / height),
    );
    if (!art.bare) canvas.drawColor(FitColors.t1, BlendMode.src);
    canvas
      ..translate(
        (size.width - width * scale) / 2,
        (size.height - height * scale) / 2,
      )
      ..scale(scale);
    if (art.stripe && !art.bare) {
      canvas.drawPath(
        svgPath('M206 -10h44l-50 170h-44z'),
        artFill(FitColors.accent),
      );
    }
    art.scene(canvas, run.value * art.seconds, value());
  }

  @override
  bool shouldRepaint(_BoardPainter old) => old.art != art;
}

/// Header band of a tab: slanted bars sweep across, the title slides in, then the
/// tab's own drawing plays. Runs once per app launch; later visits show the last frame.
class FitHero extends StatefulWidget {
  const FitHero({
    super.key,
    required this.title,
    this.subtitle,
    required this.scene,
    this.seconds = 2,
    this.trailing,
    this.child,
  });

  final String title;
  final String? subtitle;

  /// Drawn on a 374×176 board anchored to the right edge.
  final FitArtScene scene;
  final double seconds;

  /// Small control in the bottom left, under the subtitle.
  final Widget? trailing;

  /// Pictures laid over the band; they receive the same clock.
  final Widget Function(BuildContext context, double t)? child;

  static final _played = <String>{};

  @visibleForTesting
  static void resetPlayed() => _played.clear();

  @override
  State<FitHero> createState() => _FitHeroState();
}

class _FitHeroState extends State<FitHero> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_run.status != AnimationStatus.dismissed) return;
    if (!FitHero._played.add(widget.title) ||
        MediaQuery.disableAnimationsOf(context)) {
      _run.value = 1;
    } else {
      _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  double get _t => _run.value * widget.seconds;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _SlantClipper(),
    child: Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _HeroPainter(widget.scene, _run, widget.seconds),
              ),
            ),
          ),
        ),
        if (widget.child case final child?)
          Positioned.fill(
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _run,
                builder: (context, _) => child(context, _t),
              ),
            ),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 176,
            minWidth: double.infinity,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            child: AnimatedBuilder(
              animation: _run,
              builder: (context, _) {
                final title = artStep(_t, 0.18, 0.46);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Opacity(
                      opacity: title,
                      child: Transform(
                        transform: Matrix4.skewX(0.244 * (title - 1))
                          ..setTranslationRaw(60 * (1 - title), 0, 0),
                        child: Semantics(
                          container: true,
                          header: true,
                          child: Text(
                            widget.title,
                            style: FitText.number(
                              42,
                              color: FitColors.onDark,
                            ).copyWith(height: 44 / 42),
                          ),
                        ),
                      ),
                    ),
                    if (widget.subtitle case final subtitle?)
                      Opacity(
                        opacity: artStep(_t, 0.36, 0.3),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.textScalerOf(context)
                                  .scale(140),
                            ),
                            child: Text(
                              subtitle,
                              style: FitText.caption13.copyWith(
                                color: FitColors.onDarkMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (widget.trailing case final trailing?)
                      Semantics(container: true, child: trailing),
                  ],
                );
              },
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _SweepPainter(_run, widget.seconds)),
          ),
        ),
      ],
    ),
  );
}

class _SlantClipper extends CustomClipper<Path> {
  const _SlantClipper();

  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - 26)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_SlantClipper old) => false;
}

class _HeroPainter extends CustomPainter {
  _HeroPainter(this.scene, this.run, this.seconds) : super(repaint: run);

  final FitArtScene scene;
  final Animation<double> run;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawColor(FitColors.t1, BlendMode.src)
      ..translate(size.width - 374, 0)
      ..drawPath(svgPath('M262 -10h64l-62 200h-64z'), artFill(FitColors.accent))
      ..drawPath(
        svgPath('M344 -10h18l-62 200h-18z'),
        artFill(FitColors.darkInput),
      );
    scene(canvas, run.value * seconds, 0);
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.scene != scene;
}

/// Three slanted bars crossing the band while the tab opens.
class _SweepPainter extends CustomPainter {
  _SweepPainter(this.run, this.seconds) : super(repaint: run);

  final Animation<double> run;
  final double seconds;

  static const _bars = [
    (0.46, FitColors.accent),
    (0.22, FitColors.volt),
    (0.70, FitColors.darkCard),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = run.value * seconds;
    for (final (i, (part, color)) in _bars.indexed) {
      final p = artStep(t, i * 0.07, 0.62, const Cubic(0.5, 0.1, 0.3, 1));
      if (p >= 1) continue;
      final w = size.width * part, lean = size.height * 0.33;
      final x = size.width + lean - (size.width + w + 2 * lean) * p;
      canvas.drawPath(
        Path()
          ..moveTo(x + lean, 0)
          ..lineTo(x + lean + w, 0)
          ..lineTo(x + w, size.height)
          ..lineTo(x, size.height)
          ..close(),
        artFill(color),
      );
    }
  }

  @override
  bool shouldRepaint(_SweepPainter old) => false;
}
