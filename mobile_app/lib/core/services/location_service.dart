import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

/// Foreground location for map centring, route creation, SOS and the
/// `captain_live_locations` heartbeat.
class LocationService {
  const LocationService();

  static const LatLng fallback = LatLng(
    AppConfig.defaultLat,
    AppConfig.defaultLng,
  );

  Future<LocationPermission> permissionStatus() =>
      Geolocator.checkPermission();

  /// Requests permission and reports a user-presentable failure message.
  Future<({bool granted, String? message})> ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return (
        granted: false,
        message: 'Turn on device location so FAHH can place you on the map.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return (
        granted: false,
        message: 'Location permission is needed for live tracking and routing.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      return (
        granted: false,
        message:
            'Location is blocked. Open Settings → FAHH → Location to enable it.',
      );
    }
    return (granted: true, message: null);
  }

  Future<LatLng> currentPoint({
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    final result = await ensurePermission();
    if (!result.granted) {
      throw LocationFailure(result.message ?? 'Location permission denied');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(accuracy: accuracy),
    );
    return LatLng(position.latitude, position.longitude);
  }

  Future<Position?> lastKnown() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return Geolocator.getLastKnownPosition();
  }

  /// Stream used while a route is broadcasting. Distance filter keeps Supabase
  /// writes low while still moving the Sender's marker smoothly.
  Stream<Position> positionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 20,
      ),
    );
  }

  Future<void> openSettings() => Geolocator.openAppSettings();

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}

class LocationFailure implements Exception {
  const LocationFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
