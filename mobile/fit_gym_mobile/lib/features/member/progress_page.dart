import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
import 'plan_models.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  String period = 'week';
  MemberProgress? progress;
  List<MemberSession> recent = [];
  String? error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final today = DateTime.now();
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadProgress(period),
        widget.apiClient.loadSessions(
          today.subtract(const Duration(days: 41)),
          today,
        ),
      ]);
      if (mounted) {
        setState(() {
          progress = results[0] as MemberProgress;
          recent = results[1] as List<MemberSession>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Không thể tải tiến độ.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return MemberState(
        icon: Icons.cloud_off_outlined,
        message: error!,
        onRetry: load,
      );
    }
    final data = progress!;
    final weeks = data.weeks.toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final max = weeks.fold<int>(
      1,
      (value, x) => x.completed > value ? x.completed : value,
    );
    final done = recent.where((x) => x.completed).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 59, 20, 32),
        children: [
          Text('Tiến độ', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 20),
          Container(
            height: 36,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.line),
            ),
            child: Row(
              children: [
                for (final option in ['week', 'month'])
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        if (period != option) {
                          period = option;
                          load();
                        }
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: period == option ? AppTheme.raised : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          option == 'week' ? 'Tuần' : 'Tháng',
                          style: TextStyle(
                            fontSize: 15,
                            color: period == option
                                ? AppTheme.ink
                                : AppTheme.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          MemberPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Số buổi tập hoàn thành',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const Text(
                      '6 tuần gần nhất',
                      style: TextStyle(color: AppTheme.faint, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 134,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < weeks.length; i++)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 32,
                                height: (96 * weeks[i].completed / max).clamp(
                                  4,
                                  96,
                                ),
                                decoration: BoxDecoration(
                                  color: i == weeks.length - 1
                                      ? AppTheme.accent
                                      : const Color(0xFF39393C),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${weeks[i].start.day}/${weeks[i].start.month}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.faint,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _stat(
                  '${weeks.fold<int>(0, (v, x) => v + x.completed)}',
                  'buổi trong 6 tuần',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _stat(
                  '${data.completed}/${data.target}',
                  period == 'week' ? 'buổi tuần này' : 'buổi tháng này',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const MemberSectionTitle('Buổi tập gần đây'),
          const SizedBox(height: 14),
          MemberPanel(
            child: Column(
              children: [
                if (done.isEmpty)
                  const Text(
                    'Chưa có buổi tập hoàn thành.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                for (var i = 0; i < done.take(3).length; i++) ...[
                  if (i > 0) const Divider(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Buổi tập #${done[i].id}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${done[i].date.day}/${done[i].date.month} · ${done[i].minutes} phút',
                              style: const TextStyle(
                                color: AppTheme.faint,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Đã tập',
                        style: TextStyle(color: AppTheme.faint, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => MemberPanel(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 28,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppTheme.faint, fontSize: 13),
        ),
      ],
    ),
  );
}
