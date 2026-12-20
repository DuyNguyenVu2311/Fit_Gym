import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'pose_frame.dart';
import 'squat_analyzer.dart';

/// Replays a run as a rotatable 3D skeleton drawn from landmarks only.
class SquatReplayPage extends StatefulWidget {
  const SquatReplayPage({super.key, required this.analysis});

  final SquatAnalysis analysis;

  @override
  State<SquatReplayPage> createState() => _SquatReplayPageState();
}

class _SquatReplayPageState extends State<SquatReplayPage> {
  late final List<PoseFrame> _frames = widget.analysis.frames
      .where((f) => f.joints.length == 33)
      .toList();
  late final Set<int> _faultReps = {
    for (final f in widget.analysis.allFaults) ...f.reps,
  };
  int _index = 0;
  double _yaw = 0.6, _pitch = 0.15, _speed = 1;
  bool _muscles = true;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_timer != null) {
      setState(() {
        _timer!.cancel();
        _timer = null;
      });
      return;
    }
    if (_index >= _frames.length - 1) _index = 0;
    // Advance by recorded time so 0.5× and 1× match the real tempo.
    final start = DateTime.now();
    final startMs = _frames[_index].ms;
    setState(() {
      _timer = Timer.periodic(const Duration(milliseconds: 33), (t) {
        final target =
            startMs + DateTime.now().difference(start).inMilliseconds * _speed;
        var i = _index;
        while (i < _frames.length - 1 && _frames[i + 1].ms <= target) {
          i++;
        }
        setState(() {
          _index = i;
          if (i >= _frames.length - 1) {
            t.cancel();
            _timer = null;
          }
        });
      });
    });
  }

  SquatRep? get _currentRep {
    if (_frames.isEmpty) return null;
    final ms = _frames[_index].ms;
    return widget.analysis.reps
        .where((r) => ms >= r.startMs && ms <= r.endMs)
        .firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final rep = _currentRep;
    final hasFault = rep != null && _faultReps.contains(rep.index);
    final totalReps = widget.analysis.reps.length;
    final cleanReps = max(0, totalReps - _faultReps.length);
    final cleanRatio = totalReps == 0 ? 0.0 : cleanReps / totalReps;
    final ringColor = totalReps == 0
        ? FitColors.t3
        : _faultReps.isEmpty
        ? FitColors.positive
        : FitColors.warn;
    final first = _frames.isEmpty ? 0 : _frames.first.ms;
    final span = _frames.isEmpty ? 1 : max(1, _frames.last.ms - first);
    final statusLabel = rep == null
        ? 'Đứng'
        : 'Lần ${rep.index}${hasFault ? ' · có lỗi' : ''}';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FitBackHeader('Xem lại động tác'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  FitStaggerEntrance(
                    index: 0,
                    child: FitCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          FitProgressRing(
                            progress: cleanRatio,
                            size: 52,
                            strokeWidth: 5,
                            color: ringColor,
                            semanticsLabel: '$cleanReps trên $totalReps lần đạt',
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$cleanReps/$totalReps',
                                style: FitText.number(15, color: ringColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    statusLabel,
                                    style: FitText.number(
                                      24,
                                      color: hasFault
                                          ? FitColors.negative
                                          : FitColors.t1,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Mô hình minh họa, không phải ảnh của bạn. Kéo để xoay.',
                                  style: FitText.caption13,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitStaggerEntrance(
                    index: 1,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, value) in const [
                          ('Cơ bắp', true),
                          ('Khung xương', false),
                        ])
                          ChoiceChip(
                            label: Text(label),
                            selected: _muscles == value,
                            showCheckmark: false,
                            materialTapTargetSize:
                                MaterialTapTargetSize.padded,
                            labelStyle: FitText.caption13.copyWith(
                              color: _muscles == value
                                  ? FitColors.onAccent
                                  : FitColors.t2,
                              fontWeight: _muscles == value
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                            selectedColor: FitColors.accent,
                            backgroundColor: FitColors.raised,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(FitRadius.pill),
                            ),
                            onSelected: (_) {
                              if (!MediaQuery.disableAnimationsOf(context)) {
                                HapticFeedback.lightImpact();
                              }
                              setState(() => _muscles = value);
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitStaggerEntrance(
                    index: 2,
                    child: GestureDetector(
                      key: const ValueKey('replay-canvas'),
                      onPanUpdate: (d) => setState(() {
                        _yaw += d.delta.dx * 0.01;
                        _pitch = (_pitch + d.delta.dy * 0.01).clamp(-0.8, 0.8);
                      }),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: FitColors.raised,
                            borderRadius: BorderRadius.circular(FitRadius.card),
                            border: Border.all(
                              color: hasFault
                                  ? FitColors.negative
                                  : FitColors.line,
                              width: hasFault ? 2 : 1,
                            ),
                          ),
                          child: _frames.isEmpty
                              ? Center(
                                  child: Text(
                                    'Không có khung hình để xem lại',
                                    style: FitText.body14,
                                  ),
                                )
                              : CustomPaint(
                                  painter: _BodyPainter(
                                    _frames[_index],
                                    yaw: _yaw,
                                    pitch: _pitch,
                                    muscles: _muscles,
                                    fault: hasFault,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitStaggerEntrance(
                    index: 3,
                    child: FitCard(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      child: Column(
                        children: [
                          // Red ticks mark the bottom of reps with a fault.
                          SizedBox(
                            height: 10,
                            child: LayoutBuilder(
                              builder: (context, box) => Stack(
                                children: [
                                  for (final r in widget.analysis.reps)
                                    if (_faultReps.contains(r.index))
                                      Positioned(
                                        left:
                                            24 +
                                            (box.maxWidth - 48) *
                                                (r.bottomMs - first) /
                                                span,
                                        child: Container(
                                          width: 3,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: FitColors.negative,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                      ),
                                ],
                              ),
                            ),
                          ),
                          Slider(
                            value: _index.toDouble(),
                            max: max(1, _frames.length - 1).toDouble(),
                            activeColor: FitColors.accent,
                            inactiveColor: FitColors.raised,
                            onChanged: _frames.isEmpty
                                ? null
                                : (v) => setState(() => _index = v.round()),
                          ),
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: _frames.isEmpty
                                      ? FitColors.raised
                                      : FitColors.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  tooltip: _timer == null ? 'Phát' : 'Tạm dừng',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  color: _frames.isEmpty
                                      ? FitColors.t3
                                      : FitColors.onAccent,
                                  onPressed: _frames.isEmpty
                                      ? null
                                      : () {
                                          if (!MediaQuery.disableAnimationsOf(
                                            context,
                                          )) {
                                            HapticFeedback.lightImpact();
                                          }
                                          _toggle();
                                        },
                                  icon: Icon(
                                    _timer == null
                                        ? LucideIcons300.play
                                        : LucideIcons300.pause,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: FitColors.t1,
                                  backgroundColor: FitColors.raised,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      FitRadius.pill,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                ),
                                onPressed: () {
                                  if (!MediaQuery.disableAnimationsOf(
                                    context,
                                  )) {
                                    HapticFeedback.lightImpact();
                                  }
                                  setState(
                                    () => _speed = _speed == 1 ? 0.5 : 1,
                                  );
                                },
                                child: Text(
                                  _speed == 1 ? 'Tốc độ 1×' : 'Tốc độ 0,5×',
                                  style: FitText.caption13.copyWith(
                                    color: FitColors.t1,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${_frames.isEmpty ? 0 : _index + 1}/${_frames.length}',
                                      style: FitText.number(
                                        16,
                                        color: FitColors.t2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitStateSwitcher(
                    child: _muscles
                        ? FitCard(
                            key: const ValueKey('muscle-legend'),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Chính: đùi trước, mông · Phụ: đùi sau, lưng dưới và bụng, bắp chân',
                                  style: FitText.body14.copyWith(
                                    color: FitColors.t1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Màu thể hiện cơ làm việc theo bài tập, không đo từ điện cơ.',
                                  style: FitText.caption13,
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey('no-legend')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(
    this.frame, {
    required this.yaw,
    required this.pitch,
    required this.muscles,
    required this.fault,
  });

  final PoseFrame frame;
  final double yaw, pitch;
  final bool muscles, fault;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = frame.world.length == 33 ? frame.world : frame.joints;
    Joint mid(int a, int b) => Joint(
      (pts[a].x + pts[b].x) / 2,
      (pts[a].y + pts[b].y) / 2,
      (pts[a].z + pts[b].z) / 2,
      1,
    );
    final hip = mid(23, 24), shoulder = mid(11, 12);
    final torso = sqrt(
      pow(shoulder.x - hip.x, 2) +
          pow(shoulder.y - hip.y, 2) +
          pow(shoulder.z - hip.z, 2),
    );
    final scale = size.shortestSide * 0.2 / max(torso, 1e-6);
    final centre = Offset(size.width / 2, size.height * 0.45);
    Offset project(Joint j) {
      final x = j.x - hip.x, y = j.y - hip.y, z = j.z - hip.z;
      final x1 = x * cos(yaw) - z * sin(yaw);
      final z1 = x * sin(yaw) + z * cos(yaw);
      final y1 = y * cos(pitch) - z1 * sin(pitch);
      return centre + Offset(x1, y1) * scale;
    }

    Offset at(int i) => project(pts[i]);
    final unit = size.shortestSide;

    // Floor line under the feet.
    final floorY = max(at(29).dy, at(30).dy) + 6;
    canvas.drawLine(
      Offset(unit * 0.15, floorY),
      Offset(size.width - unit * 0.15, floorY),
      Paint()
        ..color = FitColors.plateOff
        ..strokeWidth = 2,
    );

    final bone = Paint()
      ..color = FitColors.t2
      ..strokeWidth = unit * 0.022
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in poseBones) {
      canvas.drawLine(at(a), at(b), bone);
    }
    canvas.drawCircle(
      project(pts[0]),
      unit * 0.045,
      Paint()..color = FitColors.t2,
    );

    if (muscles) {
      Paint muscle(double alpha, double width) => Paint()
        ..color = FitColors.plateRed.withValues(alpha: alpha)
        ..strokeWidth = unit * width
        ..strokeCap = StrokeCap.round;
      final primary = muscle(0.9, 0.05), secondary = muscle(0.4, 0.04);
      canvas.drawLine(project(shoulder), project(hip), muscle(0.4, 0.07));
      for (final (h, k, a) in const [(23, 25, 27), (24, 26, 28)]) {
        canvas.drawLine(at(h), at(k), primary);
        canvas.drawLine(at(k), at(a), secondary);
        canvas.drawCircle(
          at(h),
          unit * 0.035,
          primary..style = PaintingStyle.fill,
        );
      }
    }

    for (final i in [0, 11, 12, 23, 24, 25, 26, 27, 28]) {
      canvas.drawCircle(at(i), unit * 0.008, Paint()..color = Colors.white);
    }

    if (fault) {
      final ring = Paint()
        ..color = FitColors.negative
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (final i in [25, 26]) {
        canvas.drawCircle(at(i), unit * 0.05, ring);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) =>
      old.frame != frame ||
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.muscles != muscles ||
      old.fault != fault;
}
