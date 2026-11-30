import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'plan_models.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<MemberNotice>? notices;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final rows = await widget.apiClient.loadNotices();
      if (mounted) {
        setState(() {
          notices = rows;
          error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Không tải được thông báo, hãy thử lại');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Thông báo'),
          Expanded(child: _body()),
        ],
      ),
    ),
  );

  Widget _body() {
    if (notices == null && error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: error!,
        onAction: load,
      );
    }
    if (notices!.isEmpty) {
      return const FitEmptyState(
        icon: LucideIcons300.bell,
        message: 'Chưa có thông báo',
      );
    }
    // "Mới" covers the last 7 days; the API has no read state.
    final cutoff = DateUtils.dateOnly(DateTime.now())
        .subtract(const Duration(days: 7));
    final recent = notices!.where((n) => !n.date.isBefore(cutoff)).toList();
    final earlier = notices!.where((n) => n.date.isBefore(cutoff)).toList();
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (recent.isNotEmpty) ..._group('Mới', recent, true),
          if (earlier.isNotEmpty) ...[
            if (recent.isNotEmpty) const SizedBox(height: 20),
            ..._group('Trước đó', earlier, false),
          ],
        ],
      ),
    );
  }

  List<Widget> _group(String title, List<MemberNotice> rows, bool fresh) => [
    FitSectionTitle(title),
    FitCard(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (final (i, n) in rows.indexed) ...[
            if (i > 0) const Divider(),
            _row(n, fresh),
          ],
        ],
      ),
    ),
  ];

  Widget _row(MemberNotice n, bool fresh) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: FitColors.raised,
            borderRadius: BorderRadius.circular(FitRadius.control),
          ),
          child: Icon(
            switch (n.type) {
              'payment' => LucideIcons300.wallet,
              'subscription' => LucideIcons300.ticket,
              'plan' => LucideIcons300.calendarCheck,
              _ => LucideIcons300.bell,
            },
            size: 18,
            color: FitColors.t2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(n.title, style: FitText.section15)),
                  Text(fitShortDate(n.date), style: FitText.label12),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                n.message,
                style: FitText.body14.copyWith(
                  color: fresh ? FitColors.t1 : FitColors.t2,
                ),
              ),
            ],
          ),
        ),
        if (fresh) ...[
          const SizedBox(width: 8),
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: FitColors.accent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    ),
  );
}
