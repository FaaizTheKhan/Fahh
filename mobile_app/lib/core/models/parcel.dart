import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../utils/geo_utils.dart';
import 'enums.dart';

/// A row from `public.parcels_safe` — never `public.parcels`, because client
/// roles have no SELECT grant on `pickup_otp` / `delivery_otp`.
class Parcel {
  const Parcel({
    required this.id,
    required this.senderId,
    required this.deliveryType,
    required this.recipientName,
    required this.recipientPhone,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.pickupGeo,
    required this.dropoffGeo,
    this.category,
    this.weightTier,
    this.declaredValue,
    required this.preSealPhotoUrl,
    this.podPhotoUrl,
    this.fareAmount,
    this.platformFee,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final DeliveryType deliveryType;
  final String recipientName;
  final String recipientPhone;
  final String pickupLabel;
  final String dropoffLabel;
  final LatLng pickupGeo;
  final LatLng dropoffGeo;
  final String? category;
  final String? weightTier;
  final double? declaredValue;
  final String? preSealPhotoUrl;
  final String? podPhotoUrl;
  final double? fareAmount;
  final double? platformFee;
  final PaymentMethod paymentMethod;
  final ParcelStatus status;
  final DateTime? createdAt;

  double get netRate => (fareAmount ?? 0) - (platformFee ?? 0);
  bool get hasPhoto => (preSealPhotoUrl ?? '').trim().isNotEmpty;
  bool get hasPod => (podPhotoUrl ?? '').trim().isNotEmpty;

  String get itemLabel {
    final value = (category ?? '').trim();
    if (value.isEmpty) return deliveryType.shortLabel;
    return value;
  }

  factory Parcel.fromMap(Map<String, dynamic> map) {
    return Parcel(
      id: map['id'] as String,
      senderId: map['sender_id'] as String,
      deliveryType: DeliveryType.fromDb(map['delivery_type']),
      recipientName: (map['recipient_name'] as String?) ?? 'Recipient',
      recipientPhone: (map['recipient_phone'] as String?) ?? '',
      pickupLabel: (map['pickup_label'] as String?) ?? 'Pickup',
      dropoffLabel: (map['dropoff_label'] as String?) ?? 'Drop-off',
      pickupGeo:
          GeoCodec.decodePoint(map['pickup_geo']) ??
          const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
      dropoffGeo:
          GeoCodec.decodePoint(map['dropoff_geo']) ??
          const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
      category: map['category'] as String?,
      weightTier: map['weight_tier'] as String?,
      declaredValue: _double(map['declared_value']),
      preSealPhotoUrl: map['pre_seal_photo_url'] as String?,
      podPhotoUrl: map['pod_photo_url'] as String?,
      fareAmount: _double(map['fare_amount']),
      platformFee: _double(map['platform_fee']),
      paymentMethod: PaymentMethod.fromDb(map['payment_method']),
      status: ParcelStatus.fromDb(map['status']),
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

/// JSON body for a client parcel insert. Only columns granted in
/// `001_fahh_init.sql` are present; fare, fee, OTPs and photos are filled by the
/// database/RPC layer.
class ParcelInsert {
  const ParcelInsert({
    required this.deliveryType,
    required this.recipientName,
    required this.recipientPhone,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.pickup,
    required this.dropoff,
    required this.category,
    required this.weightTier,
    required this.declaredValue,
    required this.paymentMethod,
  });

  final DeliveryType deliveryType;
  final String recipientName;
  final String recipientPhone;
  final String pickupLabel;
  final String dropoffLabel;
  final LatLng pickup;
  final LatLng dropoff;
  final String category;
  final String weightTier;
  final double? declaredValue;
  final PaymentMethod paymentMethod;

  Map<String, dynamic> toJson(String senderId) {
    return {
      'sender_id': senderId,
      'delivery_type': deliveryType.dbValue,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'pickup_label': pickupLabel,
      'dropoff_label': dropoffLabel,
      'pickup_geo': GeoCodec.encodePoint(pickup),
      'dropoff_geo': GeoCodec.encodePoint(dropoff),
      'category': category,
      'weight_tier': weightTier,
      if (declaredValue != null) 'declared_value': declaredValue,
      'pre_seal_photo_url': 'pending',
      'payment_method': paymentMethod.dbValue,
    };
  }
}
