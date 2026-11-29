import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
import 'plan_models.dart';
import 'schedule_page.dart' show shortDate;

/// Member asks the server for a rule-based plan, previews it, then applies it.
/// Pops `true` once applied so the caller reloads the schedule.
class PlanPreviewPage extends StatefulWidget {
  const PlanPreviewPage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<PlanPreviewPage> createState() => _PlanPreviewPageState();
}

class _PlanPreviewPageState extends State<PlanPreviewPage> {
  MemberPlan? plan;
  String? error;
  bool loading = true;
  bool applying = false;

  @override
  void initState() {
    super.initState();
    suggest();
  }

  Future<void> suggest() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.apiClient.suggestPlan();
      if (mounted) setState(() => plan = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Không thể đề xuất kế hoạch.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> apply() async {
    setState(() => applying = true);
    try {
      await widget.apiClient.applyPlan(plan!.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đề xuất kế hoạch')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? MemberState(
              icon: Icons.event_busy_outlined,
              message: error!,
              onRetry: suggest,
            )
          : _preview(context, plan!),
    );
  }

  Widget _preview(BuildContext context, MemberPlan plan) {
    final weekdays = plan.exercises.map((x) => x.weekday).toSet().toList()
      ..sort();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(plan.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          '${shortDate(plan.start)} - ${shortDate(plan.end)} · ${weekdays.length} buổi/tuần',
          style: const TextStyle(color: AppTheme.faint, fontSize: 13),
        ),
        if (plan.conditions?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 16),
          MemberPanel(
            child: Text(
              'Bạn đã ghi điều kiện tập: "${plan.conditions!.trim()}". '
              'Kế hoạch không tự bỏ bài theo điều kiện này, hãy hỏi huấn luyện viên trước khi tập bài bạn thấy không phù hợp.',
              style: const TextStyle(color: AppTheme.muted),
            ),
          ),
        ],
        for (final weekday in weekdays) ...[
          const SizedBox(height: 18),
          MemberSectionTitle(weekday == 7 ? 'Chủ nhật' : 'Thứ ${weekday + 1}'),
          MemberPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, x)
                    in plan.exercises
                        .where((x) => x.weekday == weekday)
                        .indexed) ...[
                  if (i > 0) const Divider(height: 24),
                  Text(x.name, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '${x.sets} hiệp × ${x.reps} lần · nghỉ ${x.restSeconds} giây',
                    style: const TextStyle(color: AppTheme.faint, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: applying ? null : apply,
          child: Text(applying ? 'Đang áp dụng...' : 'Áp dụng kế hoạch'),
        ),
        const SizedBox(height: 10),
        const Text(
          'Áp dụng sẽ thay các buổi chưa tập của kế hoạch cũ, tính từ hôm nay.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.faint, fontSize: 13),
        ),
      ],
    );
  }
}
