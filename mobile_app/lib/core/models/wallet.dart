import 'dart:convert';

import 'enums.dart';

class WalletEntry {
  const WalletEntry({
    required this.id,
    required this.userId,
    this.parcelId,
    required this.entryType,
    required this.amount,
    required this.balanceAfter,
    required this.metadata,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String? parcelId;
  final WalletEntryType entryType;
  final double amount;
  final double balanceAfter;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;

  factory WalletEntry.fromMap(Map<String, dynamic> map) {
    final rawMetadata = map['metadata'];
    return WalletEntry(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      parcelId: map['parcel_id'] as String?,
      entryType: WalletEntryType.fromDb(map['entry_type']),
      amount: _double(map['amount']) ?? 0,
      balanceAfter: _double(map['balance_after']) ?? 0,
      metadata: rawMetadata is Map
          ? Map<String, dynamic>.from(rawMetadata)
          : rawMetadata is String
          ? _decode(rawMetadata)
          : const {},
      createdAt: _date(map['created_at']),
    );
  }

  static Map<String, dynamic> _decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } on FormatException {
      return const {};
    }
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

/// A Captain's cash-on-delivery float position, from active COD assignments.
class CodFloat {
  const CodFloat({
    required this.outstanding,
    required this.limit,
    required this.trustTier,
  });

  final double outstanding;
  final double limit;
  final int trustTier;

  double get available => (limit - outstanding).clamp(0, double.infinity);
  double get ratio => limit <= 0 ? 0 : (outstanding / limit).clamp(0, 1);

  bool get isCritical => ratio >= 0.9;
  bool get isWarning => ratio >= 0.65 && !isCritical;
  bool get isHealthy => !isWarning && !isCritical;
}

/// Locally persisted payout request. The schema in `001_fahh_init.sql` has no
/// client-writable withdrawal table (the ledger is append-only and back-office
/// owned), so the request is queued on-device for the payout desk and surfaced
/// in the wallet. See README → "Wallet settlement".
class PayoutRequest {
  const PayoutRequest({
    required this.id,
    required this.amount,
    required this.destination,
    required this.account,
    required this.createdAt,
    this.status = 'PENDING_PAYOUT',
  });

  final String id;
  final double amount;
  final String destination;
  final String account;
  final DateTime createdAt;
  final String status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'destination': destination,
    'account': account,
    'createdAt': createdAt.toIso8601String(),
    'status': status,
  };

  factory PayoutRequest.fromJson(Map<String, dynamic> map) {
    return PayoutRequest(
      id: map['id'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      destination: (map['destination'] as String?) ?? 'JazzCash',
      account: (map['account'] as String?) ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      status: (map['status'] as String?) ?? 'PENDING_PAYOUT',
    );
  }
}
