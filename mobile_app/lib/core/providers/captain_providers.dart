import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../models/active_route.dart';
import '../models/osrm_route.dart';
import '../models/place.dart';
import '../models/trip.dart';
import '../utils/errors.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

class CaptainRouteDraft {
  const CaptainRouteDraft({
    this.origin,
    this.destination,
    this.departure = const Duration(hours: 0),
    this.maxDetourKm = 5,
    this.polyline = const [],
    this.distanceMeters = 0,
    this.durationSeconds = 0,
    this.preparing = false,
  });

  final PlaceResult? origin;
  final PlaceResult? destination;

  /// Time-of-day offset from "now" chosen in the departure chip.
  final Duration departure;
  final double maxDetourKm;
  final List<LatLng> polyline;
  final double distanceMeters;
  final double durationSeconds;
  final bool preparing;

  DateTime get departureTime {
    final now = DateTime.now();
    final target = now.add(departure);
    return DateTime(
      target.year,
      target.month,
      target.day,
      target.hour,
      target.minute,
    );
  }

  bool get isReady =>
      origin != null && destination != null && polyline.length >= 2;

  int get maxDetourMeters => (maxDetourKm * 1000).round();

  CaptainRouteDraft copyWith({
    PlaceResult? origin,
    PlaceResult? destination,
    Duration? departure,
    double? maxDetourKm,
    List<LatLng>? polyline,
    double? distanceMeters,
    double? durationSeconds,
    bool? preparing,
  }) {
    return CaptainRouteDraft(
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      departure: departure ?? this.departure,
      maxDetourKm: maxDetourKm ?? this.maxDetourKm,
      polyline: polyline ?? this.polyline,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      preparing: preparing ?? this.preparing,
    );
  }
}

final captainRouteDraftProvider =
    NotifierProvider<CaptainRouteDraftController, CaptainRouteDraft>(
      CaptainRouteDraftController.new,
    );

class CaptainRouteDraftController extends Notifier<CaptainRouteDraft> {
  @override
  CaptainRouteDraft build() => const CaptainRouteDraft();

  void reset() => state = const CaptainRouteDraft();

  void setOrigin(PlaceResult place) => state = state.copyWith(origin: place);

  void setDestination(PlaceResult place) =>
      state = state.copyWith(destination: place);

  void setDeparture(Duration offset) =>
      state = state.copyWith(departure: offset);

  void setDetour(double kilometers) =>
      state = state.copyWith(maxDetourKm: kilometers.clamp(1, 10));

  /// Recalculates the drivable corridor with OSRM (straight-line fallback if
  /// the public server is unreachable).
  Future<OsrmRoute> recalculate() async {
    final origin = state.origin;
    final destination = state.destination;
    if (origin == null || destination == null) {
      throw const FahhException(
        'ROUTE_INCOMPLETE',
        'Choose both a starting point and a destination.',
      );
    }
    if (state.preparing) {
      return OsrmRoute(
        points: state.polyline,
        distanceMeters: state.distanceMeters,
        durationSeconds: state.durationSeconds,
      );
    }
    state = state.copyWith(preparing: true);
    try {
      final route = await ref
          .read(osrmServiceProvider)
          .route([origin.point, destination.point]);
      state = state.copyWith(
        polyline: route.points,
        distanceMeters: route.distanceMeters,
        durationSeconds: route.durationSeconds,
        preparing: false,
      );
      return route;
    } on Object catch (error) {
      state = state.copyWith(preparing: false);
      throw FahhException('ROUTE_FAILED', humanizeError(error));
    }
  }

  Future<ActiveRoute> goLive() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      throw const FahhException('AUTH_REQUIRED', 'Please sign in first.');
    }
    if (!state.isReady) {
      await recalculate();
    }
    final origin = state.origin!;
    final destination = state.destination!;
    final route = await ref
        .read(routeRepositoryProvider)
        .createRoute(
          captainId: userId,
          originLabel: origin.shortLabel,
          destLabel: destination.shortLabel,
          origin: origin.point,
          destination: destination.point,
          polyline: state.polyline,
          maxDetourMeters: state.maxDetourMeters,
          departureTime: state.departureTime,
        );
    ref.invalidate(captainActiveRouteProvider);
    return route;
  }
}

/// The Captain's live broadcast route, if any.
final captainActiveRouteProvider =
    AsyncNotifierProvider<CaptainActiveRouteController, ActiveRoute?>(
      CaptainActiveRouteController.new,
    );

class CaptainActiveRouteController extends AsyncNotifier<ActiveRoute?> {
  @override
  Future<ActiveRoute?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    final routes = await ref
        .watch(routeRepositoryProvider)
        .fetchCaptainRoutes(userId);
    return routes.where((route) => route.isActive).firstOrNull;
  }

  Future<void> refresh() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    state = await AsyncValue.guard(() async {
      final routes = await ref
          .read(routeRepositoryProvider)
          .fetchCaptainRoutes(userId);
      return routes.where((route) => route.isActive).firstOrNull;
    });
  }

  Future<void> end(String routeId) async {
    await ref.read(routeRepositoryProvider).endRoute(routeId);
    await refresh();
  }
}

/// `match_parcels_on_route` feed with an 8-second poll; new SEARCHING parcels
/// can appear at any moment and Realtime is unnecessary for this list.
final routeMatchesProvider =
    StreamProvider.autoDispose.family<List<RouteMatch>, String>(
      (ref, routeId) async* {
        final repository = ref.watch(routeRepositoryProvider);
        while (true) {
          try {
            yield await repository.matchesForRoute(routeId);
          } on Object {
            yield const <RouteMatch>[];
          }
          await Future<void>.delayed(const Duration(seconds: 8));
        }
      },
    );

/// Active Captain trip (at most one per the assignment flow).
final activeCaptainTripProvider =
    AsyncNotifierProvider<ActiveCaptainTripController, TripAssignment?>(
      ActiveCaptainTripController.new,
    );

class ActiveCaptainTripController extends AsyncNotifier<TripAssignment?> {
  @override
  Future<TripAssignment?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    return ref.watch(tripRepositoryProvider).fetchActiveCaptainTrip(userId);
  }

  Future<void> refresh() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    state = await AsyncValue.guard(
      () => ref.read(tripRepositoryProvider).fetchActiveCaptainTrip(userId),
    );
    ref.invalidate(captainHistoryProvider);
  }

  Future<AcceptParcelResult> accept({
    required String parcelId,
    required String routeId,
    required int detourMeters,
  }) async {
    final result = await ref
        .read(tripRepositoryProvider)
        .acceptParcel(
          parcelId: parcelId,
          routeId: routeId,
          detourMeters: detourMeters,
        );
    await refresh();
    return result;
  }
}

/// Captain trip history with attached parcel rows.
final captainHistoryProvider =
    FutureProvider.autoDispose<List<TripAssignment>>((ref) async {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return const [];
      return ref.watch(tripRepositoryProvider).fetchCaptainHistory(userId);
    });

final captainTripsTodayProvider =
    Provider.autoDispose<AsyncValue<double>>((ref) {
      final history = ref.watch(captainHistoryProvider);
      return history.whenData((trips) {
        final today = DateTime.now();
        var total = 0.0;
        for (final trip in trips) {
          final date = trip.deliveredAt ?? trip.assignedAt;
          if (date == null) continue;
          if (date.toLocal().year != today.year ||
              date.toLocal().month != today.month ||
              date.toLocal().day != today.day) {
            continue;
          }
          total += trip.parcel?.netRate ?? 0;
        }
        return total;
      });
    });
