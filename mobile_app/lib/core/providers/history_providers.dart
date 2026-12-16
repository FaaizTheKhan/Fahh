import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enums.dart';
import '../models/parcel.dart';
import '../models/trip.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

/// Mode-aware history:
/// * Sender — parcels they created, with spend.
/// * Captain — assigned trips, with net earnings.
class HistoryView {
  const HistoryView({required this.senderParcels, required this.captainTrips});

  final List<Parcel> senderParcels;
  final List<TripAssignment> captainTrips;

  List<HistoryEntry> get entries {
    final items =
        <HistoryEntry>[
          ...senderParcels.map(
            (parcel) => HistoryEntry(
              id: parcel.id,
              parcel: parcel,
              title: '${parcel.itemLabel} — ${parcel.pickupLabel}',
              subtitle: '${parcel.dropoffLabel} • ${parcel.status.label}',
              amount: parcel.fareAmount,
              createdAt: parcel.createdAt,
              isEarning: false,
            ),
          ),
          ...captainTrips.map(
            (trip) => HistoryEntry(
              id: trip.id,
              parcel: trip.parcel,
              title:
                  'Trip: ${trip.parcel?.pickupLabel ?? 'Pickup'} → '
                  '${trip.parcel?.dropoffLabel ?? 'Drop-off'}',
              subtitle: trip.isDelivered ? 'Completed' : 'In progress',
              amount: trip.parcel?.netRate,
              createdAt: trip.deliveredAt ?? trip.assignedAt,
              isEarning: true,
            ),
          ),
        ]..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
    return items;
  }
}

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.parcel,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.createdAt,
    required this.isEarning,
  });

  final String id;
  final Parcel? parcel;
  final String title;
  final String subtitle;
  final double? amount;
  final DateTime? createdAt;
  final bool isEarning;
}

final historyProvider = AsyncNotifierProvider<HistoryController, HistoryView>(
  HistoryController.new,
);

class HistoryController extends AsyncNotifier<HistoryView> {
  @override
  Future<HistoryView> build() async {
    final userId = ref.watch(currentUserIdProvider);
    final mode = ref.watch(modeProvider);
    if (userId == null) {
      return const HistoryView(senderParcels: [], captainTrips: []);
    }
    final parcels = await ref
        .watch(parcelRepositoryProvider)
        .fetchSenderParcels(userId);
    final trips = mode == AppMode.captain
        ? await ref.watch(tripRepositoryProvider).fetchCaptainHistory(userId)
        : const <TripAssignment>[];
    return HistoryView(senderParcels: parcels, captainTrips: trips);
  }

  Future<void> refresh() async {
    final userId = ref.read(currentUserIdProvider);
    final mode = ref.read(modeProvider);
    if (userId == null) return;
    state = await AsyncValue.guard(() async {
      final parcels = await ref
          .read(parcelRepositoryProvider)
          .fetchSenderParcels(userId);
      final trips = mode == AppMode.captain
          ? await ref.read(tripRepositoryProvider).fetchCaptainHistory(userId)
          : const <TripAssignment>[];
      return HistoryView(senderParcels: parcels, captainTrips: trips);
    });
  }
}
