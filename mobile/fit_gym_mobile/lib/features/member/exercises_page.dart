import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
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
  String? _error;
  bool _loading = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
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
    final rows = _group == null
        ? _rows
        : _rows
              .where((r) => muscleGroupsFor(r.muscleGroup).contains(_group))
              .toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Bài tập', style: FitText.title28),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            decoration: const InputDecoration(
              hintText: 'Tìm bài tập',
              prefixIcon: Icon(
                LucideIcons300.search,
                size: 18,
                color: FitColors.t3,
              ),
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 300), _load);
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip(
                  'Tất cả',
                  _group == null,
                  () => setState(() => _group = null),
                ),
                for (final g in groups)
                  _chip(g.label, _group == g, () => setState(() => _group = g)),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
            const FitEmptyState(
              icon: LucideIcons300.dumbbell,
              message: 'Không tìm thấy bài tập phù hợp',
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

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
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
        borderRadius: BorderRadius.circular(FitRadius.chip),
      ),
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
                color: FitColors.raised,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              alignment: Alignment.center,
              child: BodyFigure(
                fills: highlight(groups, FitColors.plateRed),
                side: preferredSide(groups),
                height: 54,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.name, style: FitText.body15),
                  const SizedBox(height: 2),
                  Text(row.muscleGroup, style: FitText.label12),
                ],
              ),
            ),
            if (row.supportsAi)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  LucideIcons300.scanLine,
                  size: 18,
                  color: FitColors.t3,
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
  });
  final ApiClient apiClient;
  final int id;

  @override
  State<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends State<ExerciseDetailPage> {
  ExerciseDetail? _exercise;
  String? _error;
  bool _loading = true;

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
    final groups = muscleGroupsFor(exercise.muscleGroup);
    final fills = highlight(groups, FitColors.plateRed);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(exercise.name, style: FitText.title28),
        const SizedBox(height: 4),
        Text(exercise.muscleGroup, style: FitText.caption13),
        if (exercise.supportsAi) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: FitColors.raised,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('Hỗ trợ kiểm tra tư thế', style: FitText.label12),
            ),
          ),
        ],
        const SizedBox(height: 16),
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
        const SizedBox(height: 20),
        if (exercise.videoUrl != null)
          FitButton(
            label: 'Sao chép liên kết video',
            icon: LucideIcons300.copy,
            kind: FitButtonKind.dark,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: exercise.videoUrl!));
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã sao chép liên kết video')),
                );
              }
            },
          )
        else
          Text('Chưa có video hướng dẫn', style: FitText.body14),
      ],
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
