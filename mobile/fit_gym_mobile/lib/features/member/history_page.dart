import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'member_models.dart';
import 'renewal_models.dart';
import 'renewal_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.apiClient});
  final ApiClient apiClient;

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
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? FitEmptyState(
                    icon: LucideIcons300.cloudOff,
                    message: _error!,
                    onAction: _load,
                  )
                : RefreshIndicator(onRefresh: _load, child: _content()),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Row(
          children: [
            _stat('Lượt vào 30 ngày', '$visits'),
            const SizedBox(width: 10),
            _stat('Đã thanh toán', fitMoney(paid)),
          ],
        ),
        const SizedBox(height: 24),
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
                      if (i > 0) const Divider(),
                      _paymentRow(p),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 24),
        const FitSectionTitle('Lượt vào phòng'),
        FitCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _checkIns.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Chưa có lượt vào phòng trong 30 ngày',
                    style: FitText.body14,
                  ),
                )
              : Column(
                  children: [
                    for (final (i, c) in _checkIns.indexed) ...[
                      if (i > 0) const Divider(),
                      _checkInRow(c),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value) => Expanded(
    child: FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FitText.label12),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, maxLines: 1, style: FitText.number(28)),
          ),
        ],
      ),
    ),
  );

  Widget _paymentRow(MemberPayment p) {
    final pendingQr = p.status == 'ChoThanhToan' && p.method == 'QR';
    final (label, color) = switch (p.status) {
      'ThanhCong' => ('Thành công', FitColors.positive),
      'ChoThanhToan' => ('Chờ xác nhận', FitColors.accent),
      _ => ('Không thành công', FitColors.t3),
    };
    return InkWell(
      onTap: pendingQr ? () => _openQr(p) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              p.method == 'QR'
                  ? LucideIcons300.qrCode
                  : LucideIcons300.banknote,
              size: 20,
              color: FitColors.t2,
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
                  if (pendingQr)
                    Text(
                      'Xem mã QR',
                      style: FitText.label12.copyWith(color: FitColors.accent),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(fitMoney(p.amount), style: FitText.number(20)),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(label, style: FitText.label12),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkInRow(MemberCheckIn c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        const Icon(LucideIcons300.logIn, size: 20, color: FitColors.t2),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(fitDateTime(c.checkedInAt), style: FitText.body15),
              const SizedBox(height: 2),
              Text(_packageName(c.registrationId), style: FitText.label12),
            ],
          ),
        ),
        Text(switch (c.method) {
          'KhuonMat' => 'Khuôn mặt',
          'ThuCong' => 'Tại quầy',
          'MaQR' || 'QR' => 'Mã QR',
          _ => c.method,
        }, style: FitText.label12),
      ],
    ),
  );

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
