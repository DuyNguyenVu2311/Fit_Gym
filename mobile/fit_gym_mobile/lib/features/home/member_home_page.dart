import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_client.dart';
import '../../core/notifications/rest_reminder.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../ai/ai_history_page.dart';
import '../member/change_password_page.dart';
import '../member/exercises_page.dart';
import '../member/freeze_models.dart';
import '../member/history_page.dart';
import '../member/member_models.dart';
import '../member/progress_models.dart';
import '../member/renewal_page.dart';
import '../member/subscriptions_page.dart';
import '../face/face_enroll_page.dart';
import '../face/face_settings_page.dart';
import '../onboarding/onboarding_models.dart';
import '../onboarding/onboarding_page.dart';
import '../onboarding/training_profile_page.dart';
import '../member/schedule_page.dart';
import 'home_tab.dart';
import '../member/progress_page.dart';
import '../member/notice_store.dart';
import '../member/notifications_page.dart';
import '../member/training_models.dart';
import '../nutrition/nutrition_page.dart';

class _AccountTab extends StatelessWidget {
  const _AccountTab({
    required this.data,
    required this.trainingProfile,
    required this.onboarding,
    required this.noticeCount,
    required this.onOpenPackage,
    required this.onOpenRenewal,
    required this.onOpenGoals,
    required this.onEditGoals,
    required this.onEditBodyMetrics,
    required this.onOpenAiHistory,
    required this.onOpenFace,
    required this.onOpenHistory,
    required this.onOpenPayments,
    required this.onOpenNutrition,
    required this.onOpenNotifications,
    required this.onOpenPassword,
    required this.onLogout,
    required this.onRefresh,
    required this.onOpenFreeze,
    this.freezes = const [],
    this.gym,
    this.settings,
    this.savingReminder = false,
    this.onToggleReminder,
    this.onPickReminderTime,
  });
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenFreeze;
  final List<MemberFreeze> freezes;
  final GymContact? gym;
  final MemberSettings? settings;
  final bool savingReminder;
  final ValueChanged<bool>? onToggleReminder;
  final VoidCallback? onPickReminderTime;
  final MemberDashboardData data;
  final TrainingProfile? trainingProfile;
  final OnboardingProfile? onboarding;
  final int? noticeCount;
  final VoidCallback onOpenPackage,
      onOpenRenewal,
      onOpenGoals,
      onEditGoals,
      onEditBodyMetrics,
      onOpenAiHistory,
      onOpenFace,
      onOpenHistory,
      onOpenPayments,
      onOpenNutrition,
      onOpenNotifications,
      onOpenPassword,
      onLogout;

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => const _LogoutDialog(),
    );
    if (ok == true) onLogout();
  }

  (String, FitTone) _freezeStatus(String status) => switch (status) {
    'ChoDuyet' => ('Chờ duyệt', FitTone.warn),
    'DaDuyet' => ('Đã duyệt', FitTone.ok),
    'TuChoi' => ('Từ chối', FitTone.off),
    _ => (status, FitTone.off),
  };

  Widget _freezeHistoryCard() {
    final recent = freezes.take(3).toList();
    return FitCard(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (final (i, item) in recent.indexed) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${fitDate(item.start)} · ${item.days} ngày',
                          style: FitText.body15,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.reason != null && item.reason!.trim().isNotEmpty
                              ? '${item.packageName} · ${item.reason!.trim()}'
                              : item.packageName,
                          style: FitText.label12,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Builder(
                    builder: (_) {
                      final (label, tone) = _freezeStatus(item.status);
                      return FitStatusChip(label, tone: tone);
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _goalSummary() {
    if (trainingProfile != null) {
      return '${trainingProfile!.goal} · ${trainingProfile!.daysPerWeek} buổi/tuần';
    }
    final answers = onboarding?.answers;
    if (answers == null) return 'Chưa thiết lập';
    final goal = answerText('goal', answers);
    final schedule = answerText('schedule', answers);
    final parts = [?goal, ?schedule];
    return parts.isEmpty ? 'Chưa thiết lập' : parts.join(' · ');
  }

  String _bodyMetricsSummary() {
    final answers = onboarding?.answers;
    if (answers == null) return 'Chạm để cập nhật';
    final height = answerText('height', answers);
    final weight = answerText('weight', answers);
    final target = answerText('targetWeight', answers);
    final parts = [?height, ?weight, if (target != null) 'Mục tiêu $target'];
    return parts.isEmpty ? 'Chạm để cập nhật' : parts.join(' · ');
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
    final effectiveEnd = sub == null
        ? null
        : (sub.effectiveEndDate ?? sub.endDate);
    final remaining = effectiveEnd == null
        ? 0
        : fitDaysLeft(effectiveEnd, DateTime.now());
    final nearExpiry = sub != null && data.nearExpiry(remaining);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Tôi', style: FitText.title28),
          const SizedBox(height: 16),
          Row(
            children: [
              FitRun(
                to: 1,
                delay: 0.22,
                seconds: 0.55,
                builder: (context, p, child) => Transform.rotate(
                  angle: -40 * (1 - p) * math.pi / 180,
                  child: Transform.scale(scale: 0.4 + 0.6 * p, child: child),
                ),
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: FitColors.t1,
                  ),
                  child: Text(
                    initials,
                    style: FitText.number(20, color: FitColors.onAccent),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.profile.fullName,
                      style: FitText.title22,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        'HV-${data.profile.memberId.toString().padLeft(5, '0')}',
                        sub?.packageName ?? 'Chưa có gói',
                      ].join(' · '),
                      style: FitText.caption13,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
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
          const SizedBox(height: 16),
          FitEntrance(
            child: _packageHeroCard(
              context,
              sub,
              effectiveEnd,
              remaining,
              nearExpiry,
            ),
          ),
          if (freezes.isNotEmpty) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Lịch sử bảo lưu'),
            _freezeHistoryCard(),
          ],
          const SizedBox(height: 20),
          const FitSectionTitle('Mục tiêu & chỉ số cơ thể'),
          _group([
            _row(
              LucideIcons300.target,
              'Mục tiêu tập',
              onEditGoals,
              _goalSummary(),
            ),
            _row(
              Icons.monitor_weight_outlined,
              'Chỉ số cơ thể',
              onEditBodyMetrics,
              _bodyMetricsSummary(),
            ),
            _row(
              LucideIcons300.fileText,
              'Hồ sơ tập luyện',
              onOpenGoals,
              'Xem và sửa đầy đủ',
            ),
            _row(
              LucideIcons300.scanLine,
              'Lịch sử AI đánh giá tư thế',
              onOpenAiHistory,
              'Kết quả AI Squat đã lưu',
            ),
          ]),
          const SizedBox(height: 20),
          const FitSectionTitle('Cài đặt'),
          _group([
            _row(
              LucideIcons300.scanFace,
              'Camera và khuôn mặt',
              onOpenFace,
              data.profile.hasActiveFaceData ? 'Đã đăng ký' : 'Chưa đăng ký',
            ),
            if (settings case final s?) _reminderRow(s),
            _row(
              Icons.restaurant_menu_rounded,
              'Dinh dưỡng',
              onOpenNutrition,
              settings == null
                  ? 'Thực đơn theo mục tiêu và ngân sách'
                  : settings!.nutritionOn
                  ? 'Đang bật'
                  : 'Chưa thiết lập',
              maxLines: 2,
            ),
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
                _playRow(
                  LucideIcons300.phone,
                  'Gọi quầy',
                  () => launchUrl(Uri(scheme: 'tel', path: g.phone!.trim())),
                  g.phone,
                  _rings,
                ),
              if (g.email?.trim().isNotEmpty == true)
                _playRow(
                  LucideIcons300.mail,
                  'Gửi email',
                  () => launchUrl(Uri(scheme: 'mailto', path: g.email!.trim())),
                  g.email,
                  _fliesOff,
                ),
            ]),
          ],
          const SizedBox(height: 20),
          FitCard(
            padding: EdgeInsets.zero,
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => _confirmLogout(context),
                borderRadius: BorderRadius.circular(FitRadius.card),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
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
                          style: FitText.body15.copyWith(
                            color: FitColors.negative,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _packageHeroCard(
    BuildContext context,
    CurrentSubscription? sub,
    DateTime? effectiveEnd,
    int remaining,
    bool nearExpiry,
  ) {
    final actions = <(IconData, String, VoidCallback)>[
      (Icons.autorenew_rounded, 'Gia hạn', onOpenRenewal),
      (Icons.pause_circle_outline_rounded, 'Bảo lưu', onOpenFreeze),
      (LucideIcons300.banknote, 'Thanh toán', onOpenPayments),
      (LucideIcons300.doorOpen, 'Check-in', onOpenHistory),
    ];
    final hasFreezeExtension =
        sub != null &&
        effectiveEnd != null &&
        !DateUtils.isSameDay(effectiveEnd, sub.endDate);

    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            child: InkWell(
              onTap: onOpenPackage,
              borderRadius: BorderRadius.circular(FitRadius.control),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sub?.packageName ?? 'Chưa có gói tập',
                            style: FitText.section15,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (sub != null)
                          data.packageChip(remaining)
                        else
                          const FitStatusChip('Chưa có gói', tone: FitTone.off),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (sub != null)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          FitCountUp(
                            remaining,
                            delay: 0.4,
                            seconds: 0.7,
                            style: FitText.number(
                              36,
                              color: nearExpiry
                                  ? FitColors.warn
                                  : FitColors.accent,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              remaining == 1
                                  ? '${sub.packageName} · hết hạn hôm nay'
                                  : '${sub.packageName} · còn $remaining ngày',
                              style: FitText.caption13.copyWith(
                                color: nearExpiry
                                    ? FitColors.warn
                                    : FitColors.t2,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Text('Chưa có gói dùng được', style: FitText.body14),
                    if (data.nextPackageText case final next?) ...[
                      const SizedBox(height: 4),
                      Text(next, style: FitText.caption13),
                    ],
                    if (sub != null && effectiveEnd != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              hasFreezeExtension
                                  ? 'Hạn đến ${fitDate(effectiveEnd)} (đã cộng ngày bảo lưu)'
                                  : 'Hạn đến ${fitDate(effectiveEnd)}',
                              style: FitText.label12,
                            ),
                          ),
                          const Icon(
                            LucideIcons300.chevronRight,
                            size: 16,
                            color: FitColors.t3,
                          ),
                        ],
                      ),
                      if (sub.frozenUntil != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: FitColors.warnSoft,
                            borderRadius: BorderRadius.circular(FitRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: FitColors.warn,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Đang bảo lưu đến ${fitShortDate(sub.frozenUntil!)}',
                                  style: FitText.label12.copyWith(
                                    color: FitColors.warn,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final scaled = MediaQuery.textScalerOf(context).scale(1) > 1.2;
              final cols = scaled || constraints.maxWidth < 310 ? 2 : 4;
              final width = ((constraints.maxWidth - 8 * (cols - 1)) / cols)
                  .floorToDouble();
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (icon, label, onTap) in actions)
                    SizedBox(
                      width: width,
                      child: _quickAction(icon, label, onTap),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) =>
      Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: FitPressEffect(
          enabled: true,
          onTap: onTap,
          builder: (context, pressed) => Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: pressed ? FitColors.raised : FitColors.bg,
              borderRadius: BorderRadius.circular(FitRadius.button),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: FitColors.accent),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: FitText.label12.copyWith(
                      color: FitColors.t1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _group(List<Widget> rows) => FitCard(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1),
          row,
        ],
      ],
    ),
  );

  Widget _reminderRow(MemberSettings s) => Semantics(
    button: true,
    child: InkWell(
      key: const Key('reminder-time'),
      onTap: savingReminder ? null : onPickReminderTime,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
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
                padding: const EdgeInsets.all(5),
                child: FitArt(
                  alarmIcon(on: s.reminderOn),
                  board: alarmBoard,
                  bare: true,
                  seconds: 1.2,
                  value: s.reminderHour + s.reminderMinute / 60,
                  valueSeconds: 0.6,
                  replay: (s.reminderOn, s.reminderTime),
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
      ),
    ),
  );

  /// [_row] whose icon plays [motion] once at every tap.
  Widget _playRow(
    IconData icon,
    String label,
    VoidCallback onTap,
    String? value,
    Widget Function(double p, Widget icon) motion,
  ) {
    var plays = 0;
    return StatefulBuilder(
      builder: (context, redraw) => _row(
        icon,
        label,
        () {
          redraw(() => plays++);
          onTap();
        },
        value,
        play: (child) => FitRun(
          key: ValueKey(plays),
          from: plays == 0 ? 1 : 0,
          to: 1,
          seconds: 0.62,
          curve: Curves.linear,
          builder: (context, p, child) => motion(p, child!),
          child: child,
        ),
      ),
    );
  }

  static Widget _rings(double p, Widget icon) => Transform.rotate(
    angle:
        artKeys(p, const [
          (0, 0),
          (0.2, 18),
          (0.4, -18),
          (0.6, 18),
          (0.8, -18),
          (1, 0),
        ]) *
        math.pi /
        180,
    child: icon,
  );

  /// The envelope leaves to the top right, then a new one comes up from below.
  static Widget _fliesOff(double p, Widget icon) {
    final away = Curves.easeIn.transform((p / 0.45).clamp(0, 1));
    final back = FitMotion.curve.transform(((p - 0.45) / 0.55).clamp(0, 1));
    return ClipRect(
      child: Opacity(
        opacity: p < 0.45 ? 1 - away : back,
        child: Transform.translate(
          offset: p < 0.45
              ? Offset(26 * away, -22 * away)
              : Offset(0, 16 * (1 - back)),
          child: icon,
        ),
      ),
    );
  }

  Widget _row(
    IconData icon,
    String label,
    VoidCallback? onTap,
    String? value, {
    Color? valueColor,
    int maxLines = 1,
    Widget Function(Widget icon)? play,
  }) => Semantics(
    button: onTap != null,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: FitColors.raised,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                ),
                child: switch (Icon(icon, size: 18, color: FitColors.t2)) {
                  final picture => play?.call(picture) ?? picture,
                },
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
      ),
    ),
  );
}

/// Asks before logging out: the doors stand ajar and shut once it is confirmed.
class _LogoutDialog extends StatefulWidget {
  const _LogoutDialog();

  @override
  State<_LogoutDialog> createState() => _LogoutDialogState();
}

class _LogoutDialogState extends State<_LogoutDialog> {
  bool _leaving = false;

  Future<void> _leave() async {
    setState(() => _leaving = true);
    await artDone(context, 0.42);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Đăng xuất khỏi tài khoản?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitArt(
          doorScene,
          stripe: false,
          from: 0.1,
          value: _leaving ? 1 : 0.55,
          valueSeconds: _leaving ? 0.46 : 0.6,
        ),
        const SizedBox(height: 16),
        const Text('Bạn cần đăng nhập lại để mở mã vào cửa'),
      ],
    ),
    scrollable: true,
    actions: [
      TextButton(
        onPressed: _leaving ? null : () => Navigator.pop(context, false),
        child: const Text('Ở lại'),
      ),
      TextButton(
        onPressed: _leaving ? null : _leave,
        style: TextButton.styleFrom(foregroundColor: FitColors.negative),
        child: const Text('Đăng xuất'),
      ),
    ],
  );
}

/// Opens the page out of a circle around [from], and closes back into it.
class _CircleRoute extends MaterialPageRoute<void> {
  _CircleRoute({required this.from, required super.builder});

  final Offset from;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MediaQuery.disableAnimationsOf(context)
      ? child
      : ClipPath(clipper: _CircleClipper(from, animation), child: child);
}

class _CircleClipper extends CustomClipper<Path> {
  _CircleClipper(this.center, this.open) : super(reclip: open);

  final Offset center;
  final Animation<double> open;

  @override
  Path getClip(Size size) {
    if (open.value == 1) return Path()..addRect(Offset.zero & size);
    final reach = [
      for (final x in [0.0, size.width])
        for (final y in [0.0, size.height]) (Offset(x, y) - center).distance,
    ].reduce(math.max);
    return Path()..addOval(
      Rect.fromCircle(
        center: center,
        radius: 22 + (reach - 22) * ArtCurve.move.transform(open.value),
      ),
    );
  }

  @override
  bool shouldReclip(_CircleClipper old) =>
      old.center != center || old.open != open;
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
  OnboardingProfile? _onboarding;
  int? _noticeCount;
  GymContact? _gym;
  MemberSettings? _settings;
  List<MemberFreeze> _freezes = const [];
  bool _savingReminder = false;
  bool _reminderAppliedOnce = false;
  final RestReminder _reminder = RestReminder();

  // The account page is a pushed route: it does not rebuild with this State unless told to.
  final ValueNotifier<int> _revision = ValueNotifier(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _revision.value++;
  }

  @override
  void dispose() {
    _revision.dispose();
    super.dispose();
  }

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
      final onboarding = await widget.apiClient.loadOnboarding();
      if (mounted) setState(() => _onboarding = onboarding);
    } catch (_) {
      /* Optional body metrics and goal summary. */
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
    try {
      final freezes = await widget.apiClient.loadFreezes();
      if (mounted) setState(() => _freezes = freezes);
    } catch (_) {
      /* Optional freeze history. */
    }
  }

  Future<void> _openFreezeSheet() async {
    final sub = _data?.subscription;
    if (sub == null) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: FitColors.card,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bảo lưu gói tập', style: FitText.title22),
                const SizedBox(height: 8),
                Text(
                  'Chưa có gói tập đang hiệu lực để bảo lưu',
                  style: FitText.body14,
                ),
                const SizedBox(height: 16),
                FitButton(
                  label: 'Đóng',
                  kind: FitButtonKind.dark,
                  onPressed: () => Navigator.pop(sheet),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    if (sub.pendingFreeze) {
      MemberFreeze? pending;
      for (final item in _freezes) {
        if (item.status == 'ChoDuyet') {
          pending = item;
          break;
        }
      }
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: FitColors.card,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bảo lưu gói tập', style: FitText.title22),
                const SizedBox(height: 8),
                Text('Đang chờ quầy duyệt', style: FitText.section15),
                if (pending != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Bắt đầu ${fitDate(pending.start)} · ${pending.days} ngày',
                    style: FitText.body14,
                  ),
                  if (pending.reason != null &&
                      pending.reason!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Lý do: ${pending.reason!.trim()}',
                      style: FitText.caption13,
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                FitButton(
                  label: 'Đóng',
                  kind: FitButtonKind.dark,
                  onPressed: () => Navigator.pop(sheet),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    if (sub.maxFreezeDays == 0) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: FitColors.card,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bảo lưu gói tập', style: FitText.title22),
                const SizedBox(height: 8),
                Text(
                  'Gói hiện tại không áp dụng bảo lưu',
                  style: FitText.body14,
                ),
                const SizedBox(height: 16),
                FitButton(
                  label: 'Đóng',
                  kind: FitButtonKind.dark,
                  onPressed: () => Navigator.pop(sheet),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FitColors.card,
      builder: (_) =>
          _FreezeRequestSheet(apiClient: widget.apiClient, subscription: sub),
    );
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Đã gửi yêu cầu bảo lưu, chờ quầy duyệt'),
          ),
        );
      await _load();
      await _loadAccountDetails();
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

  String _initials(String fullName) {
    final names = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((x) => x.isNotEmpty)
        .toList();
    return names.isEmpty
        ? '?'
        : names.reversed
              .take(2)
              .toList()
              .reversed
              .map((x) => x[0])
              .join()
              .toUpperCase();
  }

  Future<void> _openNotices() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsPage(apiClient: widget.apiClient),
      ),
    );
    if (mounted) await _loadAccountDetails();
  }

  Future<void> _openAccount(BuildContext avatar) async {
    if (_data == null) return;
    final box = avatar.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(box.size.center(Offset.zero));
    // Desk changes since the last load (package, freeze, name) must show here.
    _load();
    _loadAccountDetails();
    await Navigator.of(context).push(
      _CircleRoute(
        from: from,
        builder: (_) => Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                const FitBackHeader(''),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: _revision,
                    builder: (_, _, _) => _AccountTab(
                      data: _data!,
                      trainingProfile: _trainingProfile,
                      onboarding: _onboarding,
                      noticeCount: _noticeCount,
                      freezes: _freezes,
                      onOpenFreeze: _openFreezeSheet,
                      onOpenPackage: () =>
                          _open(SubscriptionsPage(apiClient: widget.apiClient)),
                      onOpenRenewal: () =>
                          _open(RenewalPage(apiClient: widget.apiClient)),
                      onOpenFace: () =>
                          _open(FaceSettingsPage(apiClient: widget.apiClient)),
                      onOpenGoals: () => _open(
                        TrainingProfilePage(apiClient: widget.apiClient),
                      ),
                      onEditGoals: () => _open(
                        OnboardingPage(
                          apiClient: widget.apiClient,
                          initial: _onboarding,
                          steps: const ['goal', 'schedule'],
                        ),
                      ),
                      onEditBodyMetrics: () => _open(
                        OnboardingPage(
                          apiClient: widget.apiClient,
                          initial: _onboarding,
                          steps: const ['height', 'weight', 'targetWeight'],
                        ),
                      ),
                      onOpenAiHistory: () =>
                          _open(AiHistoryPage(apiClient: widget.apiClient)),
                      onOpenHistory: () =>
                          _open(HistoryPage(apiClient: widget.apiClient)),
                      onOpenPayments: () => _open(
                        HistoryPage(
                          apiClient: widget.apiClient,
                          forPayments: true,
                        ),
                      ),
                      onOpenNutrition: () =>
                          _open(NutritionPage(apiClient: widget.apiClient)),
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
                          _saveReminderSettings(
                            current.copyWith(reminderOn: on),
                          );
                        }
                      },
                      onPickReminderTime: _pickReminderTime,
                      onRefresh: () async {
                        _loadAccountDetails();
                        await _load();
                        if (_error != null && mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(_error!)));
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topUtilityBar(MemberDashboardData data) {
    final unread = _noticeCount ?? 0;
    final initials = _initials(data.profile.fullName);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: FitColors.bg,
        border: Border(bottom: BorderSide(color: FitColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.organizationName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FitText.section15.copyWith(
                color: FitColors.t1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: unread > 0 ? 'Thông báo, $unread chưa đọc' : 'Thông báo',
            child: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              backgroundColor: FitColors.volt,
              textColor: FitColors.onVolt,
              offset: const Offset(-4, 4),
              child: IconButton(
                key: const ValueKey('member-notice-button'),
                tooltip: 'Thông báo',
                style: IconButton.styleFrom(
                  backgroundColor: FitColors.card,
                  side: const BorderSide(color: FitColors.line),
                  minimumSize: const Size(44, 44),
                  fixedSize: const Size(44, 44),
                ),
                onPressed: _openNotices,
                icon: const Icon(
                  LucideIcons300.bell,
                  size: 20,
                  color: FitColors.t1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Tài khoản cá nhân',
            child: Builder(
              builder: (avatar) => InkWell(
                key: const ValueKey('member-avatar-button'),
                customBorder: const CircleBorder(),
                onTap: () => _openAccount(avatar),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: FitColors.accentSoft,
                    border: Border.all(color: FitColors.accent, width: 1.5),
                  ),
                  child: Text(
                    initials,
                    style: FitText.number(15, color: FitColors.accent),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          if (_data != null) _topUtilityBar(_data!),
          Expanded(child: _buildBody()),
        ],
      ),
    ),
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
        return ProgressPage(
          apiClient: widget.apiClient,
          onOpenSchedule: () => setState(() => _tab = 1),
        );
      case 3:
        return NutritionPage(apiClient: widget.apiClient);
      default:
        return ExercisesPage(apiClient: widget.apiClient);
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
    (LucideIcons300.utensils, 'Dinh dưỡng'),
    (LucideIcons300.dumbbell, 'Thư viện'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: FitColors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: FitColors.line),
          boxShadow: [
            BoxShadow(
              color: FitColors.t1.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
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
                    child: Container(
                      decoration: BoxDecoration(
                        color: i == selected
                            ? FitColors.accentSoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _items[i].$1,
                            size: 21,
                            color: i == selected
                                ? FitColors.accent
                                : FitColors.t2,
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _items[i].$2,
                              style: FitText.label12.copyWith(
                                fontSize: 11,
                                color: i == selected
                                    ? FitColors.accent
                                    : FitColors.t2,
                                fontWeight: i == selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _FreezeRequestSheet extends StatefulWidget {
  const _FreezeRequestSheet({
    required this.apiClient,
    required this.subscription,
  });

  final ApiClient apiClient;
  final CurrentSubscription subscription;

  @override
  State<_FreezeRequestSheet> createState() => _FreezeRequestSheetState();
}

class _FreezeRequestSheetState extends State<_FreezeRequestSheet> {
  late DateTime _start;
  late final TextEditingController _daysController;
  late final TextEditingController _reasonController;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start = DateUtils.dateOnly(DateTime.now());
    _daysController = TextEditingController(text: '1');
    _reasonController = TextEditingController();
  }

  @override
  void dispose() {
    _daysController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  DateTime get _maxDate {
    final end = DateUtils.dateOnly(
      widget.subscription.effectiveEndDate ?? widget.subscription.endDate,
    );
    return end.isBefore(_today) ? _today : end;
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start.isAfter(_maxDate) ? _maxDate : _start,
      firstDate: _today,
      lastDate: _maxDate,
    );
    if (picked != null && mounted) {
      setState(() => _start = DateUtils.dateOnly(picked));
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final maxDays = widget.subscription.maxFreezeDays;
    final days = int.tryParse(_daysController.text.trim());
    if (days == null || days < 1 || days > maxDays) {
      setState(() => _error = 'Nhập số ngày từ 1 đến $maxDays');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final reason = _reasonController.text.trim();
    try {
      await widget.apiClient.requestFreeze(
        FreezeRequest(
          start: _start,
          days: days,
          reason: reason.isEmpty ? null : reason,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không gửi được yêu cầu bảo lưu, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxDays = widget.subscription.maxFreezeDays;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bảo lưu gói tập', style: FitText.title22),
              const SizedBox(height: 4),
              Text(
                'Tối đa $maxDays ngày, gửi quầy duyệt trước khi áp dụng',
                style: FitText.caption13,
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder(
                valueListenable: _daysController,
                builder: (context, typed, _) => FitArt(
                  freezeScene(
                    widget.subscription.packageName,
                    fitDaysLeft(_maxDate, _today),
                    maxDays,
                  ),
                  seconds: 1.4,
                  value: (int.tryParse(typed.text.trim()) ?? 0)
                      .clamp(0, maxDays)
                      .toDouble(),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                button: true,
                child: InkWell(
                  key: const Key('freeze-start'),
                  onTap: _submitting ? null : _pickStartDate,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: FitColors.fieldLine),
                      borderRadius: BorderRadius.circular(FitRadius.input),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons300.calendarDays,
                          size: 18,
                          color: FitColors.t2,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ngày bắt đầu', style: FitText.label12),
                              Text(fitDate(_start), style: FitText.body15),
                            ],
                          ),
                        ),
                        const Icon(
                          LucideIcons300.chevronRight,
                          size: 18,
                          color: FitColors.t3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('freeze-days'),
                controller: _daysController,
                enabled: !_submitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Số ngày bảo lưu (1–$maxDays ngày)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('freeze-reason'),
                controller: _reasonController,
                enabled: !_submitting,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Lý do (tùy chọn)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: FitColors.negativeSoft,
                    borderRadius: BorderRadius.circular(FitRadius.control),
                  ),
                  child: Text(
                    _error!,
                    style: FitText.caption13.copyWith(
                      color: FitColors.negative,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FitButton(
                key: const Key('freeze-submit'),
                label: 'Gửi yêu cầu bảo lưu',
                kind: FitButtonKind.primary,
                busy: _submitting,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              FitButton(
                label: 'Đóng',
                kind: FitButtonKind.ghost,
                onPressed: _submitting
                    ? null
                    : () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
