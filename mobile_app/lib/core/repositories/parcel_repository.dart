import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/active_route.dart';
import '../models/parcel.dart';
import '../models/pricing_rule.dart';
import '../models/tracking.dart';
import '../models/trip.dart';
import '../models/user_profile.dart';
import '../utils/errors.dart';
import '../utils/geo_utils.dart';

class CaptainPresence {
  const CaptainPresence({
    required this.route,
    this.captain,
    required this.distanceFromUserMeters,
  });

  final ActiveRoute route;
  final UserProfile? captain;
  final double distanceFromUserMeters;
}

class ParcelRepository {
  ParcelRepository(this._client);
  final SupabaseClient _client;

  static const Duration _pollInterval = Duration(seconds: 8);

  // ---------------------------------------------------------------------------
  // Reads use parcels_safe — never the raw parcels table.
  // ---------------------------------------------------------------------------

  Future<List<Parcel>> fetchSenderParcels(String senderId) async {
    final rows = await _client
        .from('parcels_safe')
        .select()
        .eq('sender_id', senderId)
        .order('created_at', ascending: false);
    return rows.map(Parcel.fromMap).toList(growable: false);
  }

  Future<Parcel?> fetchParcel(String parcelId) async {
    final row = await _client
        .from('parcels_safe')
        .select()
        .eq('id', parcelId)
        .maybeSingle();
    return row == null ? null : Parcel.fromMap(row);
  }

  Future<TripAssignment?> fetchAssignment(String parcelId) async {
    final row = await _client
        .from('trip_assignments')
        .select()
        .eq('parcel_id', parcelId)
        .maybeSingle();
    return row == null ? null : TripAssignment.fromMap(row);
  }

  Future<UserProfile?> fetchCaptainProfile(String captainId) async {
    try {
      final row = await _client
          .from('users')
          .select()
          .eq('id', captainId)
          .maybeSingle();
      return row == null ? null : UserProfile.fromMap(row);
    } on Object {
      return null;
    }
  }

  Future<ParcelTracking> fetchTracking(String parcelId) async {
    final parcel = await fetchParcel(parcelId);
    if (parcel == null) {
      throw const FahhException(
        'PARCEL_NOT_FOUND',
        'This parcel no longer exists.',
      );
    }
    final assignment = await fetchAssignment(parcelId);
    final captain = assignment == null
        ? null
        : await fetchCaptainProfile(assignment.captainId);
    return ParcelTracking(
      parcel: parcel,
      assignment: assignment,
      captain: captain,
    );
  }

  /// Realtime parcel status for the Sender.
  ///
  /// We intentionally do **not** subscribe to `public.parcels`: Postgres
  /// Changes payloads contain the full row and Supabase Realtime cannot enforce
  /// the column-level grant that hides `pickup_otp` / `delivery_otp`. Instead we
  /// subscribe to `trip_assignments` (no secrets) and re-read `parcels_safe`,
  /// with a polling fallback for networks where Realtime is disabled.
  Stream<Parcel> watchParcel(String parcelId) {
    late final StreamController<Parcel> controller;
    Timer? poll;
    StreamSubscription<SupabaseStreamEvent>? assignmentSub;
    var cancelled = false;

    Future<void> emit() async {
      if (cancelled) return;
      try {
        final parcel = await fetchParcel(parcelId);
        if (parcel != null && !cancelled) controller.add(parcel);
      } on Object catch (error) {
        if (!cancelled) controller.addError(error);
      }
    }

    controller = StreamController<Parcel>(
      onListen: () {
        unawaited(emit());
        try {
          assignmentSub = _client
              .from('trip_assignments')
              .stream(primaryKey: ['id'])
              .eq('parcel_id', parcelId)
              .listen((_) => unawaited(emit()), onError: (_) {});
        } on Object {
          // Polling still keeps the UI correct.
        }
        poll = Timer.periodic(_pollInterval, (_) => unawaited(emit()));
      },
      onCancel: () async {
        cancelled = true;
        poll?.cancel();
        await assignmentSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Realtime combined tracking payload (parcel + assignment + captain profile).
  Stream<ParcelTracking> watchTracking(String parcelId) {
    late final StreamController<ParcelTracking> controller;
    Timer? poll;
    StreamSubscription<SupabaseStreamEvent>? assignmentSub;
    var cancelled = false;

    Future<void> emit() async {
      if (cancelled) return;
      try {
        final tracking = await fetchTracking(parcelId);
        if (!cancelled) controller.add(tracking);
      } on Object catch (error) {
        if (!cancelled) controller.addError(error);
      }
    }

    controller = StreamController<ParcelTracking>(
      onListen: () {
        unawaited(emit());
        try {
          assignmentSub = _client
              .from('trip_assignments')
              .stream(primaryKey: ['id'])
              .eq('parcel_id', parcelId)
              .listen((_) => unawaited(emit()), onError: (_) {});
        } on Object {
          // Polling still keeps the UI correct.
        }
        poll = Timer.periodic(_pollInterval, (_) => unawaited(emit()));
      },
      onCancel: () async {
        cancelled = true;
        poll?.cancel();
        await assignmentSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Captain live GPS, readable by the Sender only while an active parcel is
  /// shared (`shares_active_parcel_with_captain`). Realtime + polling fallback.
  Stream<CaptainLocation> watchCaptainLocation(String captainId) {
    late final StreamController<CaptainLocation> controller;
    Timer? poll;
    StreamSubscription<SupabaseStreamEvent>? sub;
    var cancelled = false;

    Future<void> emit() async {
      if (cancelled) return;
      try {
        final row = await _client
            .from('captain_live_locations')
            .select()
            .eq('captain_id', captainId)
            .maybeSingle();
        if (row == null || cancelled) return;
        final point = _point(row['current_geo']);
        if (point == null) return;
        controller.add(
          CaptainLocation(
            point: point,
            heading: _double(row['heading']),
            updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
          ),
        );
      } on Object catch (error) {
        if (!cancelled) controller.addError(error);
      }
    }

    controller = StreamController<CaptainLocation>(
      onListen: () {
        unawaited(emit());
        try {
          sub = _client
              .from('captain_live_locations')
              .stream(primaryKey: ['captain_id'])
              .eq('captain_id', captainId)
              .listen((_) => unawaited(emit()), onError: (_) {});
        } on Object {
          // Polling fallback.
        }
        poll = Timer.periodic(
          const Duration(seconds: 6),
          (_) => unawaited(emit()),
        );
      },
      onCancel: () async {
        cancelled = true;
        poll?.cancel();
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  // ---------------------------------------------------------------------------
  // Discovery — active routes are the DB-approved public Captain presence.
  // `captain_live_locations` is intentionally NOT visible to arbitrary Senders.
  // ---------------------------------------------------------------------------

  Stream<List<CaptainPresence>> watchNearbyCaptains(LatLng userPoint) {
    try {
      return _client
          .from('active_routes')
          .stream(primaryKey: ['id'])
          .eq('status', 'ACTIVE')
          .asyncMap((rows) => _presencesFromRows(rows, userPoint));
    } on Object {
      return Stream.value(const <CaptainPresence>[]);
    }
  }

  Future<List<CaptainPresence>> fetchNearbyCaptains(LatLng userPoint) async {
    final rows = await _client
        .from('active_routes')
        .select()
        .eq('status', 'ACTIVE');
    return _presencesFromRows(rows, userPoint);
  }

  Future<List<CaptainPresence>> _presencesFromRows(
    List<Map<String, dynamic>> rows,
    LatLng userPoint,
  ) async {
    final routes = rows
        .map(ActiveRoute.fromMap)
        .where((route) => route.isActive && route.routePolyline.isNotEmpty)
        .toList(growable: false);
    if (routes.isEmpty) return const [];
    final captainIds = routes.map((route) => route.captainId).toSet().toList();
    Map<String, UserProfile> profiles = const {};
    try {
      final profileRows = await _client
          .from('user_public_profiles')
          .select()
          .inFilter('id', captainIds);
      profiles = {
        for (final row in profileRows)
          row['id'] as String: UserProfile.fromPublicMap(row),
      };
    } on Object {
      profiles = const {};
    }
    final presences =
        routes
            .map(
              (route) => CaptainPresence(
                route: route,
                captain: profiles[route.captainId],
                distanceFromUserMeters: _distance(userPoint, route.originGeo),
              ),
            )
            .toList(growable: false)
          ..sort(
            (a, b) =>
                a.distanceFromUserMeters.compareTo(b.distanceFromUserMeters),
          );
    return presences;
  }

  Future<PricingRule?> pricingRuleForCorridor(String corridorType) async {
    final row = await _client
        .from('pricing_rules')
        .select()
        .eq('corridor_type', corridorType)
        .maybeSingle();
    return row == null ? null : PricingRule.fromMap(row);
  }

  Future<List<PricingRule>> fetchPricingRules() async {
    final rows = await _client.from('pricing_rules').select();
    return rows.map(PricingRule.fromMap).toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  /// Inserts a clean SEARCHING parcel. The BEFORE INSERT trigger enforces that
  /// client rows carry no fare, OTPs, POD or server-owned fields. A temporary
  /// `pre_seal_photo_url` is replaced immediately after upload because the
  /// parcel UUID — and its storage folder — only exists after this insert.
  Future<String> insertParcel(ParcelInsert input, String senderId) async {
    final row = await _client
        .from('parcels')
        .insert(input.toJson(senderId))
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> attachPreSealPhoto({
    required String parcelId,
    required String storagePath,
  }) async {
    await _client.rpc(
      'attach_pre_seal_photo',
      params: {'p_parcel_id': parcelId, 'p_path': storagePath},
    );
  }

  Future<void> cancelParcel(String parcelId) async {
    await _client
        .from('parcels')
        .update({'status': 'CANCELLED'})
        .eq('id', parcelId);
  }

  /// Sender-only read of the handshake code. `p_kind` is exactly
  /// `'PICKUP'` / `'DELIVERY'` as defined by `get_parcel_otp`.
  Future<String?> parcelOtp({
    required String parcelId,
    required String kind,
  }) async {
    final result = await _client.rpc(
      'get_parcel_otp',
      params: {'p_parcel_id': parcelId, 'p_kind': kind},
    );
    final value = result?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static LatLng? _point(Object? value) => GeoCodec.decodePoint(value);

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static double _distance(LatLng from, LatLng to) =>
      GeoMath.haversineMeters(from, to);
}
