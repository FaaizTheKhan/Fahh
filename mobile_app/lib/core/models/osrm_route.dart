import 'package:latlong2/latlong.dart';

import '../utils/geo_utils.dart';

/// A route returned by the free OSRM public API.
class OsrmRoute {
  const OsrmRoute({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    this.isFallback = false,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final bool isFallback;

  int get durationMinutes => (durationSeconds / 60).ceil().clamp(1, 100000);

  String get distanceLabel => GeoMath.distanceLabel(distanceMeters);

  String get etaLabel {
    final minutes = durationMinutes;
    if (minutes < 60) return '~$minutes min';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return '~${hours}h ${remaining}m';
  }

  /// Straight-line fallback for when OSRM cannot be reached; keeps the UI and
  /// the `active_routes.route_polyline` requirement satisfied with two points.
  factory OsrmRoute.fallback(List<LatLng> waypoints) {
    final distance = _fallbackDistance(waypoints);
    return OsrmRoute(
      points: waypoints,
      distanceMeters: distance,
      durationSeconds: distance / (24000 / 3600),
      isFallback: true,
    );
  }

  factory OsrmRoute.fromJson(Map<String, dynamic> json) {
    final routes = json['routes'];
    if (routes is! List || routes.isEmpty) {
      throw const FormatException('OSRM returned no routes');
    }
    final first = routes.first;
    if (first is! Map) throw const FormatException('Invalid OSRM route');
    final geometry = first['geometry'];
    final coordinates = geometry is Map ? geometry['coordinates'] : null;
    final points = coordinates is List
        ? coordinates
              .whereType<List>()
              .where((pair) => pair.length >= 2)
              .map((pair) {
                final lng = _double(pair[0]);
                final lat = _double(pair[1]);
                return lat == null || lng == null
                    ? null
                    : LatLng(lat, lng);
              })
              .whereType<LatLng>()
              .toList(growable: false)
        : const <LatLng>[];
    if (points.length < 2) {
      throw const FormatException('OSRM returned an empty geometry');
    }
    return OsrmRoute(
      points: points,
      distanceMeters: _double(first['distance']) ?? 0,
      durationSeconds: _double(first['duration']) ?? 0,
    );
  }

  static double _fallbackDistance(List<LatLng> waypoints) {
    var total = 0.0;
    for (var index = 1; index < waypoints.length; index++) {
      total += GeoMath.fallbackRoadMeters(waypoints[index - 1], waypoints[index]);
    }
    return total;
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
