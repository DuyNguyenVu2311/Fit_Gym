import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../workout/workout_models.dart';
import 'clip_store.dart';
import 'squat_analyzer.dart';
import 'squat_check.dart';
import 'squat_replay_page.dart';
import 'video_analysis.dart';
import 'video_check_page.dart';

/// The member's saved Squat checks, in a session or practised from the library, newest first.
class AiHistoryPage extends StatefulWidget {
  const AiHistoryPage({
    super.key,
    required this.apiClient,
    this.clips = const ClipStore(),
    this.analyze = analyzeVideo,
    this.upload,
  });
  final ApiClient apiClient;
  final ClipStore clips;

  /// Test override: the real one needs the platform's video decoder.
  final VideoAnalyzer analyze;

  /// Test override of the upload flow.
  final Future<int?> Function(BuildContext context, int exerciseId)? upload;

  @override
  State<AiHistoryPage> createState() => _AiHistoryPageState();
}

class _AiHistoryPageState extends State<AiHistoryPage> {
  List<AnalysisRecord>? _rows;
  Set<int> _withClip = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final rows = await widget.apiClient.loadAnalyses();
      if (!mounted) return;
      // Older Push-up checks stay in SQL; the app only checks the Squat now.
      setState(
        () => _rows = rows.where((x) => x.exerciseName == 'Squat').toList(),
      );
      final withClip = await _clipIds();
      if (mounted) setState(() => _withClip = withClip);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được lịch sử, hãy thử lại');
      }
    }
  }

  /// The clip folder being unreadable must not hide the results themselves.
  Future<Set<int>> _clipIds() async {
    try {
      await widget.clips.clean();
      return await widget.clips.ids();
    } catch (_) {
      return const {};
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Analyses the kept clip again, then replays it: only the video is kept, not the landmarks.
  Future<void> _replay(AnalysisRecord x) async {
    final nav = Navigator.of(context);
    try {
      final file = await widget.clips.find(x.id);
      if (file == null) return _snack('Clip không còn trên máy');
      final rules = await loadFormConfig(widget.apiClient, x.exerciseId);
      final checked = await nav.push<(SquatAnalysis, CheckAnswers)>(
        MaterialPageRoute(
          builder: (_) => VideoCheckPage(
            ask: false,
            analyze: (onProgress, cancelled) => widget.analyze(
              file.path,
              analyzerFor(x.exerciseName, rules),
              onProgress: onProgress,
              cancelled: cancelled,
            ),
          ),
        ),
      );
      if (checked == null || !mounted) return;
      await nav.push<void>(
        MaterialPageRoute(
          builder: (_) => SquatReplayPage(
            analysis: checked.$1,
            note: x.ruleVersion == null || x.ruleVersion == rules.version
                ? null
                : 'Chấm lại theo ${rules.version}. Kết quả bạn lưu ngày '
                      '${fitDate(x.analyzedAt)} chấm theo ${x.ruleVersion} '
                      'nên có thể khác.',
          ),
        ),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không mở được clip, hãy thử lại');
    }
  }

  Future<void> _upload() async {
    try {
      final squat = (await widget.apiClient.loadExercises(search: 'Squat'))
          .where((x) => x.name == 'Squat')
          .firstOrNull;
      if (!mounted) return;
      if (squat == null) return _snack('Không tìm thấy bài Squat');
      final reps =
          await (widget.upload ??
              (context, id) => openSquatCheck(
                context,
                api: widget.apiClient,
                exerciseId: id,
                exerciseName: 'Squat',
                clips: widget.clips,
                analyze: widget.analyze,
                upload: true,
              ))(context, squat.id);
      if (reps != null && mounted) await _load();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không mở được video, hãy thử lại');
    }
  }

  Widget _uploadButton() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FitButton(
        label: 'Tải video Squat lên',
        icon: LucideIcons300.upload,
        onPressed: _upload,
      ),
      const SizedBox(height: 6),
      Text(
        'Quay ngang hông, một người đứng nghiêng, thấy rõ cả bàn chân, tối đa 2 phút. Cắt bỏ đoạn lấy và cất tạ vì app có thể đếm nhầm. Video chỉ xử lý trên máy này.',
        style: FitText.caption13,
      ),
    ],
  );

  Future<void> _export(AnalysisRecord x) async {
    String two(int n) => '$n'.padLeft(2, '0');
    final t = x.analyzedAt;
    try {
      final path = await widget.clips.export(
        x.id,
        'Squat_${t.year}${two(t.month)}${two(t.day)}_${two(t.hour)}${two(t.minute)}_${x.id}.mp4',
      );
      _snack('Đã tải về: $path');
    } catch (_) {
      _snack('Không tải được clip, hãy thử lại');
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateKey = _error != null && _rows == null
        ? 'error'
        : _rows == null
        ? 'loading'
        : _rows!.isEmpty
        ? 'empty'
        : 'list-${_rows!.length}';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FitBackHeader('Lịch sử kiểm tra tư thế'),
            Expanded(
              child: FitStateSwitcher(
                child: KeyedSubtree(key: ValueKey(stateKey), child: _body()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _passColor(int? passed, int total) => passed == null || total == 0
      ? FitColors.t3
      : passed == total
      ? FitColors.positive
      : FitColors.warn;

  Widget _body() {
    if (_error != null && _rows == null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _error!,
        actionLabel: 'Thử lại',
        onAction: _load,
      );
    }
    final rows = _rows;
    if (rows == null) return const Center(child: CircularProgressIndicator());
    if (rows.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const FitArt(filmScene, seconds: 1.5, stripe: false),
          const SizedBox(height: 14),
          _uploadButton(),
          const FitEmptyState(
            icon: LucideIcons300.scanLine,
            message: 'Chưa có lần kiểm tra nào được lưu. Tải video lên, hoặc bấm "Kiểm tra tư thế" ở bài Squat trong Thư viện.',
          ),
        ],
      );
    }
    final totalReps = rows.fold<int>(0, (sum, x) => sum + x.reps);
    // Older checks have no reps stored one by one, so they are left out of the ring.
    final judged = rows.where((x) => x.passedReps != null);
    final judgedReps = judged.fold<int>(0, (sum, x) => sum + x.reps);
    final passed = judged.isEmpty
        ? null
        : judged.fold<int>(0, (sum, x) => sum + x.passedReps!);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const FitArt(filmScene, seconds: 1.5, stripe: false),
          const SizedBox(height: 14),
          FitStaggerEntrance(
            index: 0,
            child: FitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _passRing(passed, judgedReps, 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '${rows.length}',
                                      style: FitText.number(28),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text('Lần kiểm tra', style: FitText.label12),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '$totalReps',
                                      style: FitText.number(
                                        28,
                                        color: FitColors.accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text('Tổng Reps', style: FitText.label12),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kết quả thử nghiệm, chỉ để tham khảo. Clip chỉ có ở lần lưu trên máy này trong ${ClipStore.keepFor.inDays} ngày gần nhất.',
                    style: FitText.caption13,
                  ),
                  if (passed != null && judgedReps < totalReps) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Vòng tròn chỉ tính $judgedReps Reps có lưu số đo từng lần.',
                      style: FitText.caption13,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _uploadButton(),
          const SizedBox(height: 14),
          for (final (i, x) in rows.indexed)
            FitStaggerEntrance(
              index: i + 1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _recordCard(x),
              ),
            ),
        ],
      ),
    );
  }

  Widget _passRing(int? passed, int total, double size) {
    final color = _passColor(passed, total);
    return FitProgressRing(
      progress: passed == null || total == 0 ? 0 : passed / total,
      size: size,
      strokeWidth: 6,
      color: color,
      semanticsLabel: passed == null
          ? 'Chưa có chi tiết từng lần'
          : '$passed trên $total lần đạt',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          passed == null ? '--' : '$passed/$total',
          style: FitText.number(16, color: color),
        ),
      ),
    );
  }

  Widget _recordCard(AnalysisRecord x) {
    final pct = (x.confidence.clamp(0.0, 1.0) * 100).round();
    final answers = [
      if (x.painArea case final pain?)
        pain == 'Không đau' ? pain : 'Đau: ${pain.toLowerCase()}',
      if (x.tiredArea case final tired?)
        tired == 'Chưa thấy mỏi' ? tired : 'Mỏi: ${tired.toLowerCase()}',
    ];
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(x.exerciseName, style: FitText.section15)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: FitColors.raised,
                  borderRadius: BorderRadius.circular(FitRadius.chip),
                ),
                child: Text(
                  x.sessionDate == null
                      ? 'Tập thử ${fitDate(x.analyzedAt)}'
                      : 'Buổi ${fitDate(x.sessionDate!)}',
                  style: FitText.label12.copyWith(color: FitColors.t2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _passRing(x.passedReps, x.reps, 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('${x.reps} lần', style: FitText.number(32)),
                    ),
                    const SizedBox(height: 2),
                    Text('Camera nhìn rõ $pct%', style: FitText.caption13),
                    if (answers.isNotEmpty)
                      Text(answers.join(' · '), style: FitText.caption13),
                  ],
                ),
              ),
            ],
          ),
          if (x.note?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: FitColors.bg,
                borderRadius: BorderRadius.circular(FitRadius.control),
                border: Border.all(color: FitColors.line),
              ),
              child: Text(x.note!, style: FitText.body14),
            ),
          ],
          if (_withClip.contains(x.id)) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => _replay(x),
                  icon: const Icon(LucideIcons300.play, size: 18),
                  label: const Text('Xem lại clip'),
                ),
                TextButton.icon(
                  onPressed: () => _export(x),
                  icon: const Icon(LucideIcons300.download, size: 18),
                  label: const Text('Tải về máy'),
                ),
              ],
            ),
            Text(
              'Clip tự xóa ngày ${fitDate(x.analyzedAt.add(ClipStore.keepFor))}',
              style: FitText.caption13,
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text('Không có clip trên máy này', style: FitText.caption13),
          ],
        ],
      ),
    );
  }
}
