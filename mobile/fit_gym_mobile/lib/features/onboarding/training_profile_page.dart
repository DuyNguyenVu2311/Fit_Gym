import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../member/plan_preview_page.dart';
import 'onboarding_models.dart';
import 'onboarding_page.dart';

/// Account → Hồ sơ tập luyện: one row per question, tap to edit it.
class TrainingProfilePage extends StatefulWidget {
  const TrainingProfilePage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<TrainingProfilePage> createState() => _TrainingProfilePageState();
}

class _TrainingProfilePageState extends State<TrainingProfilePage> {
  OnboardingProfile? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final profile = await widget.apiClient.loadOnboarding();
      if (mounted) setState(() => _profile = profile);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không tải được hồ sơ, hãy thử lại');
    }
  }

  Future<void> _edit(String step) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OnboardingPage(
          apiClient: widget.apiClient,
          initial: _profile,
          steps: [step],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    await _load();
    if (mounted && planSteps.contains(step)) await _offerPlan();
  }

  Future<void> _offerPlan() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: FitColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(FitRadius.card)),
    ),
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: FitColors.line,
                  borderRadius: BorderRadius.circular(FitRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Đề xuất kế hoạch mới?', style: FitText.title22),
            const SizedBox(height: 8),
            Text(
              'Thông tin vừa đổi ảnh hưởng tới kế hoạch. Kế hoạch đang dùng vẫn giữ nguyên nếu bạn chọn "Để sau".',
              style: FitText.body14,
            ),
            const SizedBox(height: 20),
            FitButton(
              label: 'Xem kế hoạch mới',
              onPressed: () {
                Navigator.pop(sheet);
                Navigator.push(
                  context,
                  MaterialPageRoute<bool>(
                    builder: (_) =>
                        PlanPreviewPage(apiClient: widget.apiClient),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            FitButton(
              label: 'Để sau',
              kind: FitButtonKind.ghost,
              onPressed: () => Navigator.pop(sheet),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Hồ sơ tập luyện'),
          Expanded(child: FitStateSwitcher(child: _body())),
        ],
      ),
    ),
  );

  String _formatMetric(num? v) {
    if (v == null) return '--';
    return v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toString().replaceAll('.', ',');
  }

  Widget _body() {
    if (_error != null) {
      return KeyedSubtree(
        key: const ValueKey('profile-error'),
        child: FitEmptyState(
          icon: LucideIcons300.cloudOff,
          message: _error!,
          onAction: _load,
        ),
      );
    }
    final p = _profile;
    if (p == null) {
      return const KeyedSubtree(
        key: ValueKey('profile-loading'),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final heightVal = p.answers['heightCm'] as num?;
    final weightVal = p.answers['weightKg'] as num?;
    final targetVal = p.answers['targetWeightKg'] as num?;
    return KeyedSubtree(
      key: const ValueKey('profile-ready'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const FitArt(formScene, seconds: 1.3),
          const SizedBox(height: 16),
          FitStaggerEntrance(
            index: 0,
            child: _scoreboard(p, heightVal, weightVal, targetVal),
          ),
          const SizedBox(height: 12),
          FitStaggerEntrance(
            index: 1,
            child: FitCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, step) in allSteps.indexed) ...[
                    if (i > 0) const Divider(height: 1, color: FitColors.line),
                    _row(step, answerText(step, p.answers)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FitStaggerEntrance(
            index: 2,
            child: Text(
              'Bấm một dòng để sửa đúng câu đó',
              style: FitText.caption13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreboard(
    OnboardingProfile p,
    num? heightVal,
    num? weightVal,
    num? targetVal,
  ) {
    final compact = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final tiles = [
      _metricTile(
        label: 'Cao',
        value: _formatMetric(heightVal),
        unit: heightVal == null ? '' : 'cm',
        onTap: () => _edit('height'),
      ),
      _metricTile(
        label: 'Nặng',
        value: _formatMetric(weightVal),
        unit: weightVal == null ? '' : 'kg',
        onTap: () => _edit('weight'),
      ),
      _metricTile(
        label: 'Cân mục tiêu',
        value: _formatMetric(targetVal),
        unit: targetVal == null ? '' : 'kg',
        onTap: () => _edit('targetWeight'),
      ),
    ];
    return FitCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (p.tdee != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: FitColors.accentSoft,
                    borderRadius: BorderRadius.circular(FitRadius.control),
                  ),
                  child: const Icon(
                    LucideIcons300.flame,
                    size: 20,
                    color: FitColors.accent,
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              fitNumber(p.tdee!),
                              style: FitText.number(
                                34,
                                color: FitColors.accent,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text('kcal/ngày', style: FitText.caption13),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Năng lượng tiêu hao ước tính. Chỉ để tham khảo.',
                        style: FitText.label12,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: FitColors.line),
            const SizedBox(height: 14),
          ],
          if (compact)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  tiles[i],
                ],
              ],
            )
          else
            Row(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: tiles[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _metricTile({
    required String label,
    required String value,
    required String unit,
    required VoidCallback onTap,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: '$label $value $unit'.trim(),
      excludeSemantics: true,
      onTap: onTap,
      child: FitHapticPress(
        enabled: true,
        scale: 0.97,
        onTap: onTap,
        builder: (context, pressed) => AnimatedContainer(
          duration: reduceMotion ? Duration.zero : FitMotion.press,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: pressed ? FitColors.line : FitColors.bg,
            borderRadius: BorderRadius.circular(FitRadius.button),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: FitText.number(
                        28,
                        color: value == '--' ? FitColors.t3 : FitColors.t1,
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 3),
                      Text(unit, style: FitText.label12),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(label, style: FitText.label12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String step, String? value) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return FitHapticPress(
      enabled: true,
      scale: 0.99,
      onTap: () => _edit(step),
      builder: (context, pressed) => AnimatedContainer(
        duration: reduceMotion ? Duration.zero : FitMotion.press,
        color: pressed ? FitColors.raised : Colors.transparent,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Flexible(child: Text(stepTitles[step]!, style: FitText.body14)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value ?? 'Thêm',
                textAlign: TextAlign.end,
                style: FitText.body15.copyWith(
                  fontWeight: value == null ? FontWeight.w500 : FontWeight.w400,
                  color: value == null ? FitColors.accent : FitColors.t1,
                ),
              ),
            ),
            const SizedBox(width: 6),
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
