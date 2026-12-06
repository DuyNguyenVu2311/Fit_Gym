import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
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
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Lịch sử kiểm tra tư thế'),
          Expanded(child: _body()),
        ],
      ),
    ),
  );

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
        message: 'Chưa có lần kiểm tra nào được lưu. Trong buổi tập, bấm "Kiểm tra tư thế" ở bài Squat.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(
            'Kết quả thử nghiệm, chỉ để tham khảo.',
            style: FitText.caption13,
          ),
          const SizedBox(height: 12),
          for (final x in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(x.exerciseName, style: FitText.section15),
                        ),
                        Text(
                          'Buổi ${fitDate(x.sessionDate)}',
                          style: FitText.caption13,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text('${x.reps} lần', style: FitText.number(28)),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'Độ tin cậy ${x.confidence.toStringAsFixed(2).replaceAll('.', ',')}',
                            style: FitText.caption13,
                          ),
                        ),
                      ],
                    ),
                    if (x.note?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 6),
                      Text(x.note!, style: FitText.body14),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
