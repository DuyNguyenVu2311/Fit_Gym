import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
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
      if (mounted) setState(() => _error = 'Không thể tải lịch sử.');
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
      child: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? MemberState(
                  icon: Icons.cloud_off_outlined,
                  message: _error!,
                  onRetry: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 106, 20, 32),
                    children: [
                      Text(
                        'Lịch sử',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 24),
                      const MemberSectionTitle('Thanh toán'),
                      const SizedBox(height: 14),
                      MemberPanel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Column(
                          children: [
                            if (_payments.isEmpty)
                              const Text(
                                'Chưa có giao dịch thanh toán',
                                style: TextStyle(color: AppTheme.muted),
                              ),
                            for (var i = 0; i < _payments.length; i++) ...[
                              if (i > 0) const Divider(height: 12),
                              InkWell(
                                onTap:
                                    _payments[i].status == 'ChoThanhToan' &&
                                        _payments[i].method == 'QR'
                                    ? () => _openQr(_payments[i])
                                    : null,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_packageName(_payments[i].registrationId)} · ${designMoney(_payments[i].amount)}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_payments[i].method == 'TienMat' ? 'Tiền mặt' : _payments[i].method} · ${memberDate(_payments[i].paymentDate)}',
                                            style: const TextStyle(
                                              color: AppTheme.faint,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.circle,
                                      size: 7,
                                      color: _payments[i].status == 'ThanhCong'
                                          ? AppTheme.positive
                                          : AppTheme.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _payments[i].status == 'ThanhCong'
                                          ? 'Thành công'
                                          : _payments[i].status ==
                                                'ChoThanhToan'
                                          ? 'Chờ xác nhận'
                                          : _payments[i].status,
                                      style: const TextStyle(
                                        color: AppTheme.muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const MemberSectionTitle('Lượt vào phòng'),
                      const SizedBox(height: 14),
                      MemberPanel(
                        child: Column(
                          children: [
                            if (_checkIns.isEmpty)
                              const Text(
                                'Chưa có lượt vào phòng trong 30 ngày',
                                style: TextStyle(color: AppTheme.muted),
                              ),
                            for (var i = 0; i < _checkIns.length; i++) ...[
                              if (i > 0) const Divider(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          memberDateTime(
                                            _checkIns[i].checkedInAt,
                                          ).replaceAll(' · ', ', '),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _packageName(
                                            _checkIns[i].registrationId,
                                          ),
                                          style: const TextStyle(
                                            color: AppTheme.faint,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    _checkIns[i].method == 'KhuonMat'
                                        ? 'Khuôn mặt'
                                        : _checkIns[i].method == 'ThuCong'
                                        ? 'Thủ công'
                                        : _checkIns[i].method,
                                    style: const TextStyle(
                                      color: AppTheme.faint,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          const Positioned(top: 59, left: 20, child: DesignBack()),
        ],
      ),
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
