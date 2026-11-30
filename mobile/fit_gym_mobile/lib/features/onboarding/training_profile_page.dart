import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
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
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
          Expanded(child: _body()),
        ],
      ),
    ),
  );

  Widget _body() {
    if (_error != null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _error!,
        onAction: _load,
      );
    }
    final p = _profile;
    if (p == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (p.tdee != null) ...[
          FitCard(
            child: Row(
              children: [
                const Icon(LucideIcons300.flame, color: FitColors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Năng lượng tiêu hao ước tính ${fitNumber(p.tdee!)} kcal/ngày. Chỉ để tham khảo.',
                    style: FitText.body14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        FitCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, step) in allSteps.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _row(step, answerText(step, p.answers)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text('Bấm một dòng để sửa đúng câu đó', style: FitText.caption13),
      ],
    );
  }

  Widget _row(String step, String? value) => InkWell(
    onTap: () => _edit(step),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(stepTitles[step]!, style: FitText.body14)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value ?? 'Thêm',
              textAlign: TextAlign.end,
              style: FitText.body15.copyWith(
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
