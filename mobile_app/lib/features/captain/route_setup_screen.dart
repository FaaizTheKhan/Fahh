import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/models/active_route.dart';
import '../../core/providers/captain_providers.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/address_search_field.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';

/// Screen 16 — Captain route broadcast card.
class RouteSetupScreen extends ConsumerStatefulWidget {
  const RouteSetupScreen({super.key});

  @override
  ConsumerState<RouteSetupScreen> createState() => _RouteSetupScreenState();
}

class _RouteSetupScreenState extends ConsumerState<RouteSetupScreen> {
  double _detourKm = 5;
  int _departureMinutes = 0;
  bool _preparing = false;
  bool _goingLive = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(captainRouteDraftProvider);
    _detourKm = draft.maxDetourKm;
    _departureMinutes = draft.departure.inMinutes;
  }

  Future<void> _recalculate() async {
    final draft = ref.read(captainRouteDraftProvider);
    if (draft.origin == null || draft.destination == null) return;
    setState(() {
      _preparing = true;
      _error = null;
    });
    try {
      await ref.read(captainRouteDraftProvider.notifier).recalculate();
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _goLive() async {
    setState(() {
      _goingLive = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();
    try {
      final route = await ref.read(captainRouteDraftProvider.notifier).goLive();
      if (!mounted) return;
      await ref.read(captainActiveRouteProvider.notifier).refresh();
      if (!mounted) return;
      context.go('/captain/radar/${route.id}');
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _goingLive = false);
    }
  }

  Future<void> _endRoute(ActiveRoute route) async {
    try {
      await ref.read(captainActiveRouteProvider.notifier).end(route.id);
      if (mounted) {
        showFahhSnack(context, 'Route ended. You are off the radar.');
      }
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, humanizeError(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(captainRouteDraftProvider);
    final active = ref.watch(captainActiveRouteProvider).value;
    final pricing = ref.watch(senderPricingRulesProvider).value;
    final rule = pricing
        ?.where((item) => item.corridorType == 'INTRA_CITY')
        .firstOrNull;
    final estimate = rule?.fareForDetourMeters(_detourKm * 1000) ?? 0;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/app/home'),
        ),
        title: const Text('Set your route'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            if (active != null) ...[
              _ActiveRouteBanner(route: active, onEnd: () => _endRoute(active)),
              const SizedBox(height: 14),
            ],
            Text(
              'Where are you heading anyway?',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Broadcast your corridor. FAHH only shows parcels whose pickup '
              'and drop-off sit on your way.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: FahhColors.stealthTextSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            AddressSearchField(
              label: 'From',
              hint: 'Your starting point',
              icon: Icons.trip_origin_rounded,
              initialValue: draft.origin?.shortLabel,
              onSelected: (place) async {
                ref.read(captainRouteDraftProvider.notifier).setOrigin(place);
                await _recalculate();
              },
            ),
            const SizedBox(height: 6),
            AddressSearchField(
              label: 'To',
              hint: 'Where you are going',
              icon: Icons.location_on_outlined,
              initialValue: draft.destination?.shortLabel,
              bias: draft.origin?.point,
              onSelected: (place) async {
                ref
                    .read(captainRouteDraftProvider.notifier)
                    .setDestination(place);
                await _recalculate();
              },
            ),
            const SizedBox(height: 14),
            if (draft.distanceMeters > 0)
              ClipRRect(
                borderRadius: BorderRadius.circular(FahhRadii.lg),
                child: SizedBox(
                  height: 170,
                  child: FahhMapView(
                    center: _midpoint(
                      draft.origin!.point,
                      draft.destination!.point,
                    ),
                    zoom: 11.6,
                    interactive: false,
                    fitPoints: [
                      draft.origin!.point,
                      draft.destination!.point,
                      ...draft.polyline,
                    ],
                    padding: 32,
                    markers: routeMarkers(
                      pickup: draft.origin!.point,
                      dropoff: draft.destination!.point,
                    ),
                    polylines: [
                      routePolyline(
                        draft.polyline.length >= 2
                            ? draft.polyline
                            : [draft.origin!.point, draft.destination!.point],
                        color: FahhColors.goldenYellowElectric,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            FahhCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Departure',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: FahhColors.stealthTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in const [
                        (0, 'Now'),
                        (30, '+30 min'),
                        (60, '+1 hr'),
                        (120, '+2 hr'),
                      ])
                        ChoiceChip(
                          label: Text(option.$2),
                          selected: _departureMinutes == option.$1,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _departureMinutes = option.$1);
                            ref
                                .read(captainRouteDraftProvider.notifier)
                                .setDeparture(Duration(minutes: option.$1));
                          },
                          selectedColor: FahhColors.goldenYellowElectric,
                          backgroundColor: FahhColors.stealthSurfaceSubtle,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _departureMinutes == option.$1
                                ? FahhColors.jetBlack
                                : FahhColors.stealthTextSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        'Max detour',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: FahhColors.stealthTextSecondary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: FahhColors.goldenYellowTintDark,
                          borderRadius: BorderRadius.circular(FahhRadii.pill),
                          border: Border.all(
                            color: FahhColors.goldenYellowElectric,
                          ),
                        ),
                        child: Text(
                          '${_detourKm.toStringAsFixed(0)} km',
                          style: const TextStyle(
                            fontFamily: FahhTypography.monoFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: FahhColors.goldenYellowElectric,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _detourKm,
                    min: 1,
                    max: 10,
                    divisions: 9,
                    activeColor: FahhColors.goldenYellowElectric,
                    inactiveColor: FahhColors.stealthBorder,
                    label: '${_detourKm.toStringAsFixed(0)} km',
                    onChanged: (value) {
                      HapticFeedback.selectionClick();
                      setState(() => _detourKm = value);
                      ref
                          .read(captainRouteDraftProvider.notifier)
                          .setDetour(value);
                    },
                  ),
                  Text(
                    'Parcels can add at most this much riding. Smaller detours '
                    'mean faster trips; larger ones unlock more drops.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.stealthTextSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FahhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CORRIDOR',
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 0.8,
                            color: FahhColors.subtleGrey,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _preparing
                              ? 'Routing…'
                              : '${GeoMath.distanceLabel(draft.distanceMeters)} • '
                                    '${math(_departureMinutes)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FahhCard(
                    color: FahhColors.successSurfaceDark,
                    borderColor: FahhColors.successDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EST. PAYOUT',
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 0.8,
                            color: FahhColors.successDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          FahhFormat.pkr(estimate),
                          style: const TextStyle(
                            fontFamily: FahhTypography.monoFontFamily,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: FahhColors.successDark,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: FahhColors.dangerDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FahhPrimaryButton(
            label: active != null
                ? 'Open live radar'
                : (draft.distanceMeters > 0
                      ? 'Go live'
                      : 'Set both points to preview'),
            icon: active != null ? Icons.radar_rounded : Icons.campaign_rounded,
            loading: _goingLive,
            onPressed: active != null
                ? () => context.go('/captain/radar/${active.id}')
                : (draft.distanceMeters > 0 ? _goLive : null),
          ),
        ),
      ),
    );
  }

  static String math(int minutes) {
    if (minutes == 0) return 'now';
    if (minutes < 60) return 'in $minutes min';
    return 'in ${minutes ~/ 60} hr';
  }

  static LatLng _midpoint(LatLng a, LatLng b) =>
      LatLng((a.latitude + b.latitude) / 2, (a.longitude + b.longitude) / 2);
}

class _ActiveRouteBanner extends StatelessWidget {
  const _ActiveRouteBanner({required this.route, required this.onEnd});
  final ActiveRoute route;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FahhCard(
      color: FahhColors.successSurfaceDark,
      borderColor: FahhColors.successDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, size: 9, color: FahhColors.successDark),
              const SizedBox(width: 6),
              Text(
                'BROADCASTING',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: FahhColors.successDark,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Text(
                FahhFormat.time(route.departureTime),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: FahhColors.successDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${route.originLabel} → ${route.destLabel}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: FahhColors.successDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                onPressed: () => context.go('/captain/radar/${route.id}'),
                child: const Text('Open radar'),
              ),
              const Spacer(),
              TextButton(
                onPressed: onEnd,
                style: TextButton.styleFrom(
                  foregroundColor: FahhColors.dangerDark,
                ),
                child: const Text('End route'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
