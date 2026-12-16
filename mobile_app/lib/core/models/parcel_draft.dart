import 'package:latlong2/latlong.dart';

import 'enums.dart';
import 'place.dart';

/// Everything the Sender configures across the three-step creation flow
/// (details → pre-seal → safety → fare). Held in memory until broadcast.
class ParcelDraft {
  const ParcelDraft({
    this.deliveryType = DeliveryType.localParcel,
    this.itemName = '',
    this.categoryHint = 'Parcels',
    this.quantity = 1,
    this.weightTier = 'MEDIUM',
    this.instructions = '',
    this.fragile = false,
    this.scheduledFor,
    this.recipientName = '',
    this.recipientPhone = '',
    this.pickup,
    this.dropoff,
    this.pickupLabel = '',
    this.dropoffLabel = '',
    this.declaredValue,
    this.paymentMethod = PaymentMethod.escrow,
    this.preSealPhotoPath,
    this.localPreviewPath,
    this.safetyAccepted = false,
    this.offerMultiplier = 1.0,
    this.estimatedDistanceMeters = 0,
    this.estimatedDurationSeconds = 0,
  });

  final DeliveryType deliveryType;
  final String itemName;
  final String categoryHint;
  final int quantity;
  final String weightTier;
  final String instructions;
  final bool fragile;
  final DateTime? scheduledFor;
  final String recipientName;
  final String recipientPhone;
  final PlaceResult? pickup;
  final PlaceResult? dropoff;
  final String pickupLabel;
  final String dropoffLabel;
  final double? declaredValue;
  final PaymentMethod paymentMethod;

  /// `fahh-parcel-photos/{parcel_id}/pre_seal.jpg` after upload.
  final String? preSealPhotoPath;

  /// Local camera capture, shown instantly before/after upload.
  final String? localPreviewPath;
  final bool safetyAccepted;
  final double offerMultiplier;
  final double estimatedDistanceMeters;
  final double estimatedDurationSeconds;

  bool get hasRoute => pickup != null && dropoff != null;
  bool get isDetailsComplete =>
      itemName.trim().length >= 2 &&
      recipientName.trim().length >= 2 &&
      recipientPhone.trim().length >= 9 &&
      hasRoute;
  bool get hasPhoto =>
      (preSealPhotoPath ?? '').isNotEmpty ||
      (localPreviewPath ?? '').isNotEmpty;
  bool get isReadyToBroadcast =>
      isDetailsComplete && hasPhoto && safetyAccepted && hasRoute;

  String get pickupText => (pickupLabel.isNotEmpty
      ? pickupLabel
      : pickup?.shortLabel) ??
      '';

  String get dropoffText => (dropoffLabel.isNotEmpty
      ? dropoffLabel
      : dropoff?.shortLabel) ??
      '';

  LatLng? get pickupPoint => pickup?.point;
  LatLng? get dropoffPoint => dropoff?.point;

  ParcelDraft copyWith({
    DeliveryType? deliveryType,
    String? itemName,
    String? categoryHint,
    int? quantity,
    String? weightTier,
    String? instructions,
    bool? fragile,
    DateTime? scheduledFor,
    bool clearSchedule = false,
    String? recipientName,
    String? recipientPhone,
    PlaceResult? pickup,
    PlaceResult? dropoff,
    String? pickupLabel,
    String? dropoffLabel,
    double? declaredValue,
    PaymentMethod? paymentMethod,
    String? preSealPhotoPath,
    String? localPreviewPath,
    bool? safetyAccepted,
    double? offerMultiplier,
    double? estimatedDistanceMeters,
    double? estimatedDurationSeconds,
  }) {
    return ParcelDraft(
      deliveryType: deliveryType ?? this.deliveryType,
      itemName: itemName ?? this.itemName,
      categoryHint: categoryHint ?? this.categoryHint,
      quantity: quantity ?? this.quantity,
      weightTier: weightTier ?? this.weightTier,
      instructions: instructions ?? this.instructions,
      fragile: fragile ?? this.fragile,
      scheduledFor: clearSchedule ? null : (scheduledFor ?? this.scheduledFor),
      recipientName: recipientName ?? this.recipientName,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      pickup: pickup ?? this.pickup,
      dropoff: dropoff ?? this.dropoff,
      pickupLabel: pickupLabel ?? this.pickupLabel,
      dropoffLabel: dropoffLabel ?? this.dropoffLabel,
      declaredValue: declaredValue ?? this.declaredValue,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      preSealPhotoPath: preSealPhotoPath ?? this.preSealPhotoPath,
      localPreviewPath: localPreviewPath ?? this.localPreviewPath,
      safetyAccepted: safetyAccepted ?? this.safetyAccepted,
      offerMultiplier: offerMultiplier ?? this.offerMultiplier,
      estimatedDistanceMeters:
          estimatedDistanceMeters ?? this.estimatedDistanceMeters,
      estimatedDurationSeconds:
          estimatedDurationSeconds ?? this.estimatedDurationSeconds,
    );
  }
}

/// Height/weight bands offered in Item Details. The DB stores a free-text
/// `weight_tier`, so values stay human-readable.
abstract final class WeightTiers {
  static const small = 'SMALL';
  static const medium = 'MEDIUM';
  static const large = 'LARGE';

  static String label(String tier) => switch (tier) {
    small => 'Small <1kg',
    medium => 'Medium 1–3kg',
    large => 'Large 3–10kg',
    _ => tier,
  };
}

/// Pickup labels for the Sender address field.
abstract final class ParcelCategories {
  static const food = 'Food';
  static const parcels = 'Parcels';
  static const documents = 'Documents';
  static const grocery = 'Grocery';
  static const all = [food, parcels, documents, grocery];
}
