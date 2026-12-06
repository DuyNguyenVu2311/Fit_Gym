import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/exercise_motions.dart';
import '../../core/ui/figure3d.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../ai/squat_check.dart';
import '../onboarding/onboarding_models.dart';
import '../workout/workout_models.dart';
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
          // Wrapped, not a clipped scroller, so every label stays readable at large text.
          Wrap(
            key: const ValueKey('group-chips'),
            spacing: 8,
            runSpacing: 8,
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
          if (tools.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(
              key: const ValueKey('tool-chips'),
              spacing: 8,
              runSpacing: 8,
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
            Container(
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
  List<HistoryPoint>? _history;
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

  // History is optional: a failure only hides the section.
  Future<void> _loadHistory() async {
    try {
      final rows = await widget.apiClient.loadExerciseHistory(widget.id);
      if (mounted) setState(() => _history = rows);
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _loadHistory();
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
            ..._guideSections(guide, motion),
            ..._videoAndHistory(exercise),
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
        ..._videoAndHistory(exercise),
      ],
    );
  }

  List<Widget> _videoAndHistory(ExerciseDetail exercise) => [
    const SizedBox(height: 20),
    if (exercise.videoUrl != null)
      FitButton(
        label: 'Xem video hướng dẫn',
        icon: LucideIcons300.play,
        kind: FitButtonKind.dark,
        onPressed: () => _openVideo(exercise.videoUrl!),
      )
    else
      Text('Chưa có video hướng dẫn', style: FitText.body14),
    if (_history != null) ..._historySection(exercise, _history!),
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
      const FitSectionTitle('Nguồn tham khảo'),
      for (final e
          in guide.refs.entries.toList()..sort((a, b) => a.key - b.key))
        Padding(
          key: ValueKey('ref-${e.key}'),
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('[${e.key}] ${e.value}', style: FitText.caption13),
        ),
    ],
  ];

  Widget _number(int n) => Container(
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

  List<Widget> _numbered(String title, List<GuideItem> items) => [
    if (items.isNotEmpty) ...[
      const SizedBox(height: 24),
      FitSectionTitle(title),
      for (final (i, x) in items.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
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
  ];

  List<Widget> _paragraphs(String title, List<GuideItem> items) => [
    if (items.isNotEmpty) ...[
      const SizedBox(height: 24),
      FitSectionTitle(title),
      for (final x in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(x.text, style: FitText.body15),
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

  List<Widget> _guideSections(ExerciseGuide guide, Motion motion) {
    final primary = guide.primary.toSet();
    return [
      _worked(guide),
      const SizedBox(height: 16),
      ExerciseFigure3D(
        key: _figureKey,
        motion: motion,
        phases: guide.phases,
        primary: guide.primary,
        secondary: guide.secondary,
        names: {for (final m in guide.muscles) m.key: m.name},
        marks: [for (final p in guide.posture) p.at ?? ''],
        focus: _focus,
      ),
      ..._numbered('Tư thế cần giữ', guide.posture),
      ..._numbered('Chuẩn bị', guide.setup),
      ..._numbered('Các bước', guide.steps),
      if (guide.force != null) ..._paragraphs('Phát lực', [guide.force!]),
      if (guide.breathing != null) ...[
        ..._paragraphs('Hít thở', [guide.breathing!]),
        if (guide.generalBreathing)
          Text(
            'Bài này không có nhịp thở riêng; đây là nguyên tắc thở chung khi tập sức mạnh.',
            style: FitText.caption13,
          ),
      ],
      if (guide.mistakes.isNotEmpty) ...[
        const SizedBox(height: 24),
        const FitSectionTitle('Lỗi thường gặp'),
        for (final m in guide.mistakes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _mark(LucideIcons300.x, FitColors.negative, 'Sai', m.error),
                  const SizedBox(height: 8),
                  _mark(LucideIcons300.check, FitColors.positive, 'Sửa', m.fix),
                ],
              ),
            ),
          ),
      ],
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
      ..._paragraphs('Ghi chú', guide.notes),
      ..._paragraphs('An toàn', guide.safety),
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

  Widget _mark(IconData icon, Color color, String label, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, size: 18, color: color, semanticLabel: label),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: FitText.body15)),
    ],
  );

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

  List<Widget> _historySection(
    ExerciseDetail exercise,
    List<HistoryPoint> rows,
  ) {
    // One scale for the whole line: kg once any session used weight, so kg and reps never mix.
    final byKg = !exercise.timed && rows.any((x) => (x.bestWeightKg ?? 0) > 0);
    final unit = exercise.timed ? 'giây' : (byKg ? 'kg' : 'lần');
    String best(HistoryPoint x) => exercise.timed
        ? '${x.bestSeconds ?? 0} giây'
        : (x.bestWeightKg ?? 0) > 0
        ? '${fitKg(x.bestWeightKg!)} kg'
        : '${x.bestReps ?? 0} lần';
    double value(HistoryPoint x) => exercise.timed
        ? (x.bestSeconds ?? 0).toDouble()
        : byKg
        ? x.bestWeightKg ?? 0
        : (x.bestReps ?? 0).toDouble();
    return [
      const SizedBox(height: 24),
      const FitSectionTitle('Lịch sử của bạn'),
      if (rows.isEmpty)
        Text('Bạn chưa ghi hiệp nào với bài này', style: FitText.body14)
      else ...[
        if (rows.length >= 2) ...[
          FitCard(child: FitTrendLine([for (final x in rows) value(x)])),
          const SizedBox(height: 4),
          Text('Mức tốt nhất mỗi buổi ($unit)', style: FitText.caption13),
        ],
        const SizedBox(height: 8),
        for (final x in rows.reversed.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '${fitShortDate(x.date)} · ${x.sets} hiệp · tốt nhất ${best(x)}',
              style: FitText.body14,
            ),
          ),
      ],
    ];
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
