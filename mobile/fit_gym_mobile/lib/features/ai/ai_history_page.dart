import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../workout/workout_models.dart';

/// AI form checks the member saved into a session, newest first.
class AiHistoryPage extends StatefulWidget {
  const AiHistoryPage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<AiHistoryPage> createState() => _AiHistoryPageState();
}

class _AiHistoryPageState extends State<AiHistoryPage> {
  List<AnalysisRecord>? _rows;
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
      if (mounted) setState(() => _rows = rows);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được lịch sử, hãy thử lại');
      }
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

  Color _confidenceColor(double c) => c >= 0.75
      ? FitColors.positive
      : c >= 0.5
      ? FitColors.warn
      : FitColors.t3;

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
      return const FitEmptyState(
        icon: LucideIcons300.scanLine,
        message:
            'Chưa có lần kiểm tra nào được lưu. Trong buổi tập, bấm "Kiểm tra tư thế" ở bài Squat.',
      );
    }
    final totalReps = rows.fold<int>(0, (sum, x) => sum + x.reps);
    final avgConfidence =
        rows.fold<double>(0, (sum, x) => sum + x.confidence) / rows.length;
    final avgPct = (avgConfidence.clamp(0.0, 1.0) * 100).round();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          FitStaggerEntrance(
            index: 0,
            child: FitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      FitProgressRing(
                        progress: avgConfidence.clamp(0.0, 1.0),
                        size: 56,
                        strokeWidth: 6,
                        color: _confidenceColor(avgConfidence),
                        semanticsLabel:
                            'Độ tin cậy trung bình $avgPct phần trăm',
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$avgPct%',
                            style: FitText.number(
                              16,
                              color: _confidenceColor(avgConfidence),
                            ),
                          ),
                        ),
                      ),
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
                    'Kết quả thử nghiệm, chỉ để tham khảo.',
                    style: FitText.caption13,
                  ),
                ],
              ),
            ),
          ),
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

  Widget _recordCard(AnalysisRecord x) {
    final ringColor = _confidenceColor(x.confidence);
    final pct = (x.confidence.clamp(0.0, 1.0) * 100).round();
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
                  'Buổi ${fitDate(x.sessionDate)}',
                  style: FitText.label12.copyWith(color: FitColors.t2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FitProgressRing(
                progress: x.confidence.clamp(0.0, 1.0),
                size: 50,
                strokeWidth: 5,
                color: ringColor,
                semanticsLabel: 'Độ tin cậy $pct phần trăm',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$pct%',
                    style: FitText.number(15, color: ringColor),
                  ),
                ),
              ),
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
                    Text(
                      'Độ tin cậy ${x.confidence.toStringAsFixed(2).replaceAll('.', ',')}',
                      style: FitText.caption13,
                    ),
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
        ],
      ),
    );
  }
}
