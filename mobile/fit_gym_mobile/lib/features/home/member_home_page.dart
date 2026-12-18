import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_client.dart';
import '../../core/notifications/rest_reminder.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../ai/ai_history_page.dart';
import '../member/change_password_page.dart';
import '../member/exercises_page.dart';
import '../member/history_page.dart';
import '../member/member_models.dart';
import '../member/progress_models.dart';
import '../member/subscriptions_page.dart';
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
    required this.onRefresh,
    required this.onOpenAiHistory,
    this.gym,
    this.settings,
    this.savingReminder = false,
    this.onToggleReminder,
    this.onPickReminderTime,
  });
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenAiHistory;
  final GymContact? gym;
  final MemberSettings? settings;
  final bool savingReminder;
  final ValueChanged<bool>? onToggleReminder;
  final VoidCallback? onPickReminderTime;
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
        : fitDaysLeft(sub.endDate, DateTime.now());
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Tôi', style: FitText.title28),
          const SizedBox(height: 20),
          FitCard(
            child: Row(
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
                    style: FitText.number(22, color: FitColors.onAccent),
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
                        [
                          'HV-${data.profile.memberId.toString().padLeft(5, '0')}',
                          sub?.packageName ?? 'Chưa có gói',
                        ].join(' · '),
                        style: FitText.caption13,
                      ),
                      const SizedBox(height: 4),
                      // The chip sits under the text so the package line keeps the full width.
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            data.profile.phoneNumber,
                            style: FitText.caption13,
                          ),
                          data.profile.status == 'HoatDong'
                              ? const FitStatusChip('Hoạt động')
                              : const FitStatusChip(
                                  'Ngừng hoạt động',
                                  tone: FitTone.off,
                                ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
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
            _row(
              LucideIcons300.scanLine,
              'Lịch sử kiểm tra tư thế',
              onOpenAiHistory,
              'Kết quả AI Squat đã lưu',
            ),
          ]),
          const SizedBox(height: 20),
          const FitSectionTitle('Hội viên'),
          _group([
            _row(
              LucideIcons300.fileText,
              'Gói tập & hợp đồng',
              onOpenPackage,
              sub == null
                  ? 'Chưa có gói dùng được'
                  : remaining == 1
                  ? '${sub.packageName} · hết hạn hôm nay'
                  : '${sub.packageName} · còn $remaining ngày',
              // A week out is when renewing still avoids a gap at the door.
              valueColor: sub != null && remaining <= 7 ? FitColors.warn : null,
            ),
            _row(
              LucideIcons300.scanFace,
              'Khuôn mặt vào cửa',
              onOpenFace,
              data.profile.hasActiveFaceData ? 'Đã đăng ký' : 'Chưa đăng ký',
            ),
            _row(
              LucideIcons300.doorOpen,
              'Lịch sử vào phòng & thanh toán',
              onOpenHistory,
              null,
            ),
          ]),
          const SizedBox(height: 20),
          const FitSectionTitle('Tài khoản'),
          _group([
            if (settings case final s?) _reminderRow(s),
            _row(
              LucideIcons300.bell,
              'Thông báo',
              onOpenNotifications,
              noticeCount == null || noticeCount == 0
                  ? null
                  : '$noticeCount chưa đọc',
            ),
            _row(LucideIcons300.keyRound, 'Đổi mật khẩu', onOpenPassword, null),
          ]),
          if (gym case final g?) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Phòng tập'),
            _group([
              _row(
                LucideIcons300.mapPin,
                g.siteName,
                null,
                g.address,
                maxLines: 3,
              ),
              if (g.phone?.trim().isNotEmpty == true)
                _row(
                  LucideIcons300.phone,
                  'Gọi quầy',
                  () => launchUrl(Uri(scheme: 'tel', path: g.phone!.trim())),
                  g.phone,
                ),
              if (g.email?.trim().isNotEmpty == true)
                _row(
                  LucideIcons300.mail,
                  'Gửi email',
                  () => launchUrl(Uri(scheme: 'mailto', path: g.email!.trim())),
                  g.email,
                ),
            ]),
          ],
          const SizedBox(height: 20),
          FitCard(
            padding: EdgeInsets.zero,
            child: InkWell(
              onTap: () => _confirmLogout(context),
              borderRadius: BorderRadius.circular(FitRadius.card),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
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
      ),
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

  Widget _reminderRow(MemberSettings s) => InkWell(
    key: const Key('reminder-time'),
    onTap: savingReminder ? null : onPickReminderTime,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: FitColors.raised,
              borderRadius: BorderRadius.circular(FitRadius.control),
            ),
            child: const Icon(
              LucideIcons300.clock,
              size: 18,
              color: FitColors.t2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nhắc check-in nghỉ ngơi', style: FitText.body15),
                Text(
                  s.reminderTime,
                  style: FitText.label12.copyWith(color: FitColors.accent),
                ),
              ],
            ),
          ),
          Switch(
            key: const Key('reminder-switch'),
            value: s.reminderOn,
            onChanged: savingReminder ? null : onToggleReminder,
          ),
        ],
      ),
    ),
  );

  Widget _row(
    IconData icon,
    String label,
    VoidCallback? onTap,
    String? value, {
    Color? valueColor,
    int maxLines = 1,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: FitColors.raised,
              borderRadius: BorderRadius.circular(FitRadius.control),
            ),
            child: Icon(icon, size: 18, color: FitColors.t2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: FitText.body15),
                if (value != null)
                  Text(
                    value,
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                    style: FitText.label12.copyWith(color: valueColor),
                  ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              LucideIcons300.chevronRight,
              size: 18,
              color: FitColors.t3,
            ),
          ],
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
  GymContact? _gym;
  MemberSettings? _settings;
  bool _savingReminder = false;
  bool _reminderAppliedOnce = false;
  final RestReminder _reminder = RestReminder();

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
      final gym = await widget.apiClient.loadGym();
      if (mounted) setState(() => _gym = gym);
    } catch (_) {
      /* Optional contact card. */
    }
    try {
      final notices = await widget.apiClient.loadNotices();
      final read = await ApiNoticeStore(widget.apiClient).readIds();
      final unread = notices.where((n) => !read.contains(n.id)).length;
      if (mounted) setState(() => _noticeCount = unread);
    } catch (_) {
      /* Optional badge. */
    }
    try {
      final settings = await widget.apiClient.settings();
      if (mounted) setState(() => _settings = settings);
      if (!_reminderAppliedOnce) {
        _reminderAppliedOnce = true;
        await _applyReminder(settings);
      }
    } catch (_) {
      /* Optional reminder settings. */
    }
  }

  Future<void> _applyReminder(MemberSettings settings) async {
    try {
      await _reminder.apply(
        on: settings.reminderOn,
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      );
    } catch (_) {
      /* Local notifications plugin may be unavailable in tests or unsupported hosts. */
    }
  }

  Future<void> _saveReminderSettings(MemberSettings next) async {
    final previous = _settings;
    if (previous == null || _savingReminder) return;
    setState(() {
      _settings = next;
      _savingReminder = true;
    });
    try {
      await widget.apiClient.saveSettings(next);
      await _applyReminder(next);
    } catch (e) {
      final message = e is ApiException
          ? e.message
          : 'Không lưu được cài đặt nhắc nhở, hãy thử lại';
      if (mounted) {
        setState(() => _settings = previous);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _savingReminder = false);
    }
  }

  Future<void> _pickReminderTime() async {
    final current = _settings;
    if (current == null || _savingReminder) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current.reminderHour,
        minute: current.reminderMinute,
      ),
    );
    if (picked == null || !mounted) return;
    await _saveReminderSettings(
      current.copyWith(
        reminderHour: picked.hour,
        reminderMinute: picked.minute,
      ),
    );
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
    // Only the first load blocks the screen; a refresh after a sub-page keeps what is shown.
    if (_data == null && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FitEmptyState(
              icon: LucideIcons300.cloudOff,
              message: _error ?? 'Không thể tải dữ liệu hội viên.',
              onAction: _load,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: widget.onLogout,
              child: const Text('Đăng xuất'),
            ),
          ],
        ),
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
          onOpenPackage: () =>
              _open(SubscriptionsPage(apiClient: widget.apiClient)),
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
          gym: _gym,
          settings: _settings,
          savingReminder: _savingReminder,
          onToggleReminder: (on) {
            final current = _settings;
            if (current != null) {
              _saveReminderSettings(current.copyWith(reminderOn: on));
            }
          },
          onPickReminderTime: _pickReminderTime,
          onOpenAiHistory: () =>
              _open(AiHistoryPage(apiClient: widget.apiClient)),
          onRefresh: () async {
            // The badge and profile summary are optional, so the spinner waits only for the main data.
            _loadAccountDetails();
            await _load();
            if (_error != null && mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(_error!)));
            }
          },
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
          boxShadow: [
            BoxShadow(
              color: FitColors.t1.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 10),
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
                              ? FitColors.onAccent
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
                                ? FitColors.onAccent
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
