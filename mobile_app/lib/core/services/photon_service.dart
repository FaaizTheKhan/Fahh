import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../models/place.dart';

/// Free Photon (Komoot) geocoding — no keys, no billing.
///
/// The public API asks clients to debounce typing, which is enforced by
/// [AddressSearchField] (350 ms) and by the stale-request guard here.
class PhotonService {
  PhotonService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 8);
  int _requestSequence = 0;

  Future<List<PlaceResult>> search(String query, {int limit = 6}) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];
    final sequence = ++_requestSequence;
    final uri = Uri.parse(
      '${AppConfig.photonBaseUrlOverride}/api/',
    ).replace(
      queryParameters: {
        'q': trimmed,
        'limit': '$limit',
        'lang': 'en',
        if (_biasLat != null) 'lat': _biasLat!.toStringAsFixed(4),
        if (_biasLng != null) 'lon': _biasLng!.toStringAsFixed(4),
      },
    );

    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': 'FAHH/1.0 (com.fahh.app)',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      if (sequence != _requestSequence) return const [];
      if (response.statusCode != 200) return const [];
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) return const [];
      final features = json['features'];
      if (features is! List) return const [];
      return features
          .whereType<Map>()
          .map((feature) => Map<String, dynamic>.from(feature))
          .map(PlaceResult.fromPhotonFeature)
          .where((place) => place.lat != 0 || place.lng != 0)
          .toList(growable: false);
    } on Object {
      return const [];
    }
  }

  Future<PlaceResult?> reverse(LatLng point) async {
    final uri = Uri.parse(
      '${AppConfig.photonBaseUrlOverride}/reverse',
    ).replace(
      queryParameters: {
        'lat': point.latitude.toStringAsFixed(6),
        'lon': point.longitude.toStringAsFixed(6),
        'limit': '1',
        'lang': 'en',
      },
    );
    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': 'FAHH/1.0 (com.fahh.app)',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) return null;
      final features = json['features'];
      if (features is! List || features.isEmpty) return null;
      final feature = features.first;
      if (feature is! Map) return null;
      final place = PlaceResult.fromPhotonFeature(
        Map<String, dynamic>.from(feature),
      );
      if (place.lat == 0 && place.lng == 0) {
        return PlaceResult(
          label: 'Dropped pin',
          lat: point.latitude,
          lng: point.longitude,
        );
      }
      return place;
    } on Object {
      return null;
    }
  }

  /// Bias suggestions toward the city the user is looking at.
  void setLocationBias(double? lat, double? lng) {
    _biasLat = lat;
    _biasLng = lng;
  }

  double? _biasLat;
  double? _biasLng;

  void dispose() => _client.close();
}
