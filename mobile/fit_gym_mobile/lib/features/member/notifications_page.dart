import 'package:flutter/material.dart';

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
      if (mounted) setState(() => error = 'Không thể tải thông báo.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thông báo')),
    body: notices == null && error == null
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? FitEmptyState(
            icon: Icons.cloud_off_outlined,
            message: error!,
            onAction: load,
          )
        : RefreshIndicator(
            onRefresh: load,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (notices!.isEmpty)
                  const FitEmptyState(
                    icon: Icons.notifications_none_outlined,
                    message: 'Chưa có thông báo.',
                  ),
                for (final notice in notices!) ...[
                  FitCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 4,
                          backgroundColor: FitColors.accent,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(notice.title, style: FitText.title22),
                              const SizedBox(height: 5),
                              Text(notice.message),
                              const SizedBox(height: 7),
                              Text(
                                fitDate(notice.date),
                                style: const TextStyle(
                                  color: FitColors.t2,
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
