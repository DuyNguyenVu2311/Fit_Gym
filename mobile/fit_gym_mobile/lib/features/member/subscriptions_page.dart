import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'member_models.dart';
import 'renewal_models.dart';
import 'renewal_page.dart';

/// Filter chips: label and the validity values each one keeps (null = all).
const _filters = <(String, Set<String>?)>[
  ('Tất cả', null),
  ('Hiệu lực', {'Usable', 'NotStarted'}),
  ('Hết hạn', {'Expired', 'Cancelled'}),
  ('Chờ thanh toán', {'PaymentUnconfirmed'}),
];

/// Every registration of the member as a contract card, newest first.
class SubscriptionsPage extends StatefulWidget {
  const SubscriptionsPage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends State<SubscriptionsPage> {
  List<MemberRegistration> _registrations = const [];
  List<MemberPayment> _payments = const [];
  int _filter = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait<dynamic>([
        widget.apiClient.loadSubscriptions(),
        widget.apiClient.loadPayments(),
      ]);
      if (mounted) {
        setState(() {
          _registrations = (result[0] as List<MemberRegistration>)
            ..sort((a, b) => b.startDate.compareTo(a.startDate));
          _payments = result[1] as List<MemberPayment>;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được gói tập, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Gói tập & hợp đồng'),
          Expanded(
            child: FitStateSwitcher(
              child: _loading
                  ? const Center(
                      key: ValueKey('loading'),
                      child: CircularProgressIndicator(),
                    )
                  : _error != null
                  ? FitEmptyState(
                      key: const ValueKey('error'),
                      icon: LucideIcons300.cloudOff,
                      message: _error!,
                      onAction: _load,
                    )
                  : RefreshIndicator(
                      key: const ValueKey('content'),
                      onRefresh: _load,
                      child: _content(),
                    ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _content() {
    final keep = _filters[_filter].$2;
    final shown = _registrations
        .where((r) => keep == null || keep.contains(r.validity))
        .toList();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        const FitArt(contractScene, seconds: 1.6),
        const SizedBox(height: 16),
        FitEntrance(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, f) in _filters.indexed)
                ChoiceChip(
                  label: Text(f.$1),
                  selected: i == _filter,
                  showCheckmark: false,
                  selectedColor: FitColors.accentSoft,
                  backgroundColor: FitColors.card,
                  side: BorderSide(
                    color: i == _filter ? FitColors.accent : FitColors.line,
                  ),
                  labelStyle: FitText.caption13.copyWith(
                    color: i == _filter ? FitColors.accent : FitColors.t2,
                    fontWeight: FontWeight.w500,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) {
                    if (!reduceMotion) HapticFeedback.lightImpact();
                    setState(() => _filter = i);
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FitStateSwitcher(
          child: KeyedSubtree(
            key: ValueKey('filter-$_filter-${shown.length}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40, bottom: 20),
                    child: FitEmptyState(
                      icon: LucideIcons300.ticket,
                      message: _registrations.isEmpty
                          ? 'Chưa có gói tập'
                          : 'Không có gói nào ở mục này',
                    ),
                  ),
                for (final (i, r) in shown.indexed) ...[
                  FitStaggerEntrance(index: i, child: _card(r)),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        FitStaggerEntrance(
          index: shown.length.clamp(0, 6),
          child: FitButton(
            label: 'Gia hạn gói',
            kind: FitButtonKind.dark,
            onPressed: () => _open(RenewalPage(apiClient: widget.apiClient)),
          ),
        ),
      ],
    );
  }

  Widget _card(MemberRegistration r) {
    final payment = _payments
        .where((p) => p.registrationId == r.registrationId)
        .firstOrNull;
    final today = DateUtils.dateOnly(DateTime.now());
    final start = DateUtils.dateOnly(r.startDate);
    final end = DateUtils.dateOnly(r.endDate);
    final total = end.difference(start).inDays + 1;
    final left = fitDaysLeft(end, today);
    final nearExpiry = left <= 7;
    final pendingQr =
        payment != null &&
        payment.status == 'ChoThanhToan' &&
        payment.method == 'QR';
    final (payFg, payBg) = switch (payment?.status) {
      'ThanhCong' => (FitColors.positive, FitColors.positiveSoft),
      'ChoThanhToan' => (FitColors.warn, FitColors.warnSoft),
      _ => (FitColors.t3, FitColors.raised),
    };
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  r.packageName,
                  style: FitText.section15.copyWith(fontSize: 16),
                ),
              ),
              const SizedBox(width: 8),
              FitStatusChip(r.validityLabel, tone: r.validityTone),
            ],
          ),
          if (r.isUsable) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$left',
                      style: FitText.number(
                        36,
                        color: nearExpiry ? FitColors.warn : FitColors.accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Còn $left ngày',
                      style: FitText.caption13.copyWith(
                        color: nearExpiry ? FitColors.warn : FitColors.t2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ((total - left) / total).clamp(0, 1).toDouble(),
                minHeight: 7,
                color: nearExpiry ? FitColors.warn : FitColors.accent,
                backgroundColor: FitColors.raised,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: FitColors.bg,
              borderRadius: BorderRadius.circular(FitRadius.button),
            ),
            child: Row(
              children: [
                _field('Mã đăng ký', '#${r.registrationId}'),
                const SizedBox(width: 8),
                _field('Bắt đầu', fitDate(r.startDate)),
                const SizedBox(width: 8),
                _field('Kết thúc', fitDate(r.endDate)),
              ],
            ),
          ),
          if (payment != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: payBg,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: payFg,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${switch (payment.status) {
                        'ThanhCong' => 'Đã thanh toán',
                        'ChoThanhToan' => 'Chờ xác nhận',
                        _ => 'Đã hủy',
                      }} · ${_method(payment.method)}',
                      style: FitText.label12.copyWith(
                        color: payFg,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        fitMoney(payment.amount),
                        style: FitText.number(18, color: payFg),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (pendingQr) ...[
            const SizedBox(height: 12),
            FitButton(
              label: 'Mở mã QR thanh toán',
              icon: LucideIcons300.qrCode,
              kind: FitButtonKind.dark,
              onPressed: () => _open(
                PaymentQrPage(
                  apiClient: widget.apiClient,
                  paymentId: payment.paymentId,
                  requestCode: payment.requestCode,
                  amount: payment.amount,
                  fromHistory: true,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _method(String method) => switch (method) {
    'TienMat' => 'Tiền mặt',
    'QR' => 'Chuyển khoản QR',
    _ => method,
  };

  Widget _field(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: FitText.label12,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: FitText.number(17, color: FitColors.t1)),
        ),
      ],
    ),
  );
}
