import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../features/member/training_models.dart';
import 'fit_tokens.dart';
import 'fit_widgets.dart';

/// Glow colours used in the muscle renders: red primary, orange secondary.
const _primaryGlow = FitColors.negative;
const _secondaryGlow = Color(0xFFF97316);

const _visualDir = 'assets/exercise_visuals/';

/// Single-joint exercises; everything else in the catalog moves several joints.
const _isolation = {
  'bicepsCurl',
  'hammerCurl',
  'legExtension',
  'lyingLegCurl',
  'tricepsPushdown',
  'lateralRaise',
  'calfRaise',
  'cableFly',
  'overheadTriceps',
};
const _core = {'cableCrunch'};

String exerciseKind(String motion) => _core.contains(motion)
    ? 'Core'
    : _isolation.contains(motion)
    ? 'Isolation'
    : 'Compound';

/// The muscle renders shipped for [motion], in stretch, mid-range, contract order, skipping phases
/// not rendered yet; else the single `<motion>.png`. An empty list hides the card.
List<(String label, String path)> musclePhaseImages(
  String motion,
  Set<String> assets,
) {
  final phases = [
    ('Stretch (Duỗi)', '$_visualDir${motion}_stretch.png'),
    ('Mid-range (Giữa)', '$_visualDir${motion}_mid.png'),
    ('Contract (Co)', '$_visualDir${motion}_contract.png'),
  ].where((p) => assets.contains(p.$2)).toList();
  if (phases.isNotEmpty) return phases;
  final single = '$_visualDir$motion.png';
  return assets.contains(single) ? [('', single)] : const [];
}

/// Loop order over [n] phases: from contract back to stretch and up again (3 phases: 2, 1, 0, 1).
List<int> phaseCycle(int n) => [
  for (var i = n - 1; i >= 0; i--) i,
  for (var i = 1; i < n - 1; i++) i,
];

/// Swaps for all 27 seeded exercises when gear is busy; catalog names stay in English.
const exerciseAlternativesByMotion = <String, String>{
  'squat': 'Bodyweight Squat, Dumbbell Goblet Squat, Leg Press',
  'lunge': 'Squat, Leg Press, Barbell Hip Thrust',
  'pushUp': 'Dumbbell Bench Press, Barbell Bench Press, Cable Chest Fly',
  'benchPress': 'Barbell Bench Press, Push-up, Incline Dumbbell Press',
  'row': 'Seated Cable Row, Barbell Row, Lat Pulldown',
  'shoulderPress': 'Dumbbell Lateral Raise, Push-up',
  'bicepsCurl': 'Hammer Curl, Pull-up',
  'lateralRaise': 'Dumbbell Shoulder Press, Face Pull',
  'hammerCurl': 'Dumbbell Biceps Curl, Seated Cable Row',
  'deadlift':
      'Dumbbell Romanian Deadlift, Kettlebell Deadlift, Barbell Hip Thrust',
  'barbellBenchPress': 'Dumbbell Bench Press, Push-up',
  'barbellRow': 'One-arm Dumbbell Row, Seated Cable Row',
  'romanianDeadlift': 'Dumbbell Romanian Deadlift, Lying Leg Curl',
  'hipThrust': 'Dumbbell Hip Thrust, Glute Bridge',
  'inclinePress': 'Incline Push-up, Cable Chest Fly',
  'latPulldown': 'Pull-up, Band Assisted Pull-up',
  'pullUp': 'Lat Pulldown, Inverted Row',
  'seatedRow': 'One-arm Dumbbell Row, Barbell Row',
  'legPress': 'Squat, Lunge',
  'legExtension': 'Squat, Lunge',
  'lyingLegCurl': 'Romanian Deadlift, Swiss Ball Leg Curl',
  'calfRaise': 'Single-leg Bodyweight Calf Raise',
  'cableFly': 'Dumbbell Fly, Push-up',
  'facePull': 'Dumbbell Rear Delt Raise, Band Pull-Apart',
  'tricepsPushdown': 'Close-grip Push-up, Dumbbell Triceps Kickback',
  'overheadTriceps': 'Dumbbell Overhead Triceps Extension, Close-grip Push-up',
  'cableCrunch': 'Crunch, Reverse Crunch',
};

/// Plain gym-friendly labels for academic Vietnamese anatomical terms.
const _friendlyMuscleLabels = <String, String>{
  'Cơ bụng chân': 'Bắp chân trên (Cơ bụng chân)',
  'Cơ dép': 'Bắp chân sâu (Cơ dép)',
  'Cơ dựng sống': 'Lưng dưới (Cơ dựng sống)',
  'Cơ khép lớn': 'Đùi trong (Cơ khép lớn)',
};

String friendlyMuscleLabel(String name) => _friendlyMuscleLabels[name] ?? name;

Future<Set<String>>? _bundled;

/// Test seam: serve these paths instead of reading the manifest; null resets to the bundle.
@visibleForTesting
set debugExerciseVisualAssets(Set<String>? assets) =>
    _bundled = assets == null ? null : Future.value(assets);

// Read the manifest once so a missing render is never requested, and no error box can show.
Future<Set<String>> exerciseVisualAssets() =>
    _bundled ??= AssetManifest.loadFromAssetBundle(rootBundle)
        .then((m) => m.listAssets().toSet())
        .catchError((Object _) => <String>{});

/// Catalog name (tenBaiTap) to the guide motion key, for the 27 seeded exercises.
const exerciseMotionByName = <String, String>{
  'Squat': 'squat',
  'Lunge': 'lunge',
  'Push-up': 'pushUp',
  'Dumbbell Bench Press': 'benchPress',
  'One-arm Dumbbell Row': 'row',
  'Pull-up': 'pullUp',
  'Dumbbell Shoulder Press': 'shoulderPress',
  'Romanian Deadlift': 'romanianDeadlift',
  'Cable Crunch': 'cableCrunch',
  'Dumbbell Biceps Curl': 'bicepsCurl',
  'Barbell Bench Press': 'barbellBenchPress',
  'Incline Dumbbell Press': 'inclinePress',
  'Lat Pulldown': 'latPulldown',
  'Seated Cable Row': 'seatedRow',
  'Leg Press': 'legPress',
  'Barbell Hip Thrust': 'hipThrust',
  'Lying Leg Curl': 'lyingLegCurl',
  'Leg Extension': 'legExtension',
  'Standing Calf Raise': 'calfRaise',
  'Dumbbell Lateral Raise': 'lateralRaise',
  'Cable Triceps Pushdown': 'tricepsPushdown',
  'Hammer Curl': 'hammerCurl',
  'Conventional Deadlift': 'deadlift',
  'Barbell Row': 'barbellRow',
  'Cable Chest Fly': 'cableFly',
  'Face Pull': 'facePull',
  'Cable Overhead Triceps Extension': 'overheadTriceps',
};

/// The one render that stands for [motion]: contract phase, else stretch, else the single image.
String? primaryVisualAsset(String motion, Set<String> assets) => [
  '$_visualDir${motion}_contract.png',
  '$_visualDir${motion}_stretch.png',
  '$_visualDir$motion.png',
].where(assets.contains).firstOrNull;

/// Square thumbnail of the exercise render; [fallback] until a render ships for it.
class ExerciseVisualThumb extends StatelessWidget {
  const ExerciseVisualThumb({
    super.key,
    required this.exerciseName,
    required this.fallback,
    this.size = 56,
    this.radius = 12,
  });

  final String exerciseName;
  final Widget fallback;
  final double size, radius;

  @override
  Widget build(BuildContext context) {
    final motion = exerciseMotionByName[exerciseName];
    if (motion == null) return fallback;
    return FutureBuilder<Set<String>>(
      future: exerciseVisualAssets(),
      builder: (context, snap) {
        final path = primaryVisualAsset(motion, snap.data ?? const {});
        if (path == null) return fallback;
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: ColoredBox(
            color: const Color(0xFF141518),
            child: SizedBox.square(
              dimension: size,
              child: Image.asset(
                path,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Full-screen black view of an asset image with pinch zoom.
void _zoomVisual(BuildContext context, String path, String label) =>
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: Image.asset(
                    path,
                    semanticLabel: label,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: SafeArea(
                child: IconButton(
                  key: const ValueKey('visual-close'),
                  tooltip: 'Đóng',
                  color: Colors.white,
                  icon: const Icon(LucideIcons300.x),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );

/// Anatomy render of the exercise. With 2 or 3 phases it loops on its own (paused under reduce
/// motion), has a play/pause button and a phase bar; picking a phase pauses on it. Tap to zoom.
class ExerciseMuscleVisual extends StatefulWidget {
  const ExerciseMuscleVisual({
    super.key,
    required this.motion,
    required this.primary,
    required this.secondary,
    this.assets,
  });

  final String motion;
  final List<String> primary, secondary;

  /// Test seam: the asset paths to choose from instead of the bundle manifest.
  final Set<String>? assets;

  @override
  State<ExerciseMuscleVisual> createState() => _ExerciseMuscleVisualState();
}

class _ExerciseMuscleVisualState extends State<ExerciseMuscleVisual> {
  late final Future<Set<String>> _assets = widget.assets != null
      ? Future.value(widget.assets)
      : exerciseVisualAssets();
  Timer? _timer;
  bool _loopInit = false;
  bool _playing = false;
  int _step = 0;
  int _phaseCount = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (!mounted || !_playing || _phaseCount < 2) return;
      final cycle = phaseCycle(_phaseCount);
      setState(() => _step = (_step + 1) % cycle.length);
    });
  }

  void _togglePlay(int count) {
    _phaseCount = count;
    setState(() {
      _playing = !_playing;
      if (_playing) {
        _startTimer();
      } else {
        _timer?.cancel();
      }
    });
  }

  void _pickPhase(int phaseIndex, int count) {
    _phaseCount = count;
    final cycle = phaseCycle(count);
    final idx = cycle.indexOf(phaseIndex);
    _timer?.cancel();
    setState(() {
      _playing = false;
      _step = idx >= 0 ? idx : 0;
    });
  }

  void _zoom(String path, String label) => _zoomVisual(context, path, label);

  Widget _legend(Color color, String label, List<String> names) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$label: ', style: FitText.label12),
                TextSpan(
                  text: names.map(friendlyMuscleLabel).join(', '),
                  style: FitText.body14,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<Set<String>>(
    future: _assets,
    builder: (context, snap) {
      final images = musclePhaseImages(widget.motion, snap.data ?? const {});
      if (images.isEmpty) return const SizedBox.shrink();
      final count = images.length;
      _phaseCount = count;
      if (count > 1 && !_loopInit) {
        _loopInit = true;
        _playing = !MediaQuery.disableAnimationsOf(context);
        if (_playing) _startTimer();
      }
      final cycle = phaseCycle(count);
      final phaseIndex = count > 1 ? cycle[_step % cycle.length] : 0;
      final (label, path) = images[phaseIndex.clamp(0, count - 1)];
      final caption = label.isEmpty ? 'Cơ hoạt động' : label;
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: FitCard(
          key: const ValueKey('muscle-visual'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cơ bắp khi tập', style: FitText.section15),
              if (count == 1 && label.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(label, style: FitText.caption13),
              ],
              const SizedBox(height: 12),
              Semantics(
                button: true,
                label: '$caption, chạm để phóng to',
                child: GestureDetector(
                  onTap: () => _zoom(path, caption),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(FitRadius.control),
                    child: ColoredBox(
                      color: const Color(0xFF141518),
                      child: SizedBox(
                        width: double.infinity,
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Stack(
                            children: [
                              // A new phase melts in over the old one, so the working
                              // muscles light up slowly.
                              Positioned.fill(
                                child: AnimatedSwitcher(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 450),
                                  switchInCurve: Curves.easeInOut,
                                  // Full strength until the new one covers it.
                                  switchOutCurve: const Threshold(0),
                                  layoutBuilder: (current, previous) => Stack(
                                    fit: StackFit.expand,
                                    children: [...previous, ?current],
                                  ),
                                  child: KeyedSubtree(
                                    key: ValueKey(path),
                                    child: Image.asset(
                                      path,
                                      key: const ValueKey('muscle-phase-image'),
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                      excludeFromSemantics: true,
                                      errorBuilder: (_, _, _) =>
                                          const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                              ),
                              if (count > 1)
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: const Color(0xB3000000),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      child: Text(
                                        '${_playing ? 'Đang phát' : 'Đang dừng'} · $caption',
                                        style: FitText.label12.copyWith(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (count > 1)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: IconButton(
                                    tooltip: _playing ? 'Tạm dừng' : 'Phát lại',
                                    onPressed: () => _togglePlay(count),
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 44,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: const Color(0xB3000000),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(44, 44),
                                    ),
                                    icon: Icon(
                                      _playing
                                          ? LucideIcons300.pause
                                          : LucideIcons300.play,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              const Positioned(
                                right: 8,
                                bottom: 8,
                                child: Icon(
                                  LucideIcons300.maximize2,
                                  size: 18,
                                  color: Colors.white70,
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
              if (count > 1) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: FitColors.raised,
                    borderRadius: BorderRadius.circular(FitRadius.button),
                    border: Border.all(color: FitColors.line),
                  ),
                  child: Row(
                    children: [
                      for (final (i, p) in images.indexed) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: phaseIndex == i,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                FitRadius.control,
                              ),
                              onTap: () => _pickPhase(i, count),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                ),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: phaseIndex == i
                                      ? FitColors.card
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    FitRadius.control,
                                  ),
                                  border: phaseIndex == i
                                      ? Border.all(color: FitColors.line)
                                      : null,
                                ),
                                child: Text(
                                  p.$1,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: FitText.caption13.copyWith(
                                    color: phaseIndex == i
                                        ? FitColors.accent
                                        : FitColors.t2,
                                    fontWeight: phaseIndex == i
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (widget.primary.isNotEmpty)
                _legend(_primaryGlow, 'Cơ chính', widget.primary),
              if (widget.secondary.isNotEmpty)
                _legend(_secondaryGlow, 'Cơ phụ', widget.secondary),
            ],
          ),
        ),
      );
    },
  );
}

/// Muscle group, kind of movement and equipment, above the muscle render.
Widget exerciseMetaPills(String muscleGroup, String motion, String equipment) =>
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (i, text) in [
          muscleGroup,
          exerciseKind(motion),
          equipment,
        ].indexed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: i == 0 ? FitColors.accentSoft : FitColors.raised,
              borderRadius: BorderRadius.circular(FitRadius.pill),
            ),
            child: Text(
              text,
              style: FitText.label12.copyWith(
                color: i == 0 ? FitColors.accent : FitColors.t2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );

/// The guide as 3 clean sub-tabs under the untouched 2-phase muscle render:
/// 0: Hướng dẫn (Cách thực hiện, Hít thở, Sets & Reps)
/// 1: Lỗi & Mẹo (Lỗi thường gặp, Mẹo & Bài thay thế, Lưu ý an toàn)
/// 2: Giải phẫu (Cơ tham gia + Nguồn tham khảo, provided by parent via [anatomySection])
class ExerciseInfographicSection extends StatefulWidget {
  const ExerciseInfographicSection({
    super.key,
    required this.guide,
    required this.muscleGroup,
    required this.equipmentLabel,
    this.goalRules = const [],
    this.aiAction,
    this.anatomySection,
    this.knownExerciseNames = const {},
    this.onOpenAlternative,
  });

  final ExerciseGuide guide;

  /// Rows of the sets/reps table, from the API (MUC_TIEU_TAP); the table is hidden when empty.
  final List<GoalRule> goalRules;
  final String muscleGroup;

  /// Short catalog label for the equipment badge ("Tạ đòn").
  final String equipmentLabel;

  /// Optional compact AI form-check button placed right below the muscle render.
  final Widget? aiAction;

  /// Anatomy muscles + references shown in the "Giải phẫu" sub-tab.
  final Widget? anatomySection;

  /// Catalog exercise names that can be opened directly via [onOpenAlternative].
  final Set<String> knownExerciseNames;
  final ValueChanged<String>? onOpenAlternative;

  @override
  State<ExerciseInfographicSection> createState() =>
      _ExerciseInfographicSectionState();
}

class _ExerciseInfographicSectionState
    extends State<ExerciseInfographicSection> {
  int _tab = 0;

  Widget _alternativeChip(String name) {
    final canOpen =
        widget.onOpenAlternative != null &&
        widget.knownExerciseNames.contains(name);
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: canOpen ? FitColors.accentSoft : FitColors.raised,
        borderRadius: BorderRadius.circular(FitRadius.pill),
        border: canOpen
            ? Border.all(color: FitColors.accent.withValues(alpha: 0.35))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            style: FitText.label12.copyWith(
              color: canOpen ? FitColors.accent : FitColors.t2,
              fontWeight: canOpen ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (canOpen) ...[
            const SizedBox(width: 4),
            const Icon(
              LucideIcons300.chevronRight,
              size: 13,
              color: FitColors.accent,
            ),
          ],
        ],
      ),
    );
    if (!canOpen) return child;
    return Semantics(
      button: true,
      label: 'Mở bài thay thế $name',
      excludeSemantics: true,
      onTap: () => widget.onOpenAlternative!(name),
      child: InkWell(
        key: ValueKey('alt-$name'),
        borderRadius: BorderRadius.circular(FitRadius.pill),
        onTap: () => widget.onOpenAlternative!(name),
        child: child,
      ),
    );
  }

  static Widget _number(int n) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: FitColors.accent,
      shape: BoxShape.circle,
    ),
    child: Text(
      '$n',
      style: FitText.label12.copyWith(
        color: FitColors.onAccent,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  static Widget _iconLine(
    IconData icon,
    Color color,
    String label,
    String text,
  ) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: color, semanticLabel: label),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: FitText.body14.copyWith(color: FitColors.t1),
          ),
        ),
      ],
    ),
  );

  static Widget _phaseBlock(String title, List<GuideItem> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: FitText.caption13.copyWith(
          color: FitColors.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
      for (final (i, x) in items.indexed)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _number(i + 1),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  x.text,
                  style: FitText.body14.copyWith(color: FitColors.t1),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  static Widget _repTable(List<GoalRule> rules) {
    Widget cell(String t, {bool head = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Text(
        t,
        style: head
            ? FitText.label12.copyWith(fontWeight: FontWeight.w600)
            : FitText.caption13.copyWith(color: FitColors.t1),
      ),
    );
    TableRow row(List<String> c, {bool head = false}) => TableRow(
      decoration: head ? const BoxDecoration(color: FitColors.raised) : null,
      children: [for (final t in c) cell(t, head: head)],
    );
    return FitCard(
      key: const ValueKey('rep-table'),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FitRadius.card),
        child: Table(
          columnWidths: const {0: FlexColumnWidth(1.6)},
          border: const TableBorder(
            horizontalInside: BorderSide(color: FitColors.line),
          ),
          children: [
            row(['Mục tiêu', 'Sets', 'Reps', 'Nghỉ'], head: true),
            for (final x in rules)
              row([
                x.goal,
                '${x.sets}',
                '${x.repsMin}–${x.repsMax}',
                '${x.restSeconds} giây',
              ]),
          ],
        ),
      ),
    );
  }

  Widget _tabBar() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: FitColors.raised,
      borderRadius: BorderRadius.circular(FitRadius.button),
      border: Border.all(color: FitColors.line),
    ),
    child: Row(
      children: [
        _tabPill(0, 'Hướng dẫn', const ValueKey('guide-tab-steps')),
        const SizedBox(width: 4),
        _tabPill(1, 'Lỗi & Mẹo', const ValueKey('guide-tab-tips')),
        const SizedBox(width: 4),
        _tabPill(2, 'Giải phẫu', const ValueKey('guide-tab-anatomy')),
      ],
    ),
  );

  Widget _tabPill(int index, String label, Key key) {
    final selected = _tab == index;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: () => setState(() => _tab = index),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(FitRadius.control),
          onTap: () => setState(() => _tab = index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? FitColors.card : Colors.transparent,
              borderRadius: BorderRadius.circular(FitRadius.control),
              border: selected ? Border.all(color: FitColors.line) : null,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FitText.caption13.copyWith(
                color: selected ? FitColors.accent : FitColors.t2,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final names = {for (final m in guide.muscles) m.key: m.name};
    List<String> named(List<String> keys) => [
      for (final k in keys) names[k] ?? k,
    ];
    final tips = [?guide.force, ...guide.notes];
    final alternatives = exerciseAlternativesByMotion[guide.motion];
    final phaseGroups = <(String, List<GuideItem>)>[
      if (guide.setup.isNotEmpty) ('Chuẩn bị', guide.setup),
      if (guide.steps.isNotEmpty) ('Các bước', guide.steps),
      if (guide.posture.isNotEmpty) ('Tư thế cần giữ', guide.posture),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        exerciseMetaPills(
          widget.muscleGroup,
          guide.motion,
          widget.equipmentLabel,
        ),
        ExerciseMuscleVisual(
          motion: guide.motion,
          primary: named(guide.primary),
          secondary: named(guide.secondary),
        ),
        if (widget.aiAction != null) ...[
          const SizedBox(height: 12),
          widget.aiAction!,
        ],
        const SizedBox(height: 16),
        _tabBar(),
        const SizedBox(height: 14),
        if (_tab == 0) ...[
          if (phaseGroups.isNotEmpty)
            FitCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (idx, group) in phaseGroups.indexed) ...[
                    if (idx > 0) const Divider(height: 22),
                    _phaseBlock(group.$1, group.$2),
                  ],
                ],
              ),
            ),
          if (guide.breathing != null) ...[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey('breathing-card'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FitColors.accentSoft,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      LucideIcons300.wind,
                      size: 16,
                      color: FitColors.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Hít thở: ',
                            style: FitText.caption13.copyWith(
                              color: FitColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(
                            text: guide.breathing!.text,
                            style: FitText.caption13.copyWith(
                              color: FitColors.t1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (widget.goalRules.isNotEmpty) ...[
            const SizedBox(height: 14),
            const FitSectionTitle('Gợi ý Sets & Reps'),
            _repTable(widget.goalRules),
          ],
        ] else if (_tab == 1) ...[
          if (guide.mistakes.isNotEmpty) ...[
            const FitSectionTitle('Lỗi thường gặp'),
            FitCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (idx, m) in guide.mistakes.indexed) ...[
                    if (idx > 0) const Divider(height: 18),
                    _iconLine(
                      LucideIcons300.x,
                      FitColors.negative,
                      'Sai',
                      m.error,
                    ),
                    _iconLine(
                      LucideIcons300.check,
                      FitColors.positive,
                      'Sửa',
                      m.fix,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (tips.isNotEmpty || alternatives != null) ...[
            const FitSectionTitle('Mẹo kỹ thuật'),
            FitCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final x in tips)
                    _iconLine(
                      LucideIcons300.circleCheck,
                      FitColors.positive,
                      'Mẹo',
                      x.text,
                    ),
                  if (alternatives != null)
                    Padding(
                      key: const ValueKey('alternatives'),
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bài thay thế: $alternatives',
                            style: FitText.label12.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final altName
                                  in alternatives
                                      .split(',')
                                      .map((s) => s.trim())
                                      .where((s) => s.isNotEmpty))
                                _alternativeChip(altName),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (guide.safety.isNotEmpty) ...[
            const FitSectionTitle('Lưu ý an toàn'),
            FitCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final x in guide.safety)
                    _iconLine(
                      LucideIcons300.circleAlert,
                      FitColors.warn,
                      'Lưu ý',
                      x.text,
                    ),
                ],
              ),
            ),
          ],
        ] else ...[
          if (widget.anatomySection != null) widget.anatomySection!,
        ],
      ],
    );
  }
}
