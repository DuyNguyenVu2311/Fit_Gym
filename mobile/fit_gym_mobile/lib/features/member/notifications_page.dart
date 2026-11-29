import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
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
      if (mounted) setState(() => error = 'Không thể tải thông báo.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thông báo')),
    body: notices == null && error == null
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? MemberState(
            icon: Icons.cloud_off_outlined,
            message: error!,
            onRetry: load,
          )
        : RefreshIndicator(
            onRefresh: load,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (notices!.isEmpty)
                  const MemberState(
                    icon: Icons.notifications_none_outlined,
                    message: 'Chưa có thông báo.',
                  ),
                for (final notice in notices!) ...[
                  MemberPanel(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 4,
                          backgroundColor: AppTheme.accent,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notice.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 5),
                              Text(notice.message),
                              const SizedBox(height: 7),
                              Text(
                                memberDate(notice.date),
                                style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
  );
}
