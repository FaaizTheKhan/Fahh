import 'package:fahh_app/core/providers/day_night_providers.dart';
import 'package:fahh_app/core/utils/location_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FahhDayNight.isNightAt', () {
    test('treats 6:00 PM through early morning as night', () {
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 18, 0)), isTrue);
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 23, 59)), isTrue);
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 0, 0)), isTrue);
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 5, 59)), isTrue);
    });

    test('treats daytime hours as day', () {
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 6, 0)), isFalse);
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 12, 0)), isFalse);
      expect(FahhDayNight.isNightAt(DateTime(2026, 1, 1, 17, 59)), isFalse);
    });
  });

  group('LocationCopy', () {
    test('extracts the city/area from a geocoded label', () {
      expect(
        LocationCopy.areaName('Clifton Block 5, Karachi, Pakistan'),
        'Karachi',
      );
      expect(LocationCopy.areaName('Dropped pin, Lahore, Pakistan'), 'Lahore');
      expect(LocationCopy.areaName('Pickup'), '');
    });

    test('builds an area-aware corridor message without hardcoding a city', () {
      final message = LocationCopy.searchingMessage(
        pickupLabel: 'Gulberg, Lahore, Pakistan',
        dropoffLabel: 'DHA Phase 5, Lahore, Pakistan',
      );
      expect(message, contains('Lahore'));
      expect(message, contains('Pakistan'));
    });

    test('falls back to nationwide copy when no labels are available', () {
      final message = LocationCopy.searchingMessage();
      expect(message, contains('Pakistan'));
      expect(message.toLowerCase(), isNot(contains('karachi')));
    });
  });
}
