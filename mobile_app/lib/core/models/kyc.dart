import 'enums.dart';

/// A row in `public.captain_kyc`.
///
/// The client may only INSERT and SELECT its own submission. Review fields
/// (`reviewed_by`, `reviewed_at`, `rejection_reason`) are written by the
/// back office, and `users.kyc_status` is protected by a trigger — which is why
/// the effective client-side status considers both the profile flag and the
/// latest submission.
class KycSubmission {
  const KycSubmission({
    required this.id,
    required this.userId,
    required this.vehicleType,
    this.vehiclePlate,
    this.cnicNumber,
    this.cnicFrontUrl,
    this.cnicBackUrl,
    this.licenseUrl,
    this.selfieUrl,
    this.rejectionReason,
    this.reviewedAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final VehicleType vehicleType;
  final String? vehiclePlate;
  final String? cnicNumber;
  final String? cnicFrontUrl;
  final String? cnicBackUrl;
  final String? licenseUrl;
  final String? selfieUrl;
  final String? rejectionReason;
  final DateTime? reviewedAt;
  final DateTime? createdAt;

  bool get isRejected =>
      (rejectionReason ?? '').trim().isNotEmpty && reviewedAt != null;
  bool get isAwaitingReview => reviewedAt == null && !isRejected;

  factory KycSubmission.fromMap(Map<String, dynamic> map) {
    return KycSubmission(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      vehicleType: VehicleType.fromDb(map['vehicle_type']),
      vehiclePlate: map['vehicle_plate'] as String?,
      cnicNumber: map['cnic_number'] as String?,
      cnicFrontUrl: map['cnic_front_url'] as String?,
      cnicBackUrl: map['cnic_back_url'] as String?,
      licenseUrl: map['license_url'] as String?,
      selfieUrl: map['selfie_url'] as String?,
      rejectionReason: map['rejection_reason'] as String?,
      reviewedAt: _date(map['reviewed_at']),
      createdAt: _date(map['created_at']),
    );
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
