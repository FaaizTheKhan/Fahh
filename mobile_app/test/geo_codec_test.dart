import 'package:fahh_app/core/utils/geo_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('GeoCodec points', () {
    test('round-trips a Point through EWKB hex', () {
      const point = LatLng(24.8607, 67.0011);
      final encoded = GeoCodec.encodePoint(point);

      expect(encoded.toLowerCase(), startsWith('0101000020e6100000'));
      final decoded = GeoCodec.decodePoint(encoded);

      expect(decoded, isNotNull);
      expect(decoded!.latitude, closeTo(point.latitude, 1e-9));
      expect(decoded.longitude, closeTo(point.longitude, 1e-9));
    });

    test('decodes WKT POINT with longitude first', () {
      final decoded = GeoCodec.decodePoint('SRID=4326;POINT(67.0011 24.8607)');

      expect(decoded, isNotNull);
      expect(decoded!.latitude, closeTo(24.8607, 1e-6));
      expect(decoded.longitude, closeTo(67.0011, 1e-6));
    });

    test('decodes GeoJSON point and coordinate arrays', () {
      final fromGeoJson = GeoCodec.decodePoint({
        'type': 'Point',
        'coordinates': [67.0011, 24.8607],
      });
      final fromList = GeoCodec.decodePoint([67.0011, 24.8607]);

      expect(fromGeoJson!.latitude, closeTo(24.8607, 1e-9));
      expect(fromList!.latitude, closeTo(24.8607, 1e-9));
    });

    test('returns null for empty and malformed values', () {
      expect(GeoCodec.decodePoint(null), isNull);
      expect(GeoCodec.decodePoint('  '), isNull);
      expect(GeoCodec.decodePoint('not-a-geometry'), isNull);
      expect(GeoCodec.decodePoint([1]), isNull);
    });
  });

  group('GeoCodec line strings', () {
    test('round-trips a LineString through EWKB hex', () {
      const points = [
        LatLng(24.8607, 67.0011),
        LatLng(24.9056, 67.0822),
        LatLng(24.9490, 67.1240),
      ];
      final encoded = GeoCodec.encodeLineString(points);
      final decoded = GeoCodec.decodeLineString(encoded);

      expect(decoded, hasLength(points.length));
      for (var index = 0; index < points.length; index++) {
        expect(decoded[index].latitude, closeTo(points[index].latitude, 1e-9));
        expect(
          decoded[index].longitude,
          closeTo(points[index].longitude, 1e-9),
        );
      }
    });

    test('decodes WKT LINESTRING', () {
      final decoded = GeoCodec.decodeLineString(
        'LINESTRING(67.0011 24.8607, 67.0822 24.9056)',
      );

      expect(decoded, hasLength(2));
      expect(decoded.first.latitude, closeTo(24.8607, 1e-6));
      expect(decoded.last.longitude, closeTo(67.0822, 1e-6));
    });

    test('rejects a LineString with fewer than two points', () {
      expect(
        () => GeoCodec.encodeLineString(const [LatLng(1, 1)]),
        throwsArgumentError,
      );
    });
  });

  group('GeoMath', () {
    test('haversine distance matches one degree of latitude', () {
      final meters = GeoMath.haversineMeters(
        const LatLng(0, 0),
        const LatLng(1, 0),
      );

      expect(meters, closeTo(111195, 30));
    });

    test('fallback road distance adds a 1.25 road factor', () {
      final straight = GeoMath.haversineMeters(
        const LatLng(24.8607, 67.0011),
        const LatLng(24.9056, 67.0822),
      );
      final road = GeoMath.fallbackRoadMeters(
        const LatLng(24.8607, 67.0011),
        const LatLng(24.9056, 67.0822),
      );

      expect(road, closeTo(straight * 1.25, 1e-6));
    });

    test('formats distance, detour and detour minutes', () {
      expect(GeoMath.distanceLabel(850), '850 m');
      expect(GeoMath.distanceLabel(1500), '1.5 km');
      expect(GeoMath.distanceLabel(12500), '13 km');
      expect(GeoMath.detourLabel(2400), '+2.4 km');
      expect(GeoMath.detourMinutes(4000), '+10 min');
      expect(GeoMath.detourMinutes(1), '+1 min');
    });
  });
}
