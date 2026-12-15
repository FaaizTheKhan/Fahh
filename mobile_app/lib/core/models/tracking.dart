import 'package:latlong2/latlong.dart';

import 'parcel.dart';
import 'trip.dart';
import 'user_profile.dart';

/// Combined payload for the live Sender tracking screen.
class ParcelTracking {
  const ParcelTracking({
    required this.parcel,
    this.assignment,
    this.captain,
  });

  final Parcel parcel;
  final TripAssignment? assignment;
  final UserProfile? captain;

  bool get hasCaptain => assignment != null;
}

class CaptainLocation {
  const CaptainLocation({
    required this.point,
    this.heading,
    required this.updatedAt,
  });

  final LatLng point;
  final double? heading;
  final DateTime? updatedAt;
}
