import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/fahh_theme.dart';

/// Keyless street map: OpenStreetMap daylight tiles by day, and Esri World
/// Dark Gray (base + street labels) at night or in Captain mode. No watermarks.
class FahhMapView extends StatefulWidget {
  const FahhMapView({
    super.key,
    required this.center,
    this.zoom = 13.5,
    this.markers = const [],
    this.polylines = const [],
    this.onTap,
    this.onCenterChanged,
    this.interactive = true,
    this.fitPoints = const [],
    this.padding = 0,
  });

  final LatLng center;
  final double zoom;
  final List<Marker> markers;
  final List<Polyline> polylines;
  final ValueChanged<LatLng>? onTap;

  /// Fired after a gesture pan/fling settles with the new map centre; used for
  /// crosshair-style pickup selection on the home map.
  final ValueChanged<LatLng>? onCenterChanged;
  final bool interactive;
  final List<LatLng> fitPoints;
  final double padding;

  @override
  State<FahhMapView> createState() => _FahhMapViewState();
}

class _FahhMapViewState extends State<FahhMapView> {
  final MapController _controller = MapController();
  late LatLng _lastCenter;

  @override
  void initState() {
    super.initState();
    _lastCenter = widget.center;
    if (widget.fitPoints.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitToPoints());
    }
  }

  @override
  void didUpdateWidget(covariant FahhMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pointsChanged = !listEquals(oldWidget.fitPoints, widget.fitPoints);
    if (pointsChanged && widget.fitPoints.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitToPoints());
      return;
    }
    final moved =
        _lastCenter.latitude != widget.center.latitude ||
        _lastCenter.longitude != widget.center.longitude;
    if (moved) {
      _lastCenter = widget.center;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.move(widget.center, widget.zoom);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fitToPoints() {
    if (!mounted || widget.fitPoints.length < 2) return;
    try {
      _controller.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(widget.fitPoints),
          padding: EdgeInsets.all(widget.padding > 0 ? widget.padding : 48),
        ),
      );
    } on Object {
      // The map may not have completed its first layout yet; the next rebuild
      // or interaction will recover.
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isFahhDarkUi;
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: widget.center,
        initialZoom: widget.zoom,
        minZoom: 3,
        maxZoom: 19,
        backgroundColor: dark
            ? FahhColors.stealthCanvas
            : FahhColors.daylightSurfaceSubtle,
        onTap: widget.onTap == null
            ? null
            : (tapPosition, point) => widget.onTap!(point),
        onMapEvent: widget.onCenterChanged == null
            ? null
            : (event) {
                if (event is MapEventMoveEnd ||
                    event is MapEventFlingAnimationEnd) {
                  widget.onCenterChanged!(event.camera.center);
                }
              },
        interactionOptions: InteractionOptions(
          flags: widget.interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        if (!dark)
          TileLayer(
            urlTemplate: AppConfig.lightTileUrl,
            fallbackUrl: AppConfig.tileFallbackUrl,
            userAgentPackageName: 'com.fahh.app',
            subdomains: AppConfig.tileSubdomains,
            maxNativeZoom: 19,
          )
        else ...[
          TileLayer(
            urlTemplate: AppConfig.nightTileUrl,
            userAgentPackageName: 'com.fahh.app',
            maxNativeZoom: 19,
          ),
          TileLayer(
            urlTemplate: AppConfig.nightLabelTileUrl,
            userAgentPackageName: 'com.fahh.app',
            maxNativeZoom: 19,
          ),
        ],
        if (widget.polylines.isNotEmpty)
          PolylineLayer(polylines: widget.polylines),
        if (widget.markers.isNotEmpty) MarkerLayer(markers: widget.markers),
        Positioned(
          left: 8,
          bottom: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: (dark ? Colors.black : Colors.white).withValues(
                alpha: 0.72,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Text(
                dark
                    ? '© ${AppConfig.nightAttribution}'
                    : '© ${AppConfig.osmAttribution}',
                style: const TextStyle(
                  fontSize: 9,
                  color: FahhColors.subtleGrey,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Gold pickup / Jet Black drop-off pin from the wireframes.
class FahhMapPin extends StatelessWidget {
  const FahhMapPin({
    super.key,
    required this.icon,
    this.pickup = true,
    this.size = 38,
    this.pulse = false,
    this.badge,
  });

  final IconData icon;
  final bool pickup;
  final double size;
  final bool pulse;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final background = pickup
        ? FahhColors.goldenYellowExact
        : FahhColors.jetBlack;
    final foreground = pickup
        ? FahhColors.jetBlack
        : FahhColors.goldenYellowExact;
    final pin = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(color: foreground.withValues(alpha: 0.4), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.48, color: foreground),
    );
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (pulse)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 1.9),
            duration: FahhMotion.radarPulse,
            curve: Curves.easeOut,
            builder: (context, value, child) => Transform.scale(
              scale: value,
              child: Opacity(opacity: (1.9 - value).clamp(0, 1), child: child),
            ),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FahhColors.goldenYellowExact.withValues(alpha: 0.35),
              ),
            ),
          ),
        if (badge != null)
          Positioned(
            right: -4,
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: context.isFahhDarkUi
                    ? FahhColors.stealthSurface
                    : FahhColors.daylightSurface,
                borderRadius: BorderRadius.circular(FahhRadii.pill),
                border: Border.all(color: FahhColors.goldenYellowExact),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: FahhColors.jetBlack,
                ),
              ),
            ),
          ),
        pin,
      ],
    );
  }
}

/// Rider / Captain marker with a navigation arrow, matching the parcel pin
/// language (yellow fill, charcoal ink, white ring and soft shadow).
class FahhRiderPin extends StatelessWidget {
  const FahhRiderPin({
    super.key,
    this.size = 40,
    this.pulse = false,
    this.badge,
    this.heading,
    this.dark = false,
  });

  final double size;
  final bool pulse;
  final String? badge;
  final double? heading;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final isDark = dark || context.isFahhDarkUi;
    final ring = isDark
        ? FahhColors.stealthSurface
        : FahhColors.daylightSurface;
    final pin = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: FahhColors.goldenYellowExact,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.delivery_dining_rounded,
        size: size * 0.54,
        color: FahhColors.jetBlack,
      ),
    );
    final arrow = Container(
      width: size * 0.4,
      height: size * 0.4,
      decoration: BoxDecoration(
        color: FahhColors.jetBlack,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Transform.rotate(
        angle: ((heading ?? 0) * math.pi) / 180,
        child: Icon(
          Icons.navigation_rounded,
          size: size * 0.22,
          color: FahhColors.goldenYellowExact,
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (pulse)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 1.9),
            duration: FahhMotion.radarPulse,
            curve: Curves.easeOut,
            builder: (context, value, child) => Transform.scale(
              scale: value,
              child: Opacity(opacity: (1.9 - value).clamp(0, 1), child: child),
            ),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FahhColors.goldenYellowExact.withValues(alpha: 0.35),
              ),
            ),
          ),
        if (badge != null)
          Positioned(
            right: -5,
            top: -7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: isDark
                    ? FahhColors.stealthSurface
                    : FahhColors.daylightSurface,
                borderRadius: BorderRadius.circular(FahhRadii.pill),
                border: Border.all(color: FahhColors.goldenYellowExact),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: FahhColors.jetBlack,
                ),
              ),
            ),
          ),
        pin,
        Positioned(right: -2, bottom: -2, child: arrow),
      ],
    );
  }
}

/// Compact circular rider badge used in navigation header/controls.
class FahhRiderBadge extends StatelessWidget {
  const FahhRiderBadge({
    super.key,
    this.size = 36,
    this.showNavArrow = true,
    this.dark = false,
  });

  final double size;
  final bool showNavArrow;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ring = dark ? FahhColors.stealthBorder : FahhColors.jetBlack;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: FahhColors.goldenYellowExact,
        shape: BoxShape.circle,
        border: Border.all(
          color: dark ? FahhColors.stealthBorder : Colors.white,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.delivery_dining_rounded,
            size: size * 0.56,
            color: FahhColors.jetBlack,
          ),
          if (showNavArrow)
            Positioned(
              right: size * 0.04,
              bottom: size * 0.04,
              child: Container(
                width: size * 0.36,
                height: size * 0.36,
                decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(
                  Icons.navigation_rounded,
                  size: size * 0.2,
                  color: FahhColors.goldenYellowExact,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Standard markers for a pickup and drop-off pair.
List<Marker> routeMarkers({required LatLng? pickup, required LatLng? dropoff}) {
  return [
    if (pickup != null)
      Marker(
        point: pickup,
        width: 46,
        height: 46,
        child: const FahhMapPin(icon: Icons.storefront_outlined),
      ),
    if (dropoff != null)
      Marker(
        point: dropoff,
        width: 46,
        height: 46,
        child: const FahhMapPin(
          icon: Icons.location_on_outlined,
          pickup: false,
        ),
      ),
  ];
}

Polyline routePolyline(
  List<LatLng> points, {
  Color color = FahhColors.goldenYellowRich,
  double width = 5,
}) {
  return Polyline(
    points: points,
    strokeWidth: width,
    color: color,
    borderStrokeWidth: 2,
    borderColor: Colors.black.withValues(alpha: 0.18),
  );
}
