import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/safety.dart';
import 'app_providers.dart';

/// Emergency contacts stored on-device (the schema has no contacts table).
final emergencyContactsProvider =
    AsyncNotifierProvider<EmergencyContactsController, List<EmergencyContact>>(
      EmergencyContactsController.new,
    );

class EmergencyContactsController
    extends AsyncNotifier<List<EmergencyContact>> {
  @override
  Future<List<EmergencyContact>> build() {
    return ref.watch(preferencesServiceProvider).emergencyContacts();
  }

  Future<void> add(String name, String phone) async {
    final current = state.value ?? const <EmergencyContact>[];
    final contact = EmergencyContact(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      phone: phone.trim(),
      isPrimary: current.isEmpty,
    );
    final next = [...current, contact];
    await ref.read(preferencesServiceProvider).saveEmergencyContacts(next);
    state = AsyncData(next);
  }

  Future<void> remove(String id) async {
    final current = state.value ?? const <EmergencyContact>[];
    var next = current.where((contact) => contact.id != id).toList();
    if (next.isNotEmpty && !next.any((contact) => contact.isPrimary)) {
      next = [
        next.first.copyWith(isPrimary: true),
        ...next.skip(1),
      ];
    }
    await ref.read(preferencesServiceProvider).saveEmergencyContacts(next);
    state = AsyncData(next);
  }

  Future<void> setPrimary(String id) async {
    final current = state.value ?? const <EmergencyContact>[];
    final next = current
        .map((contact) => contact.copyWith(isPrimary: contact.id == id))
        .toList(growable: false);
    await ref.read(preferencesServiceProvider).saveEmergencyContacts(next);
    state = AsyncData(next);
  }
}

/// "Share live trip" preference (on-device; the generated link carries the
/// current coordinate and trip reference).
final liveTripShareProvider =
    AsyncNotifierProvider<LiveTripShareController, bool>(
      LiveTripShareController.new,
    );

class LiveTripShareController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref.watch(preferencesServiceProvider).locationRadarEnabled();
  }

  Future<void> setEnabled(bool enabled) async {
    await ref
        .read(preferencesServiceProvider)
        .setLocationRadarEnabled(enabled);
    state = AsyncData(enabled);
  }
}
