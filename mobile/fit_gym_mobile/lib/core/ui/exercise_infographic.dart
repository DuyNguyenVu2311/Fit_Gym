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
const _core = {'plank'};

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

/// Swaps for barbell, machine and cable lifts when the gear is busy; gym names stay in English.
const exerciseAlternativesByMotion = <String, String>{
  'squat': 'Bodyweight Squat, Dumbbell Goblet Squat, Leg Press',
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
};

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
  'Plank': 'plank',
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
                TextSpan(text: names.join(', '), style: FitText.body14),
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
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 360),
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Stack(
                            children: [
                              Positioned.fill(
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
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    // 44 px even where desktop density would shrink it to 32.
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(Size(0, 44)),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      visualDensity: VisualDensity.standard,
                    ),
                    segments: [
                      for (final (i, p) in images.indexed)
                        ButtonSegment(
                          value: i,
                          label: Text(
                            p.$1,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                          ),
                        ),
                    ],
                    selected: {phaseIndex},
                    onSelectionChanged: (s) => _pickPhase(s.first, count),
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

/// The guide as scannable cards: summary badges, muscle render, numbered phases, mistakes,
/// breathing, tips, safety and a set/rep table.
class ExerciseInfographicSection extends StatelessWidget {
  const ExerciseInfographicSection({
    super.key,
    required this.guide,
    required this.muscleGroup,
    required this.equipmentLabel,
    this.timed = false,
  });

  final ExerciseGuide guide;
  final String muscleGroup;

  /// Short catalog label for the equipment badge ("Cáp kéo"); the guide's long text sits under the title.
  final String equipmentLabel;

  /// Held for seconds (Plank): the rep table does not apply.
  final bool timed;

  static Widget _badge(IconData icon, String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: FitColors.card,
        borderRadius: BorderRadius.circular(FitRadius.control),
        border: Border.all(color: FitColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: FitColors.t2),
          const SizedBox(height: 6),
          Text(label, style: FitText.label12),
          Text(value, style: FitText.body14, softWrap: true),
        ],
      ),
    ),
  );

  static Widget _number(int n) => Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: FitColors.t1,
      shape: BoxShape.circle,
    ),
    child: Text(
      '$n',
      style: FitText.label12.copyWith(color: FitColors.onAccent),
    ),
  );

  static Widget _iconLine(
    IconData icon,
    Color color,
    String label,
    String text,
  ) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: color, semanticLabel: label),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: FitText.body15)),
      ],
    ),
  );

  static List<Widget> _phaseCard(String title, List<GuideItem> items) => [
    if (items.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: FitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: FitText.section15),
              for (final (i, x) in items.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _number(i + 1),
                      const SizedBox(width: 12),
                      Expanded(child: Text(x.text, style: FitText.body15)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
  ];

  static Widget _repTable(bool isolation) {
    Widget cell(String t, {bool head = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Text(t, style: head ? FitText.label12 : FitText.body14),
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
            if (isolation) ...[
              row(['Tăng sức mạnh', '3–4', '6–8', '90–120 giây']),
              row(['Tăng cơ', '3–4', '10–15', '60–90 giây']),
              row(['Sức bền cơ', '2–3', '15–20', '30–60 giây']),
            ] else ...[
              row(['Tăng sức mạnh', '3–5', '4–6', '2–3 phút']),
              row(['Tăng cơ', '3–4', '8–12', '60–90 giây']),
              row(['Sức bền cơ', '2–3', '12–20', '30–60 giây']),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final names = {for (final m in guide.muscles) m.key: m.name};
    List<String> named(List<String> keys) => [
      for (final k in keys) names[k] ?? k,
    ];
    final tips = [?guide.force, ...guide.notes];
    final alternatives = exerciseAlternativesByMotion[guide.motion];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _badge(LucideIcons300.target, 'Nhóm cơ chính', muscleGroup),
            const SizedBox(width: 8),
            _badge(
              LucideIcons300.layers,
              'Loại bài',
              exerciseKind(guide.motion),
            ),
            const SizedBox(width: 8),
            _badge(LucideIcons300.dumbbell, 'Dụng cụ', equipmentLabel),
          ],
        ),
        ExerciseMuscleVisual(
          motion: guide.motion,
          primary: named(guide.primary),
          secondary: named(guide.secondary),
        ),
        if (guide.setup.isNotEmpty ||
            guide.steps.isNotEmpty ||
            guide.posture.isNotEmpty) ...[
          const SizedBox(height: 24),
          const FitSectionTitle('Các giai đoạn thực hiện'),
          ..._phaseCard('Chuẩn bị', guide.setup),
          ..._phaseCard('Các bước', guide.steps),
          ..._phaseCard('Tư thế cần giữ', guide.posture),
        ],
        if (guide.mistakes.isNotEmpty) ...[
          const SizedBox(height: 14),
          const FitSectionTitle('Lỗi thường gặp'),
          for (final m in guide.mistakes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                ),
              ),
            ),
        ],
        if (guide.breathing != null) ...[
          const SizedBox(height: 14),
          FitCard(
            key: const ValueKey('breathing-card'),
            color: FitColors.accentSoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons300.wind,
                      size: 18,
                      color: FitColors.t1,
                    ),
                    const SizedBox(width: 8),
                    Text('Hít thở', style: FitText.section15),
                  ],
                ),
                const SizedBox(height: 8),
                Text(guide.breathing!.text, style: FitText.body15),
                if (guide.generalBreathing) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Bài này không có nhịp thở riêng; đây là nguyên tắc thở chung khi tập sức mạnh.',
                    style: FitText.caption13,
                  ),
                ],
              ],
            ),
          ),
        ],
        if (tips.isNotEmpty || alternatives != null) ...[
          const SizedBox(height: 24),
          const FitSectionTitle('Mẹo kỹ thuật'),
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
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      LucideIcons300.repeat,
                      size: 18,
                      color: FitColors.t2,
                      semanticLabel: 'Bài thay thế',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Bài thay thế: ',
                            style: FitText.label12,
                          ),
                          TextSpan(text: alternatives, style: FitText.body15),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (guide.safety.isNotEmpty) ...[
          const SizedBox(height: 24),
          const FitSectionTitle('Lưu ý an toàn'),
          for (final x in guide.safety)
            _iconLine(
              LucideIcons300.circleAlert,
              FitColors.warn,
              'Lưu ý',
              x.text,
            ),
        ],
        if (!timed) ...[
          const SizedBox(height: 24),
          const FitSectionTitle('Gợi ý Sets và Reps'),
          _repTable(exerciseKind(guide.motion) == 'Isolation'),
          const SizedBox(height: 6),
          Text(
            'Mức tham khảo theo mục tiêu tập, chỉnh theo sức của bạn',
            style: FitText.caption13,
          ),
        ],
      ],
    );
  }
}
