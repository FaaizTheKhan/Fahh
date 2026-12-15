import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parcel.dart';
import '../models/trip.dart';

/// The atomic assignment RPCs from `001_fahh_init.sql`.
///
/// Every fare, fee, balance and OTP shown in the UI comes back from these
/// server responses; the client never calculates an authoritative amount.
class TripRepository {
  TripRepository(this._client);
  final SupabaseClient _client;

  Future<AcceptParcelResult> acceptParcel({
    required String parcelId,
    required String routeId,
    required int detourMeters,
  }) async {
    final result = await _client.rpc(
      'accept_parcel',
      params: {
        'p_parcel_id': parcelId,
        'p_route_id': routeId,
        'p_detour_meters': detourMeters,
      },
    );
    return AcceptParcelResult.fromMap(_asMap(result));
  }

  Future<void> verifyPickupOtp({
    required String parcelId,
    required String otp,
  }) async {
    await _client.rpc(
      'verify_pickup_otp',
      params: {'p_parcel_id': parcelId, 'p_otp': otp},
    );
  }

  Future<Map<String, dynamic>> verifyDeliveryOtp({
    required String parcelId,
    required String otp,
    required String podPath,
  }) async {
    final result = await _client.rpc(
      'verify_delivery_otp',
      params: {'p_parcel_id': parcelId, 'p_otp': otp, 'p_pod_url': podPath},
    );
    return _asMap(result);
  }

  Future<List<TripAssignment>> fetchCaptainTrips(
    String captainId, {
    bool onlyActive = false,
  }) async {
    var query = _client
        .from('trip_assignments')
        .select()
        .eq('captain_id', captainId);
    if (onlyActive) query = query.isFilter('delivered_at', null);
    final rows = await query.order('assigned_at', ascending: false);
    return rows.map(TripAssignment.fromMap).toList(growable: false);
  }

  Future<TripAssignment?> fetchAssignmentById(String assignmentId) async {
    final row = await _client
        .from('trip_assignments')
        .select()
        .eq('id', assignmentId)
        .maybeSingle();
    return row == null ? null : TripAssignment.fromMap(row);
  }

  /// Active Captain trip = the assignment without a `delivered_at`.
  /// Attaches the `parcels_safe` row, never the raw OTP-bearing table.
  Future<TripAssignment?> fetchActiveCaptainTrip(String captainId) async {
    final rows = await _client
        .from('trip_assignments')
        .select()
        .eq('captain_id', captainId)
        .isFilter('delivered_at', null)
        .order('assigned_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final assignment = TripAssignment.fromMap(rows.first);
    final parcelRow = await _client
        .from('parcels_safe')
        .select()
        .eq('id', assignment.parcelId)
        .maybeSingle();
    return assignment.withParcel(
      parcelRow == null ? null : Parcel.fromMap(parcelRow),
    );
  }

  Future<List<Parcel>> fetchAssignedParcels(
    List<String> parcelIds,
  ) async {
    if (parcelIds.isEmpty) return const [];
    final rows = await _client
        .from('parcels_safe')
        .select()
        .inFilter('id', parcelIds);
    return rows.map(Parcel.fromMap).toList(growable: false);
  }

  /// Historic Captain trips with their parcel rows, newest first.
  Future<List<TripAssignment>> fetchCaptainHistory(String captainId) async {
    final assignments = await fetchCaptainTrips(captainId);
    if (assignments.isEmpty) return const [];
    final parcels = await fetchAssignedParcels(
      assignments.map((item) => item.parcelId).toList(),
    );
    final byId = {for (final parcel in parcels) parcel.id: parcel};
    return assignments
        .map((item) => item.withParcel(byId[item.parcelId]))
        .toList(growable: false);
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    return const {};
  }
}
