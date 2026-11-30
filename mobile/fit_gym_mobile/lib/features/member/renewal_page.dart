import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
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
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Gói tập'),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: [
                      _currentCard(),
                      const SizedBox(height: 24),
                      const FitSectionTitle('Gia hạn'),
                      if (_hasPending)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FitCard(
                            color: FitColors.raised,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  LucideIcons300.clock,
                                  size: 18,
                                  color: FitColors.t2,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Bạn có yêu cầu gia hạn đang chờ xác nhận. Xem mã QR trong Lịch sử thanh toán.',
                                    style: FitText.body14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_packages.isEmpty)
                        Text(
                          'Chưa có gói tập đang cung cấp',
                          style: FitText.body14,
                        ),
                      for (final package in _packages) ...[
                        _packageOption(package),
                        const SizedBox(height: 8),
                      ],
                      if (_quote != null) ...[
                        const SizedBox(height: 12),
                        FitCard(
                          child: Column(
                            children: [
                              _quoteRow('Bắt đầu', fitDate(_quote!.startDate)),
                              const SizedBox(height: 10),
                              _quoteRow('Kết thúc', fitDate(_quote!.endDate)),
                              const Divider(height: 24),
                              _quoteRow(
                                'Tổng tiền',
                                fitMoney(_quote!.totalAmount),
                                total: true,
                              ),
                            ],
                          ),
                        ),
                      ] else if (_selected != null && _error == null)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            _error!,
                            style: FitText.body14.copyWith(
                              color: FitColors.negative,
                            ),
                          ),
                        ),
                      const SizedBox(height: 28),
                      FitButton(
                        label: _result == null
                            ? 'Gia hạn bằng mã QR'
                            : 'Xem mã QR thanh toán',
                        icon: LucideIcons300.qrCode,
                        busy: _submitting,
                        onPressed: _quote == null || _hasPending
                            ? null
                            : _submit,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Gói được kích hoạt sau khi nhân viên xác nhận đã nhận tiền',
                        textAlign: TextAlign.center,
                        style: FitText.label12,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    ),
  );

  Widget _currentCard() {
    final source = _source;
    if (source == null) {
      return FitCard(
        child: Text(
          'Chưa có gói tập đủ điều kiện gia hạn',
          style: FitText.body14,
        ),
      );
    }
    final left = DateUtils.dateOnly(source.endDate)
        .difference(DateUtils.dateOnly(DateTime.now()))
        .inDays
        .clamp(0, 9999);
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(source.packageName, style: FitText.title22)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: FitColors.raised,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: source.isUsable
                            ? FitColors.positive
                            : FitColors.t3,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      source.isUsable ? 'Còn hiệu lực' : 'Hết hạn',
                      style: FitText.label12,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$left', style: FitText.number(40)),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'ngày còn lại · đến ${fitDate(source.endDate)}',
                  style: FitText.caption13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _packageOption(MemberPackage package) {
    final on = _selected?.packageId == package.packageId;
    return InkWell(
      onTap: _source == null ? null : () => _selectPackage(package),
      borderRadius: BorderRadius.circular(FitRadius.button),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: FitColors.card,
          borderRadius: BorderRadius.circular(FitRadius.button),
          border: Border.all(
            color: on ? FitColors.t1 : FitColors.line,
            width: on ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              on ? LucideIcons300.circleCheck : LucideIcons300.circle,
              size: 20,
              color: on ? FitColors.t1 : FitColors.t3,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(package.name, style: FitText.body15)),
            Text(fitMoney(package.price), style: FitText.number(20)),
          ],
        ),
      ),
    );
  }

  Widget _quoteRow(String label, String value, {bool total = false}) => Row(
    children: [
      Expanded(child: Text(label, style: FitText.body14)),
      Text(value, style: total ? FitText.number(26) : FitText.body15),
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
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Thanh toán bằng QR'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                Text(
                  'Quét mã bằng ứng dụng ngân hàng để chuyển khoản',
                  style: FitText.body14,
                ),
                const SizedBox(height: 16),
                PaymentQrCard(
                  apiClient: apiClient,
                  paymentId: paymentId,
                  requestCode: requestCode,
                ),
                const SizedBox(height: 12),
                FitCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Số tiền', style: FitText.label12),
                            const SizedBox(height: 4),
                            Text(fitMoney(amount), style: FitText.number(32)),
                          ],
                        ),
                      ),
                      Text(
                        'Chờ xác nhận',
                        style: FitText.caption13.copyWith(
                          color: FitColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FitButton(
                  label: 'Tôi đã chuyển khoản',
                  kind: FitButtonKind.dark,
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
                ),
                FitButton(
                  label: 'Huỷ',
                  kind: FitButtonKind.ghost,
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(height: 8),
                Text(
                  'Nhân viên xác nhận thanh toán sau khi nhận tiền. Nút trên không xác nhận giao dịch.',
                  textAlign: TextAlign.center,
                  style: FitText.label12,
                ),
              ],
            ),
          ),
        ],
      ),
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
  Widget build(BuildContext context) => FitCard(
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
                child: FitEmptyState(
                  icon: Icons.broken_image_outlined,
                  message: 'Không thể tải mã QR',
                  onAction: () => setState(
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
          style: const TextStyle(color: FitColors.t2),
        ),
      ],
    ),
  );
}
