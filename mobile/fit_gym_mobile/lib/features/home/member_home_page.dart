import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
import '../../core/ui/fit_tokens.dart';
import '../member/change_password_page.dart';
import '../member/exercises_page.dart';
import '../member/history_page.dart';
import '../member/member_models.dart';
import '../member/renewal_page.dart';
import '../member/training_goals_page.dart';
import '../member/schedule_page.dart';
import 'home_tab.dart';
import '../member/progress_page.dart';
import '../member/notifications_page.dart';
import '../member/training_models.dart';

class _AccountTab extends StatelessWidget {
  const _AccountTab({
    required this.data,
    required this.trainingProfile,
    required this.noticeCount,
    required this.onOpenPackage,
    required this.onOpenGoals,
    required this.onOpenHistory,
    required this.onOpenNotifications,
    required this.onOpenPassword,
    required this.onLogout,
  });
  final MemberDashboardData data;
  final TrainingProfile? trainingProfile;
  final int? noticeCount;
  final VoidCallback onOpenPackage,
      onOpenGoals,
      onOpenHistory,
      onOpenNotifications,
      onOpenPassword,
      onLogout;
  @override
  Widget build(BuildContext context) {
    final names = data.profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((x) => x.isNotEmpty)
        .toList();
    final initials = names.isEmpty
        ? '?'
        : names.reversed.take(2).map((x) => x[0]).join().toUpperCase();
    final sub = data.subscription;
    final remaining = sub == null
        ? 0
        : DateUtils.dateOnly(sub.endDate)
              .difference(DateUtils.dateOnly(DateTime.now()))
              .inDays
              .clamp(0, 9999);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 59, 20, 32),
      children: [
        Text('Tài khoản', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.raised,
                border: Border.all(color: AppTheme.line),
              ),
              child: Text(
                initials,
                style: const TextStyle(fontSize: 19, color: AppTheme.muted),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.profile.fullName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'HV-${data.profile.memberId.toString().padLeft(6, '0')} · ${data.profile.phoneNumber}',
                    style: const TextStyle(color: AppTheme.faint, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        MemberPanel(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              _row(
                'Gói tập và gia hạn',
                onOpenPackage,
                subtitle: sub == null
                    ? null
                    : '${sub.packageName} · còn $remaining ngày',
              ),
              const Divider(height: 1),
              _row(
                'Mục tiêu tập luyện',
                onOpenGoals,
                subtitle: trainingProfile == null
                    ? null
                    : '${trainingProfile!.goal} · ${trainingProfile!.daysPerWeek} buổi mỗi tuần · ${trainingProfile!.minutesPerSession} phút',
              ),
              const Divider(height: 1),
              _row('Lịch sử check-in và thanh toán', onOpenHistory),
            ],
          ),
        ),
        const SizedBox(height: 20),
        MemberPanel(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              _row(
                'Thông báo',
                onOpenNotifications,
                subtitle: noticeCount == null ? null : '$noticeCount thông báo',
              ),
              const Divider(height: 1),
              _row('Đổi mật khẩu', onOpenPassword),
              const Divider(height: 1),
              _row('Đăng xuất', onLogout, destructive: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
    String label,
    VoidCallback onTap, {
    String? subtitle,
    bool destructive = false,
  }) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 55),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      color: destructive ? AppTheme.negative : AppTheme.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.faint,
                      ),
                    ),
                ],
              ),
            ),
            if (!destructive)
              const Icon(Icons.chevron_right, size: 20, color: AppTheme.faint),
          ],
        ),
      ),
    ),
  );
}

class MemberHomePage extends StatefulWidget {
  const MemberHomePage({
    super.key,
    required this.apiClient,
    required this.onLogout,
    this.organizationName = 'Fit_Gym',
    this.initialTab = 0,
  });
  final ApiClient apiClient;
  final VoidCallback onLogout;
  final String organizationName;
  final int initialTab;

  @override
  State<MemberHomePage> createState() => _MemberHomePageState();
}

class _MemberHomePageState extends State<MemberHomePage> {
  MemberDashboardData? _data;
  String? _error;
  bool _loading = true;
  int _tab = 0;
  TrainingProfile? _trainingProfile;
  int? _noticeCount;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _loadAccountDetails();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.apiClient.loadDashboard();
      if (mounted) setState(() => _data = data);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải dữ liệu hội viên.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadAccountDetails() async {
    try {
      final profile = await widget.apiClient.loadTrainingProfile();
      if (mounted) setState(() => _trainingProfile = profile);
    } catch (_) {
      /* Optional summary; the detail screen has retry. */
    }
    try {
      final notices = await widget.apiClient.loadNotices();
      if (mounted) setState(() => _noticeCount = notices.length);
    } catch (_) {
      /* No unread count exists in the API. */
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      await _load();
      await _loadAccountDetails();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: _buildBody()),
    bottomNavigationBar: _FitTabBar(
      selected: _tab,
      onSelected: (index) => setState(() => _tab = index),
    ),
  );

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return MemberState(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        onRetry: _load,
      );
    }
    final data = _data!;
    switch (_tab) {
      case 0:
        return HomeTab(
          apiClient: widget.apiClient,
          onOpenSchedule: () => setState(() => _tab = 1),
        );
      case 1:
        return SchedulePage(apiClient: widget.apiClient);
      case 2:
        return ProgressPage(apiClient: widget.apiClient);
      case 3:
        return ExercisesPage(apiClient: widget.apiClient);
      default:
        return _AccountTab(
          data: data,
          trainingProfile: _trainingProfile,
          noticeCount: _noticeCount,
          onOpenPackage: () => _open(RenewalPage(apiClient: widget.apiClient)),
          onOpenGoals: () =>
              _open(TrainingGoalsPage(apiClient: widget.apiClient)),
          onOpenHistory: () => _open(HistoryPage(apiClient: widget.apiClient)),
          onOpenNotifications: () =>
              _open(NotificationsPage(apiClient: widget.apiClient)),
          onOpenPassword: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChangePasswordPage(
                apiClient: widget.apiClient,
                onPasswordChanged: widget.onLogout,
              ),
            ),
          ),
          onLogout: widget.onLogout,
        );
    }
  }
}

class _FitTabBar extends StatelessWidget {
  const _FitTabBar({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _items = [
    (LucideIcons300.house, 'Trang chủ'),
    (LucideIcons300.calendarDays, 'Lịch tập'),
    (LucideIcons300.activity, 'Phân tích'),
    (LucideIcons300.dumbbell, 'Bài tập'),
    (LucideIcons300.userRound, 'Tài khoản'),
  ];

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: FitColors.card,
      border: Border(top: BorderSide(color: FitColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  child: InkWell(
                    key: ValueKey('tab-$i'),
                    onTap: () => onSelected(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _items[i].$1,
                          size: 22,
                          color: i == selected
                              ? FitColors.accent
                              : FitColors.t3,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FitText.label12.copyWith(
                            fontSize: 11,
                            color: i == selected ? FitColors.t1 : FitColors.t3,
                            fontWeight: i == selected
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
