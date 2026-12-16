import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../utils/geo_utils.dart';
import 'enums.dart';

/// A row from `public.active_routes`, broadcast by an approved Captain.
class ActiveRoute {
  const ActiveRoute({
    required this.id,
    required this.captainId,
    required this.originLabel,
    required this.destLabel,
    required this.originGeo,
    required this.destGeo,
    required this.routePolyline,
    required this.maxDetourMeters,
    required this.departureTime,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String captainId;
  final String originLabel;
  final String destLabel;
  final LatLng originGeo;
  final LatLng destGeo;
  final List<LatLng> routePolyline;
  final int maxDetourMeters;
  final DateTime? departureTime;
  final RouteStatus status;
  final DateTime? createdAt;

  bool get isActive => status == RouteStatus.active;
  double get maxDetourKm => maxDetourMeters / 1000;

  factory ActiveRoute.fromMap(Map<String, dynamic> map) {
    return ActiveRoute(
      id: map['id'] as String,
      captainId: map['captain_id'] as String,
      originLabel: (map['origin_label'] as String?) ?? 'Origin',
      destLabel: (map['dest_label'] as String?) ?? 'Destination',
      originGeo:
          GeoCodec.decodePoint(map['origin_geo']) ??
          const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
      destGeo:
          GeoCodec.decodePoint(map['dest_geo']) ??
          const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
      routePolyline: GeoCodec.decodeLineString(map['route_polyline']),
      maxDetourMeters: _int(map['max_detour_meters']) ?? 3000,
      departureTime: _date(map['departure_time']),
      status: RouteStatus.fromDb(map['status']),
      createdAt: _date(map['created_at']),
    );
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
