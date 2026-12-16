import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:go_router/go_router.dart' hide RouteMatch;
import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../core/models/active_route.dart';
import '../../core/models/enums.dart';
import '../../core/models/trip.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/providers/captain_providers.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';
import '../../shared/widgets/status_chip.dart';

final _routeByIdProvider = FutureProvider.autoDispose
    .family<ActiveRoute?, String>(
      (ref, routeId) => ref.watch(routeRepositoryProvider).fetchRoute(routeId),
    );

/// Screen 17 — split map + en-route radar feed.
class EnRouteRadarScreen extends ConsumerStatefulWidget {
  const EnRouteRadarScreen({super.key, required this.routeId});

  final String routeId;

  @override
  ConsumerState<EnRouteRadarScreen> createState() => _EnRouteRadarScreenState();
}

class _EnRouteRadarScreenState extends ConsumerState<EnRouteRadarScreen> {
  StreamSubscription<dynamic>? _positionSub;
  final Set<String> _accepting = {};
  bool _ending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startHeartbeat());
  }

  Future<void> _startHeartbeat() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final location = ref.read(locationServiceProvider);
    final repo = ref.read(routeRepositoryProvider);
    final permission = await location.ensurePermission();
    if (!permission.granted) return;
    // Captain is online/broadcasting: request background location so the
    // heartbeat can continue while the app is backgrounded.
    await location.ensureBackgroundPermission();
    if (!mounted) return;
    _positionSub = location.positionStream().listen((position) async {
      try {
        await repo.updateLiveLocation(
          captainId: userId,
          point: LatLng(position.latitude, position.longitude),
          heading: position.heading,
        );
      } on Object {
        // A missed heartbeat is not fatal; the next fix retries.
      }
    });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  Future<void> _accept(RouteMatch match) async {
    if (_accepting.contains(match.parcelId)) return;
    setState(() => _accepting.add(match.parcelId));
    HapticFeedback.mediumImpact();
    try {
      final result = await ref
          .read(activeCaptainTripProvider.notifier)
          .accept(
            parcelId: match.parcelId,
            routeId: widget.routeId,
            detourMeters: match.totalDetourM.round(),
          );
      if (!mounted) return;
      showFahhSnack(
        context,
        'Accepted — ${FahhFormat.pkr(result.fareAmount)} fare, '
        'you earn ${FahhFormat.pkr(result.netEarnings)}.',
      );
      context.go('/captain/trip');
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, humanizeError(error), error: true);
    } finally {
      if (mounted) setState(() => _accepting.remove(match.parcelId));
    }
  }

  Future<void> _endRoute() async {
    setState(() => _ending = true);
    try {
      ref.read(captainRouteDraftProvider.notifier).reset();
      await ref.read(captainActiveRouteProvider.notifier).end(widget.routeId);
      if (mounted) context.go('/app/home');
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, humanizeError(error), error: true);
    } finally {
      if (mounted) setState(() => _ending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final routeAsync = ref.watch(_routeByIdProvider(widget.routeId));
    final matchesAsync = ref.watch(routeMatchesProvider(widget.routeId));
    final activeTrip = ref.watch(activeCaptainTripProvider).value;
    final pricing = ref.watch(senderPricingRulesProvider).value;
    final rule = pricing
        ?.where((item) => item.corridorType == 'INTRA_CITY')
        .firstOrNull;
    final route = routeAsync.value;
    final matches = matchesAsync.value ?? const <RouteMatch>[];
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FahhMapView(
              center:
                  route?.originGeo ??
                  const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
              zoom: 12.8,
              markers: [
                if (route != null)
                  ...routeMarkers(
                    pickup: route.originGeo,
                    dropoff: route.destGeo,
                  ),
                for (final match in matches.take(6))
                  Marker(
                    point: match.pickup,
                    width: 44,
                    height: 44,
                    child: FahhMapPin(
                      icon: Icons.inventory_2_outlined,
                      size: 32,
                      badge: GeoMath.detourLabel(match.totalDetourM),
                    ),
                  ),
              ],
              polylines: route == null || route.routePolyline.length < 2
                  ? const []
                  : [
                      routePolyline(
                        route.routePolyline,
                        color: FahhColors.goldenYellowElectric,
                        width: 6,
                      ),
                    ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  _RadarButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.go('/app/home'),
                  ),
                  const SizedBox(width: 8),
                  const Tooltip(
                    message: 'Rider navigation',
                    child: FahhRiderBadge(size: 36),
                  ),
                  Expanded(
                    child: Center(
                      child: route == null
                          ? const SizedBox.shrink()
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: FahhColors.goldenYellowTintDark,
                                borderRadius: BorderRadius.circular(
                                  FahhRadii.pill,
                                ),
                                border: Border.all(
                                  color: FahhColors.goldenYellowElectric,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.alt_route_rounded,
                                    size: 13,
                                    color: FahhColors.goldenYellowElectric,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '≤ ${route.maxDetourKm.toStringAsFixed(0)} km detour',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily:
                                            FahhTypography.monoFontFamily,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: FahhColors.goldenYellowElectric,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _RadarButton(
                    icon: Icons.stop_circle_outlined,
                    onTap: _ending ? null : _endRoute,
                    color: FahhColors.dangerDark,
                  ),
                ],
              ),
            ),
          ),
          if (activeTrip?.parcel != null)
            Positioned(
              left: 16,
              right: 16,
              top: MediaQuery.of(context).padding.top + 58,
              child: FahhCard(
                color: FahhColors.successSurfaceDark,
                borderColor: FahhColors.successDark,
                onTap: () => context.go('/captain/trip'),
                child: Row(
                  children: [
                    const Icon(
                      Icons.delivery_dining_rounded,
                      color: FahhColors.successDark,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Active trip in progress — tap to manage',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.successDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: FahhColors.successDark,
                    ),
                  ],
                ),
              ),
            ),
          DraggableScrollableSheet(
            initialChildSize: 0.44,
            minChildSize: 0.28,
            maxChildSize: 0.88,
            builder: (context, controller) {
              return Container(
                decoration: const BoxDecoration(
                  color: FahhColors.stealthCanvas,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                  border: Border(
                    top: BorderSide(color: FahhColors.stealthBorder),
                  ),
                ),
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: FahhColors.stealthBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(
                          Icons.radar_rounded,
                          color: FahhColors.successDark,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            matches.isEmpty
                                ? 'Scanning your route'
                                : 'Live radar',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        FahhStatusChip(
                          label: '${matches.length} on route',
                          tone: matches.isEmpty
                              ? FahhStatusTone.neutral
                              : FahhStatusTone.success,
                        ),
                      ],
                    ),
                    if (route != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${route.originLabel} → ${route.destLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.stealthTextSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (matches.isEmpty)
                      FahhCard(
                        color: FahhColors.stealthSurface,
                        borderColor: FahhColors.stealthBorder,
                        child: Row(
                          children: [
                            const FahhIconBadge(
                              icon: Icons.travel_explore_rounded,
                              background: FahhColors.stealthSurfaceElevated,
                              foreground: FahhColors.goldenYellowElectric,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No parcels on your corridor yet. Keep this '
                                'screen open — FAHH refreshes every few seconds.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: FahhColors.stealthTextSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final match in matches)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _MatchCard(
                            match: match,
                            estimate: rule?.fareForDetourMeters(
                              match.totalDetourM,
                            ),
                            accepting: _accepting.contains(match.parcelId),
                            onAccept: () => _accept(match),
                          ),
                        ),
                    const SizedBox(height: 8),
                    Text(
                      'Accepting locks the fare server-side. The detour and '
                      'payout you see here are recalculated from your route, '
                      'not typed by the Sender.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: FahhColors.subtleGrey,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RadarButton extends StatelessWidget {
  const _RadarButton({required this.icon, this.onTap, this.color});
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FahhColors.stealthSurface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(
            icon,
            size: 19,
            color: color ?? FahhColors.stealthTextPrimary,
          ),
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.estimate,
    required this.accepting,
    required this.onAccept,
  });

  final RouteMatch match;
  final double? estimate;
  final bool accepting;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FahhCard(
      color: FahhColors.stealthSurface,
      borderColor: FahhColors.stealthBorder,
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: FahhColors.stealthSurfaceElevated,
            child: Icon(
              switch (match.deliveryType) {
                DeliveryType.foodExpress => Icons.ramen_dining_rounded,
                DeliveryType.localParcel => Icons.inventory_2_outlined,
                DeliveryType.intercityEnroute => Icons.train_outlined,
              },
              size: 20,
              color: FahhColors.goldenYellowElectric,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${match.pickupLabel} → ${match.dropoffLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: FahhColors.stealthTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: FahhColors.goldenYellowTintDark,
                        borderRadius: BorderRadius.circular(FahhRadii.xs),
                      ),
                      child: Text(
                        GeoMath.detourLabel(match.totalDetourM),
                        style: const TextStyle(
                          fontFamily: FahhTypography.monoFontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: FahhColors.goldenYellowElectric,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      GeoMath.detourMinutes(match.totalDetourM),
                      style: const TextStyle(
                        fontSize: 10,
                        color: FahhColors.subtleGrey,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      match.paymentMethod == PaymentMethod.escrow
                          ? 'Wallet'
                          : 'COD',
                      style: const TextStyle(
                        fontSize: 10,
                        color: FahhColors.subtleGrey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                FahhFormat.pkr(match.fareAmount ?? estimate),
                style: const TextStyle(
                  fontFamily: FahhTypography.monoFontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: FahhColors.successDark,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                width: 84,
                height: 38,
                child: FilledButton(
                  onPressed: accepting ? null : onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: FahhColors.goldenYellowElectric,
                    foregroundColor: FahhColors.jetBlack,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(FahhRadii.sm),
                    ),
                  ),
                  child: accepting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: FahhColors.jetBlack,
                          ),
                        )
                      : const Text(
                          'Accept',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
