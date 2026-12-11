import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/exercise_infographic.dart';
import '../../core/ui/exercise_motions.dart';
import '../../core/ui/figure3d.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../ai/squat_check.dart';
import '../onboarding/onboarding_models.dart';
import 'training_models.dart';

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
  }

  static const _storageId = 'library-filters';

  void _update(VoidCallback change) {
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
    final rows = _rows
        .where(
          (r) =>
              (_group == null ||
                  muscleGroupsFor(r.muscleGroup).contains(_group)) &&
              (_equipment == null || (r.equipment ?? '') == _equipment) &&
              (!_inPlan || (_planIds?.contains(r.id) ?? false)),
        )
        .toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Thư viện', style: FitText.title28),
          const SizedBox(height: 16),
          TextField(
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
              _debounce = Timer(const Duration(milliseconds: 300), _load);
            },
          ),
          const SizedBox(height: 12),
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
                  _chip(g.label, _group == g, () => _update(() => _group = g)),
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
          const SizedBox(height: 12),
          if (_error == null && !(_loading && _rows.isEmpty))
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text('${rows.length} bài', style: FitText.caption13),
                  ),
                ),
                if (_filtered)
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Bỏ lọc'),
                  ),
              ],
            ),
          const SizedBox(height: 4),
          if (_loading && _rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            FitEmptyState(
              icon: LucideIcons300.cloudOff,
              message: _error!,
              actionLabel: 'Thử lại',
              onAction: _load,
            )
          else if (rows.isEmpty)
            FitEmptyState(
              icon: LucideIcons300.dumbbell,
              message: _filtered
                  ? 'Không có bài nào khớp. Thử bỏ bớt bộ lọc hoặc tìm tên khác.'
                  : 'Thư viện chưa có bài tập',
              actionLabel: _filtered ? 'Bỏ lọc' : null,
              onAction: _filtered ? _clearFilters : null,
            )
          else
            FitCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  for (final (i, row) in rows.indexed) ...[
                    if (i > 0) const Divider(),
                    _row(row),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    showCheckmark: false,
    labelStyle: FitText.caption13.copyWith(
      color: selected ? Colors.white : FitColors.t2,
    ),
    selectedColor: FitColors.t1,
    backgroundColor: FitColors.raised,
    side: BorderSide.none,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(FitRadius.pill),
    ),
  );

  Widget _row(ExerciseSummary row) {
    final groups = muscleGroupsFor(row.muscleGroup);
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ExerciseDetailPage(apiClient: widget.apiClient, id: row.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            ExerciseVisualThumb(
              exerciseName: row.name,
              radius: FitRadius.control,
              fallback: Container(
                width: 48,
                height: 60,
                decoration: BoxDecoration(
                  color: FitColors.t1,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                ),
                alignment: Alignment.center,
                // Same dark tile as the home "Buổi hôm nay" card, so the figure reads at thumbnail size.
                child: BodyFigure(
                  fills: highlight(groups, FitColors.plateRed),
                  side: preferredSide(groups),
                  height: 54,
                  base: const Color(0xFF3A3833),
                  empty: const Color(0xFF4A4741),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.name, style: FitText.body15),
                  const SizedBox(height: 2),
                  Text(
                    [
                      row.muscleGroup,
                      row.equipment == null
                          ? 'Tay không'
                          : equipmentLabels[row.equipment] ?? row.equipment!,
                      if (row.timed) 'tính giờ',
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
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: FitColors.raised,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('AI', style: FitText.label12),
                ),
              ),
            const SizedBox(width: 4),
            const Icon(
              LucideIcons300.chevronRight,
              size: 18,
              color: FitColors.t3,
            ),
          ],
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
    this.squatCheck,
  });
  final ApiClient apiClient;
  final int id;

  /// Test seam for the camera flow; returns counted reps or null.
  final Future<int?> Function(BuildContext context)? squatCheck;

  @override
  State<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends State<ExerciseDetailPage> {
  ExerciseDetail? _exercise;
  String? _error;
  bool _loading = true;

  /// Muscle whose origin and insertion the 3D figure labels.
  String? _focus;
  final _figureKey = GlobalKey();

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
      if (mounted) setState(() => _exercise = exercise);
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

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Chi tiết bài tập'),
          Expanded(child: _body()),
        ],
      ),
    ),
  );

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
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
    final motion = guide == null ? null : exerciseMotions[guide.motion];
    final header = [
      Text(exercise.name, style: FitText.title28),
      const SizedBox(height: 4),
      Text(
        guide == null
            ? exercise.muscleGroup
            : '${exercise.muscleGroup} · ${guide.equipment}',
        style: FitText.caption13,
      ),
      if (exercise.supportsAi) ...[
        const SizedBox(height: 12),
        FitButton(
          label: 'Kiểm tra tư thế (tập thử)',
          icon: LucideIcons300.scanLine,
          kind: FitButtonKind.ghost,
          onPressed: () => _practiceCheck(exercise),
        ),
        const SizedBox(height: 4),
        Text(
          'Dùng camera đếm số lần và bắt lỗi. Kết quả chỉ lưu trên máy này.',
          style: FitText.caption13,
        ),
      ],
      const SizedBox(height: 16),
    ];
    if (guide != null && motion != null) {
      // Not a ListView: the figure must stay mounted so tapping a muscle far below can scroll back to it.
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...header,
            ..._guideSections(exercise, guide, motion),
            ..._video(exercise),
            // Sources go last, like a reference list.
            ..._references(guide),
          ],
        ),
      );
    }
    final groups = muscleGroupsFor(exercise.muscleGroup);
    final fills = highlight(groups, FitColors.plateRed);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        ...header,
        FitCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _figure(fills, BodySide.front, 'Mặt trước'),
              _figure(fills, BodySide.back, 'Mặt sau'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const FitSectionTitle('Cách thực hiện'),
        Text(
          exercise.description?.trim().isNotEmpty == true
              ? exercise.description!
              : 'Chưa có hướng dẫn cho bài tập này',
          style: FitText.body15,
        ),
        ..._video(exercise),
      ],
    );
  }

  List<Widget> _video(ExerciseDetail exercise) => [
    const SizedBox(height: 20),
    if (exerciseVideoUrl(exercise) case final url?)
      FitButton(
        label: 'Xem video hướng dẫn',
        icon: LucideIcons300.play,
        kind: FitButtonKind.dark,
        onPressed: () => _openVideo(url),
      )
    else
      Text('Chưa có video hướng dẫn', style: FitText.body14),
  ];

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

  Future<void> _practiceCheck(ExerciseDetail exercise) async {
    final reps =
        await (widget.squatCheck ??
            (context) => openSquatCheck(
              context,
              api: widget.apiClient,
              exerciseId: exercise.id,
              exerciseName: exercise.name,
            ))(context);
    if (reps == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đếm được $reps lần, đã lưu trên máy. Muốn ghi vào lịch tập, hãy kiểm tra trong buổi tập.',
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

  void _pickMuscle(String key) {
    setState(() => _focus = _focus == key ? null : key);
    final target = _figureKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : FitMotion.enter,
        curve: FitMotion.curve,
      );
    }
  }

  List<Widget> _guideSections(
    ExerciseDetail exercise,
    ExerciseGuide guide,
    Motion motion,
  ) {
    final primary = guide.primary.toSet();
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
      // A shipped motion clip replaces the 3D figure; the key keeps muscle taps scrolling to it.
      FutureBuilder<Set<String>>(
        future: exerciseVisualAssets(),
        builder: (context, snap) {
          final clip = motionWebpAsset(guide.motion, snap.data ?? const {});
          return clip != null
              ? ExerciseMotionVisual(key: _figureKey, path: clip)
              : ExerciseFigure3D(
                  key: _figureKey,
                  motion: motion,
                  phases: guide.phases,
                  primary: guide.primary,
                  secondary: guide.secondary,
                  names: {for (final m in guide.muscles) m.key: m.name},
                  marks: [for (final p in guide.posture) p.at ?? ''],
                  focus: _focus,
                );
        },
      ),
      ExerciseInfographicSection(
        guide: guide,
        muscleGroup: exercise.muscleGroup,
        timed: exercise.timed,
      ),
      if (guide.muscles.isNotEmpty) ...[
        const SizedBox(height: 24),
        const FitSectionTitle('Cơ tham gia'),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Chạm vào một cơ để xem nguyên ủy và bám tận trên mô hình.',
            style: FitText.caption13,
          ),
        ),
        for (final m in guide.muscles) _muscleCard(m, primary.contains(m.key)),
      ],
    ];
  }

  /// Front and back body maps: primary groups solid red, secondary pale red.
  Widget _worked(ExerciseGuide guide) {
    Set<MuscleGroup> groups(List<String> keys) => {
      for (final k in keys) ?guideMuscleGroups[k],
    };
    final main = groups(guide.primary);
    final helper = groups(guide.secondary).difference(main);
    final pale = FitColors.plateRed.withValues(alpha: 0.35);
    final fills = {
      ...highlight(helper, pale),
      ...highlight(main, FitColors.plateRed),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _figure(fills, BodySide.front, 'Mặt trước'),
              _figure(fills, BodySide.back, 'Mặt sau'),
            ],
          ),
          const SizedBox(height: 4),
          if (main.isNotEmpty) legend(FitColors.plateRed, 'Cơ chính', main),
          if (helper.isNotEmpty) legend(pale, 'Cơ phụ', helper),
        ],
      ),
    );
  }

  Widget _muscleCard(GuideMuscle m, bool isPrimary) {
    final selected = _focus == m.key;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$label: ', style: FitText.label12),
            TextSpan(text: value, style: FitText.body14),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: FitColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FitRadius.card),
            side: BorderSide(
              color: selected ? FitColors.plateRed : FitColors.line,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('muscle-${m.key}'),
            onTap: () => _pickMuscle(m.key),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(m.name, style: FitText.section15)),
                      FitStatusChip(
                        isPrimary ? 'Cơ chính' : 'Cơ phụ',
                        tone: isPrimary ? FitTone.ok : FitTone.off,
                      ),
                    ],
                  ),
                  if (m.latin.isNotEmpty)
                    Text(
                      m.latin,
                      style: FitText.caption13.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  row('Nguyên ủy', m.origin),
                  row('Bám tận', m.insertion),
                  row('Chức năng', m.action),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _figure(Map<MuscleGroup, Color> fills, BodySide side, String label) =>
      Column(
        children: [
          BodyFigure(fills: fills, side: side, height: 200),
          const SizedBox(height: 6),
          Text(label, style: FitText.label12),
        ],
      );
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
