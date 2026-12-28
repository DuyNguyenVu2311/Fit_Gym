import 'package:flutter/material.dart';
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

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.apiClient,
    this.forPayments = false,
  });
  final ApiClient apiClient;

  /// Opened from "Thanh toán": a receipt on top instead of the clock.
  final bool forPayments;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<MemberPayment> _payments = const [];
  List<MemberCheckIn> _checkIns = const [];
  List<MemberRegistration> _registrations = const [];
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
        widget.apiClient.loadPayments(),
        widget.apiClient.loadCheckIns(),
        widget.apiClient.loadSubscriptions(),
      ]);
      if (mounted) {
        setState(() {
          _payments = result[0] as List<MemberPayment>;
          _checkIns = result[1] as List<MemberCheckIn>;
          _registrations = result[2] as List<MemberRegistration>;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được lịch sử, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _packageName(int id) {
    for (final registration in _registrations) {
      if (registration.registrationId == id) return registration.packageName;
    }
    return 'Gói tập';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Lịch sử'),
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
    final visits = _checkIns.where((c) => c.status == 'ThanhCong').length;
    final paid = _payments
        .where((p) => p.status == 'ThanhCong')
        .fold<double>(0, (sum, p) => sum + p.amount);
    final lastPaid = switch (_payments
        .where((p) => p.status == 'ThanhCong')
        .firstOrNull) {
      final p? => fitMoney(p.amount),
      null => '',
    };
    final stackStats = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (widget.forPayments)
          FitArt(receiptScene(lastPaid), seconds: 1.3)
        else
          const FitArt(clockScene, seconds: 1.3, stripe: false),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 0,
          child: stackStats
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitStatTile(
                      value: '$visits',
                      label: 'Lượt vào 30 ngày',
                      valueColor: FitColors.accent,
                    ),
                    const SizedBox(height: 10),
                    FitStatTile(value: fitMoney(paid), label: 'Đã thanh toán'),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: FitStatTile(
                        value: '$visits',
                        label: 'Lượt vào 30 ngày',
                        valueColor: FitColors.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FitStatTile(
                        value: fitMoney(paid),
                        label: 'Đã thanh toán',
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 24),
        FitStaggerEntrance(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FitSectionTitle('Thanh toán'),
              FitCard(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _payments.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Chưa có giao dịch thanh toán',
                          style: FitText.body14,
                        ),
                      )
                    : Column(
                        children: [
                          for (final (i, p) in _payments.indexed) ...[
                            if (i > 0) const Divider(height: 1),
                            _paymentRow(p),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FitStaggerEntrance(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FitSectionTitle('Lượt vào phòng'),
              FitCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: _checkIns.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Chưa có lượt vào phòng trong 30 ngày',
                          style: FitText.body14,
                        ),
                      )
                    : Column(
                        children: [
                          for (final (i, c) in _checkIns.indexed)
                            _checkInRow(
                              c,
                              isFirst: i == 0,
                              isLast: i == _checkIns.length - 1,
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _paymentRow(MemberPayment p) {
    final pendingQr = p.status == 'ChoThanhToan' && p.method == 'QR';
    final (label, tone) = switch (p.status) {
      'ThanhCong' => ('Thành công', FitTone.ok),
      'ChoThanhToan' => ('Chờ xác nhận', FitTone.warn),
      _ => ('Không thành công', FitTone.off),
    };
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: pendingQr ? FitColors.warnSoft : FitColors.raised,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Icon(
                p.method == 'QR'
                    ? LucideIcons300.qrCode
                    : LucideIcons300.banknote,
                size: 20,
                color: pendingQr ? FitColors.warn : FitColors.t2,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_packageName(p.registrationId), style: FitText.body15),
                  const SizedBox(height: 2),
                  Text(
                    '${p.method == 'TienMat' ? 'Tiền mặt' : p.method} · ${fitDate(p.paymentDate)}',
                    style: FitText.label12,
                  ),
                  if (pendingQr) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: FitColors.accentSoft,
                        borderRadius: BorderRadius.circular(FitRadius.chip),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Xem mã QR',
                            style: FitText.label12.copyWith(
                              color: FitColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            LucideIcons300.chevronRight,
                            size: 14,
                            color: FitColors.accent,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(fitMoney(p.amount), style: FitText.number(22)),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: FitStatusChip(label, tone: tone),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (!pendingQr) return content;
    return Semantics(
      button: true,
      child: FitHapticPress(
        enabled: true,
        onTap: () => _openQr(p),
        builder: (context, pressed) => ColoredBox(
          color: pressed ? FitColors.bg : Colors.transparent,
          child: content,
        ),
      ),
    );
  }

  Widget _checkInRow(
    MemberCheckIn c, {
    required bool isFirst,
    required bool isLast,
  }) {
    final ok = c.status == 'ThanhCong';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst ? Colors.transparent : FitColors.line,
                  ),
                ),
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: ok ? FitColors.accentSoft : FitColors.raised,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: ok ? FitColors.accent : FitColors.t3,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : FitColors.line,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            fitDateTime(c.checkedInAt),
                            style: FitText.number(17, color: FitColors.t1),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _packageName(c.registrationId),
                          style: FitText.caption13,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: FitColors.raised,
                      borderRadius: BorderRadius.circular(FitRadius.chip),
                    ),
                    child: Text(c.methodLabel, style: FitText.label12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openQr(MemberPayment payment) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentQrPage(
          apiClient: widget.apiClient,
          paymentId: payment.paymentId,
          requestCode: payment.requestCode,
          amount: payment.amount,
          fromHistory: true,
        ),
      ),
    );
    if (mounted) await _load();
  }
}
