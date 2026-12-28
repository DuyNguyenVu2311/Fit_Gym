import '../../core/ui/fit_widgets.dart';
import 'renewal_models.dart';

class MemberProfile {
  const MemberProfile({
    required this.memberId,
    required this.fullName,
    required this.phoneNumber,
    required this.joinedDate,
    required this.status,
    required this.hasActiveBiometricConsent,
    required this.hasActiveFaceData,
  });

  factory MemberProfile.fromJson(Map<String, dynamic> json) => MemberProfile(
    memberId: json['memberId'] as int,
    fullName: json['fullName'] as String,
    phoneNumber: json['phoneNumber'] as String,
    joinedDate: DateTime.parse(json['joinedDate'] as String),
    status: json['status'] as String,
    hasActiveBiometricConsent: json['hasActiveBiometricConsent'] as bool,
    hasActiveFaceData: json['hasActiveFaceData'] as bool,
  );

  final int memberId;
  final String fullName;
  final String phoneNumber;
  final DateTime joinedDate;
  final String status;
  final bool hasActiveBiometricConsent;
  final bool hasActiveFaceData;
}

class CurrentSubscription {
  const CurrentSubscription({
    required this.registrationId,
    required this.packageName,
    required this.startDate,
    required this.endDate,
    required this.totalAmount,
    required this.registrationStatus,
    this.effectiveEndDate,
    this.frozenUntil,
    this.maxFreezeDays = 0,
    this.pendingFreeze = false,
    this.paymentMethod,
    this.paymentStatus,
    this.paymentRequestCode,
  });

  factory CurrentSubscription.fromJson(Map<String, dynamic> json) {
    final endDate = DateTime.parse(json['endDate'] as String);
    return CurrentSubscription(
      registrationId: json['registrationId'] as int,
      packageName: json['packageName'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: endDate,
      effectiveEndDate: json['effectiveEndDate'] == null
          ? endDate
          : DateTime.parse(json['effectiveEndDate'] as String),
      frozenUntil: json['frozenUntil'] == null
          ? null
          : DateTime.parse(json['frozenUntil'] as String),
      maxFreezeDays: json['maxFreezeDays'] as int? ?? 0,
      pendingFreeze: json['pendingFreeze'] as bool? ?? false,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      registrationStatus: json['registrationStatus'] as String,
      paymentMethod: json['paymentMethod'] as String?,
      paymentStatus: json['paymentStatus'] as String?,
      paymentRequestCode: json['paymentRequestCode'] as String?,
    );
  }

  final int registrationId;
  final String packageName;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? effectiveEndDate;
  final DateTime? frozenUntil;
  final int maxFreezeDays;
  final bool pendingFreeze;
  final double totalAmount;
  final String registrationStatus;
  final String? paymentMethod;
  final String? paymentStatus;
  final String? paymentRequestCode;
}

class MemberPayment {
  const MemberPayment({
    required this.paymentId,
    required this.registrationId,
    required this.amount,
    required this.paymentDate,
    required this.method,
    required this.status,
    required this.requestCode,
  });
  factory MemberPayment.fromJson(Map<String, dynamic> json) => MemberPayment(
    paymentId: json['paymentId'] as int,
    registrationId: json['registrationId'] as int,
    amount: (json['amount'] as num).toDouble(),
    paymentDate: DateTime.parse(json['paymentDate'] as String).toLocal(),
    method: json['method'] as String,
    status: json['status'] as String,
    requestCode: json['requestCode'] as String,
  );
  final int paymentId;
  final int registrationId;
  final double amount;
  final DateTime paymentDate;
  final String method;
  final String status;
  final String requestCode;
}

class MemberCheckIn {
  const MemberCheckIn({
    required this.registrationId,
    required this.checkedInAt,
    required this.method,
    required this.status,
  });
  factory MemberCheckIn.fromJson(Map<String, dynamic> json) => MemberCheckIn(
    registrationId: json['registrationId'] as int,
    checkedInAt: DateTime.parse(json['checkedInAt'] as String),
    method: json['method'] as String,
    status: json['status'] as String,
  );
  final int registrationId;
  final DateTime checkedInAt;
  final String method;

  String get methodLabel => switch (method) {
    'KhuonMat' => 'Khuôn mặt',
    'ThuCong' => 'Tại quầy',
    'MaQR' || 'QR' => 'Mã QR',
    _ => method,
  };
  final String status;
}

class MemberDashboardData {
  const MemberDashboardData({
    required this.profile,
    required this.subscription,
    required this.subscriptions,
    required this.payments,
    required this.checkIns,
  });
  final MemberProfile profile;
  final CurrentSubscription? subscription;
  final List<MemberRegistration> subscriptions;
  final List<MemberPayment> payments;
  final List<MemberCheckIn> checkIns;

  MemberRegistration? get _paidNext =>
      subscriptions.where((x) => x.validity == 'NotStarted').firstOrNull;

  /// The renewal after the current package, so a member sees it before it starts.
  String? get nextPackageText {
    final paid = _paidNext;
    if (paid != null) {
      return 'Gói tiếp theo: ${paid.packageName}, từ ${fitShortDate(paid.startDate)}';
    }
    final waiting = subscriptions
        .where((x) => x.validity == 'PaymentUnconfirmed')
        .firstOrNull;
    return waiting == null
        ? null
        : '${waiting.packageName} gia hạn đang chờ xác nhận thanh toán';
  }

  /// A paid renewal follows, so the current package ending soon is not a warning.
  bool nearExpiry(int daysLeft) => daysLeft <= 7 && _paidNext == null;

  FitStatusChip packageChip(int daysLeft) {
    final frozen = subscription?.frozenUntil;
    if (frozen != null) {
      return FitStatusChip(
        'Bảo lưu đến ${fitShortDate(frozen)}',
        tone: FitTone.warn,
      );
    }
    return nearExpiry(daysLeft)
        ? const FitStatusChip('Sắp hết hạn', tone: FitTone.warn)
        : const FitStatusChip('Đang hiệu lực');
  }

  bool get canRenew =>
      subscriptions.any((item) => item.canRenew) &&
      !subscriptions.any((item) => item.paymentStatus == 'ChoThanhToan');
}

class CheckInCode {
  const CheckInCode(this.code, this.expiresAtUtc, this.registrationId);

  factory CheckInCode.fromJson(Map<String, dynamic> json) => CheckInCode(
    json['code'] as String,
    DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
    json['registrationId'] as int,
  );

  final String code;
  final DateTime expiresAtUtc;
  final int registrationId;
}

/// Desk contact shown on the account tab.
class GymContact {
  const GymContact({
    required this.name,
    required this.siteName,
    required this.address,
    this.phone,
    this.email,
  });
  factory GymContact.fromJson(Map<String, dynamic> json) => GymContact(
    name: json['name'] as String,
    siteName: json['siteName'] as String,
    address: json['siteAddress'] as String,
    phone: json['phone'] as String?,
    email: json['email'] as String?,
  );
  final String name, siteName, address;
  final String? phone, email;
}
