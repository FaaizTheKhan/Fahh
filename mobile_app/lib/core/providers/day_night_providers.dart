import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

/// Manual override for the automatic time-of-day appearance.
enum DayNightOverride {
  auto,
  day,
  night;

  String get label => switch (this) {
    DayNightOverride.auto => 'Auto (time of day)',
    DayNightOverride.day => 'Day',
    DayNightOverride.night => 'Night',
  };
}

/// Time boundaries behind the automatic Day / Night switch.
///
/// Night runs from 6:00 PM (18:00) through early morning until 6:00 AM local
/// time, matching the evening commute and the inDrive-style dark map.
abstract final class FahhDayNight {
  static const int nightStartHour = 18;
  static const int dayStartHour = 6;

  static bool isNightAt(DateTime localTime) {
    final hour = localTime.hour;
    return hour >= nightStartHour || hour < dayStartHour;
  }
}

@immutable
class DayNightState {
  const DayNightState({required this.override, required this.now});

  final DayNightOverride override;
  final DateTime now;

  bool get isNight => switch (override) {
    DayNightOverride.day => false,
    DayNightOverride.night => true,
    DayNightOverride.auto => FahhDayNight.isNightAt(now),
  };

  DayNightState copyWith({DayNightOverride? override, DateTime? now}) {
    return DayNightState(
      override: override ?? this.override,
      now: now ?? this.now,
    );
  }
}

/// Keeps the automatic Day / Night decision in sync with the local clock and
/// persists any manual override. Only notifies when the effective Day/Night
/// value actually changes so the whole app does not rebuild every tick.
class DayNightController extends Notifier<DayNightState> {
  Timer? _timer;

  @override
  DayNightState build() {
    _loadOverride();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
    ref.onDispose(() => _timer?.cancel());
    return DayNightState(override: DayNightOverride.auto, now: DateTime.now());
  }

  Future<void> _loadOverride() async {
    try {
      final stored = await ref
          .read(preferencesServiceProvider)
          .dayNightOverride();
      final parsed = DayNightOverride.values
          .where((value) => value.name == stored)
          .firstOrNull;
      if (parsed != null && state.override != parsed) {
        state = state.copyWith(override: parsed, now: DateTime.now());
      }
    } on Object {
      // Preferences are best-effort; automatic time-of-day still works.
    }
  }

  void _tick() {
    final now = DateTime.now();
    if (FahhDayNight.isNightAt(now) != state.isNight) {
      state = state.copyWith(now: now);
    }
  }

  Future<void> setOverride(DayNightOverride value) async {
    state = state.copyWith(override: value, now: DateTime.now());
    try {
      await ref
          .read(preferencesServiceProvider)
          .setDayNightOverride(value.name);
    } on Object {
      // Ignore persistence failures.
    }
  }

  Future<void> cycleOverride() async {
    const order = [
      DayNightOverride.auto,
      DayNightOverride.day,
      DayNightOverride.night,
    ];
    final index = order.indexOf(state.override);
    await setOverride(order[(index + 1) % order.length]);
  }
}

final dayNightProvider = NotifierProvider<DayNightController, DayNightState>(
  DayNightController.new,
);

/// Effective Night state after applying the optional manual override.
final isNightProvider = Provider<bool>(
  (ref) => ref.watch(dayNightProvider).isNight,
);
