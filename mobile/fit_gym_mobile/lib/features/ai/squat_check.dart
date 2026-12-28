import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'ai_store.dart';
import 'clip_store.dart';
import 'form_questions.dart';
import 'pose_frame.dart';
import 'pose_source.dart';
import 'pushup_analyzer.dart';
import 'squat_analyzer.dart';
import 'squat_replay_page.dart';
import 'video_analysis.dart';
import 'video_check_page.dart';

const _trialNote = 'Kết quả thử nghiệm, chỉ để tham khảo.';

bool _isPushup(String exerciseName) => exerciseName == 'Push-up';

/// The rules of the exercise's check, from SQL (CAU_HINH_AI_BAI_TAP, DANH_MUC_LOI_AI, BAI_SUA_LOI).
Future<SquatConfig> loadFormConfig(ApiClient api, int exerciseId) async =>
    SquatConfig.fromJson(await api.aiRules(exerciseId));

FormAnalyzer analyzerFor(String exerciseName, SquatConfig config) =>
    _isPushup(exerciseName) ? PushupAnalyzer(config) : SquatAnalyzer(config);

/// A finished live run and the inference rate it ran at.
class LiveRun {
  const LiveRun(this.analysis, this.fps, {this.clipPath});
  final SquatAnalysis analysis;

  /// Null for an uploaded video: no camera ran.
  final double? fps;

  /// The recorded MP4 in the temp folder, until it is saved or thrown away.
  final String? clipPath;
}

/// The member's own video, picked from the device; null when they back out.
Future<String?> pickOwnVideo() async =>
    (await ImagePicker().pickVideo(source: ImageSource.gallery))?.path;

/// Consent → live count, or an own video with [upload] → result. Returns the counted reps once saved.
Future<int?> openSquatCheck(
  BuildContext context, {
  required ApiClient api,
  // Null when opened from the library: a practice run, saved for the member without a session.
  int? sessionId,
  required int exerciseId,
  required String exerciseName,
  PoseSource? source,
  AiLocalStore store = const DeviceAiStore(),
  SquatConfig? config,
  ClipStore clips = const ClipStore(),
  // Test override: the real one needs the platform's video decoder.
  VideoAnalyzer analyze = analyzeVideo,
  bool upload = false,
  Future<String?> Function() pickVideo = pickOwnVideo,
}) async {
  final nav = Navigator.of(context);
  if (upload &&
      (kIsWeb ||
          defaultTargetPlatform != TargetPlatform.windows &&
              defaultTargetPlatform != TargetPlatform.android)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Phân tích video hiện chỉ chạy trên Windows và Android'),
      ),
    );
    return null;
  }
  final rules = config ?? await loadFormConfig(api, exerciseId);
  if (!await store.hasConsent()) {
    final ok = await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => AiConsentPage(
          setupHint: rules.setupHint,
          showSquat: !_isPushup(exerciseName),
        ),
      ),
    );
    if (ok != true) return null;
    await store.saveConsent();
  }
  // A failed clean-up must not stop the check; the next one tries again.
  unawaited(clips.clean().catchError((_) {}));
  final ownVideo = upload ? await pickVideo() : null;
  if (upload && ownVideo == null) return null;
  final live = upload
      ? null
      : await nav.push<LiveRun>(
          MaterialPageRoute(
            builder: (_) => SquatLivePage(
              source: source ?? WebcamPoseSource(),
              config: rules,
              exerciseName: exerciseName,
            ),
          ),
        );
  if (live == null && !upload) return null;
  final clipPath = ownVideo ?? live?.clipPath;
  try {
    final checked = await nav.push<(SquatAnalysis, CheckAnswers)>(
      MaterialPageRoute(
        builder: (_) => VideoCheckPage(
          analyze: (onProgress, cancelled) async {
            if (clipPath == null) return live!.analysis;
            try {
              return await analyze(
                clipPath,
                analyzerFor(exerciseName, rules),
                onProgress: onProgress,
                cancelled: cancelled,
              );
            } catch (_) {
              if (live == null) rethrow;
              // The recording cannot be read back: the live result still stands.
              return live.analysis;
            }
          },
        ),
      ),
    );
    if (checked == null) return null;
    final (analysis, answers) = checked;
    final run = LiveRun(analysis, live?.fps, clipPath: clipPath);
    return await nav.push<int>(
      MaterialPageRoute(
        builder: (_) => SquatResultPage(
          run: run,
          exerciseName: exerciseName,
          retryHint: rules.retryHint,
          pain: answers.pain,
          saveLabel: sessionId == null ? 'Lưu kết quả' : 'Lưu vào buổi tập',
          onClear: store.clear,
          onAddFix: (code, id) => api.addCorrective(code, id),
          onSave: (manual) async {
            final a = run.analysis;
            // The accuracy data (hand count, fault counts, FPS, device) goes to SQL with the analysis.
            final id = await api.saveAnalysis(
              sessionId,
              exerciseId: exerciseId,
              reps: a.reps.length,
              confidence: a.confidence,
              note: a.note,
              modelVersion: 'mediapipe-pose-lite + ${rules.version}',
              manualReps: manual,
              fps: run.fps,
              device: upload
                  ? 'Video tải lên'
                  : kIsWeb
                  ? 'web'
                  : Platform.operatingSystem,
              faults: faultCounts(a, rules),
              repDetails: repDetails(a),
              painArea: answers.pain,
              tiredArea: answers.tired,
            );
            if (clipPath == null || id == null) return true;
            try {
              await clips.save(clipPath, id);
              return true;
            } catch (_) {
              return false;
            }
          },
        ),
      ),
    );
  } finally {
    // Saved clips were copied into the store, so the recording goes. The member's own video never does.
    if (live?.clipPath case final recording?) await deleteQuietly(recording);
  }
}

typedef VideoAnalyzer = Future<SquatAnalysis> Function(
  String path,
  FormAnalyzer analyzer, {
  void Function(double progress)? onProgress,
  bool Function()? cancelled,
});

/// The counted reps as CHI_TIET_LAN_TAP_AI rows; empty for a check without knee angles.
List<Map<String, Object?>> repDetails(SquatAnalysis a) {
  double round(double v, int digits) => double.parse(v.toStringAsFixed(digits));
  return [
    for (final r in a.reps)
      if (r.values['minKneeDeg'] case final knee?)
        {
          'index': r.index,
          'kneeDeg': round(knee, 1),
          'torsoDeg': switch (r.values['torsoAtBottomDeg']) {
            final v? => round(v, 1),
            null => null,
          },
          'heelRise': switch (r.values['heelRiseRatio']) {
            final v? => round(v, 4),
            null => null,
          },
          'shinDeg': switch (r.values['shinLeanDeg']) {
            final v? => round(v, 1),
            null => null,
          },
          'descentSeconds': switch (r.metric('descentSeconds')) {
            final v? => round(v, 2),
            null => null,
          },
          'passed': a.repPassed(r.index),
          // Losing depth over the set belongs to the set, not to its last rep.
          'faults': [
            for (final f in [
              ...a.faultsForRep(r.index),
              ...a.hintsForRep(r.index),
            ])
              if (f.rule.perRep) f.code,
          ],
        },
  ];
}

/// Reps each rule of [config] flagged in [a], in rule order; 0 when the rule never fired.
/// Stored as CHI_TIET_LOI_AI rows, one per rule.
List<({String code, int count})> faultCounts(
  SquatAnalysis a,
  SquatConfig config,
) => [
  for (final rule in config.rules)
    (
      code: rule.code,
      count:
          a.allFaults
              .where((f) => f.code == rule.code)
              .firstOrNull
              ?.reps
              .length ??
          0,
    ),
];

class AiConsentPage extends StatelessWidget {
  const AiConsentPage({
    super.key,
    this.setupHint = defaultSetupHint,
    this.showSquat = true,
  });

  /// Where to put the phone for the exercise being checked.
  final String setupHint;

  /// The drawing is a Squat, so other exercises go without it.
  final bool showSquat;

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
                const SizedBox(height: 16),
                if (showSquat) ...[
                  const FitArt(poseScene, seconds: 1.9),
                  const SizedBox(height: 16),
                ],
                for (final (icon, text) in const [
                  (
                    LucideIcons300.camera,
                    'Camera chỉ bật khi bạn bấm bắt đầu và tắt khi rời màn hình.',
                  ),
                  (
                    LucideIcons300.scanLine,
                    'Clip chỉ xử lý trên máy này, không gửi lên máy chủ. Số lần, góc đo, lỗi và câu trả lời của bạn được lưu vào tài khoản.',
                  ),
                  (
                    LucideIcons300.clock,
                    'Lưu kết quả thì clip được giữ trong app 14 ngày rồi tự xóa, không lưu thì xóa ngay. Video gốc bạn tải lên không bị xóa.',
                  ),
                  (
                    LucideIcons300.trash2,
                    'Bạn thu hồi đồng ý ở màn kết quả; đăng xuất cũng xóa đồng ý này. Clip đã lưu chỉ hiện khi bạn đăng nhập lại.',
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
                FitCard(child: Text(setupHint, style: FitText.body14)),
              ],
            ),
          ),
          // Pinned, so it is on screen without scrolling.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(
              children: [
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
    this.countdownSeconds = 3,
  });

  final PoseSource source;
  final SquatConfig config;
  final String exerciseName;

  /// Seconds to get into position before reps are counted; skipped under reduced motion.
  final int countdownSeconds;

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
  int _countdown = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _startCountdown() {
    _tick?.cancel();
    _countdown = MediaQuery.disableAnimationsOf(context)
        ? 0
        : widget.countdownSeconds;
    if (_countdown <= 0) {
      unawaited(widget.source.startRecording());
      return;
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _countdown--);
      if (_countdown > 0) return;
      t.cancel();
      unawaited(widget.source.startRecording());
    });
  }

  Future<void> _start() async {
    setState(() => _error = null);
    _sub = widget.source.frames.listen(
      (frame) {
        if (!mounted) return;
        setState(() {
          // The skeleton follows the camera during the countdown; reps start after it.
          if (_countdown <= 0) _analyzer.add(frame);
          _last = frame;
        });
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = 'Phân tích khung hình lỗi: $e');
      },
    );
    try {
      await widget.source.start();
      if (mounted) {
        setState(() {
          _running = true;
          _startCountdown();
        });
      }
    } catch (e) {
      await _sub?.cancel();
      if (mounted) {
        setState(() => _error = e is StateError ? e.message : '$e');
      }
    }
  }

  Future<void> _finish() async {
    if (_done) return;
    _done = true;
    final fps = widget.source.fps;
    final clipPath = await widget.source.stopRecording();
    final clips = widget.source.takeRecordedFrames();
    // Unmount CameraPreview before disposing CameraController to prevent Disposed CameraController exception.
    if (mounted) setState(() => _running = false);
    unawaited(_sub?.cancel());
    await widget.source.stop();
    if (mounted) {
      Navigator.pop(
        context,
        LiveRun(
          _analyzer.finish().withRecordedFrames(clips),
          fps,
          clipPath: clipPath,
        ),
      );
    } else if (clipPath != null) {
      await deleteQuietly(clipPath);
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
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
    final preview = _done ? null : widget.source.preview();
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
                          if (_analyzer case final SquatAnalyzer squat
                              when _running && _countdown <= 0)
                            Positioned(
                              left: 12,
                              top: 12,
                              child: _LiveHud(
                                squat.telemetry,
                                widget.config.standAboveDeg,
                              ),
                            ),
                          if (_countdown > 0) _Countdown(_countdown),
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

/// Framing light, knee and torso angles and a depth bar over the camera.
class _LiveHud extends StatelessWidget {
  const _LiveHud(this.live, this.standDeg);
  final LiveFormTelemetry live;
  final double standDeg;

  @override
  Widget build(BuildContext context) {
    final knee = live.kneeDeg, torso = live.torsoDeg;
    final white = FitText.label12.copyWith(color: Colors.white);
    final framed = live.fullBodyVisible;
    // 0 standing, 1 at the SQ-DEPTH angle.
    final depth = knee == null
        ? 0.0
        : ((standDeg - knee) / (standDeg - live.depthTargetDeg)).clamp(
            0.0,
            1.0,
          );
    return Container(
      width: 184,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xB3000000),
        borderRadius: BorderRadius.circular(FitRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: framed ? FitColors.plateGreen : FitColors.plateYellow,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  framed ? 'Đủ toàn thân' : 'Lùi lại để thấy toàn thân',
                  style: white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Góc gối: ${knee == null ? '--' : '${knee.round()}°'}',
                style: white,
              ),
              Text(
                'Thân: ${torso == null ? '--' : '${torso.round()}°'}',
                style: white,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: depth,
              minHeight: 4,
              backgroundColor: const Color(0x33FFFFFF),
              color: live.depthReached ? FitColors.plateGreen : Colors.white,
              semanticsLabel: 'Độ sâu',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            live.depthReached
                ? 'Đạt độ sâu'
                : 'Mục tiêu ${live.depthTargetDeg.round()}°',
            style: white.copyWith(
              color: live.depthReached
                  ? FitColors.plateGreen
                  : FitColors.onDarkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown(this.seconds);
  final int seconds;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xB3000000),
    child: Semantics(
      liveRegion: true,
      label: 'Bắt đầu sau $seconds giây',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$seconds', style: FitText.number(96, color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            'Chuẩn bị vào tư thế…',
            style: FitText.body15.copyWith(color: Colors.white),
          ),
        ],
      ),
    ),
  );
}

class SquatResultPage extends StatefulWidget {
  const SquatResultPage({
    super.key,
    required this.run,
    required this.exerciseName,
    required this.onSave,
    required this.onClear,
    this.saveLabel = 'Lưu vào buổi tập',
    this.retryHint = defaultRetryHint,
    this.pain,
    this.onAddFix,
  });

  final String saveLabel;

  /// The member's answer about pain; a painful area hides the extra exercises.
  final String? pain;

  /// Adds a corrective to the member's next session; null hides the button.
  final Future<void> Function(String faultCode, int exerciseId)? onAddFix;

  /// Shown when nothing was counted: how to get in view for this exercise.
  final String retryHint;

  final LiveRun run;
  final String exerciseName;

  /// False when the result was saved but its clip could not be kept.
  final Future<bool> Function(int? manualReps) onSave;
  final Future<void> Function() onClear;

  @override
  State<SquatResultPage> createState() => _SquatResultPageState();
}

class _SquatResultPageState extends State<SquatResultPage> {
  final _manual = TextEditingController();
  bool _saving = false;
  final _added = <int>{};

  Future<void> _addFix(String code, FormFix fix) async {
    try {
      await widget.onAddFix!(code, fix.exerciseId);
      if (mounted) setState(() => _added.add(fix.exerciseId));
      _snack('Đã thêm vào buổi tập tới');
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không thêm được bài, hãy thử lại');
    }
  }

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final kept = await widget.onSave(int.tryParse(_manual.text.trim()));
      if (!kept) _snack('Đã lưu kết quả nhưng không giữ được clip');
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
    _snack('Đã thu hồi đồng ý dùng camera trên máy này');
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
    final painNote = painHint(widget.pain);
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
                          '${a.verdict == FormVerdict.unknown ? '' : 'Đạt ${a.passedReps}/$counted · '}'
                          'Camera nhìn rõ ${(a.confidence * 100).round()}%',
                          textAlign: TextAlign.end,
                          style: FitText.caption13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    a.verdict.label,
                    style: FitText.section15.copyWith(
                      color: switch (a.verdict) {
                        FormVerdict.pass => FitColors.positive,
                        FormVerdict.needsWork => FitColors.warn,
                        FormVerdict.unknown => FitColors.t2,
                      },
                    ),
                  ),
                  if (a.reason.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(a.reason, style: FitText.body15),
                  ],
                  const SizedBox(height: 16),
                  if (painNote != null) ...[
                    FitCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            LucideIcons300.triangleAlert,
                            size: 18,
                            color: FitColors.warn,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bạn báo đau: ${widget.pain!.toLowerCase()}',
                                  style: FitText.section15,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$painNote Lần này ứng dụng không gợi ý thêm bài tập.',
                                  style: FitText.body14,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (counted == 0)
                    Text(widget.retryHint, style: FitText.body15),
                  if (a.faults.isNotEmpty) ...[
                    FitSectionTitle(
                      a.verdict == FormVerdict.needsWork
                          ? 'Cần sửa'
                          : 'Lỗi gặp ở một lần',
                    ),
                    // Two cards are enough to work on; the others are only named.
                    for (final f in a.faults.take(2)) ...[
                      _faultCard(f),
                      const SizedBox(height: 10),
                    ],
                    if (a.faults.length > 2) ...[
                      Text(
                        'Còn gặp: ${a.faults.skip(2).map((f) => f.sentence).join(' ')}',
                        style: FitText.body14,
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  if (a.hints.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const FitSectionTitle('Gợi ý'),
                    FitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gợi ý không tính là lỗi, chỉnh thêm thì tốt hơn.',
                            style: FitText.caption13,
                          ),
                          for (final h in a.hints) ...[
                            const SizedBox(height: 10),
                            Text(h.sentence, style: FitText.section15),
                            const SizedBox(height: 2),
                            Text(h.rule.advice, style: FitText.body14),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (painNote == null &&
                      a.verdict == FormVerdict.needsWork &&
                      a.faults.any((f) => f.rule.fixes.isNotEmpty)) ...[
                    const SizedBox(height: 6),
                    const FitSectionTitle('Kế hoạch cải thiện'),
                    for (final f in a.faults.take(2))
                      for (final fix in f.rule.fixes) ...[
                        // Stacked, not side by side: the button label does not fit beside a long name at 360 px.
                        FitCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(fix.name, style: FitText.section15),
                              Text(
                                '${fix.sets} × ${fix.reps}',
                                style: FitText.caption13,
                              ),
                              if (widget.onAddFix != null)
                                TextButton(
                                  onPressed: _added.contains(fix.exerciseId)
                                      ? null
                                      : () => _addFix(f.code, fix),
                                  child: Text(
                                    _added.contains(fix.exerciseId)
                                        ? 'Đã thêm'
                                        : 'Thêm vào buổi tập tới',
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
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
                  if (counted > 0 && a.view != null) ...[
                    const SizedBox(height: 10),
                    Text(viewLimit(a.view!), style: FitText.caption13),
                  ],
                  // Push-up reps carry elbow angles, not knee angles: no table there.
                  if (a.reps.isNotEmpty &&
                      a.reps.first.values.containsKey('minKneeDeg')) ...[
                    const SizedBox(height: 8),
                    const FitSectionTitle('Chi tiết từng lần'),
                    FitCard(
                      child: _RepTable(
                        a,
                        onTapRep: a.frames.isEmpty
                            ? null
                            : (repIndex) => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => SquatReplayPage(
                                    analysis: a,
                                    initialRepIndex: repIndex,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    key: const ValueKey('manual-count'),
                    controller: _manual,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Số lần bạn tự đếm',
                      helperText: 'Để đánh giá, không bắt buộc',
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (a.frames.isNotEmpty)
                    FitButton(
                      label: a.recordedFrames.isNotEmpty
                          ? 'Xem lại clip & lỗi từng lần'
                          : 'Xem lại động tác từng lần',
                      icon: LucideIcons300.play,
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
                    label: 'Thu hồi đồng ý dùng camera',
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

/// One row per counted squat rep; shows plain Vietnamese fault names and opens that rep's clip on tap.
class _RepTable extends StatelessWidget {
  const _RepTable(this.analysis, {this.onTapRep});
  final SquatAnalysis analysis;
  final ValueChanged<int>? onTapRep;

  /// The faults; without any "Đạt", with what could be better.
  String _result(SquatRep rep) {
    String names(List<SquatFault> found) =>
        found.map((f) => shortFaultLabel(f.rule)).join(', ');
    final faults = analysis.faultsForRep(rep.index);
    if (faults.isNotEmpty) return names(faults);
    final hints = names(analysis.hintsForRep(rep.index)).toLowerCase();
    return hints.isNotEmpty
        ? 'Đạt, $hints'
        : analysis.repNearLimit(rep)
        ? 'Sát ngưỡng'
        : 'Đạt';
  }

  @override
  Widget build(BuildContext context) {
    String deg(double? v) => v == null ? '--' : '${v.round()}°';
    Widget cell(String text, {TextStyle? style, VoidCallback? onTap}) {
      final child = Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text(text, style: style ?? FitText.body14),
      );
      if (onTap == null) return child;
      return Semantics(
        button: true,
        child: InkWell(onTap: onTap, child: child),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onTapRep != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Chạm vào từng lần để xem lại đoạn clip và điểm sai.',
              style: FitText.caption13,
            ),
          ),
        Table(
          columnWidths: const {
            0: FixedColumnWidth(38),
            1: FixedColumnWidth(62),
            2: FixedColumnWidth(52),
            3: FixedColumnWidth(52),
            4: FlexColumnWidth(1.8),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: FitColors.line)),
              ),
              children: [
                for (final head in [
                  'Lần',
                  'Góc gối',
                  'Thân',
                  'Nhịp',
                  'Kết quả',
                ])
                  cell(
                    head,
                    style: FitText.label12.copyWith(color: FitColors.t2),
                  ),
              ],
            ),
            for (final rep in analysis.reps)
              TableRow(
                children: [
                  cell(
                    '${rep.index}',
                    onTap: onTapRep == null ? null : () => onTapRep!(rep.index),
                  ),
                  cell(
                    deg(rep.values['minKneeDeg']),
                    onTap: onTapRep == null ? null : () => onTapRep!(rep.index),
                  ),
                  cell(
                    deg(rep.values['torsoAtBottomDeg']),
                    onTap: onTapRep == null ? null : () => onTapRep!(rep.index),
                  ),
                  cell(
                    rep.pace,
                    onTap: onTapRep == null ? null : () => onTapRep!(rep.index),
                  ),
                  cell(
                    _result(rep),
                    style: FitText.body14.copyWith(
                      color: analysis.faultsForRep(rep.index).isNotEmpty
                          ? FitColors.negative
                          : _result(rep) == 'Đạt'
                          ? FitColors.positive
                          : FitColors.warn,
                    ),
                    onTap: onTapRep == null ? null : () => onTapRep!(rep.index),
                  ),
                ],
              ),
          ],
        ),
        if (analysis.reps.any((r) => !r.descentSeen))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '-- : lúc bắt đầu xuống máy không thấy rõ người nên không chấm nhịp.',
              style: FitText.caption13,
            ),
          ),
      ],
    );
  }
}
