/// Nationwide, area-aware copy helpers built from live pickup/drop-off labels.
abstract final class LocationCopy {
  static const Set<String> _cities = {
    'karachi',
    'lahore',
    'islamabad',
    'rawalpindi',
    'faisalabad',
    'gujranwala',
    'multan',
    'peshawar',
    'hyderabad',
    'quetta',
    'sialkot',
    'bahawalpur',
    'sargodha',
    'sukkur',
    'larkana',
    'sheikhupura',
    'jhelum',
    'mardan',
    'kasur',
    'okara',
    'sahiwal',
    'dera ghazi khan',
    'mirpur',
    'muzaffarabad',
    'abbottabad',
    'gilgit',
    'chitral',
  };

  static const Set<String> _generic = {
    'pakistan',
    'dropped pin',
    'pickup',
    'drop-off',
    'dropoff',
    'current location',
    'not set',
  };

  /// Extracts a city/area name from a comma-separated geocoded label.
  static String areaName(String? label) {
    final parts = (label ?? '')
        .split(',')
        .map((part) => part.trim())
        .where(
          (part) => part.isNotEmpty && !_generic.contains(part.toLowerCase()),
        )
        .toList(growable: false);
    if (parts.isEmpty) return '';
    for (final part in parts.reversed) {
      final lower = part.toLowerCase();
      for (final city in _cities) {
        if (lower == city || lower.contains(city)) return part;
      }
    }
    if (parts.length >= 2) return parts[parts.length - 2];
    return parts.first;
  }

  /// Searching status copy that works anywhere in Pakistan without assuming a
  /// particular city. Uses the active parcel corridor when available.
  static String searchingMessage({String? pickupLabel, String? dropoffLabel}) {
    final pickupArea = areaName(pickupLabel);
    final dropoffArea = areaName(dropoffLabel);
    final corridor = pickupArea.isNotEmpty && dropoffArea.isNotEmpty
        ? (pickupArea == dropoffArea
              ? pickupArea
              : '$pickupArea → $dropoffArea')
        : (pickupArea.isNotEmpty ? pickupArea : dropoffArea);
    if (corridor.isEmpty) {
      return 'Scanning your corridor across Pakistan. Parcels nationwide '
          'usually find a Captain within a few minutes.';
    }
    return 'Scanning $corridor. Parcels across Pakistan usually find a '
        'Captain within a few minutes.';
  }
}
