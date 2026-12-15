import 'enums.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    this.phone,
    this.email,
    this.fullName,
    this.avatarUrl,
    required this.activeMode,
    required this.kycStatus,
    required this.trustTier,
    required this.ratingAvg,
    required this.createdAt,
  });

  final String id;
  final String? phone;
  final String? email;
  final String? fullName;
  final String? avatarUrl;
  final AppMode activeMode;
  final KycStatus kycStatus;
  final int trustTier;
  final double ratingAvg;
  final DateTime? createdAt;

  bool get isProfileComplete => (fullName ?? '').trim().length >= 2;
  bool get isApprovedCaptain => kycStatus == KycStatus.approved;

  String get displayName {
    final name = (fullName ?? '').trim();
    if (name.isNotEmpty) return name;
    if ((phone ?? '').isNotEmpty) return 'FAHH member';
    if ((email ?? '').isNotEmpty) return email!.split('@').first;
    return 'FAHH member';
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    String? avatarUrl,
    AppMode? activeMode,
    KycStatus? kycStatus,
    int? trustTier,
    double? ratingAvg,
  }) {
    return UserProfile(
      id: id,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      activeMode: activeMode ?? this.activeMode,
      kycStatus: kycStatus ?? this.kycStatus,
      trustTier: trustTier ?? this.trustTier,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      createdAt: createdAt,
    );
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      fullName: map['full_name'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      activeMode: AppMode.fromDb(map['active_mode']),
      kycStatus: KycStatus.fromDb(map['kyc_status']),
      trustTier: _int(map['trust_tier']) ?? 1,
      ratingAvg: _double(map['rating_avg']) ?? 5,
      createdAt: _date(map['created_at']),
    );
  }

  /// Public card from `public.user_public_profiles` (no phone/email).
  factory UserProfile.fromPublicMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      fullName: map['full_name'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      activeMode: AppMode.fromDb(map['active_mode']),
      kycStatus: KycStatus.approved,
      trustTier: _int(map['trust_tier']) ?? 1,
      ratingAvg: _double(map['rating_avg']) ?? 5,
      createdAt: _date(map['created_at']),
    );
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
