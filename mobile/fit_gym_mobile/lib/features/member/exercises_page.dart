import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart' hide BodyFigure;
import '../../core/ui/body_map_image.dart';
import '../../core/ui/exercise_infographic.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../ai/squat_check.dart';
import '../onboarding/onboarding_models.dart';
import 'training_models.dart';

/// Short label for an equipment code, as the library and the detail badge show it.
String equipmentLabelOf(String? code) =>
    code == null ? 'Tay không' : equipmentLabels[code] ?? code;

class ExercisesPage extends StatefulWidget {
  const ExercisesPage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<ExercisesPage> createState() => _ExercisesPageState();
}

class _ExercisesPageState extends State<ExercisesPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<ExerciseSummary> _rows = const [];
  MuscleGroup? _group;
  // null = all, '' = bodyweight, otherwise an equipment code.
  String? _equipment;
  String? _error;
  bool _loading = true;
  int _request = 0;
  // Exercise ids of the applied plan; null hides the "Trong kế hoạch" chip.
  Set<int>? _planIds;
  bool _inPlan = false;
  Set<String> _pictures = const {};
  Set<int> _wasOnScreen = const {};

  @override
  void initState() {
    super.initState();
    // Tabs are rebuilt on every switch; the route's PageStorage keeps the member's filters.
    final saved = PageStorage.maybeOf(context)
        ?.readState(context, identifier: _storageId);
    if (saved case (String text, MuscleGroup? group, String? tool, bool plan)) {
      _search.text = text;
      _group = group;
      _equipment = tool;
      _inPlan = plan;
    }
    _load();
    _loadPlan();
    exerciseVisualAssets().then((all) => _pictures = all);
  }

  static const _storageId = 'library-filters';

  List<ExerciseSummary> get _matching => [
    for (final r in _rows)
      if ((_group == null || muscleGroupsFor(r.muscleGroup).contains(_group)) &&
          (_equipment == null || (r.equipment ?? '') == _equipment) &&
          (!_inPlan || (_planIds?.contains(r.id) ?? false)))
        r,
  ];

  /// Ids of the rows a phone shows. Only these fold in and out: folding all 27
  /// would squeeze every full-size picture into view at once.
  Set<int> _onScreen() => {for (final r in _matching.take(8)) r.id};

  void _update(VoidCallback change) {
    _wasOnScreen = _onScreen();
    setState(change);
    PageStorage.maybeOf(context)?.writeState(context, (
      _search.text,
      _group,
      _equipment,
      _inPlan,
    ), identifier: _storageId);
  }

  bool get _filtered =>
      _group != null ||
      _equipment != null ||
      _inPlan ||
      _search.text.isNotEmpty;

  void _clearFilters() {
    _debounce?.cancel();
    final hadSearch = _search.text.isNotEmpty;
    _search.clear();
    _update(() {
      _group = null;
      _equipment = null;
      _inPlan = false;
    });
    if (hadSearch) _load();
  }

  Future<void> _loadPlan() async {
    try {
      final plan = await widget.apiClient.loadCurrentPlan();
      if (!mounted) return;
      _update(() {
        _planIds = plan == null ? null : {for (final x in plan.exercises) x.id};
        if (_planIds == null) _inPlan = false;
      });
    } catch (_) {
      // Optional shortcut: without the plan the chip simply stays hidden.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.apiClient.loadExercises(search: _search.text);
      if (mounted && request == _request) {
        setState(() {
          _rows = rows;
          if (_group != null &&
              !rows.any(
                (r) => muscleGroupsFor(r.muscleGroup).contains(_group),
              )) {
            _group = null;
          }
        });
      }
    } on ApiException catch (error) {
      if (mounted && request == _request) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Không tải được bài tập, hãy thử lại');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final present = {for (final r in _rows) ...muscleGroupsFor(r.muscleGroup)};
    final groups = MuscleGroup.values.where(present.contains).toList();
    final tools = [
      for (final code in equipmentLabels.keys)
        if (_rows.any((r) => r.equipment == code)) code,
      if (_rows.any((r) => r.equipment == null)) '',
    ];
    final rows = _matching;
    final listKey = _loading && _rows.isEmpty
        ? 'loading'
        : _error != null
        ? 'error'
        : rows.isEmpty
        ? 'empty'
        : 'list';
    final shown = {for (final r in rows) r.id};
    final folding = {..._wasOnScreen, ..._onScreen()};
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          FitHero(
            title: 'Thư viện',
            subtitle: 'Cách tập, nhóm cơ',
            scene: (_, _, _) {},
            child: (_, t) => _fan(t),
            trailing: _error == null && !(_loading && _rows.isEmpty)
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        '${rows.length} bài',
                        style: FitText.number(20, color: FitColors.volt),
                      ),
                    ),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FitStaggerEntrance(
                  index: 1,
                  child: TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Tìm bài tập',
                      prefixIcon: const Icon(
                        LucideIcons300.search,
                        size: 18,
                        color: FitColors.t3,
                      ),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Xóa tìm kiếm',
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              icon: const Icon(LucideIcons300.x, size: 18),
                              onPressed: () {
                                _debounce?.cancel();
                                _update(_search.clear);
                                _load();
                              },
                            ),
                    ),
                    onChanged: (_) {
                      _update(
                        () {},
                      ); // show or hide the clear button, remember the text
                      _debounce?.cancel();
                      _debounce = Timer(
                        const Duration(milliseconds: 300),
                        _load,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FitStaggerEntrance(
                  index: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        key: const ValueKey('group-chips'),
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 8,
                          children: [
                            if (_planIds?.isNotEmpty ?? false)
                              _chip(
                                'Trong kế hoạch',
                                _inPlan,
                                () => _update(() => _inPlan = !_inPlan),
                              ),
                            _chip(
                              'Mọi nhóm cơ',
                              _group == null,
                              () => _update(() => _group = null),
                            ),
                            for (final g in groups)
                              _chip(
                                g.label,
                                _group == g,
                                () => _update(() => _group = g),
                              ),
                          ],
                        ),
                      ),
                      if (tools.length > 1) ...[
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          key: const ValueKey('tool-chips'),
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            spacing: 8,
                            children: [
                              _chip(
                                'Mọi dụng cụ',
                                _equipment == null,
                                () => _update(() => _equipment = null),
                              ),
                              for (final t in tools)
                                _chip(
                                  t.isEmpty ? 'Tay không' : equipmentLabels[t]!,
                                  _equipment == t,
                                  () => _update(() => _equipment = t),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_filtered &&
                    _error == null &&
                    !(_loading && _rows.isEmpty)) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: FitColors.accent,
                      ),
                      onPressed: _clearFilters,
                      child: const Text('Bỏ lọc'),
                    ),
                  ),
                ] else
                  const SizedBox(height: 12),
                FitStateSwitcher(
                  child: KeyedSubtree(
                    key: ValueKey(listKey),
                    child: _loading && _rows.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : _error != null
                        ? FitEmptyState(
                            icon: LucideIcons300.cloudOff,
                            message: _error!,
                            actionLabel: 'Thử lại',
                            onAction: _load,
                          )
                        : rows.isEmpty
                        ? FitEmptyState(
                            icon: LucideIcons300.dumbbell,
                            message: _filtered
                                ? 'Không có bài nào khớp. Thử bỏ bớt bộ lọc hoặc tìm tên khác.'
                                : 'Thư viện chưa có bài tập',
                            actionLabel: _filtered ? 'Bỏ lọc' : null,
                            onAction: _filtered ? _clearFilters : null,
                          )
                        : FitStaggerEntrance(
                            index: 3,
                            child: FitCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Column(
                                children: [
                                  for (final row in _rows)
                                    _folding(
                                      row,
                                      shown: shown.contains(row.id),
                                      first: row.id == rows.first.id,
                                      moves: folding.contains(row.id),
                                    ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Three exercise pictures fanning out over the band, on its 374×176 board.
  Widget _fan(double t) => Stack(
    children: [
      for (final (i, (motion, right, top, turn)) in const [
        ('squat', 106.0, 32.0, -11.0),
        ('barbellRow', 60.0, 24.0, -1.0),
        ('barbellBenchPress', 14.0, 32.0, 9.0),
      ].indexed)
        Positioned(
          right: right,
          top: top,
          child: Builder(
            builder: (context) {
              final p = artStep(t, 0.2 + i * 0.11, 0.54);
              return Opacity(
                opacity: (p / 0.3).clamp(0, 1),
                child: Transform.translate(
                  offset: Offset((260 - i * 20) * (1 - p), 0),
                  child: Transform.rotate(
                    angle: (28 + (turn - 28) * p) * math.pi / 180,
                    child: Container(
                      width: 90,
                      height: 96,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.asset(
                          'assets/exercise_visuals/${motion}_stretch.png',
                          fit: BoxFit.cover,
                          cacheHeight: 300,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );

  /// A row that no longer matches folds away and the ones below glide up.
  Widget _folding(
    ExerciseSummary row, {
    required bool shown,
    required bool first,
    required bool moves,
  }) {
    final to = shown ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      key: ValueKey(row.id),
      tween: Tween(begin: to, end: to),
      duration: !moves || MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 440),
      curve: ArtCurve.move,
      builder: (context, p, child) => p == 0
          ? const SizedBox(width: double.infinity)
          : ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: p,
                child: Opacity(opacity: p, child: child),
              ),
            ),
      child: Column(
        children: [if (!first) const Divider(height: 1), _row(row)],
      ),
    );
  }

  Widget? _opening(ExerciseSummary row, String motion) {
    final path = primaryVisualAsset(motion, _pictures);
    if (path == null) return null;
    // Fills the page, so it starts at the top like the loaded one.
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row.name, style: FitText.title28),
            const SizedBox(height: 10),
            exerciseMetaPills(
              row.muscleGroup,
              motion,
              equipmentLabelOf(row.equipment),
            ),
            const SizedBox(height: 16),
            FitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cơ bắp khi tập', style: FitText.section15),
                  const SizedBox(height: 12),
                  Hero(
                    tag: 'exercise-picture-${row.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(FitRadius.control),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Image.asset(
                          path,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        HapticFeedback.lightImpact();
      }
      onTap();
    },
    showCheckmark: false,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    labelStyle: FitText.caption13.copyWith(
      color: selected ? FitColors.onAccent : FitColors.t2,
      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
    ),
    selectedColor: FitColors.accent,
    backgroundColor: FitColors.raised,
    side: BorderSide.none,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(FitRadius.pill),
    ),
  );

  Widget _row(ExerciseSummary row) {
    final groups = muscleGroupsFor(row.muscleGroup);
    final motion = exerciseMotionByName[row.name];
    return FitHapticPress(
      enabled: true,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExerciseDetailPage(
            apiClient: widget.apiClient,
            id: row.id,
            opening: motion == null ? null : _opening(row, motion),
          ),
        ),
      ),
      builder: (context, pressed) => AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : FitMotion.press,
        decoration: BoxDecoration(
          color: pressed ? FitColors.bg : Colors.transparent,
          borderRadius: BorderRadius.circular(FitRadius.control),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              HeroMode(
                enabled: !MediaQuery.disableAnimationsOf(context),
                child: Hero(
                  tag: 'exercise-picture-${row.id}',
                  child: ExerciseVisualThumb(
                    exerciseName: row.name,
                    radius: FitRadius.control,
                    fallback: Container(
                      width: 48,
                      height: 60,
                      decoration: BoxDecoration(
                        color: FitColors.raised,
                        borderRadius: BorderRadius.circular(FitRadius.control),
                      ),
                      alignment: Alignment.center,
                      child: BodyMapImage(
                        fills: highlight(groups, musclePrimary),
                        side: preferredSide(groups),
                        height: 54,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.name,
                      style: FitText.body15.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        row.muscleGroup,
                        equipmentLabelOf(row.equipment),
                      ].join(' · '),
                      style: FitText.label12,
                    ),
                  ],
                ),
              ),
              if (row.supportsAi)
                Semantics(
                  label: 'Hỗ trợ kiểm tra tư thế bằng AI',
                  excludeSemantics: true,
                  child: Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: FitColors.accentSoft,
                      borderRadius: BorderRadius.circular(FitRadius.chip),
                    ),
                    child: Text(
                      'AI',
                      style: FitText.label12.copyWith(
                        color: FitColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              const Icon(
                LucideIcons300.chevronRight,
                size: 18,
                color: FitColors.t3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExerciseDetailPage extends StatefulWidget {
  const ExerciseDetailPage({
    super.key,
    required this.apiClient,
    required this.id,
    this.opening,
    this.squatCheck,
  });
  final ApiClient apiClient;
  final int id;

  /// What the list already knows, laid out like the loaded page, so the row's
  /// picture has somewhere to fly to. Null shows a spinner.
  final Widget? opening;

  /// Test seam for the camera flow; returns counted reps or null.
  final Future<int?> Function(BuildContext context)? squatCheck;

  @override
  State<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends State<ExerciseDetailPage> {
  ExerciseDetail? _exercise;
  String? _error;
  bool _loading = true;
  Map<String, int> _exerciseIdsByName = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final exercise = await widget.apiClient.loadExercise(widget.id);
      await _landed();
      Map<String, int> nameMap = _exerciseIdsByName;
      if (nameMap.isEmpty) {
        try {
          final all = await widget.apiClient.loadExercises();
          nameMap = {for (final item in all) item.name: item.id};
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _exercise = exercise;
          _exerciseIdsByName = nameMap;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được bài tập, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Done once the page has slid in and the picture sits in its place.
  Future<void> _landed() async {
    final slide = mounted && widget.opening != null
        ? ModalRoute.of(context)?.animation
        : null;
    if (slide == null || slide.status != AnimationStatus.forward) return;
    final landed = Completer<void>();
    void listen(AnimationStatus status) {
      if (status != AnimationStatus.forward && !landed.isCompleted) {
        landed.complete();
      }
    }

    slide.addStatusListener(listen);
    await landed.future;
    slide.removeStatusListener(listen);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Chi tiết bài tập'),
          Expanded(
            child: FitStateSwitcher(
              child: KeyedSubtree(
                key: ValueKey(
                  _loading
                      ? 'detail-loading'
                      : _error != null || _exercise == null
                      ? 'detail-error'
                      : 'detail-${_exercise!.id}',
                ),
                child: _body(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _body() {
    if (_loading) {
      return widget.opening ?? const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _exercise == null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _error ?? 'Không tìm thấy bài tập',
        actionLabel: 'Thử lại',
        onAction: _load,
      );
    }
    final exercise = _exercise!;
    final guide = exercise.guide;
    final header = [
      FitStaggerEntrance(
        index: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(exercise.name, style: FitText.title28),
            const SizedBox(height: 4),
            Text(
              guide == null
                  ? exercise.muscleGroup
                  : '${exercise.muscleGroup} · ${guide.equipment}',
              style: FitText.caption13,
            ),
          ],
        ),
      ),
      if (exercise.supportsAi) ...[
        const SizedBox(height: 14),
        FitStaggerEntrance(
          index: 1,
          child: FitCard(
            color: FitColors.accentSoft,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _checkButtons(exercise),
                const SizedBox(height: 8),
                Text(
                  'Đếm số lần và bắt lỗi qua camera hoặc video. Clip chỉ nằm trên máy này; số liệu lưu vào tài khoản.',
                  style: FitText.caption13.copyWith(color: FitColors.t1),
                ),
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: 16),
    ];
    if (guide != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(exercise.name, style: FitText.title28),
            const SizedBox(height: 10),
            ..._guideSections(exercise, guide),
            ..._video(exercise),
          ],
        ),
      );
    }
    final groups = muscleGroupsFor(exercise.muscleGroup);
    final fills = highlight(groups, musclePrimary);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        ...header,
        FitStaggerEntrance(index: 2, child: FitCard(child: _figures(fills))),
        const SizedBox(height: 20),
        FitStaggerEntrance(
          index: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FitSectionTitle('Cách thực hiện'),
              Text(
                exercise.description?.trim().isNotEmpty == true
                    ? exercise.description!
                    : 'Chưa có hướng dẫn cho bài tập này',
                style: FitText.body15,
              ),
            ],
          ),
        ),
        ..._video(exercise),
      ],
    );
  }

  List<Widget> _video(ExerciseDetail exercise) {
    final url = exerciseVideoUrl(exercise);
    if (url == null) return const [];
    return [
      const SizedBox(height: 16),
      FitButton(
        label: 'Xem video hướng dẫn',
        icon: LucideIcons300.play,
        kind: FitButtonKind.dark,
        onPressed: () => _openVideo(url),
      ),
    ];
  }

  // Only web links open; anything else, or a device without a browser, falls back to copying.
  Future<void> _openVideo(String url) async {
    final uri = Uri.tryParse(url);
    var opened = false;
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (opened || !mounted) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không mở được video, đã sao chép liên kết'),
        ),
      );
    }
  }

  Widget _checkButtons(ExerciseDetail exercise) => Column(
    children: [
      FitButton(
        label: 'Kiểm tra tư thế (tập thử)',
        icon: LucideIcons300.scanLine,
        kind: FitButtonKind.primary,
        onPressed: () {
          if (!MediaQuery.disableAnimationsOf(context)) {
            HapticFeedback.lightImpact();
          }
          _practiceCheck(exercise);
        },
      ),
      const SizedBox(height: 8),
      FitButton(
        label: 'Tải video có sẵn lên',
        icon: LucideIcons300.upload,
        kind: FitButtonKind.ghost,
        onPressed: () => _practiceCheck(exercise, upload: true),
      ),
    ],
  );

  Future<void> _practiceCheck(
    ExerciseDetail exercise, {
    bool upload = false,
  }) async {
    final reps =
        await (widget.squatCheck ??
            (context) => openSquatCheck(
              context,
              api: widget.apiClient,
              exerciseId: exercise.id,
              exerciseName: exercise.name,
              upload: upload,
            ))(context);
    if (reps == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đếm được $reps lần, đã lưu vào Lịch sử kiểm tra tư thế. Muốn ghi vào lịch tập, hãy kiểm tra trong buổi tập.',
        ),
      ),
    );
  }

  List<Widget> _references(ExerciseGuide guide) => [
    if (guide.refs.isNotEmpty) ...[
      const SizedBox(height: 24),
      // Collapsed by default: the list is long and few members read it.
      FitCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          key: const ValueKey('refs'),
          title: Text(
            'Nguồn tham khảo (${guide.refs.length})',
            style: FitText.section15,
          ),
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e
                in guide.refs.entries.toList()..sort((a, b) => a.key - b.key))
              Padding(
                key: ValueKey('ref-${e.key}'),
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('[${e.key}] ${e.value}', style: FitText.caption13),
              ),
          ],
        ),
      ),
    ],
  ];

  List<Widget> _guideSections(ExerciseDetail exercise, ExerciseGuide guide) {
    final primary = guide.primary.toSet();
    final aiAction = exercise.supportsAi ? _checkButtons(exercise) : null;
    final anatomySection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (guide.muscles.isNotEmpty) ...[
          const FitSectionTitle('Cơ tham gia'),
          FitCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (idx, m) in guide.muscles.indexed) ...[
                  if (idx > 0) const Divider(height: 20),
                  _muscleBlock(m, primary.contains(m.key)),
                ],
              ],
            ),
          ),
        ],
        ..._references(guide),
      ],
    );
    return [
      // The AI render card below already shows the worked muscles; the 2D map is only a fallback.
      FutureBuilder<Set<String>>(
        future: exerciseVisualAssets(),
        builder: (context, snap) =>
            !snap.hasData ||
                primaryVisualAsset(guide.motion, snap.data!) != null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _worked(guide),
              ),
      ),
      ExerciseInfographicSection(
        guide: guide,
        muscleGroup: exercise.muscleGroup,
        equipmentLabel: equipmentLabelOf(exercise.equipment),
        goalRules: exercise.goalRules,
        aiAction: aiAction,
        anatomySection: anatomySection,
        knownExerciseNames: _exerciseIdsByName.keys.toSet(),
        onOpenAlternative: (name) {
          final targetId = _exerciseIdsByName[name];
          if (targetId == null) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ExerciseDetailPage(
                apiClient: widget.apiClient,
                id: targetId,
                squatCheck: widget.squatCheck,
              ),
            ),
          );
        },
      ),
    ];
  }

  /// Front and back body maps: primary groups red, secondary orange, as in the phase images.
  Widget _worked(ExerciseGuide guide) {
    Set<MuscleGroup> groups(List<String> keys) => {
      for (final k in keys) ?guideMuscleGroups[k],
    };
    final main = groups(guide.primary);
    final helper = groups(guide.secondary).difference(main);
    final fills = {
      ...highlight(helper, muscleSecondary),
      ...highlight(main, musclePrimary),
    };
    String names(Set<MuscleGroup> g) => g.map((x) => x.label).join(', ');
    Widget legend(Color color, String label, Set<MuscleGroup> g) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$label: ', style: FitText.label12),
                  TextSpan(text: names(g), style: FitText.body14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return FitCard(
      key: const ValueKey('worked-muscles'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nhóm cơ chịu tác động', style: FitText.section15),
          const SizedBox(height: 12),
          _figures(fills),
          const SizedBox(height: 4),
          if (main.isNotEmpty) legend(musclePrimary, 'Cơ chính', main),
          if (helper.isNotEmpty) legend(muscleSecondary, 'Cơ phụ', helper),
        ],
      ),
    );
  }

  Widget _muscleBlock(GuideMuscle m, bool isPrimary) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: FitText.label12.copyWith(fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: value,
              style: FitText.caption13.copyWith(color: FitColors.t1),
            ),
          ],
        ),
      ),
    );
    return Column(
      key: ValueKey('muscle-${m.key}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                m.name,
                style: FitText.body14.copyWith(
                  color: FitColors.t1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FitStatusChip(
              isPrimary ? 'Cơ chính' : 'Cơ phụ',
              tone: isPrimary ? FitTone.ok : FitTone.off,
            ),
          ],
        ),
        if (m.latin.isNotEmpty)
          Text(
            m.latin,
            style: FitText.label12.copyWith(fontStyle: FontStyle.italic),
          ),
        row('Nguyên ủy', m.origin),
        row('Bám tận', m.insertion),
        row('Chức năng', m.action),
      ],
    );
  }

  /// Both sides of the body; the muscles light up one after another.
  Widget _figures(Map<MuscleGroup, Color> fills) {
    final order = fills.keys.toList(), last = 0.7 + 0.12 * order.length;
    return FitRun(
      to: 1,
      delay: 0.6,
      seconds: last,
      curve: Curves.linear,
      builder: (context, p, _) => Row(
        children: [
          for (final (side, label) in const [
            (BodySide.front, 'Mặt trước'),
            (BodySide.back, 'Mặt sau'),
          ])
            Expanded(
              child: Column(
                children: [
                  BodyMapImage(
                    fills: fills,
                    side: side,
                    height: 200,
                    light: (group) => AlwaysStoppedAnimation(
                      artKeys(
                        ((p * last - 0.12 * order.indexOf(group)) / 0.7).clamp(
                          0,
                          1,
                        ),
                        const [(0, 0), (0.4, 1), (0.7, 0.35), (1, 1)],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(label, style: FitText.label12),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The exercise's own video, else the first YouTube tutorial the guide cites.
String? exerciseVideoUrl(ExerciseDetail e) {
  if (e.videoUrl?.trim().isNotEmpty == true) return e.videoUrl;
  final g = e.guide;
  if (g == null) return null;
  final cited = <int>{
    for (final x in [
      ...g.setup,
      ...g.steps,
      ...g.posture,
      ...g.notes,
      ?g.force,
      ?g.breathing,
    ])
      ...x.src,
    for (final m in g.mistakes) ...m.src,
    for (final m in g.muscles) ...m.src,
  };
  final youtube = RegExp(r'https://(www\.)?(youtube\.com|youtu\.be)/\S+');
  for (final n in cited.toList()..sort()) {
    final hit = youtube.firstMatch(g.refs[n] ?? '');
    if (hit != null) return hit[0];
  }
  return null;
}
