import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../member/change_password_page.dart';
import '../member/exercises_page.dart';
import '../member/history_page.dart';
import '../member/member_models.dart';
import '../member/renewal_page.dart';
import '../face/face_enroll_page.dart';
import '../face/face_settings_page.dart';
import '../onboarding/onboarding_page.dart';
import '../onboarding/training_profile_page.dart';
import '../member/schedule_page.dart';
import 'home_tab.dart';
import '../member/progress_page.dart';
import '../member/notice_store.dart';
import '../member/notifications_page.dart';
import '../member/training_models.dart';

class _AccountTab extends StatelessWidget {
  const _AccountTab({
    required this.data,
    required this.trainingProfile,
    required this.noticeCount,
    required this.onOpenPackage,
    required this.onOpenGoals,
    required this.onOpenFace,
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
      onOpenFace,
      onOpenHistory,
      onOpenNotifications,
      onOpenPassword,
      onLogout;

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất khỏi tài khoản?'),
        content: const Text('Bạn cần đăng nhập lại để mở mã vào cửa'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: FitColors.negative),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (ok == true) onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final names = data.profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((x) => x.isNotEmpty)
        .toList();
    final initials = names.isEmpty
        ? '?'
        : names.reversed
              .take(2)
              .toList()
              .reversed
              .map((x) => x[0])
              .join()
              .toUpperCase();
    final sub = data.subscription;
    final remaining = sub == null
        ? 0
        : DateUtils.dateOnly(sub.endDate)
              .difference(DateUtils.dateOnly(DateTime.now()))
              .inDays
              .clamp(0, 9999);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Text('Tôi', style: FitText.title28),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: FitColors.t1,
              ),
              child: Text(
                initials,
                style: FitText.number(22, color: Colors.white),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.profile.fullName, style: FitText.title22),
                  const SizedBox(height: 2),
                  Text(
                    'HV-${data.profile.memberId.toString().padLeft(6, '0')} · ${data.profile.phoneNumber}',
                    style: FitText.caption13,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        InkWell(
          onTap: onOpenPackage,
          borderRadius: BorderRadius.circular(FitRadius.card),
          child: FitCard(
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sub == null ? FitColors.t3 : FitColors.positive,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sub?.packageName ?? 'Chưa có gói tập dùng được',
                        style: FitText.section15,
                      ),
                      Text(
                        sub == null
                            ? 'Gia hạn để tiếp tục tập'
                            : 'Còn $remaining ngày · đến ${fitDate(sub.endDate)}',
                        style: FitText.caption13,
                      ),
                    ],
                  ),
                ),
                Text(
                  'Gia hạn',
                  style: FitText.caption13.copyWith(color: FitColors.accent),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const FitSectionTitle('Tập luyện'),
        _group([
          _row(
            LucideIcons300.target,
            'Hồ sơ tập luyện',
            onOpenGoals,
            trainingProfile == null
                ? 'Chưa thiết lập'
                : '${trainingProfile!.goal} · ${trainingProfile!.daysPerWeek} buổi/tuần',
          ),
          _row(LucideIcons300.scanFace, 'Khuôn mặt vào cửa', onOpenFace, null),
          _row(
            LucideIcons300.history,
            'Lịch sử check-in và thanh toán',
            onOpenHistory,
            null,
          ),
        ]),
        const SizedBox(height: 20),
        const FitSectionTitle('Tài khoản'),
        _group([
          _row(
            LucideIcons300.bell,
            'Thông báo',
            onOpenNotifications,
            noticeCount == null || noticeCount == 0 ? null : '$noticeCount',
          ),
          _row(LucideIcons300.keyRound, 'Đổi mật khẩu', onOpenPassword, null),
        ]),
        const SizedBox(height: 20),
        FitCard(
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: () => _confirmLogout(context),
            borderRadius: BorderRadius.circular(FitRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons300.logOut,
                    size: 18,
                    color: FitColors.negative,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Đăng xuất',
                    style: FitText.body15.copyWith(color: FitColors.negative),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _group(List<Widget> rows) => FitCard(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(),
          row,
        ],
      ],
    ),
  );

  Widget _row(IconData icon, String label, VoidCallback onTap, String? value) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: FitColors.t2),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: FitText.body15)),
              if (value != null)
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: FitText.caption13,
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
    _requireOnboarding();
  }

  // Members without a training profile must answer the questionnaire first.
  Future<void> _requireOnboarding() async {
    try {
      final profile = await widget.apiClient.loadOnboarding();
      if (profile.hasProfile || !mounted) return;
      // Face enrolment comes first on a new account; declining keeps the QR code.
      final face = await widget.apiClient.loadFaceStatus().then<bool>(
        (s) => s.enrolled,
        onError: (_) => false,
      );
      if (!face && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<bool>(
            builder: (_) =>
                FaceEnrollPage(apiClient: widget.apiClient, firstRun: true),
          ),
        );
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<bool>(
          builder: (_) =>
              OnboardingPage(apiClient: widget.apiClient, firstRun: true),
        ),
      );
      if (mounted) {
        await _load();
        await _loadAccountDetails();
      }
    } catch (_) {
      /* Offline or older API: the member can still use the app. */
    }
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
      final read = await const DeviceNoticeStore().readIds();
      final unread = notices.where((n) => !read.contains(n.id)).length;
      if (mounted) setState(() => _noticeCount = unread);
    } catch (_) {
      /* Optional badge. */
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
      return FitEmptyState(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        onAction: _load,
      );
    }
    final data = _data!;
    switch (_tab) {
      case 0:
        return HomeTab(
          apiClient: widget.apiClient,
          onOpenSchedule: () => setState(() => _tab = 1),
          noticeCount: _noticeCount,
          onOpenNotices: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NotificationsPage(apiClient: widget.apiClient),
              ),
            );
            await _loadAccountDetails();
          },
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
          onOpenFace: () =>
              _open(FaceSettingsPage(apiClient: widget.apiClient)),
          onOpenGoals: () =>
              _open(TrainingProfilePage(apiClient: widget.apiClient)),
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
    (LucideIcons300.house, 'Hôm nay'),
    (LucideIcons300.calendarDays, 'Tập luyện'),
    (LucideIcons300.activity, 'Tiến bộ'),
    (LucideIcons300.dumbbell, 'Thư viện'),
    (LucideIcons300.userRound, 'Tôi'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: FitColors.t1,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x381A1A17),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  child: InkWell(
                    key: ValueKey('tab-$i'),
                    customBorder: const StadiumBorder(),
                    onTap: () => onSelected(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _items[i].$1,
                          size: 22,
                          color: i == selected
                              ? FitColors.accent
                              : FitColors.onDarkMuted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FitText.label12.copyWith(
                            fontSize: 11,
                            color: i == selected
                                ? Colors.white
                                : FitColors.onDarkMuted,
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
