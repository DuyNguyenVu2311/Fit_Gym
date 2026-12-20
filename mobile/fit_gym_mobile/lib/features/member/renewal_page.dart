import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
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
            child: FitStateSwitcher(
              child: _loading
                  ? const Center(
                      key: ValueKey('loading'),
                      child: CircularProgressIndicator(),
                    )
                  : ListView(
                      key: const ValueKey('content'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      children: [
                        FitStaggerEntrance(index: 0, child: _currentCard()),
                        const SizedBox(height: 24),
                        const FitSectionTitle('Gia hạn'),
                        if (_hasPending)
                          FitStaggerEntrance(
                            index: 1,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: FitCard(
                                color: FitColors.warnSoft,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      LucideIcons300.clock,
                                      size: 18,
                                      color: FitColors.warn,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Bạn có yêu cầu gia hạn đang chờ xác nhận. Xem mã QR trong Lịch sử thanh toán.',
                                        style: FitText.body14.copyWith(
                                          color: FitColors.t1,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (_packages.isEmpty)
                          Text(
                            'Chưa có gói tập đang cung cấp',
                            style: FitText.body14,
                          ),
                        for (final (i, package) in _packages.indexed) ...[
                          FitStaggerEntrance(
                            index: (i + 1).clamp(0, 6),
                            child: _packageOption(package),
                          ),
                          const SizedBox(height: 8),
                        ],
                        FitStateSwitcher(
                          child: _quote != null
                              ? Padding(
                                  key: ValueKey(
                                    'quote-${_selected?.packageId}-${_quote!.totalAmount}',
                                  ),
                                  padding: const EdgeInsets.only(top: 12),
                                  child: FitCard(
                                    child: Column(
                                      children: [
                                        _quoteRow(
                                          'Bắt đầu',
                                          fitDate(_quote!.startDate),
                                        ),
                                        const SizedBox(height: 10),
                                        _quoteRow(
                                          'Kết thúc',
                                          fitDate(_quote!.endDate),
                                        ),
                                        if (_selected != null &&
                                            _selected!.price >
                                                _quote!.totalAmount) ...[
                                          const SizedBox(height: 10),
                                          // The quote already has the promotion applied.
                                          _quoteRow(
                                            'Khuyến mãi',
                                            '−${fitMoney(_selected!.price - _quote!.totalAmount)}',
                                            valueColor: FitColors.positive,
                                          ),
                                        ],
                                        const Divider(height: 24),
                                        _quoteRow(
                                          'Tổng tiền',
                                          fitMoney(_quote!.totalAmount),
                                          total: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : _selected != null && _error == null
                              ? const Padding(
                                  key: ValueKey('quote-loading'),
                                  padding: EdgeInsets.all(16),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('quote-empty'),
                                ),
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: FitColors.negativeSoft,
                                borderRadius: BorderRadius.circular(
                                  FitRadius.button,
                                ),
                              ),
                              child: Text(
                                _error!,
                                style: FitText.body14.copyWith(
                                  color: FitColors.negative,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 28),
                        FitStaggerEntrance(
                          index: (_packages.length + 2).clamp(0, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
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
    final left = fitDaysLeft(source.endDate, DateTime.now());
    final nearExpiry = left <= 7;
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(source.packageName, style: FitText.title22)),
              const SizedBox(width: 8),
              FitStatusChip(source.validityLabel, tone: source.validityTone),
            ],
          ),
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
                      40,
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
                    'ngày còn lại · đến ${fitDate(source.endDate)}',
                    style: FitText.caption13,
                  ),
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: on,
      child: FitHapticPress(
        enabled: _source != null,
        onTap: _source == null ? null : () => _selectPackage(package),
        builder: (context, pressed) => AnimatedContainer(
          duration: reduceMotion ? Duration.zero : FitMotion.press,
          curve: FitMotion.curve,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: pressed
                ? FitColors.raised
                : on
                ? FitColors.accentSoft
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.button),
            border: Border.all(
              color: on ? FitColors.accent : FitColors.line,
              width: on ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                on ? LucideIcons300.circleCheck : LucideIcons300.circle,
                size: 20,
                color: on ? FitColors.accent : FitColors.t3,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  package.name,
                  style: FitText.body15.copyWith(
                    fontWeight: on ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    fitMoney(package.price),
                    style: FitText.number(
                      22,
                      color: on ? FitColors.accent : FitColors.t1,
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

  Widget _quoteRow(
    String label,
    String value, {
    bool total = false,
    Color? valueColor,
  }) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: total ? FitText.section15 : FitText.body14,
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            value,
            style: FitText.number(
              total ? 30 : 18,
              color: valueColor ?? (total ? FitColors.accent : FitColors.t1),
            ),
          ),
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
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Thanh toán bằng QR'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                FitStaggerEntrance(
                  index: 0,
                  child: Text(
                    'Quét mã bằng ứng dụng ngân hàng để chuyển khoản',
                    style: FitText.body14,
                  ),
                ),
                const SizedBox(height: 16),
                FitStaggerEntrance(
                  index: 1,
                  child: PaymentQrCard(
                    apiClient: apiClient,
                    paymentId: paymentId,
                    requestCode: requestCode,
                  ),
                ),
                const SizedBox(height: 12),
                FitStaggerEntrance(
                  index: 2,
                  child: FitCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Số tiền', style: FitText.label12),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  fitMoney(amount),
                                  style: FitText.number(34),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const FitStatusChip('Chờ xác nhận', tone: FitTone.warn),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FitStaggerEntrance(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FitButton(
                        label: 'Tôi đã chuyển khoản',
                        kind: FitButtonKind.dark,
                        onPressed: () {
                          if (fromHistory) {
                            Navigator.pop(context);
                          } else {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    HistoryPage(apiClient: apiClient),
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
        Text(
          'Mã QR giao dịch',
          style: FitText.section15.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        FutureBuilder<List<int>>(
          future: _qr,
          builder: (context, snapshot) {
            final Widget content;
            if (snapshot.hasError) {
              content = SizedBox(
                key: const ValueKey('qr-error'),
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
            } else if (!snapshot.hasData) {
              content = const SizedBox(
                key: ValueKey('qr-loading'),
                height: 210,
                child: Center(child: CircularProgressIndicator()),
              );
            } else {
              content = Semantics(
                key: const ValueKey('qr-ready'),
                image: true,
                label: 'Mã QR giao dịch',
                child: Container(
                  width: 210,
                  height: 210,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: FitColors.card,
                    borderRadius: BorderRadius.circular(FitRadius.button),
                    border: Border.all(color: FitColors.line),
                  ),
                  child: Image.memory(
                    Uint8List.fromList(snapshot.requireData),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.broken_image_outlined,
                      color: FitColors.t1,
                    ),
                  ),
                ),
              );
            }
            return FitStateSwitcher(child: content);
          },
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: FitColors.bg,
            borderRadius: BorderRadius.circular(FitRadius.control),
          ),
          child: SelectableText(
            'Mã yêu cầu: ${widget.requestCode}',
            textAlign: TextAlign.center,
            style: FitText.body14.copyWith(color: FitColors.t1),
          ),
        ),
      ],
    ),
  );
}
