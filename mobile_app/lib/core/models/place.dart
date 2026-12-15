import 'package:latlong2/latlong.dart';

/// Normalised result from Photon (`https://photon.komoot.io/api/`).
class PlaceResult {
  const PlaceResult({
    required this.label,
    required this.lat,
    required this.lng,
    this.name,
    this.street,
    this.city,
    this.state,
    this.postcode,
    this.country,
  });

  final String label;
  final String? name;
  final String? street;
  final String? city;
  final String? state;
  final String? postcode;
  final String? country;
  final double lat;
  final double lng;

  LatLng get point => LatLng(lat, lng);

  /// Short, human-friendly line for inputs (name + street + city).
  String get shortLabel {
    final parts = <String>[
      if ((name ?? '').isNotEmpty) name!,
      if ((street ?? '').isNotEmpty) street!,
      if ((city ?? '').isNotEmpty) city!,
    ];
    if (parts.isEmpty) return label;
    return parts.toSet().join(', ');
  }

  factory PlaceResult.fromPhotonFeature(Map<String, dynamic> feature) {
    final properties = (feature['properties'] as Map?) ?? const {};
    final geometry = (feature['geometry'] as Map?) ?? const {};
    final coordinates = (geometry['coordinates'] as List?) ?? const [];
    final lng = coordinates.isNotEmpty ? _double(coordinates[0]) : null;
    final lat = coordinates.length > 1 ? _double(coordinates[1]) : null;

    final name = _text(properties['name']);
    final street = _text(properties['street']);
    final houseNumber = _text(properties['housenumber']);
    final city = _text(properties['city']) ?? _text(properties['district']);
    final state = _text(properties['state']);
    final postcode = _text(properties['postcode']);
    final country = _text(properties['country']);

    final streetLine = [
      if (houseNumber != null) houseNumber,
      if (street != null) street,
    ].join(' ').trim();

    final labelParts = <String>[
      if (streetLine.isNotEmpty) streetLine,
      if (city != null) city,
      if (state != null) state,
    ];
    final label = labelParts.isEmpty
        ? (name ?? 'Dropped pin')
        : labelParts.join(', ');

    return PlaceResult(
      label: label,
      name: name,
      street: streetLine.isEmpty ? street : streetLine,
      city: city,
      state: state,
      postcode: postcode,
      country: country,
      lat: lat ?? 0,
      lng: lng ?? 0,
    );
  }

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
