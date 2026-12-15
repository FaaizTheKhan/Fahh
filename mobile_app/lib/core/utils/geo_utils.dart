import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:latlong2/latlong.dart';

/// PostGIS/PostgREST transport helpers.
///
/// Supabase serialises `geometry` / `geography` columns as **hex EWKB**
/// (for example `0101000020E6100000...`), not GeoJSON. Every coordinate that
/// crosses the API boundary therefore goes through this file. The decoder also
/// accepts WKT and GeoJSON so the app keeps working if a project changes its
/// PostgREST PostGIS output settings.
abstract final class GeoCodec {
  static const int _srid = 4326;
  static const int _ewkbSridFlag = 0x20000000;
  static const int _ewkbZFlag = 0x80000000;
  static const int _ewkbMFlag = 0x40000000;
  static const int _typeMask = 0x0FFFFFFF;

  /// Decodes a point from a Supabase/PostGIS value.
  static LatLng? decodePoint(Object? value) {
    if (value == null) return null;

    if (value is LatLng) return value;
    if (value is Map) return _pointFromMap(value);
    if (value is List) return _pointFromCoordinates(value);

    if (value is String) {
      final text = value.trim();
      if (text.isEmpty) return null;

      if (text.startsWith('{')) {
        try {
          final decoded = jsonDecode(text);
          if (decoded is Map<String, dynamic>) return _pointFromMap(decoded);
          if (decoded is List) return _pointFromCoordinates(decoded);
        } on FormatException {
          return null;
        }
      }

      final upper = text.toUpperCase();
      if (upper.contains('POINT')) return _pointFromWkt(text);
      if (upper.contains('LINESTRING')) return null;

      if (_looksLikeHex(text)) {
        try {
          final wkb = _decodeWkb(_hexToBytes(text));
          if (wkb is _Point) return LatLng(wkb.y, wkb.x);
        } on FormatException {
          return null;
        } on RangeError {
          return null;
        }
      }
    }
    return null;
  }

  /// Decodes a route polyline from a Supabase/PostGIS value.
  static List<LatLng> decodeLineString(Object? value) {
    if (value == null) return const [];

    if (value is List && value.isNotEmpty) {
      if (value.first is LatLng) return value.cast<LatLng>();
      // GeoJSON coordinate array: [[lon, lat], ...]
      if (value.first is List) {
        return value
            .whereType<List>()
            .map(_pointFromCoordinates)
            .whereType<LatLng>()
            .toList(growable: false);
      }
    }

    if (value is Map) {
      final coordinates = value['coordinates'];
      if (coordinates is List) return decodeLineString(coordinates);
      return const [];
    }

    if (value is String) {
      final text = value.trim();
      if (text.isEmpty) return const [];
      if (text.startsWith('{')) {
        try {
          final decoded = jsonDecode(text);
          return decodeLineString(decoded);
        } on FormatException {
          return const [];
        }
      }
      if (text.toUpperCase().contains('LINESTRING')) {
        return _lineFromWkt(text);
      }
      if (_looksLikeHex(text)) {
        try {
          final wkb = _decodeWkb(_hexToBytes(text));
          if (wkb is _LineString) {
            return wkb.points
                .map((p) => LatLng(p.y, p.x))
                .toList(growable: false);
          }
        } on FormatException {
          return const [];
        } on RangeError {
          return const [];
        }
      }
    }
    return const [];
  }

  /// Builds EWKB hex accepted by PostgREST for a `geography(Point, 4326)`.
  static String encodePoint(LatLng point) {
    final writer = _EwkbWriter();
    writer
      ..byte(1)
      ..uint32(1 | _ewkbSridFlag)
      ..uint32(_srid)
      ..float64(point.longitude)
      ..float64(point.latitude);
    return writer.hex();
  }

  /// Builds EWKB hex accepted by PostgREST for a
  /// `geography(LineString, 4326)`. At least two points are required.
  static String encodeLineString(List<LatLng> points) {
    if (points.length < 2) {
      throw ArgumentError.value(
        points,
        'points',
        'A LineString needs at least two coordinates',
      );
    }
    final writer = _EwkbWriter();
    writer
      ..byte(1)
      ..uint32(2 | _ewkbSridFlag)
      ..uint32(_srid)
      ..uint32(points.length);
    for (final point in points) {
      writer
        ..float64(point.longitude)
        ..float64(point.latitude);
    }
    return writer.hex();
  }

  static bool _looksLikeHex(String text) =>
      text.length.isEven &&
      text.length >= 42 &&
      RegExp(r'^[0-9a-fA-F]+$').hasMatch(text);

  static Uint8List _hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (var index = 0; index < result.length; index++) {
      result[index] = int.parse(
        hex.substring(index * 2, index * 2 + 2),
        radix: 16,
      );
    }
    return result;
  }

  static LatLng? _pointFromMap(Map<dynamic, dynamic> map) {
    if (map['type'] == 'Feature' && map['geometry'] is Map) {
      return _pointFromMap(map['geometry'] as Map);
    }
    final coordinates = map['coordinates'];
    if (coordinates != null) return _pointFromCoordinates(coordinates);

    final lat = map['lat'] ?? map['latitude'] ?? map['y'];
    final lng = map['lng'] ?? map['lon'] ?? map['longitude'] ?? map['x'];
    final latValue = _asDouble(lat);
    final lngValue = _asDouble(lng);
    if (latValue == null || lngValue == null) return null;
    return LatLng(latValue, lngValue);
  }

  static LatLng? _pointFromCoordinates(Object? coordinates) {
    if (coordinates is! List || coordinates.length < 2) return null;
    final lng = _asDouble(coordinates[0]);
    final lat = _asDouble(coordinates[1]);
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  static LatLng? _pointFromWkt(String wkt) {
    final match = RegExp(
      r'POINT\s*(?:Z|M|ZM)?\s*\(\s*([-0-9.eE+]+)\s+([-0-9.eE+]+)',
      caseSensitive: false,
    ).firstMatch(wkt);
    if (match == null) return null;
    final lng = double.tryParse(match.group(1)!);
    final lat = double.tryParse(match.group(2)!);
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  static List<LatLng> _lineFromWkt(String wkt) {
    final open = wkt.indexOf('(');
    final close = wkt.lastIndexOf(')');
    if (open < 0 || close <= open) return const [];
    final body = wkt.substring(open + 1, close);
    final points = <LatLng>[];
    for (final pair in body.split(',')) {
      final parts = pair.trim().split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final lng = double.tryParse(parts[0]);
      final lat = double.tryParse(parts[1]);
      if (lat != null && lng != null) points.add(LatLng(lat, lng));
    }
    return points;
  }

  static Object? _decodeWkb(Uint8List bytes) {
    final reader = _WkbReader(bytes);
    final endian = reader.byte();
    if (endian != 0 && endian != 1) {
      throw const FormatException('Unsupported WKB byte order');
    }
    final littleEndian = endian == 1;
    var type = reader.uint32(littleEndian);
    final hasZ = (type & _ewkbZFlag) != 0;
    final hasM = (type & _ewkbMFlag) != 0;
    final hasSrid = (type & _ewkbSridFlag) != 0;
    type &= _typeMask;
    if (hasSrid) reader.uint32(littleEndian);

    final extraDimensions = (hasZ ? 1 : 0) + (hasM ? 1 : 0);

    switch (type) {
      case 1:
        final x = reader.float64(littleEndian);
        final y = reader.float64(littleEndian);
        for (var i = 0; i < extraDimensions; i++) {
          reader.float64(littleEndian);
        }
        return _Point(x, y);
      case 2:
        final count = reader.uint32(littleEndian);
        final points = <_Point>[];
        for (var i = 0; i < count; i++) {
          final x = reader.float64(littleEndian);
          final y = reader.float64(littleEndian);
          for (var d = 0; d < extraDimensions; d++) {
            reader.float64(littleEndian);
          }
          points.add(_Point(x, y));
        }
        return _LineString(points);
      default:
        return null;
    }
  }

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class _Point {
  const _Point(this.x, this.y);
  final double x;
  final double y;
}

class _LineString {
  const _LineString(this.points);
  final List<_Point> points;
}

class _WkbReader {
  _WkbReader(this._bytes);
  final Uint8List _bytes;
  int _offset = 0;

  int byte() => _bytes[_offset++];

  int uint32(bool littleEndian) {
    final data = ByteData.sublistView(_bytes, _offset, _offset + 4);
    _offset += 4;
    return data.getUint32(0, littleEndian ? Endian.little : Endian.big);
  }

  double float64(bool littleEndian) {
    final data = ByteData.sublistView(_bytes, _offset, _offset + 8);
    _offset += 8;
    return data.getFloat64(0, littleEndian ? Endian.little : Endian.big);
  }
}

class _EwkbWriter {
  final BytesBuilder _builder = BytesBuilder(copy: false);

  void byte(int value) => _builder.addByte(value);

  void uint32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.little);
    _builder.add(data.buffer.asUint8List());
  }

  void float64(double value) {
    final data = ByteData(8)..setFloat64(0, value, Endian.little);
    _builder.add(data.buffer.asUint8List());
  }

  String hex() {
    final bytes = _builder.toBytes();
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

/// Geospatial maths shared by the fare estimator, detour pill and fallback
/// routing when OSRM is unreachable.
abstract final class GeoMath {
  static const double earthRadiusMeters = 6371000;

  /// Great-circle distance in metres.
  static double haversineMeters(LatLng from, LatLng to) {
    final lat1 = _radians(from.latitude);
    final lat2 = _radians(to.latitude);
    final deltaLat = lat2 - lat1;
    final deltaLng = _radians(to.longitude - from.longitude);
    final a =
        math.sin(deltaLat / 2) * math.sin(deltaLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(deltaLng / 2) *
            math.sin(deltaLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  /// Road-distance approximation used only if OSRM fails. Urban roads are
  /// rarely straight, so a 1.25 multiplier is applied to straight-line distance.
  static double fallbackRoadMeters(LatLng from, LatLng to) =>
      haversineMeters(from, to) * 1.25;

  static double polylineLengthMeters(
    List<LatLng> points, {
    bool roadFactor = false,
  }) {
    var total = 0.0;
    for (var index = 1; index < points.length; index++) {
      total += haversineMeters(points[index - 1], points[index]);
    }
    return roadFactor ? total * 1.25 : total;
  }

  static String distanceLabel(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000;
    return '${km.toStringAsFixed(km >= 10 ? 0 : 1)} km';
  }

  static String detourLabel(double meters) {
    final km = meters / 1000;
    return '+${km.toStringAsFixed(km >= 10 ? 0 : 1)} km';
  }

  /// Detour minutes at an average urban speed of 24 km/h.
  static String detourMinutes(double meters) {
    final minutes = (meters / (24000 / 60)).ceil();
    return '+$minutes min';
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
