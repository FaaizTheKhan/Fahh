import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../models/osrm_route.dart';
import '../utils/geo_utils.dart';

/// Free OSRM routing via `router.project-osrm.org`.
///
/// No API key. The demo server is rate limited, so requests are cached and the
/// service degrades to a straight-line estimate instead of blocking the UI.
class OsrmService {
  OsrmService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, _CachedRoute> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 5);
  static const Duration _timeout = Duration(seconds: 12);

  /// Routes through any number of waypoints (origin, optional stops, dest).
  Future<OsrmRoute> route(List<LatLng> waypoints) async {
    if (waypoints.length < 2) {
      return OsrmRoute.fallback(waypoints);
    }
    final key = _cacheKey(waypoints);
    final cached = _cache[key];
    if (cached != null && DateTime.now().difference(cached.at) < _cacheTtl) {
      return cached.route;
    }

    final coordinates = waypoints
        .map((point) => '${point.longitude},${point.latitude}')
        .join(';');
    final uri = Uri.parse(
      '${AppConfig.osrmBaseUrl}/route/v1/driving/$coordinates'
      '?overview=full&geometries=geojson&steps=false&alternatives=false',
    );

    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': 'FAHH/1.0 (com.fahh.app)',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        return _fallbackFor(waypoints, key);
      }
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic> || json['code'] != 'Ok') {
        return _fallbackFor(waypoints, key);
      }
      final route = OsrmRoute.fromJson(json);
      _cache[key] = _CachedRoute(route, DateTime.now());
      return route;
    } on Object {
      return _fallbackFor(waypoints, key);
    }
  }

  /// Extra distance incurred by inserting [pickup] and [dropoff] into the
  /// Captain's existing corridor. Returns [RouteDetour] with the rebuilt route.
  Future<RouteDetour> calculateDetour({
    required LatLng origin,
    required LatLng destination,
    required LatLng pickup,
    required LatLng dropoff,
  }) async {
    final direct = await route([origin, destination]);
    final viaStops = await route([origin, pickup, dropoff, destination]);
    final detour = (viaStops.distanceMeters - direct.distanceMeters).clamp(
      0,
      double.infinity,
    );
    return RouteDetour(
      direct: direct,
      viaStops: viaStops,
      detourMeters: detour.toDouble(),
    );
  }

  OsrmRoute _fallbackFor(List<LatLng> waypoints, String key) {
    final route = OsrmRoute.fallback(waypoints);
    _cache[key] = _CachedRoute(route, DateTime.now());
    return route;
  }

  String _cacheKey(List<LatLng> waypoints) => waypoints
      .map(
        (point) =>
            '${point.latitude.toStringAsFixed(5)},${point.longitude.toStringAsFixed(5)}',
      )
      .join('|');

  void dispose() => _client.close();
}

class RouteDetour {
  const RouteDetour({
    required this.direct,
    required this.viaStops,
    required this.detourMeters,
  });

  final OsrmRoute direct;
  final OsrmRoute viaStops;
  final double detourMeters;

  String get detourLabel => GeoMath.detourLabel(detourMeters);
}

class _CachedRoute {
  const _CachedRoute(this.route, this.at);
  final OsrmRoute route;
  final DateTime at;
}
