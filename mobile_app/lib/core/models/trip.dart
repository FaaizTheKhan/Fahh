import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../utils/geo_utils.dart';
import 'enums.dart';
import 'parcel.dart';

/// `public.trip_assignments` + its `parcels_safe` row.
class TripAssignment {
  const TripAssignment({
    required this.id,
    required this.parcelId,
    required this.captainId,
    this.routeId,
    this.detourMeters,
    required this.assignedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.parcel,
  });

  final String id;
  final String parcelId;
  final String captainId;
  final String? routeId;
  final int? detourMeters;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final Parcel? parcel;

  TripAssignment withParcel(Parcel? value) => TripAssignment(
    id: id,
    parcelId: parcelId,
    captainId: captainId,
    routeId: routeId,
    detourMeters: detourMeters,
    assignedAt: assignedAt,
    pickedUpAt: pickedUpAt,
    deliveredAt: deliveredAt,
    parcel: value,
  );

  bool get isDelivered =>
      deliveredAt != null || parcel?.status == ParcelStatus.delivered;
  bool get isPickedUp =>
      pickedUpAt != null || parcel?.status == ParcelStatus.pickedUp;

  factory TripAssignment.fromMap(Map<String, dynamic> map) {
    return TripAssignment(
      id: map['id'] as String,
      parcelId: map['parcel_id'] as String,
      captainId: map['captain_id'] as String,
      routeId: map['route_id'] as String?,
      detourMeters: _int(map['detour_meters']),
      assignedAt: _date(map['assigned_at']),
      pickedUpAt: _date(map['picked_up_at']),
      deliveredAt: _date(map['delivered_at']),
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

/// A candidate returned by `public.match_parcels_on_route(p_route_id)`.
///
/// The RPC deliberately omits OTPs and the pre-seal photo. Photo access is
/// granted only after `accept_parcel`, so the radar shows a locked category
/// thumbnail until the assignee can lawfully open the bucket folder.
class RouteMatch {
  const RouteMatch({
    required this.parcelId,
    required this.senderId,
    required this.deliveryType,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.pickup,
    required this.dropoff,
    required this.detourToPickupM,
    required this.detourToDropoffM,
    required this.totalDetourM,
    this.fareAmount,
    required this.paymentMethod,
    required this.createdAt,
  });

  final String parcelId;
  final String senderId;
  final DeliveryType deliveryType;
  final String pickupLabel;
  final String dropoffLabel;
  final LatLng pickup;
  final LatLng dropoff;
  final double detourToPickupM;
  final double detourToDropoffM;
  final double totalDetourM;

  /// NULL while the parcel is SEARCHING. `accept_parcel` prices it atomically
  /// from the actual detour; the radar mirrors that formula for display.
  final double? fareAmount;
  final PaymentMethod paymentMethod;
  final DateTime? createdAt;

  factory RouteMatch.fromMap(Map<String, dynamic> map) {
    return RouteMatch(
      parcelId: map['parcel_id'] as String,
      senderId: map['sender_id'] as String,
      deliveryType: DeliveryType.fromDb(map['delivery_type']),
      pickupLabel: (map['pickup_label'] as String?) ?? 'Pickup',
      dropoffLabel: (map['dropoff_label'] as String?) ?? 'Drop-off',
      pickup:
          GeoCodec.decodePoint(map['pickup_location']) ??
          GeoCodec.decodePoint(map['pickup_geo']) ??
          const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
      dropoff:
          GeoCodec.decodePoint(map['dropoff_location']) ??
          GeoCodec.decodePoint(map['dropoff_geo']) ??
          const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
      detourToPickupM: _double(map['detour_to_pickup_m']) ?? 0,
      detourToDropoffM: _double(map['detour_to_dropoff_m']) ?? 0,
      totalDetourM: _double(map['total_detour_m']) ?? 0,
      fareAmount: _double(map['fare_amount']),
      paymentMethod: PaymentMethod.fromDb(map['payment_method']),
      createdAt: _date(map['created_at']),
    );
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

/// The JSON payload returned by `accept_parcel`.
class AcceptParcelResult {
  const AcceptParcelResult({
    required this.assignmentId,
    required this.parcelId,
    required this.captainId,
    required this.routeId,
    required this.status,
    required this.detourMeters,
    required this.fareAmount,
    required this.platformFee,
    required this.netEarnings,
    required this.assignedAt,
  });

  final String assignmentId;
  final String parcelId;
  final String captainId;
  final String routeId;
  final String status;
  final int detourMeters;
  final double fareAmount;
  final double platformFee;
  final double netEarnings;
  final DateTime? assignedAt;

  factory AcceptParcelResult.fromMap(Map<String, dynamic> map) {
    return AcceptParcelResult(
      assignmentId: map['assignment_id'] as String,
      parcelId: map['parcel_id'] as String,
      captainId: map['captain_id'] as String,
      routeId: map['route_id'] as String,
      status: (map['status'] as String?) ?? 'MATCHED',
      detourMeters: _int(map['detour_meters']) ?? 0,
      fareAmount: _double(map['fare_amount']) ?? 0,
      platformFee: _double(map['platform_fee']) ?? 0,
      netEarnings: _double(map['net_earnings']) ?? 0,
      assignedAt: _date(map['assigned_at']),
    );
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
