import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'notice_store.dart';
import 'plan_models.dart';

/// Payment and package notices go under the first topic, plan notices under the second.
bool _isMembership(MemberNotice n) =>
    n.type == 'payment' || n.type == 'subscription';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.apiClient, this.store});
  final ApiClient apiClient;

  /// Defaults to the server-side store; tests pass an in-memory one.
  final NoticeReadStore? store;
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final NoticeReadStore _store =
      widget.store ?? ApiNoticeStore(widget.apiClient);
  List<MemberNotice>? notices;
  Set<String> read = {};

  /// Null until the read ids arrive; keeps its last count while the number drops.
  int? _unread;
  bool? membershipTab;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final rows = await widget.apiClient.loadNotices();
      // Read state loads after the list, so a slow store never blocks it.
      _store.readIds().then((ids) {
        if (mounted) {
          setState(() {
            read = ids;
            _unread = rows.where((n) => !ids.contains(n.id)).length;
          });
        }
      });
      if (mounted) {
        setState(() {
          notices = rows;
          // Open on the topic of the newest notice.
          membershipTab ??= rows.isEmpty || _isMembership(rows.first);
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

  Future<void> _markRead(Iterable<String> ids) async {
    final all = {for (final n in notices!) n.id};
    await _store.markRead(ids, keep: all);
    if (mounted) setState(() => read = mergeReadIds(read, ids, all));
  }

  @override
  Widget build(BuildContext context) {
    final unread = notices?.where((n) => !read.contains(n.id)).toList() ?? [];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FitBackHeader(
              'Thông báo',
              trailing: unread.isEmpty
                  ? null
                  : TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () {
                        if (!reduceMotion) HapticFeedback.lightImpact();
                        _markRead(unread.map((n) => n.id));
                      },
                      child: const Text('Đánh dấu đã đọc'),
                    ),
            ),
            Expanded(child: FitStateSwitcher(child: _body())),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (notices == null && error == null) {
      return const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(),
      );
    }
    if (error != null) {
      return FitEmptyState(
        key: const ValueKey('error'),
        icon: LucideIcons300.cloudOff,
        message: error!,
        onAction: load,
      );
    }
    final shown = notices!
        .where((n) => _isMembership(n) == membershipTab)
        .toList();
    final groups = fitGroupByDay(shown, (n) => n.date, DateTime.now());
    return RefreshIndicator(
      key: const ValueKey('content'),
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          _bell(),
          const SizedBox(height: 16),
          FitEntrance(child: _topics()),
          FitStateSwitcher(
            child: KeyedSubtree(
              key: ValueKey('topic-$membershipTab-${shown.length}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (shown.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: FitEmptyState(
                        icon: LucideIcons300.bell,
                        message: 'Chưa có thông báo',
                      ),
                    ),
                  for (final (gi, g) in groups.indexed)
                    FitStaggerEntrance(
                      index: gi,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Text(
                                  g.label,
                                  style: FitText.label12.copyWith(
                                    color: FitColors.t2,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Divider(
                                    height: 1,
                                    color: FitColors.line,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FitCard(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                for (final (i, n) in g.items.indexed) ...[
                                  if (i > 0) const Divider(height: 1),
                                  _row(n),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bell() {
    final left = notices!.where((n) => !read.contains(n.id)).length;
    if (_unread != null && left > 0) _unread = left;
    return FitArt(
      bellScene(_unread ?? 0),
      seconds: 1.75,
      value: left == 0 ? 1 : 0,
      valueCurve: Curves.easeIn,
    );
  }

  Widget _topics() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: FitColors.raised,
      borderRadius: BorderRadius.circular(FitRadius.pill),
    ),
    child: Row(
      children: [
        _topic('Gói tập & thanh toán', true),
        _topic('Tập luyện', false),
      ],
    ),
  );

  Widget _topic(String label, bool membership) {
    final on = membershipTab == membership;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: FitHapticPress(
          enabled: true,
          onTap: () => setState(() => membershipTab = membership),
          builder: (context, pressed) => AnimatedContainer(
            duration: reduceMotion ? Duration.zero : FitMotion.press,
            curve: FitMotion.curve,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on
                  ? FitColors.card
                  : pressed
                  ? FitColors.bg
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(FitRadius.pill),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: FitText.caption13.copyWith(
                  color: on ? FitColors.t1 : FitColors.t2,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(MemberNotice n) {
    final fresh = !read.contains(n.id);
    String two(int v) => v.toString().padLeft(2, '0');
    // Date-only notices (package end dates) carry no time worth showing.
    final time = n.date.hour == 0 && n.date.minute == 0
        ? ''
        : '${two(n.date.hour)}:${two(n.date.minute)}';
    final rowBody = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: fresh ? FitColors.accentSoft : FitColors.raised,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Icon(
                switch (n.type) {
                  'payment' => LucideIcons300.wallet,
                  'subscription' => LucideIcons300.ticket,
                  'plan' => LucideIcons300.calendarCheck,
                  _ => LucideIcons300.bell,
                },
                size: 20,
                color: fresh ? FitColors.accent : FitColors.t2,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(n.title, style: FitText.section15)),
                      if (fresh) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: FitColors.accentSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Mới',
                            style: FitText.label12.copyWith(
                              fontSize: 11,
                              color: FitColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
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
            if (time.isNotEmpty) ...[
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  time,
                  style: FitText.number(
                    15,
                    color: fresh ? FitColors.accent : FitColors.t3,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (!fresh) return rowBody;
    return FitHapticPress(
      enabled: true,
      onTap: () => _markRead([n.id]),
      builder: (context, pressed) => ColoredBox(
        color: pressed ? FitColors.bg : Colors.transparent,
        child: rowBody,
      ),
    );
  }
}
