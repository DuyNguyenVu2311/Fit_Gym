import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
import 'history_page.dart';
import 'renewal_models.dart';

class RenewalPage extends StatefulWidget {
  const RenewalPage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<RenewalPage> createState() => _RenewalPageState();
}

class _RenewalPageState extends State<RenewalPage> {
  List<MemberPackage> _packages = const [];
  MemberRegistration? _source;
  MemberPackage? _selected;
  RenewalQuote? _quote;
  RenewalResult? _result;
  String? _requestKey;
  String? _error;
  bool _loading = true;
  bool _submitting = false;
  bool _hasPending = false;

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
      final registrations = await widget.apiClient.loadSubscriptions();
      final renewable = registrations.where((item) => item.canRenew).toList()
        ..sort((a, b) => b.endDate.compareTo(a.endDate));
      final packages = await widget.apiClient.loadPackages();
      if (!mounted) return;
      setState(() {
        _source = renewable.isEmpty ? null : renewable.first;
        _packages = packages;
        _hasPending = registrations.any(
          (item) => item.paymentStatus == 'ChoThanhToan',
        );
      });
      if (_source != null && packages.isNotEmpty) {
        await _selectPackage(
          packages.where((x) => x.name == _source!.packageName).firstOrNull ??
              packages.first,
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tải thông tin gia hạn.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectPackage(MemberPackage package) async {
    setState(() {
      _selected = package;
      _quote = null;
      _result = null;
      _requestKey = null;
      _error = null;
    });
    try {
      final quote = await widget.apiClient.quoteRenewal(
        _source!.registrationId,
        package.packageId,
      );
      if (mounted && _selected?.packageId == package.packageId) {
        setState(() => _quote = quote);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể tính thời hạn gia hạn.');
    }
  }

  Future<void> _submit() async {
    final package = _selected;
    final quote = _quote;
    final source = _source;
    if (package == null ||
        quote == null ||
        source == null ||
        _submitting ||
        _hasPending) {
      return;
    }
    if (_result != null) {
      await _openQr(_result!);
      return;
    }
    _requestKey ??= List<int>.generate(
      16,
      (_) => Random.secure().nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await widget.apiClient.createRenewal(
        source.registrationId,
        package.packageId,
        quote,
        _requestKey!,
      );
      if (!mounted) return;
      setState(() => _result = result);
      await _openQr(result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể gửi yêu cầu gia hạn.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openQr(RenewalResult result) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PaymentQrPage(
        apiClient: widget.apiClient,
        paymentId: result.paymentId,
        requestCode: result.paymentRequestCode,
        amount: _quote!.totalAmount,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 59, 20, 50),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const DesignBack(),
                        const SizedBox(height: 16),
                        Text(
                          'Gói tập',
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 24),
                        MemberPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          child: _source == null
                              ? const Text(
                                  'Chưa có gói tập đủ điều kiện gia hạn',
                                  style: TextStyle(color: AppTheme.muted),
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _source!.packageName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          Text(
                                            'Đến hết ${memberDate(_source!.endDate)} · Còn ${DateUtils.dateOnly(_source!.endDate).difference(DateUtils.dateOnly(DateTime.now())).inDays.clamp(0, 9999)} ngày',
                                            style: const TextStyle(
                                              color: AppTheme.faint,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Icon(
                                      Icons.circle,
                                      size: 7,
                                      color: _source!.isUsable
                                          ? AppTheme.positive
                                          : AppTheme.faint,
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 74,
                                      child: Text(
                                        _source!.isUsable
                                            ? 'Còn hiệu lực'
                                            : 'Hết hạn',
                                        style: const TextStyle(
                                          color: AppTheme.muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 20),
                        const MemberSectionTitle('Gia hạn'),
                        const SizedBox(height: 14),
                        if (_hasPending)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Bạn có yêu cầu gia hạn đang chờ xác nhận. Xem mã QR trong Lịch sử thanh toán.',
                              style: TextStyle(color: AppTheme.muted),
                            ),
                          ),
                        if (_packages.isEmpty)
                          const Text('Chưa có gói tập đang cung cấp'),
                        for (final package in _packages) ...[
                          InkWell(
                            onTap: _source == null
                                ? null
                                : () => _selectPackage(package),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              height: 56,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: _selected?.packageId == package.packageId
                                    ? AppTheme.raised
                                    : AppTheme.card,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      _selected?.packageId == package.packageId
                                      ? AppTheme.accent
                                      : AppTheme.line,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      package.name,
                                      style: const TextStyle(fontSize: 15),
                                    ),
                                  ),
                                  Text(
                                    designMoney(package.price),
                                    style: TextStyle(
                                      fontSize: 15,
                                      color:
                                          _selected?.packageId ==
                                              package.packageId
                                          ? AppTheme.ink
                                          : AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (_quote != null) ...[
                          const SizedBox(height: 12),
                          MemberPanel(
                            child: Column(
                              children: [
                                _quoteRow(
                                  'Bắt đầu',
                                  memberDate(_quote!.startDate),
                                ),
                                const SizedBox(height: 12),
                                _quoteRow(
                                  'Kết thúc',
                                  memberDate(_quote!.endDate),
                                ),
                                const Divider(height: 24),
                                _quoteRow(
                                  'Tổng tiền',
                                  designMoney(_quote!.totalAmount),
                                  total: true,
                                ),
                              ],
                            ),
                          ),
                        ] else if (_selected != null && _error == null)
                          const Center(child: CircularProgressIndicator()),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: AppTheme.negative),
                            ),
                          ),
                        const SizedBox(height: 46),
                        FilledButton(
                          onPressed:
                              _quote == null || _submitting || _hasPending
                              ? null
                              : _submit,
                          child: Text(
                            _submitting
                                ? 'Đang gửi...'
                                : _result == null
                                ? 'Gia hạn bằng mã QR'
                                : 'Xem mã QR thanh toán',
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Gói được kích hoạt sau khi nhân viên xác nhận đã nhận tiền',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.faint, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
  );
  Widget _quoteRow(String label, String value, {bool total = false}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: const TextStyle(fontSize: 15, color: AppTheme.muted),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: total ? 20 : 15,
          fontWeight: total ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ],
  );
}

class PaymentQrPage extends StatelessWidget {
  const PaymentQrPage({
    super.key,
    required this.apiClient,
    required this.paymentId,
    required this.requestCode,
    required this.amount,
    this.fromHistory = false,
  });
  final ApiClient apiClient;
  final int paymentId;
  final String requestCode;
  final double amount;
  final bool fromHistory;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thanh toán bằng QR')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
      children: [
        Text(
          'Thanh toán bằng QR',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        const Text(
          'Quét mã để chuyển khoản theo yêu cầu gia hạn',
          style: TextStyle(color: AppTheme.muted),
        ),
        const SizedBox(height: 28),
        PaymentQrCard(
          apiClient: apiClient,
          paymentId: paymentId,
          requestCode: requestCode,
        ),
        const SizedBox(height: 18),
        MemberPanel(
          child: Column(
            children: [
              MemberValueRow(
                label: 'Số tiền',
                value: memberMoney(amount),
                valueColor: AppTheme.accent,
              ),
              const MemberValueRow(label: 'Trạng thái', value: 'Chờ xác nhận'),
            ],
          ),
        ),
        const SizedBox(height: 26),
        FilledButton(
          onPressed: () {
            if (fromHistory) {
              Navigator.pop(context);
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => HistoryPage(apiClient: apiClient),
                ),
              );
            }
          },
          child: const Text('Tôi đã chuyển khoản'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        const SizedBox(height: 14),
        const Text(
          'Nhân viên xác nhận thanh toán sau khi nhận tiền. Nút trên không xác nhận giao dịch.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.faint, fontSize: 13),
        ),
      ],
    ),
  );
}

class PaymentQrCard extends StatefulWidget {
  const PaymentQrCard({
    super.key,
    required this.apiClient,
    required this.paymentId,
    required this.requestCode,
  });
  final ApiClient apiClient;
  final int paymentId;
  final String requestCode;

  @override
  State<PaymentQrCard> createState() => _PaymentQrCardState();
}

class _PaymentQrCardState extends State<PaymentQrCard> {
  late Future<List<int>> _qr = widget.apiClient.loadPaymentQr(widget.paymentId);

  @override
  Widget build(BuildContext context) => MemberPanel(
    child: Column(
      children: [
        const Text(
          'Mã QR giao dịch',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 18),
        FutureBuilder<List<int>>(
          future: _qr,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return SizedBox(
                height: 210,
                child: MemberState(
                  icon: Icons.broken_image_outlined,
                  message: 'Không thể tải mã QR',
                  onRetry: () => setState(
                    () =>
                        _qr = widget.apiClient.loadPaymentQr(widget.paymentId),
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 210,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return Container(
              width: 210,
              height: 210,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Image.memory(
                Uint8List.fromList(snapshot.data!),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.black,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        SelectableText(
          'Mã yêu cầu: ${widget.requestCode}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.muted),
        ),
      ],
    ),
  );
}
