import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../config/app_config.dart';

/// Foreground/background location for map centring, route creation, SOS and
/// the `captain_live_locations` heartbeat.
///
/// Uses `geolocator` for GPS fixes and `permission_handler` for the explicit
/// foreground + background permission flow (background is requested only when
/// a Captain starts broadcasting a route).
class LocationService {
  const LocationService();

  static const LatLng fallback = LatLng(
    AppConfig.defaultLat,
    AppConfig.defaultLng,
  );

  /// Minimum interval between stream emissions forwarded to Supabase. Keeps
  /// Realtime writes low while still moving the Sender's marker smoothly.
  static const Duration throttleInterval = Duration(seconds: 3);

  static const double throttleDistanceMeters = 15;

  Future<LocationPermission> permissionStatus() =>
      Geolocator.checkPermission();

  /// Checks that device GPS is on and requests foreground location access.
  /// Reports a user-presentable failure message when unavailable.
  Future<({bool granted, String? message})> ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return (
        granted: false,
        message: 'Turn on device location so FAHH can place you on the map.',
      );
    }

    var status = await ph.Permission.locationWhenInUse.status;
    if (status.isDenied) {
      status = await ph.Permission.locationWhenInUse.request();
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return (
        granted: false,
        message:
            'Location is blocked. Open Settings → FAHH → Location to enable it.',
      );
    }
    if (!status.isGranted) {
      return (
        granted: false,
        message: 'Location permission is needed for live tracking and routing.',
      );
    }
    return (granted: true, message: null);
  }

  /// Requests background ("always") location while a Captain is online and
  /// streaming coordinates to Supabase. Foreground permission must be granted
  /// first; failure is non-fatal (the foreground stream still works).
  Future<bool> ensureBackgroundPermission() async {
    final foreground = await ensurePermission();
    if (!foreground.granted) return false;
    var status = await ph.Permission.locationAlways.status;
    if (status.isDenied) {
      status = await ph.Permission.locationAlways.request();
    }
    return status.isGranted;
  }

  /// Current GPS fix with a last-known fallback so the UI never blocks when a
  /// precise fix times out indoors.
  Future<LatLng> currentPoint({
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    final result = await ensurePermission();
    if (!result.granted) {
      throw LocationFailure(result.message ?? 'Location permission denied');
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: const Duration(seconds: 12),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } on TimeoutException {
      final fallbackPosition = await lastKnown();
      if (fallbackPosition != null) {
        return LatLng(
          fallbackPosition.latitude,
          fallbackPosition.longitude,
        );
      }
      rethrow;
    } on LocationServiceDisabledException {
      throw const LocationFailure(
        'Turn on device location so FAHH can place you on the map.',
      );
    } on Object {
      final fallbackPosition = await lastKnown();
      if (fallbackPosition != null) {
        return LatLng(
          fallbackPosition.latitude,
          fallbackPosition.longitude,
        );
      }
      rethrow;
    }
  }

  Future<Position?> lastKnown() async {
    final status = await ph.Permission.locationWhenInUse.status;
    if (!status.isGranted && !status.isLimited) return null;
    return Geolocator.getLastKnownPosition();
  }

  /// Throttled GPS stream for route broadcasting and live Captain heartbeats.
  ///
  /// Combines geolocator's native distance filter with a time-based throttle so
  /// noisy GPS fixes do not flood Supabase.
  Stream<Position> positionStream({
    Duration minInterval = throttleInterval,
    double minDistanceMeters = throttleDistanceMeters,
  }) async* {
    DateTime? lastEmitted;
    await for (final position in Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: minDistanceMeters.round(),
      ),
    )) {
      final now = DateTime.now();
      if (lastEmitted != null &&
          now.difference(lastEmitted) < minInterval) {
        continue;
      }
      lastEmitted = now;
      yield position;
    }
  }

  Future<bool> openSettings() => ph.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

class LocationFailure implements Exception {
  const LocationFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
