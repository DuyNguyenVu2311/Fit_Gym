import 'dart:math';

import 'pose_frame.dart';
import 'squat_analyzer.dart';

/// A moment of the set where the replay freezes to point at [faults].
class FaultStop {
  const FaultStop(this.rep, this.ms, this.faults);
  final SquatRep rep;
  final int ms;
  final List<SquatFault> faults;
}

/// Every flagged rep's stops in playing order: the bottom of the rep, except a
/// lifted heel, which is shown where the heel is highest.
List<FaultStop> faultStops(SquatAnalysis analysis) {
  final stops = <FaultStop>[];
  for (final rep in analysis.reps) {
    final byMs = <int, List<SquatFault>>{};
    for (final fault in analysis.faultsForRep(rep.index)) {
      final ms = fault.code == 'SQ-HEEL'
          ? _highestHeelMs(analysis.frames, rep)
          : rep.bottomMs;
      byMs.putIfAbsent(ms, () => []).add(fault);
    }
    for (final ms in byMs.keys.toList()..sort()) {
      stops.add(FaultStop(rep, ms, byMs[ms]!));
    }
  }
  return stops;
}

int _highestHeelMs(List<PoseFrame> frames, SquatRep rep) {
  var ms = rep.bottomMs;
  var highest = double.infinity;
  for (final f in frames) {
    if (f.ms < rep.startMs || f.ms > rep.endMs || f.joints.length < 33) {
      continue;
    }
    final heel = f.joints[nearerJoint(f, (29, 30))];
    if (heel.y < highest) {
      highest = heel.y;
      ms = f.ms;
    }
  }
  return ms;
}

/// The better seen joint of a left/right pair.
int nearerJoint(PoseFrame frame, (int, int) pair) =>
    frame.joints[pair.$1].visibility >= frame.joints[pair.$2].visibility
    ? pair.$1
    : pair.$2;

/// Joints to circle for a fault; none when it is about time, not a body part.
List<int> faultJoints(PoseFrame frame, String code) => switch (code) {
  'SQ-HEEL' => [nearerJoint(frame, (29, 30))],
  'SQ-TORSO' => [nearerJoint(frame, (11, 12))],
  'SQ-DEPTH' || 'PU-SAG' || 'PU-PIKE' => [nearerJoint(frame, (23, 24))],
  'SQ-KNEE-FORWARD' => [nearerJoint(frame, (25, 26))],
  'SQ-VALGUS' => const [25, 26],
  'SQ-STANCE' => const [27, 28],
  'PU-DEPTH' => [nearerJoint(frame, (13, 14))],
  _ => const [],
};

/// Plays a replay: slows down before each stop, freezes on it, then goes on.
class ReplayClock {
  ReplayClock(this.stops, this.ms);

  static const slowBeforeMs = 500, slowRate = 0.5, holdMs = 2500;

  final List<int> stops;
  double ms;
  double _hold = 0;

  /// Advances by [elapsedMs] of real time at [speed].
  void advance(double elapsedMs, double speed) {
    if (_hold > 0) {
      _hold = max(0, _hold - elapsedMs);
      return;
    }
    final next = stops.where((s) => s > ms).firstOrNull;
    final slow = next != null && next - ms <= slowBeforeMs;
    ms += elapsedMs * speed * (slow ? slowRate : 1);
    if (next != null && ms >= next) {
      ms = next.toDouble();
      _hold = holdMs.toDouble();
    }
  }
}
