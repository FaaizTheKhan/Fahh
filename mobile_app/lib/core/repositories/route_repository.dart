import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/active_route.dart';
import '../models/enums.dart';
import '../models/trip.dart';
import '../utils/geo_utils.dart';

/// Captain corridor creation, live GPS and the on-route parcel marketplace.
class RouteRepository {
  RouteRepository(this._client);
  final SupabaseClient _client;

  Future<ActiveRoute?> fetchRoute(String routeId) async {
    final row = await _client
        .from('active_routes')
        .select()
        .eq('id', routeId)
        .maybeSingle();
    return row == null ? null : ActiveRoute.fromMap(row);
  }

  Stream<ActiveRoute?> watchRoute(String routeId) {
    return _client
        .from('active_routes')
        .stream(primaryKey: ['id'])
        .eq('id', routeId)
        .map((rows) => rows.isEmpty ? null : ActiveRoute.fromMap(rows.first));
  }

  Future<List<ActiveRoute>> fetchCaptainRoutes(String captainId) async {
    final rows = await _client
        .from('active_routes')
        .select()
        .eq('captain_id', captainId)
        .order('created_at', ascending: false);
    return rows.map(ActiveRoute.fromMap).toList(growable: false);
  }

  /// Broadcasts a corridor. `route_polyline` is required by the schema, so the
  /// caller passes the OSRM geometry (or its straight-line fallback).
  Future<ActiveRoute> createRoute({
    required String captainId,
    required String originLabel,
    required String destLabel,
    required LatLng origin,
    required LatLng destination,
    required List<LatLng> polyline,
    required int maxDetourMeters,
    required DateTime departureTime,
  }) async {
    final geometry = polyline.length >= 2
        ? polyline
        : <LatLng>[origin, destination];
    final row = await _client
        .from('active_routes')
        .insert({
          'captain_id': captainId,
          'origin_label': originLabel.trim(),
          'dest_label': destLabel.trim(),
          'origin_geo': GeoCodec.encodePoint(origin),
          'dest_geo': GeoCodec.encodePoint(destination),
          'route_polyline': GeoCodec.encodeLineString(geometry),
          'max_detour_meters': maxDetourMeters.clamp(500, 50000),
          'departure_time': departureTime.toUtc().toIso8601String(),
          'status': RouteStatus.active.dbValue,
        })
        .select()
        .single();
    return ActiveRoute.fromMap(row);
  }

  Future<void> updateRouteStatus(String routeId, RouteStatus status) async {
    await _client
        .from('active_routes')
        .update({'status': status.dbValue})
        .eq('id', routeId);
  }

  Future<void> endRoute(String routeId) =>
      updateRouteStatus(routeId, RouteStatus.completed);

  Future<void> updateLiveLocation({
    required String captainId,
    required LatLng point,
    double? heading,
  }) async {
    await _client.from('captain_live_locations').upsert({
      'captain_id': captainId,
      'current_geo': GeoCodec.encodePoint(point),
      if (heading != null && heading >= 0 && heading < 360) 'heading': heading,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<LatLng?> liveLocation(String captainId) async {
    final row = await _client
        .from('captain_live_locations')
        .select()
        .eq('captain_id', captainId)
        .maybeSingle();
    return row == null ? null : GeoCodec.decodePoint(row['current_geo']);
  }

  /// `public.match_parcels_on_route(p_route_id)` — parcels whose pickup *and*
  /// drop-off sit inside the corridor and progress forward along it.
  Future<List<RouteMatch>> matchesForRoute(String routeId) async {
    final result = await _client.rpc(
      'match_parcels_on_route',
      params: {'p_route_id': routeId},
    );
    if (result is! List) return const [];
    return result
        .whereType<Map>()
        .map((row) => RouteMatch.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }
}
