import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'workout_models.dart';

class WorkoutSummaryPage extends StatelessWidget {
  const WorkoutSummaryPage({super.key, required this.summary});

  final SessionSummary summary;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
        children: [
          const Center(child: FitCompletionBurst()),
          const SizedBox(height: 20),
          Text('Xong buổi tập', style: FitText.title28),
          const SizedBox(height: 4),
          Text('Kết quả đã được lưu vào lịch tập', style: FitText.body14),
          const SizedBox(height: 24),
          FitEntrance(
            child: Row(
              children: [
                _stat('${summary.sets}', 'hiệp'),
                const SizedBox(width: 8),
                _stat('${fitNumber(summary.volumeKg)} kg', 'tổng kg × lần'),
                const SizedBox(width: 8),
                _stat('${summary.minutes} phút', 'thời gian'),
              ],
            ),
          ),
          if (summary.newRecords.isNotEmpty) ...[
            const SizedBox(height: 24),
            const FitSectionTitle('Kỷ lục mới'),
            FitEntrance(
              child: FitCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    for (final (i, name) in summary.newRecords.indexed) ...[
                      if (i > 0) const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons300.trophy,
                              size: 18,
                              color: FitColors.accent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(name, style: FitText.body15)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 32),
          FitButton(
            // Back to wherever the session was opened (home or the schedule).
            label: 'Xong',
            kind: FitButtonKind.dark,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
  );

  Widget _stat(String value, String label) => Expanded(
    child: FitCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, maxLines: 1, style: FitText.number(26)),
          ),
          const SizedBox(height: 2),
          Text(label, style: FitText.label12),
        ],
      ),
    ),
  );
}
