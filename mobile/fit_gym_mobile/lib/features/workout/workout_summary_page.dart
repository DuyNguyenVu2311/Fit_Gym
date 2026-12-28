import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'workout_models.dart';

class WorkoutSummaryPage extends StatelessWidget {
  const WorkoutSummaryPage({
    super.key,
    required this.summary,
    required this.plates,
  });

  final SessionSummary summary;

  /// Exercise index of each saved set, the plates on the bar.
  final List<int> plates;

  @override
  Widget build(BuildContext context) {
    final stackLayout =
        MediaQuery.textScalerOf(context).scale(1) > 1.25 ||
        MediaQuery.sizeOf(context).width < 360;
    final statTiles = [
      _stat(summary.sets, 'hiệp', accent: true),
      _stat(summary.volumeKg, 'tổng kg × lần', unit: ' kg'),
      _stat(summary.minutes, 'thời gian', unit: ' phút'),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
          children: [
            FitStaggerEntrance(
              index: 0,
              child: Column(
                children: [
                  FitArt(
                    liftScene(plates),
                    seconds: 1.25,
                    stripe: false,
                    board: const Size(358, 160),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Xong buổi tập',
                    style: FitText.title28,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kết quả đã được lưu vào lịch tập',
                    style: FitText.body14,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FitStaggerEntrance(
              index: 1,
              child: stackLayout
                  ? Column(
                      children: [
                        for (final (i, tile) in statTiles.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          tile,
                        ],
                      ],
                    )
                  : Row(
                      children: [
                        for (final (i, tile) in statTiles.indexed) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: tile),
                        ],
                      ],
                    ),
            ),
            if (summary.newRecords.isNotEmpty) ...[
              const SizedBox(height: 24),
              FitStaggerEntrance(
                index: 2,
                child: Row(
                  children: [
                    const FitCompletionBurst(
                      size: 36,
                      color: FitColors.accent,
                      softColor: FitColors.accentSoft,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kỷ lục mới',
                        style: FitText.section15.copyWith(fontSize: 17),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: FitColors.accentSoft,
                        borderRadius: BorderRadius.circular(FitRadius.pill),
                      ),
                      child: Text(
                        '${summary.newRecords.length}',
                        style: FitText.number(16, color: FitColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              FitStaggerEntrance(
                index: 3,
                child: FitCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (final (i, name) in summary.newRecords.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: FitColors.accentSoft,
                                  borderRadius: BorderRadius.circular(
                                    FitRadius.chip,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons300.trophy,
                                  size: 18,
                                  color: FitColors.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(name, style: FitText.body15),
                              ),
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
            FitStaggerEntrance(
              index: summary.newRecords.isNotEmpty ? 4 : 2,
              child: FitButton(
                // Back to wherever the session was opened (home or the schedule).
                label: 'Xong',
                kind: FitButtonKind.dark,
                onPressed: () {
                  if (!MediaQuery.disableAnimationsOf(context)) {
                    HapticFeedback.lightImpact();
                  }
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(
    num value,
    String label, {
    String unit = '',
    bool accent = false,
  }) => FitCard(
    color: accent ? FitColors.accentSoft : FitColors.card,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: FitCountUp(
            value,
            seconds: 1,
            format: (v) => '${fitNumber(v)}$unit',
            style: FitText.number(
              32,
              color: accent ? FitColors.accent : FitColors.t1,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: FitText.label12.copyWith(color: FitColors.t2)),
      ],
    ),
  );
}
