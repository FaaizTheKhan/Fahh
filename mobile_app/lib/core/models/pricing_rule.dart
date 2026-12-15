import 'dart:math' as math;

/// Row from `public.pricing_rules`.
///
/// Fare and fee maths mirrors `accept_parcel` exactly:
///
/// ```sql
/// v_kilometers := greatest(v_detour, 100) / 1000.0;
/// v_fare := round(base_fare + per_km_rate * v_kilometers, 2);
/// v_fee  := round(v_fare * commission_pct / 100.0, 2);
/// v_net  := v_fare - v_fee;
/// ```
class PricingRule {
  const PricingRule({
    required this.id,
    required this.corridorType,
    required this.baseFare,
    required this.perKmRate,
    required this.commissionPct,
    required this.tier1CodLimit,
    required this.tier2CodLimit,
  });

  final String id;
  final String corridorType;
  final double baseFare;
  final double perKmRate;
  final double commissionPct;
  final double tier1CodLimit;
  final double tier2CodLimit;

  double fareForDetourMeters(double detourMeters) {
    final kilometers = math.max(detourMeters, 100) / 1000.0;
    return _round2(baseFare + perKmRate * kilometers);
  }

  double feeForFare(double fare) => _round2(fare * commissionPct / 100.0);

  double netForFare(double fare) => fare - feeForFare(fare);

  double codLimitForTier(int trustTier) =>
      trustTier >= 2 ? tier2CodLimit : tier1CodLimit;

  factory PricingRule.fromMap(Map<String, dynamic> map) {
    return PricingRule(
      id: map['id'] as String,
      corridorType: (map['corridor_type'] as String?) ?? 'INTRA_CITY',
      baseFare: _double(map['base_fare']) ?? 0,
      perKmRate: _double(map['per_km_rate']) ?? 0,
      commissionPct: _double(map['commission_pct']) ?? 0,
      tier1CodLimit: _double(map['tier1_cod_limit']) ?? 0,
      tier2CodLimit: _double(map['tier2_cod_limit']) ?? 0,
    );
  }

  static double _round2(double value) => (value * 100).roundToDouble() / 100;

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class FareBreakdown {
  const FareBreakdown({
    required this.fare,
    required this.platformFee,
    required this.captainNet,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final double fare;
  final double platformFee;
  final double captainNet;
  final double distanceMeters;
  final double durationSeconds;
}
