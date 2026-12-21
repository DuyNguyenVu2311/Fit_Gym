import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'pose_frame.dart';
import 'squat_analyzer.dart';

/// Replays a recorded set rep-by-rep on top of local in-memory camera frames
/// (never uploaded), or falls back to a stabilized skeleton view when no frames exist.
class SquatReplayPage extends StatefulWidget {
  const SquatReplayPage({
    super.key,
    required this.analysis,
    this.initialRepIndex,
  });

  final SquatAnalysis analysis;
  final int? initialRepIndex;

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
  late final double _lockedTorso = _computeMedianTorso(_frames);

  int? _selectedRep;
  int _index = 0;
  double _yaw = 0.6, _pitch = 0.12, _speed = 1;
  bool _showOverlay = true;
  Timer? _timer;

  // Decoded real camera frame cache (cleared on dispose).
  int _decodedClipIdx = -1;
  ui.Image? _decodedImage;

  bool get _hasRealClip => widget.analysis.recordedFrames.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (widget.initialRepIndex != null) {
      _selectRep(widget.initialRepIndex, jumpToBottom: true);
    } else if (_frames.isNotEmpty) {
      _decodeNearestClip(_frames[0].ms);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _decodedImage?.dispose();
    super.dispose();
  }

  (int start, int end) _activeRange() {
    if (_frames.isEmpty) return (0, 0);
    final repNum = _selectedRep;
    if (repNum == null) return (0, _frames.length - 1);
    final rep = widget.analysis.reps
        .where((r) => r.index == repNum)
        .firstOrNull;
    if (rep == null) return (0, _frames.length - 1);
    var s = 0;
    while (s < _frames.length - 1 && _frames[s].ms < rep.startMs) {
      s++;
    }
    var e = s;
    while (e < _frames.length - 1 && _frames[e + 1].ms <= rep.endMs) {
      e++;
    }
    return (s, e);
  }

  void _selectRep(int? repIndex, {bool jumpToBottom = false}) {
    _timer?.cancel();
    _timer = null;
    _selectedRep = repIndex;
    final (start, end) = _activeRange();
    var target = start;
    if (jumpToBottom && repIndex != null) {
      final rep = widget.analysis.reps
          .where((r) => r.index == repIndex)
          .firstOrNull;
      if (rep != null) {
        var best = start;
        var bestDiff = 1 << 30;
        for (var i = start; i <= end; i++) {
          final diff = (_frames[i].ms - rep.bottomMs).abs();
          if (diff < bestDiff) {
            bestDiff = diff;
            best = i;
          }
        }
        target = best;
      }
    }
    _index = target;
    if (_frames.isNotEmpty) {
      _decodeNearestClip(_frames[_index].ms);
    }
  }

  void _decodeNearestClip(int ms) {
    final clips = widget.analysis.recordedFrames;
    if (clips.isEmpty) return;
    var best = 0;
    var bestDiff = (clips[0].ms - ms).abs();
    for (var i = 1; i < clips.length; i++) {
      final diff = (clips[i].ms - ms).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = i;
      }
    }
    if (best == _decodedClipIdx) return;
    _decodedClipIdx = best;
    final clip = clips[best];
    ui.decodeImageFromPixels(
      clip.bgra,
      clip.width,
      clip.height,
      ui.PixelFormat.bgra8888,
      (img) {
        if (!mounted) {
          img.dispose();
          return;
        }
        final prev = _decodedImage;
        setState(() => _decodedImage = img);
        prev?.dispose();
      },
    );
  }

  void _toggle() {
    if (_timer != null) {
      setState(() {
        _timer!.cancel();
        _timer = null;
      });
      return;
    }
    final (startIdx, endIdx) = _activeRange();
    if (_index < startIdx || _index >= endIdx) _index = startIdx;
    final wallStart = DateTime.now();
    final startMs = _frames[_index].ms;
    setState(() {
      _timer = Timer.periodic(const Duration(milliseconds: 33), (t) {
        final target =
            startMs +
            DateTime.now().difference(wallStart).inMilliseconds * _speed;
        var i = _index;
        while (i < endIdx && _frames[i + 1].ms <= target) {
          i++;
        }
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _index = i;
          _decodeNearestClip(_frames[_index].ms);
          if (i >= endIdx) {
            t.cancel();
            _timer = null;
          }
        });
      });
    });
  }

  SquatRep? get _currentRep {
    if (_frames.isEmpty) return null;
    if (_selectedRep != null) {
      return widget.analysis.reps
          .where((r) => r.index == _selectedRep)
          .firstOrNull;
    }
    final ms = _frames[_index].ms;
    return widget.analysis.reps
        .where((r) => ms >= r.startMs && ms <= r.endMs)
        .firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final rep = _currentRep;
    final repFaults = rep == null
        ? const <SquatFault>[]
        : widget.analysis.faultsForRep(rep.index);
    final hasFault = repFaults.isNotEmpty;
    final totalReps = widget.analysis.reps.length;
    final cleanReps = max(0, totalReps - _faultReps.length);
    final cleanRatio = totalReps == 0 ? 0.0 : cleanReps / totalReps;
    final ringColor = totalReps == 0
        ? FitColors.t3
        : _faultReps.isEmpty
        ? FitColors.positive
        : FitColors.warn;

    final (rangeStart, rangeEnd) = _activeRange();
    final rangeLen = max(1, rangeEnd - rangeStart);
    final relIndex = (_index - rangeStart).clamp(0, rangeLen);
    final statusLabel = rep == null
        ? 'Chuẩn bị / Đứng'
        : 'Lần ${rep.index}${hasFault ? ' · cần chỉnh' : ' · đạt'}';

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
                                      22,
                                      color: hasFault
                                          ? FitColors.negative
                                          : FitColors.t1,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _hasRealClip
                                      ? 'Clip tạm lưu trên máy, không gửi lên máy chủ.'
                                      : 'Mô hình minh họa, không phải ảnh của bạn. Kéo để xoay.',
                                  style: FitText.caption13,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.analysis.reps.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _repChip('Toàn bộ', null, false),
                          const SizedBox(width: 8),
                          for (final r in widget.analysis.reps) ...[
                            _repChip(
                              'Lần ${r.index}${_faultReps.contains(r.index) ? ' · lỗi' : ''}',
                              r.index,
                              _faultReps.contains(r.index),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, value) in [
                        (
                          _hasRealClip ? 'Hiện khung xương & lỗi' : 'Cơ bắp',
                          true,
                        ),
                        (
                          _hasRealClip ? 'Chỉ xem clip' : 'Khung xương',
                          false,
                        ),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _showOverlay == value,
                          showCheckmark: false,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          labelStyle: FitText.caption13.copyWith(
                            color: _showOverlay == value
                                ? FitColors.onAccent
                                : FitColors.t2,
                            fontWeight: _showOverlay == value
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                          selectedColor: FitColors.accent,
                          backgroundColor: FitColors.raised,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(FitRadius.pill),
                          ),
                          onSelected: (_) =>
                              setState(() => _showOverlay = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    key: const ValueKey('replay-canvas'),
                    onPanUpdate: _hasRealClip
                        ? null
                        : (d) => setState(() {
                            _yaw += d.delta.dx * 0.01;
                            _pitch = (_pitch + d.delta.dy * 0.01).clamp(
                              -0.8,
                              0.8,
                            );
                          }),
                    child: AspectRatio(
                      aspectRatio: _hasRealClip ? 4 / 3 : 1,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(FitRadius.card),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _hasRealClip ? Colors.black : FitColors.raised,
                            border: Border.all(
                              color: hasFault
                                  ? FitColors.negative
                                  : FitColors.line,
                              width: hasFault ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(FitRadius.card),
                          ),
                          child: _frames.isEmpty
                              ? Center(
                                  child: Text(
                                    'Không có khung hình để xem lại',
                                    style: FitText.body14,
                                  ),
                                )
                              : _hasRealClip
                              ? CustomPaint(
                                  painter: _ClipOverlayPainter(
                                    image: _decodedImage,
                                    frame: _frames[_index],
                                    showOverlay: _showOverlay,
                                    repFaults: repFaults,
                                  ),
                                )
                              : CustomPaint(
                                  painter: _BodyPainter(
                                    _frames[_index],
                                    yaw: _yaw,
                                    pitch: _pitch,
                                    muscles: _showOverlay,
                                    fault: hasFault,
                                    lockedTorso: _lockedTorso,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitCard(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: Column(
                      children: [
                        Slider(
                          value: relIndex.toDouble(),
                          max: rangeLen.toDouble(),
                          activeColor: FitColors.accent,
                          inactiveColor: FitColors.raised,
                          onChanged: _frames.isEmpty
                              ? null
                              : (v) {
                                  final next = rangeStart + v.round();
                                  setState(() => _index = next);
                                  _decodeNearestClip(_frames[next].ms);
                                },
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
                                onPressed: _frames.isEmpty ? null : _toggle,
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
                              onPressed: () => setState(
                                () => _speed = _speed == 1 ? 0.5 : 1,
                              ),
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
                                child: Text(
                                  '${relIndex + 1}/${rangeEnd - rangeStart + 1}',
                                  style: FitText.number(15, color: FitColors.t2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _repDiagnosisCard(rep, repFaults),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _repChip(String label, int? repIndex, bool isFault) {
    final selected = _selectedRep == repIndex;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      selectedColor: isFault ? FitColors.negative : FitColors.accent,
      backgroundColor: isFault ? FitColors.negativeSoft : FitColors.raised,
      labelStyle: FitText.caption13.copyWith(
        color: selected
            ? Colors.white
            : isFault
            ? FitColors.negative
            : FitColors.t1,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FitRadius.pill),
      ),
      onSelected: (_) {
        if (!MediaQuery.disableAnimationsOf(context)) {
          HapticFeedback.lightImpact();
        }
        setState(() => _selectRep(repIndex, jumpToBottom: repIndex != null));
      },
    );
  }

  Widget _repDiagnosisCard(SquatRep? rep, List<SquatFault> repFaults) {
    if (rep == null) {
      return FitCard(
        padding: const EdgeInsets.all(14),
        child: Text(
          'Chọn một lần tập ở phía trên để xem đoạn clip riêng và phân tích lỗi chi tiết cho lần đó.',
          style: FitText.body14,
        ),
      );
    }
    final knee = rep.values['minKneeDeg']?.round();
    final torso = rep.values['torsoAtBottomDeg']?.round();
    final tempo = rep.descentSeconds.toStringAsFixed(1).replaceAll('.', ',');

    return FitCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            repFaults.isEmpty
                ? 'Lần ${rep.index}: Đạt chuẩn kỹ thuật'
                : 'Lần ${rep.index}: Cần chỉnh ${repFaults.length} điểm',
            style: FitText.section15.copyWith(
              color: repFaults.isEmpty ? FitColors.positive : FitColors.negative,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Góc gối thấp nhất: ${knee ?? '--'}° · Góc thân: ${torso ?? '--'}° · Nhịp xuống: ${tempo}s',
            style: FitText.caption13,
          ),
          if (repFaults.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final f in repFaults) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• ${f.rule.name} (chuẩn ${f.rule.threshold})',
                      style: FitText.body14.copyWith(
                        color: FitColors.negative,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(f.rule.advice, style: FitText.caption13),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ClipOverlayPainter extends CustomPainter {
  _ClipOverlayPainter({
    required this.image,
    required this.frame,
    required this.showOverlay,
    required this.repFaults,
  });

  final ui.Image? image;
  final PoseFrame frame;
  final bool showOverlay;
  final List<SquatFault> repFaults;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img != null) {
      paintImage(
        canvas: canvas,
        rect: Offset.zero & size,
        image: img,
        fit: BoxFit.cover,
      );
    }
    if (!showOverlay || frame.joints.length < 33) return;

    final aspect = img != null ? img.width / max(1, img.height) : 4 / 3;
    Offset toScreen(Joint j) => Offset(
      (j.x / aspect) * size.width,
      j.y * size.height,
    );

    final bonePaint = Paint()
      ..color = const Color(0xFFCCFF00).withValues(alpha: 0.9)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in poseBones) {
      if (frame.joints[a].visibility >= 0.4 &&
          frame.joints[b].visibility >= 0.4) {
        canvas.drawLine(
          toScreen(frame.joints[a]),
          toScreen(frame.joints[b]),
          bonePaint,
        );
      }
    }
    for (final i in [11, 12, 23, 24, 25, 26, 27, 28, 29, 30]) {
      if (frame.joints[i].visibility >= 0.4) {
        canvas.drawCircle(
          toScreen(frame.joints[i]),
          4,
          Paint()..color = Colors.white,
        );
      }
    }

    // Draw red callout rings & Vietnamese tags directly on offending joints.
    final faultPaint = Paint()
      ..color = FitColors.negative
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final f in repFaults) {
      final jointIdx = switch (f.code) {
        'SQ-HEEL' => 29,
        'SQ-TORSO' => 11,
        'SQ-DEPTH' || 'SQ-KNEE-FORWARD' || 'SQ-VALGUS' => 25,
        'SQ-STANCE' => 27,
        _ => 25,
      };
      if (frame.joints[jointIdx].visibility < 0.3) continue;
      final pt = toScreen(frame.joints[jointIdx]);
      canvas.drawCircle(pt, 16, faultPaint);
      _drawTag(canvas, pt + const Offset(18, -12), shortFaultLabel(f.rule), size);
    }
  }

  void _drawTag(Canvas canvas, Offset pos, String text, Size bounds) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = pos.dx.clamp(6.0, max(6.0, bounds.width - tp.width - 14)).toDouble();
    final dy = pos.dy.clamp(6.0, max(6.0, bounds.height - tp.height - 10)).toDouble();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(dx - 5, dy - 3, tp.width + 10, tp.height + 6),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = FitColors.negative);
    tp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _ClipOverlayPainter old) =>
      old.image != image ||
      old.frame != frame ||
      old.showOverlay != showOverlay ||
      old.repFaults != repFaults;
}

double _computeMedianTorso(List<PoseFrame> frames) {
  if (frames.isEmpty) return 0.5;
  final lengths = <double>[];
  for (final f in frames) {
    final pts = f.world.length == 33 ? f.world : f.joints;
    final dx = (pts[11].x + pts[12].x - pts[23].x - pts[24].x) / 2;
    final dy = (pts[11].y + pts[12].y - pts[23].y - pts[24].y) / 2;
    final dz = (pts[11].z + pts[12].z - pts[23].z - pts[24].z) / 2;
    final len = sqrt(dx * dx + dy * dy + dz * dz);
    if (len > 1e-4) lengths.add(len);
  }
  if (lengths.isEmpty) return 0.5;
  lengths.sort();
  return lengths[lengths.length ~/ 2];
}

class ReplayMannequinPart {
  const ReplayMannequinPart({required this.id, required this.depth});

  final String id;
  final double depth;
}

class _Pt3 {
  const _Pt3(this.x, this.y, this.z, this.screen, this.persp);

  final double x, y, z;
  final Offset screen;
  final double persp;
}

List<_Pt3> _projectLandmarks(
  PoseFrame frame,
  Size size,
  double yaw,
  double pitch, {
  double? lockedTorso,
}) {
  final pts = frame.world.length == 33 ? frame.world : frame.joints;
  final hipX = (pts[23].x + pts[24].x) / 2;
  final hipY = (pts[23].y + pts[24].y) / 2;
  final hipZ = (pts[23].z + pts[24].z) / 2;
  final shX = (pts[11].x + pts[12].x) / 2;
  final shY = (pts[11].y + pts[12].y) / 2;
  final shZ = (pts[11].z + pts[12].z) / 2;
  final frameTorso = sqrt(
    pow(shX - hipX, 2) + pow(shY - hipY, 2) + pow(shZ - hipZ, 2),
  );
  final unitTorso = max(lockedTorso ?? frameTorso, 1e-4);
  final scale = size.shortestSide * 0.215 / unitTorso;
  final centre = Offset(size.width / 2, size.height * 0.48);
  final camDist = unitTorso * 6.0;
  final cy = cos(yaw), sy = sin(yaw);
  final cp = cos(pitch), sp = sin(pitch);

  return List<_Pt3>.generate(pts.length, (i) {
    final j = pts[i];
    final x = j.x - hipX;
    final y = j.y - hipY;
    final z = j.z - hipZ;
    final x1 = x * cy - z * sy;
    final z1 = x * sy + z * cy;
    final y2 = y * cp - z1 * sp;
    final z2 = y * sp + z1 * cp;
    final depth = -z2;
    final persp =
        camDist / (camDist - depth).clamp(camDist * 0.45, camDist * 2.2);
    final screen = centre + Offset(x1 * persp, y2 * persp) * scale;
    return _Pt3(x1, y2, depth, screen, persp);
  });
}

@visibleForTesting
List<ReplayMannequinPart> replayMannequinParts(
  PoseFrame frame, {
  required double yaw,
  required double pitch,
}) {
  final p = _projectLandmarks(frame, const Size(360, 360), yaw, pitch);
  double avg(List<int> indices) =>
      indices.fold<double>(0, (s, i) => s + p[i].z) / indices.length;

  final parts = <ReplayMannequinPart>[
    ReplayMannequinPart(id: 'thighL', depth: avg([23, 25])),
    ReplayMannequinPart(id: 'thighR', depth: avg([24, 26])),
    ReplayMannequinPart(id: 'calfL', depth: avg([25, 27])),
    ReplayMannequinPart(id: 'calfR', depth: avg([26, 28])),
    ReplayMannequinPart(id: 'footL', depth: avg([27, 29, 31])),
    ReplayMannequinPart(id: 'footR', depth: avg([28, 30, 32])),
    ReplayMannequinPart(id: 'torso', depth: avg([11, 12, 23, 24])),
    ReplayMannequinPart(id: 'head', depth: avg([0, 7, 8])),
    ReplayMannequinPart(id: 'upperArmL', depth: avg([11, 13])),
    ReplayMannequinPart(id: 'upperArmR', depth: avg([12, 14])),
    ReplayMannequinPart(id: 'forearmL', depth: avg([13, 15])),
    ReplayMannequinPart(id: 'forearmR', depth: avg([14, 16])),
  ];
  parts.sort((a, b) => a.depth.compareTo(b.depth));
  return parts;
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(
    this.frame, {
    required this.yaw,
    required this.pitch,
    required this.muscles,
    required this.fault,
    required this.lockedTorso,
  });

  final PoseFrame frame;
  final double yaw, pitch, lockedTorso;
  final bool muscles, fault;

  static const _baseLight = Color(0xFF5D6773);
  static const _baseDark = Color(0xFF2B3138);
  static const _baseRim = Color(0xFF8B96A4);
  static const _primaryLight = Color(0xFFE0523A);
  static const _primaryDark = Color(0xFF8F2212);
  static const _secondaryLight = Color(0xFFE8934A);
  static const _secondaryDark = Color(0xFF9E5317);

  @override
  void paint(Canvas canvas, Size size) {
    final p = _projectLandmarks(
      frame,
      size,
      yaw,
      pitch,
      lockedTorso: lockedTorso,
    );
    final unit = size.shortestSide;
    final parts = replayMannequinParts(frame, yaw: yaw, pitch: pitch);

    // Fixed studio floor prevents vertical jitter across frames.
    final floorY = size.height * 0.84;
    canvas.drawLine(
      Offset(unit * 0.14, floorY),
      Offset(size.width - unit * 0.14, floorY),
      Paint()
        ..color = FitColors.line
        ..strokeWidth = 1.5,
    );

    final bodyAlpha = muscles ? 1.0 : 0.22;
    for (final part in parts) {
      switch (part.id) {
        case 'thighL':
          _drawLimb(
            canvas,
            p[23],
            p[25],
            unit * 0.042,
            unit * 0.047,
            unit * 0.028,
            light: muscles ? _primaryLight : _baseLight,
            dark: muscles ? _primaryDark : _baseDark,
            alpha: bodyAlpha,
          );
        case 'thighR':
          _drawLimb(
            canvas,
            p[24],
            p[26],
            unit * 0.042,
            unit * 0.047,
            unit * 0.028,
            light: muscles ? _primaryLight : _baseLight,
            dark: muscles ? _primaryDark : _baseDark,
            alpha: bodyAlpha,
          );
        case 'calfL':
          _drawLimb(
            canvas,
            p[25],
            p[27],
            unit * 0.027,
            unit * 0.031,
            unit * 0.017,
            light: muscles ? _secondaryLight : _baseLight,
            dark: muscles ? _secondaryDark : _baseDark,
            alpha: bodyAlpha,
          );
        case 'calfR':
          _drawLimb(
            canvas,
            p[26],
            p[28],
            unit * 0.027,
            unit * 0.031,
            unit * 0.017,
            light: muscles ? _secondaryLight : _baseLight,
            dark: muscles ? _secondaryDark : _baseDark,
            alpha: bodyAlpha,
          );
        case 'torso':
          _drawTorso(canvas, p, unit, bodyAlpha);
        case 'head':
          _drawHead(canvas, p, unit, bodyAlpha);
        case 'upperArmL':
          _drawLimb(
            canvas,
            p[11],
            p[13],
            unit * 0.025,
            unit * 0.027,
            unit * 0.020,
            light: _baseLight,
            dark: _baseDark,
            alpha: bodyAlpha,
          );
        case 'upperArmR':
          _drawLimb(
            canvas,
            p[12],
            p[14],
            unit * 0.025,
            unit * 0.027,
            unit * 0.020,
            light: _baseLight,
            dark: _baseDark,
            alpha: bodyAlpha,
          );
        case 'forearmL':
          _drawLimb(
            canvas,
            p[13],
            p[15],
            unit * 0.019,
            unit * 0.020,
            unit * 0.014,
            light: _baseLight,
            dark: _baseDark,
            alpha: bodyAlpha,
          );
        case 'forearmR':
          _drawLimb(
            canvas,
            p[14],
            p[16],
            unit * 0.019,
            unit * 0.020,
            unit * 0.014,
            light: _baseLight,
            dark: _baseDark,
            alpha: bodyAlpha,
          );
      }
    }

    if (!muscles) {
      final bonePaint = Paint()
        ..color = FitColors.t1.withValues(alpha: 0.88)
        ..strokeWidth = unit * 0.012
        ..strokeCap = StrokeCap.round;
      for (final (a, b) in poseBones) {
        canvas.drawLine(p[a].screen, p[b].screen, bonePaint);
      }
      for (final i in [0, 11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28]) {
        canvas.drawCircle(
          p[i].screen,
          unit * 0.011,
          Paint()..color = FitColors.accent,
        );
        canvas.drawCircle(
          p[i].screen,
          unit * 0.005,
          Paint()..color = Colors.white,
        );
      }
    }

    if (fault) {
      final ring = Paint()
        ..color = FitColors.negative
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6;
      for (final i in [25, 26]) {
        canvas.drawCircle(p[i].screen, unit * 0.048 * p[i].persp, ring);
      }
    }
  }

  void _drawLimb(
    Canvas canvas,
    _Pt3 a,
    _Pt3 b,
    double rA,
    double rMid,
    double rB, {
    required Color light,
    required Color dark,
    required double alpha,
  }) {
    final pa = a.screen, pb = b.screen;
    final diff = pb - pa;
    final len = diff.distance;
    if (len < 1) return;
    final dir = diff / len;
    final perp = Offset(-dir.dy, dir.dx);
    final sA = rA * a.persp;
    final sMid = rMid * ((a.persp + b.persp) / 2);
    final sB = rB * b.persp;
    final midPt = pa + diff * 0.36;
    final aL = pa + perp * sA, aR = pa - perp * sA;
    final mL = midPt + perp * sMid, mR = midPt - perp * sMid;
    final bL = pb + perp * sB, bR = pb - perp * sB;
    final path = Path()
      ..moveTo(aL.dx, aL.dy)
      ..quadraticBezierTo(mL.dx, mL.dy, bL.dx, bL.dy)
      ..arcToPoint(bR, radius: Radius.circular(sB), clockwise: false)
      ..quadraticBezierTo(mR.dx, mR.dy, aR.dx, aR.dy)
      ..arcToPoint(aL, radius: Radius.circular(sA), clockwise: false)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            light.withValues(alpha: alpha),
            dark.withValues(alpha: alpha),
          ],
        ).createShader(path.getBounds().inflate(2)),
    );
  }

  void _drawTorso(Canvas canvas, List<_Pt3> p, double unit, double alpha) {
    // Always order shoulder & hip pairs left-to-right on screen so the torso never twists into an X.
    final sA = p[11].screen, sB = p[12].screen;
    final hA = p[23].screen, hB = p[24].screen;
    var topL = sA.dx <= sB.dx ? sA : sB;
    var topR = sA.dx <= sB.dx ? sB : sA;
    var botL = hA.dx <= hB.dx ? hA : hB;
    var botR = hA.dx <= hB.dx ? hB : hA;

    final shMid = Offset((topL.dx + topR.dx) / 2, (topL.dy + topR.dy) / 2);
    final hipMid = Offset((botL.dx + botR.dx) / 2, (botL.dy + botR.dy) / 2);
    final minHalf = unit * 0.048;
    if ((topR.dx - topL.dx).abs() < minHalf * 2) {
      topL = shMid - Offset(minHalf, 0);
      topR = shMid + Offset(minHalf, 0);
    }
    if ((botR.dx - botL.dx).abs() < minHalf * 1.8) {
      botL = hipMid - Offset(minHalf * 0.9, 0);
      botR = hipMid + Offset(minHalf * 0.9, 0);
    }

    final path = Path()
      ..moveTo(topL.dx, topL.dy)
      ..lineTo(topR.dx, topR.dy)
      ..lineTo(botR.dx, botR.dy)
      ..lineTo(botL.dx, botL.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _baseLight.withValues(alpha: alpha),
            (muscles ? _secondaryLight : _baseDark).withValues(alpha: alpha),
          ],
        ).createShader(path.getBounds().inflate(2)),
    );
  }

  void _drawHead(Canvas canvas, List<_Pt3> p, double unit, double alpha) {
    final center = p[0].screen;
    final r = unit * 0.044 * p[0].persp;
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [
            _baseRim.withValues(alpha: alpha),
            _baseLight.withValues(alpha: alpha),
            _baseDark.withValues(alpha: alpha),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) =>
      old.frame != frame ||
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.muscles != muscles ||
      old.fault != fault;
}
