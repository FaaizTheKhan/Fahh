import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import '../models/parcel.dart';
import '../models/pricing_rule.dart';
import '../models/wallet.dart';

/// Wallet reads plus the COD float position.
///
/// The ledger is append-only and owned by SECURITY DEFINER RPCs; clients have
/// SELECT only. There is no client-callable top-up or withdrawal RPC in
/// `001_fahh_init.sql`, so no method here mints balance — payout requests are
/// queued locally (see [PreferencesService]) for the settlement desk.
class WalletRepository {
  WalletRepository(this._client);
  final SupabaseClient _client;

  Future<double> balance() async {
    final result = await _client.rpc('wallet_balance');
    return _double(result) ?? 0;
  }

  Future<List<WalletEntry>> ledger({int limit = 60}) async {
    final rows = await _client
        .from('wallet_ledger')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(WalletEntry.fromMap).toList(growable: false);
  }

  Stream<List<WalletEntry>> watchLedger({int limit = 60}) {
    return _client
        .from('wallet_ledger')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .limit(limit)
        .map(
          (rows) => rows
              .map(WalletEntry.fromMap)
              .toList(growable: false)
              .reversed
              .toList(growable: false),
        );
  }

  Future<PricingRule?> ruleForCorridor(String corridorType) async {
    final row = await _client
        .from('pricing_rules')
        .select()
        .eq('corridor_type', corridorType)
        .maybeSingle();
    return row == null ? null : PricingRule.fromMap(row);
  }

  /// Cash the Captain is currently carrying on undelivered COD trips,
  /// against the tier limit from `pricing_rules`.
  Future<CodFloat> codFloat({
    required String captainId,
    required int trustTier,
  }) async {
    double limit = trustTier >= 2 ? 25000 : 10000;
    try {
      final rules = await _client.from('pricing_rules').select();
      for (final raw in rules) {
        final rule = PricingRule.fromMap(raw);
        limit = rule.codLimitForTier(trustTier);
      }
    } on Object {
      // Keep the conservative default limit.
    }

    var outstanding = 0.0;
    try {
      final assignments = await _client
          .from('trip_assignments')
          .select('parcel_id')
          .eq('captain_id', captainId)
          .isFilter('delivered_at', null);
      final ids = assignments
          .map((row) => row['parcel_id'] as String?)
          .whereType<String>()
          .toList();
      if (ids.isNotEmpty) {
        final parcels = await _client
            .from('parcels_safe')
            .select('fare_amount,payment_method,status')
            .inFilter('id', ids)
            .eq('payment_method', PaymentMethod.cod.dbValue);
        for (final parcel in parcels) {
          final fare = _double(parcel['fare_amount']) ?? 0;
          final status = ParcelStatus.fromDb(parcel['status']);
          if (status != ParcelStatus.delivered &&
              status != ParcelStatus.cancelled) {
            outstanding += fare;
          }
        }
      }
    } on Object {
      // A failed read shows zero outstanding; the RPC re-checks at accept time.
    }

    return CodFloat(
      outstanding: outstanding,
      limit: limit,
      trustTier: trustTier,
    );
  }

  Future<List<Parcel>> senderSpendParcels(
    String senderId, {
    int limit = 50,
  }) async {
    final rows = await _client
        .from('parcels_safe')
        .select()
        .eq('sender_id', senderId)
        .neq('status', ParcelStatus.searching.dbValue)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Parcel.fromMap).toList(growable: false);
  }

  Future<List<WalletEntry>> parcelLedger(String parcelId) async {
    final rows = await _client
        .from('wallet_ledger')
        .select()
        .eq('parcel_id', parcelId)
        .order('created_at', ascending: true);
    return rows.map(WalletEntry.fromMap).toList(growable: false);
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
