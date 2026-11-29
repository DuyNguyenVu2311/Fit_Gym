import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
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
  String? _group;
  String? _error;
  bool _loading = true;
  Map<String, dynamic>? _analysis;
  String? _analysisError;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _loadAnalysis();
  }

  Future<void> _loadAnalysis() async {
    try {
      final result = await widget.apiClient.loadLatestAnalysis();
      if (mounted) setState(() => _analysis = result);
    } catch (_) {
      if (mounted) {
        setState(() => _analysisError = 'Không thể tải kết quả phân tích');
      }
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
          if (_group != null && !rows.any((row) => row.muscleGroup == _group)) {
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
        setState(() => _error = 'Không thể tải bài tập.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _rows.map((row) => row.muscleGroup).toSet().toList()..sort();
    final rows = _group == null
        ? _rows
        : _rows.where((row) => row.muscleGroup == _group).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 59, 20, 32),
        children: [
          Text('Bài tập', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 20),
          TextField(
            controller: _search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: EdgeInsets.zero,
              constraints: BoxConstraints(maxHeight: 22),
              hintText: 'Tìm bài tập',
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 300), _load);
            },
          ),
          if (groups.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 18,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _chip(
                    'Tất cả',
                    _group == null,
                    () => setState(() => _group = null),
                  ),
                  for (final group in groups)
                    _chip(
                      group,
                      _group == group,
                      () => setState(() => _group = group),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            MemberState(
              icon: Icons.cloud_off_outlined,
              message: _error!,
              onRetry: _load,
            )
          else if (rows.isEmpty)
            const MemberState(
              icon: Icons.fitness_center,
              message: 'Không tìm thấy bài tập phù hợp',
            )
          else
            MemberPanel(
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) const Divider(height: 24),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ExerciseDetailPage(
                            apiClient: widget.apiClient,
                            id: rows[i].id,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rows[i].name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  rows[i].muscleGroup,
                                  style: const TextStyle(
                                    color: AppTheme.faint,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (rows[i].supportsAi) const _AiLabel(),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 20),
          const MemberSectionTitle(
            'Ph\u00e2n t\u00edch g\u1ea7n nh\u1ea5t',
            trailing: Text(
              'Th\u1eed nghi\u1ec7m',
              style: TextStyle(color: AppTheme.faint, fontSize: 13),
            ),
          ),
          const SizedBox(height: 14),
          MemberPanel(
            child: _analysis == null
                ? Text(
                    _analysisError ?? 'Chưa có kết quả phân tích',
                    style: const TextStyle(color: AppTheme.muted),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _rows
                                .where((x) => x.id == _analysis!['maBaiTap'])
                                .firstOrNull
                                ?.name ??
                            'Bài tập',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          SizedBox(
                            width: 115,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_analysis!['soLanDemDuoc']}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const Text(
                                  'lần đếm được',
                                  style: TextStyle(
                                    color: AppTheme.faint,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (_analysis!['doTinCay'] as num)
                                      .toStringAsFixed(2)
                                      .replaceAll('.', ','),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const Text(
                                  'độ tin cậy',
                                  style: TextStyle(
                                    color: AppTheme.faint,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _analysis!['nhanXet'] as String? ?? '',
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 15,
                        ),
                      ),
                      const Divider(height: 36),
                      const Text(
                        'Kết quả thử nghiệm, chỉ để tham khảo.',
                        style: TextStyle(color: AppTheme.faint, fontSize: 13),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppTheme.raised : null,
          border: const Border(
            left: BorderSide(color: AppTheme.line),
            right: BorderSide(color: AppTheme.line),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: selected ? AppTheme.ink : AppTheme.muted,
            ),
          ),
        ),
      ),
    ),
  );
}

class _AiLabel extends StatelessWidget {
  const _AiLabel();
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 6, color: AppTheme.accent),
      SizedBox(width: 8),
      Text('Hỗ trợ AI', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
    ],
  );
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
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải chi tiết bài tập.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = _exercise;
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết bài tập')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? MemberState(
              icon: Icons.cloud_off_outlined,
              message: _error!,
              onRetry: _load,
            )
          : exercise == null
          ? const MemberState(
              icon: Icons.fitness_center,
              message: 'Không tìm thấy bài tập',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
              children: [
                Text(
                  exercise.name,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  exercise.muscleGroup,
                  style: const TextStyle(color: AppTheme.accent),
                ),
                const SizedBox(height: 20),
                MemberPanel(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.play_circle_outline,
                        size: 54,
                        color: AppTheme.faint,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        exercise.videoUrl == null
                            ? 'Chưa có video hướng dẫn'
                            : 'Video hướng dẫn',
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                      if (exercise.videoUrl != null) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: exercise.videoUrl!),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đã sao chép liên kết video'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_outlined),
                          label: const Text('Sao chép liên kết video'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const MemberSectionTitle('Cách thực hiện'),
                const SizedBox(height: 12),
                MemberPanel(
                  child: Text(
                    exercise.description?.trim().isNotEmpty == true
                        ? exercise.description!
                        : 'Chưa có hướng dẫn cho bài tập này',
                    style: const TextStyle(height: 1.55),
                  ),
                ),
                if (exercise.supportsAi) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Bài tập hỗ trợ phân tích động tác. Tính năng này sẽ có sau khi hoàn thành phần thử nghiệm.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                ],
              ],
            ),
    );
  }
}
