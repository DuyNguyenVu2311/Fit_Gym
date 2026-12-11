import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'ai_store.dart';
import 'pose_frame.dart';
import 'pose_source.dart';
import 'pushup_analyzer.dart';
import 'squat_analyzer.dart';
import 'squat_replay_page.dart';

const _trialNote = 'Kết quả thử nghiệm, chỉ để tham khảo.';

bool _isPushup(String exerciseName) => exerciseName == 'Push-up';

/// The rules of the exercise's check: Push-up has its own, everything else is a squat.
Future<SquatConfig> loadFormConfig(String exerciseName) async =>
    SquatConfig.fromJson(
      jsonDecode(
        await rootBundle.loadString(
          _isPushup(exerciseName)
              ? 'assets/ai/pushup_rules.json'
              : 'assets/ai/squat_rules.json',
        ),
      ) as Map<String, dynamic>,
    );

FormAnalyzer analyzerFor(String exerciseName, SquatConfig config) =>
    _isPushup(exerciseName) ? PushupAnalyzer(config) : SquatAnalyzer(config);

/// A finished live run and the inference rate it ran at.
class LiveRun {
  const LiveRun(this.analysis, this.fps);
  final SquatAnalysis analysis;
  final double fps;
}

/// Consent → live count → result. Returns the counted reps once saved.
Future<int?> openSquatCheck(
  BuildContext context, {
  required ApiClient api,
  // Null when opened from the library: a practice run kept on this device only.
  int? sessionId,
  required int exerciseId,
  required String exerciseName,
  PoseSource? source,
  AiLocalStore store = const DeviceAiStore(),
  SquatConfig? config,
}) async {
  final nav = Navigator.of(context);
  if (!await store.hasConsent()) {
    final ok = await nav.push<bool>(
      MaterialPageRoute(builder: (_) => const AiConsentPage()),
    );
    if (ok != true) return null;
    await store.saveConsent();
  }
  final rules = config ?? await loadFormConfig(exerciseName);
  final run = await nav.push<LiveRun>(
    MaterialPageRoute(
      builder: (_) => SquatLivePage(
        source: source ?? WebcamPoseSource(),
        config: rules,
        exerciseName: exerciseName,
      ),
    ),
  );
  if (run == null) return null;
  return nav.push<int>(
    MaterialPageRoute(
      builder: (_) => SquatResultPage(
        run: run,
        exerciseName: exerciseName,
        saveLabel: sessionId == null ? 'Lưu trên máy' : 'Lưu vào buổi tập',
        onClear: store.clear,
        onSave: (manual) async {
          final a = run.analysis;
          if (sessionId != null) {
            await api.saveAnalysis(
              sessionId,
              exerciseId: exerciseId,
              reps: a.reps.length,
              confidence: a.confidence,
              note: a.note,
              modelVersion: 'mediapipe-pose-lite + ${rules.version}',
            );
          }
          await store.saveRun(a);
          await store.appendEval(
            exerciseName,
            evalHeader(rules),
            evalRow(exerciseName, a, manual, run.fps, rules),
          );
        },
      ),
    ),
  );
}

/// Columns of the accuracy table read by tools/ai_eval/cham_diem.py: one per rule code.
String evalHeader(SquatConfig config) => [
  'thoiDiem',
  'exercise',
  'soLanApp',
  'soLanDemTay',
  for (final rule in config.rules) rule.code,
  'doTinCay',
  'fps',
  'may',
].join(',');

/// One CSV line for the accuracy table (see [evalHeader]).
String evalRow(
  String exerciseName,
  SquatAnalysis a,
  int? manual,
  double fps,
  SquatConfig config,
) => [
  DateTime.now().toIso8601String(),
  exerciseName,
  a.reps.length,
  manual ?? '',
  for (final rule in config.rules)
    a.allFaults.where((f) => f.code == rule.code).firstOrNull?.reps.length ?? 0,
  a.confidence.toStringAsFixed(3),
  fps.toStringAsFixed(1),
  kIsWeb ? 'web' : Platform.localHostname,
].join(',');

class AiConsentPage extends StatelessWidget {
  const AiConsentPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Kiểm tra tư thế'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Text('Cho phép dùng camera', style: FitText.title28),
                const SizedBox(height: 8),
                Text(_trialNote, style: FitText.body14),
                const SizedBox(height: 20),
                for (final (icon, text) in const [
                  (
                    LucideIcons300.camera,
                    'Camera chỉ bật khi bạn bấm bắt đầu và tắt khi rời màn hình.',
                  ),
                  (
                    LucideIcons300.scanLine,
                    'Không lưu hình hay video. App chỉ giữ tọa độ các khớp trên máy này.',
                  ),
                  (
                    LucideIcons300.trash2,
                    'Bạn xóa được dữ liệu khớp và thu hồi đồng ý ở màn kết quả.',
                  ),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 20, color: FitColors.accent),
                        const SizedBox(width: 12),
                        Expanded(child: Text(text, style: FitText.body15)),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                const FitSectionTitle('Cách đặt máy'),
                FitCard(
                  child: Text(
                    'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, '
                    'thấy cả người từ đầu đến bàn chân, đủ sáng.',
                    style: FitText.body14,
                  ),
                ),
                const SizedBox(height: 24),
                FitButton(
                  label: 'Cho phép và bắt đầu',
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 8),
                FitButton(
                  label: 'Để sau',
                  kind: FitButtonKind.ghost,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class SquatLivePage extends StatefulWidget {
  const SquatLivePage({
    super.key,
    required this.source,
    required this.config,
    this.exerciseName = 'Squat',
  });

  final PoseSource source;
  final SquatConfig config;
  final String exerciseName;

  @override
  State<SquatLivePage> createState() => _SquatLivePageState();
}

class _SquatLivePageState extends State<SquatLivePage> {
  late final FormAnalyzer _analyzer = analyzerFor(
    widget.exerciseName,
    widget.config,
  );
  StreamSubscription<PoseFrame>? _sub;
  PoseFrame? _last;
  String? _error;
  bool _running = false, _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    setState(() => _error = null);
    _sub = widget.source.frames.listen(
      (frame) {
        if (!mounted) return;
        setState(() {
          _analyzer.add(frame);
          _last = frame;
        });
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = 'Phân tích khung hình lỗi: $e');
      },
    );
    try {
      await widget.source.start();
      if (mounted) setState(() => _running = true);
    } catch (e) {
      await _sub?.cancel();
      if (mounted) {
        setState(() => _error = e is StateError ? e.message : '$e');
      }
    }
  }

  Future<void> _finish() async {
    _done = true;
    final fps = widget.source.fps;
    unawaited(_sub?.cancel());
    await widget.source.stop();
    if (mounted) Navigator.pop(context, LiveRun(_analyzer.finish(), fps));
  }

  @override
  void dispose() {
    if (!_done) {
      unawaited(widget.source.stop());
      unawaited(_sub?.cancel());
    }
    super.dispose();
  }

  String get _status => switch (_analyzer.status) {
    SquatStatus.waiting =>
      'Nghiêng người so với camera, lùi ra xa để thấy toàn thân',
    SquatStatus.notVisible => 'Chưa thấy toàn thân, hãy lùi ra xa',
    SquatStatus.tracking => 'Đang theo dõi',
  };

  @override
  Widget build(BuildContext context) {
    final preview = widget.source.preview();
    final result = _analyzer.finish();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FitBackHeader('Kiểm tra ${widget.exerciseName}'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Text(_trialNote, style: FitText.caption13),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(FitRadius.card),
                    child: AspectRatio(
                      aspectRatio: widget.source.aspectRatio,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          preview ?? const ColoredBox(color: FitColors.t1),
                          CustomPaint(
                            painter: _LivePainter(
                              _last,
                              widget.source.aspectRatio,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    FitEmptyState(
                      icon: LucideIcons300.circleAlert,
                      message: _error!,
                      onAction: _start,
                    )
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${_analyzer.repCount}',
                          key: const ValueKey('rep-count'),
                          style: FitText.number(56, color: FitColors.accent),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text('lần', style: FitText.body15),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tin cậy ${result.confidence.toStringAsFixed(2).replaceAll('.', ',')} · '
                            '${widget.source.fps.toStringAsFixed(0)} FPS',
                            textAlign: TextAlign.end,
                            style: FitText.caption13,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _running ? _status : 'Đang mở camera…',
                      style: FitText.body14,
                    ),
                  ],
                  const SizedBox(height: 20),
                  FitButton(
                    label: 'Dừng và xem kết quả',
                    kind: FitButtonKind.dark,
                    onPressed: _running ? _finish : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LivePainter extends CustomPainter {
  _LivePainter(this.frame, this.aspect);
  final PoseFrame? frame;
  final double aspect;

  @override
  void paint(Canvas canvas, Size size) {
    final joints = frame?.joints ?? const <Joint>[];
    if (joints.length != 33) return;
    // Webcam preview is mirrored, so the overlay is too.
    Offset at(int i) => Offset(
      (1 - joints[i].x / aspect) * size.width,
      joints[i].y * size.height,
    );
    final bone = Paint()
      ..color = FitColors
          .plateRed // data over the camera image
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in poseBones) {
      canvas.drawLine(at(a), at(b), bone);
    }
  }

  @override
  bool shouldRepaint(covariant _LivePainter old) => old.frame != frame;
}

class SquatResultPage extends StatefulWidget {
  const SquatResultPage({
    super.key,
    required this.run,
    required this.exerciseName,
    required this.onSave,
    required this.onClear,
    this.saveLabel = 'Lưu vào buổi tập',
  });

  final String saveLabel;

  final LiveRun run;
  final String exerciseName;
  final Future<void> Function(int? manualReps) onSave;
  final Future<void> Function() onClear;

  @override
  State<SquatResultPage> createState() => _SquatResultPageState();
}

class _SquatResultPageState extends State<SquatResultPage> {
  final _manual = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave(int.tryParse(_manual.text.trim()));
      if (mounted) Navigator.pop(context, widget.run.analysis.reps.length);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không lưu được kết quả, hãy thử lại');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clear() async {
    await widget.onClear();
    _snack('Đã xóa dữ liệu khớp và đồng ý dùng camera trên máy này');
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.run.analysis;
    final counted = a.reps.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FitBackHeader('Kết quả ${widget.exerciseName}'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  Text(_trialNote, style: FitText.caption13),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$counted lần', style: FitText.number(44)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Độ tin cậy ${a.confidence.toStringAsFixed(2).replaceAll('.', ',')}',
                          textAlign: TextAlign.end,
                          style: FitText.caption13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (counted == 0)
                    Text(
                      'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân rồi thử lại.',
                      style: FitText.body15,
                    ),
                  if (a.faults.isNotEmpty) ...[
                    const FitSectionTitle('Cần sửa'),
                    for (final f in a.faults) ...[
                      _faultCard(f),
                      const SizedBox(height: 10),
                    ],
                  ],
                  if (a.goodNote.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          LucideIcons300.check,
                          size: 18,
                          color: FitColors.positive,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(a.goodNote, style: FitText.body14),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    key: const ValueKey('manual-count'),
                    controller: _manual,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText:
                          'Số lần bạn tự đếm (để đánh giá, không bắt buộc)',
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (a.frames.isNotEmpty)
                    FitButton(
                      label: 'Xem lại bằng mô hình 3D',
                      icon: LucideIcons300.rotate3d,
                      kind: FitButtonKind.dark,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SquatReplayPage(analysis: a),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  FitButton(
                    label: widget.saveLabel,
                    busy: _saving,
                    onPressed: counted == 0 ? null : _save,
                  ),
                  const SizedBox(height: 8),
                  FitButton(
                    label: 'Xóa dữ liệu khớp trên máy',
                    kind: FitButtonKind.ghost,
                    onPressed: _clear,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _faultCard(SquatFault f) => FitCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(f.rule.name, style: FitText.section15),
        const SizedBox(height: 4),
        Text(
          'Đo được ${f.measured} · cần ${f.rule.threshold}',
          style: FitText.caption13,
        ),
        const SizedBox(height: 8),
        Text(f.rule.advice, style: FitText.body14),
        const SizedBox(height: 6),
        Text(
          'Lần ${f.reps.join(', ')}',
          style: FitText.label12.copyWith(color: FitColors.negative),
        ),
      ],
    ),
  );
}
