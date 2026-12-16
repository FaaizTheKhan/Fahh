import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../models/enums.dart';
import '../models/parcel.dart';
import '../models/parcel_draft.dart';
import '../models/place.dart';
import '../models/tracking.dart';
import '../repositories/parcel_repository.dart';
import '../utils/errors.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

/// In-memory draft for the four-step Sender flow.
final parcelDraftProvider =
    NotifierProvider<ParcelDraftController, ParcelDraft>(
      ParcelDraftController.new,
    );

class ParcelDraftController extends Notifier<ParcelDraft> {
  @override
  ParcelDraft build() => const ParcelDraft();

  void start(DeliveryType type) {
    state = ParcelDraft(deliveryType: type);
  }

  void update(ParcelDraft Function(ParcelDraft draft) change) {
    state = change(state);
  }

  void setRoute({
    required PlaceResultData pickup,
    required PlaceResultData dropoff,
    required double distanceMeters,
    required double durationSeconds,
  }) {
    state = state.copyWith(
      pickup: pickup.place,
      dropoff: dropoff.place,
      pickupLabel: pickup.label,
      dropoffLabel: dropoff.label,
      estimatedDistanceMeters: distanceMeters,
      estimatedDurationSeconds: durationSeconds,
    );
  }

  void setPhoto({required String localPath, required String storagePath}) {
    state = state.copyWith(
      localPreviewPath: localPath,
      preSealPhotoPath: storagePath,
    );
  }

  void reset() {
    state = const ParcelDraft();
  }
}

/// Convenience wrapper so the controller does not depend on UI widgets.
class PlaceResultData {
  const PlaceResultData({required this.place, required this.label});
  final PlaceResult place;
  final String label;
}

/// Sender parcels list; refreshed explicitly after creating/cancelling.
final senderParcelsProvider =
    AsyncNotifierProvider<SenderParcelsController, List<Parcel>>(
      SenderParcelsController.new,
    );

class SenderParcelsController extends AsyncNotifier<List<Parcel>> {
  @override
  Future<List<Parcel>> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const [];
    return ref.watch(parcelRepositoryProvider).fetchSenderParcels(userId);
  }

  Future<void> refresh() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    state = await AsyncValue.guard(
      () => ref.read(parcelRepositoryProvider).fetchSenderParcels(userId),
    );
  }
}

/// Creates the parcel row, uploads the mandatory pre-seal photo into the
/// parcel's private folder and attaches the object path.
///
/// The row must exist before the upload because the bucket convention is
/// `{parcel_id}/pre_seal.jpg`. `attach_pre_seal_photo` (migration 002) performs
/// the sender-guarded path update, since the parcel protection trigger freezes
/// that column on ordinary client updates.
final parcelCreationProvider =
    AsyncNotifierProvider<ParcelCreationController, String?>(
      ParcelCreationController.new,
    );

class ParcelCreationController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async => null;

  Future<String> createFromDraft({
    required ParcelDraft draft,
    required XFile photo,
  }) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      throw const FahhException('AUTH_REQUIRED', 'Please sign in first.');
    }
    if (!draft.isReadyToBroadcast) {
      throw const FahhException(
        'DRAFT_INCOMPLETE',
        'Add item details, both locations, a pre-seal photo and the safety declaration.',
      );
    }

    state = const AsyncLoading<String?>();
    final repository = ref.read(parcelRepositoryProvider);
    final storage = ref.read(storageServiceProvider);
    String? parcelId;

    try {
      parcelId = await repository.insertParcel(
        ParcelInsert(
          deliveryType: draft.deliveryType,
          recipientName: draft.recipientName.trim(),
          recipientPhone: draft.recipientPhone.trim(),
          pickupLabel: draft.pickupText,
          dropoffLabel: draft.dropoffText,
          pickup: draft.pickupPoint!,
          dropoff: draft.dropoffPoint!,
          category: draft.itemName.trim(),
          weightTier: draft.weightTier,
          declaredValue: draft.declaredValue,
          paymentMethod: draft.paymentMethod,
        ),
        userId,
      );

      final path = await storage.uploadParcelPhoto(
        parcelId: parcelId,
        file: photo,
        fileName: 'pre_seal.jpg',
      );
      await repository.attachPreSealPhoto(
        parcelId: parcelId,
        storagePath: path,
      );

      state = AsyncData(parcelId);
      await ref.read(senderParcelsProvider.notifier).refresh();
      return parcelId;
    } on Object catch (error, stack) {
      if (parcelId != null) {
        try {
          await repository.cancelParcel(parcelId);
        } on Object {
          // Best-effort cleanup only.
        }
      }
      state = AsyncError<String?>(error, stack);
      throw FahhException('PARCEL_CREATE_FAILED', humanizeError(error));
    }
  }
}

/// Live parcel + assignment + Captain profile for the Sender's tracking screen.
final parcelTrackingProvider = StreamProvider.autoDispose
    .family<ParcelTracking, String>(
      (ref, parcelId) =>
          ref.watch(parcelRepositoryProvider).watchTracking(parcelId),
    );

/// Real-time Captain position during an active trip (RLS-visible to the
/// Sender only while an assignment is live).
final captainLocationProvider = StreamProvider.autoDispose
    .family<CaptainLocation, String>(
      (ref, captainId) =>
          ref.watch(parcelRepositoryProvider).watchCaptainLocation(captainId),
    );

/// Nearby Captains are derived from visible `active_routes`; the raw
/// `captain_live_locations` table is not readable by unrelated Senders.
final nearbyCaptainsProvider =
    StreamProvider.autoDispose<List<CaptainPresence>>((ref) {
      final userPoint = ref.watch(senderMapCenterProvider);
      return ref.watch(parcelRepositoryProvider).watchNearbyCaptains(userPoint);
    });

final senderMapCenterProvider =
    NotifierProvider<SenderMapCenterController, LatLng>(
      SenderMapCenterController.new,
    );

class SenderMapCenterController extends Notifier<LatLng> {
  @override
  LatLng build() => const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);

  void set(LatLng point) => state = point;
}
