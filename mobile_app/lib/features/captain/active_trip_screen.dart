import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/models/parcel.dart';
import '../../core/models/trip.dart';
import '../../core/providers/captain_providers.dart';
import '../../core/services/external_actions.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';
import '../../shared/widgets/fahh_navigation.dart';
import '../../shared/widgets/status_chip.dart';

/// Screen 18 — active trip manager (single active assignment).
class ActiveTripScreen extends ConsumerWidget {
  const ActiveTripScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripAsync = ref.watch(activeCaptainTripProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/app/home'),
        ),
        title: const Text('Active trip'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(activeCaptainTripProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: tripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => FahhErrorState(
          message: 'Could not load your active trip.',
          onRetry: () => ref.read(activeCaptainTripProvider.notifier).refresh(),
        ),
        data: (trip) {
          final parcel = trip?.parcel;
          if (trip == null || parcel == null) {
            return FahhEmptyState(
              icon: Icons.delivery_dining_outlined,
              title: 'No active trip',
              message:
                  'Accept a parcel from your live radar and it will appear '
                  'here with pickup and delivery steps.',
              actionLabel: 'Back to radar',
              onAction: () => context.go('/app/home'),
            );
          }
          return _TripBody(trip: trip, parcel: parcel);
        },
      ),
    );
  }
}

class _TripBody extends ConsumerWidget {
  const _TripBody({required this.trip, required this.parcel});

  final TripAssignment trip;
  final Parcel parcel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pickedUp = parcel.status == ParcelStatus.pickedUp;
    final delivered = parcel.status.isComplete;
    final step = parcel.status.step;
    final nextAction = delivered
        ? null
        : pickedUp
        ? () => context.go('/captain/trip/${parcel.id}/delivery')
        : () => context.go('/captain/trip/${parcel.id}/pickup');

    return RefreshIndicator(
      color: FahhColors.goldenYellowElectric,
      onRefresh: () => ref.read(activeCaptainTripProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Row(
            children: [
              FahhStatusChip.parcel(parcel.status),
              const Spacer(),
              Text(
                trip.detourMeters == null
                    ? ''
                    : '${GeoMath.detourLabel(trip.detourMeters!.toDouble())} detour',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: FahhColors.stealthTextSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.lg),
            child: SizedBox(
              height: 190,
              child: FahhMapView(
                center: pickedUp ? parcel.dropoffGeo : parcel.pickupGeo,
                zoom: 14.2,
                interactive: false,
                markers: routeMarkers(
                  pickup: parcel.pickupGeo,
                  dropoff: parcel.dropoffGeo,
                ),
                polylines: [
                  routePolyline([
                    parcel.pickupGeo,
                    parcel.dropoffGeo,
                  ], color: FahhColors.goldenYellowElectric),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FahhRouteNavigator(
            pickupLabel: parcel.pickupLabel,
            dropoffLabel: parcel.dropoffLabel,
            headingToDropoff: pickedUp,
            distanceLabel: GeoMath.distanceLabel(
              GeoMath.haversineMeters(parcel.pickupGeo, parcel.dropoffGeo),
            ),
            etaLabel:
                '~${(GeoMath.haversineMeters(parcel.pickupGeo, parcel.dropoffGeo) / (24000 / 60)).ceil().clamp(1, 240)} min',
            onNavigate: () => ExternalActions.navigateTo(
              pickedUp ? parcel.dropoffGeo : parcel.pickupGeo,
              label: pickedUp ? parcel.dropoffLabel : parcel.pickupLabel,
            ),
          ),
          const SizedBox(height: 14),
          FahhCard(
            color: FahhColors.stealthSurface,
            borderColor: FahhColors.stealthBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const FahhIconBadge(
                      icon: Icons.inventory_2_outlined,
                      background: FahhColors.stealthSurfaceElevated,
                      foreground: FahhColors.goldenYellowElectric,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            parcel.itemLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${parcel.weightTier ?? 'MEDIUM'} • '
                            '${parcel.category ?? 'Parcel'}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: FahhColors.stealthTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      FahhFormat.pkr(trip.parcel?.netRate),
                      style: const TextStyle(
                        fontFamily: FahhTypography.monoFontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: FahhColors.successDark,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _StopRow(
                  icon: Icons.storefront_outlined,
                  title: 'Pickup',
                  label: parcel.pickupLabel,
                  done: step >= 2,
                  active: step < 2,
                ),
                const SizedBox(height: 8),
                _StopRow(
                  icon: Icons.location_on_outlined,
                  title: 'Drop-off',
                  label: parcel.dropoffLabel,
                  done: delivered,
                  active: step >= 2 && !delivered,
                ),
                const SizedBox(height: 12),
                FahhSecondaryButton(
                  label: 'Call recipient',
                  icon: Icons.call_outlined,
                  height: 44,
                  onPressed: () => ExternalActions.call(parcel.recipientPhone),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FahhCard(
            color: FahhColors.stealthSurface,
            borderColor: FahhColors.stealthBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 17,
                      color: FahhColors.stealthTextSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Trip payout',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FahhDetailRow(
                  label: 'Fare locked at acceptance',
                  value: FahhFormat.pkr(parcel.fareAmount),
                ),
                FahhDetailRow(
                  label: 'FAHH platform fee',
                  value: '− ${FahhFormat.pkr(parcel.platformFee)}',
                ),
                const Divider(height: 18),
                FahhDetailRow(
                  label: 'You earn',
                  value: FahhFormat.pkr(trip.parcel?.netRate),
                  emphasize: true,
                  valueColor: FahhColors.successDark,
                ),
                const SizedBox(height: 4),
                Text(
                  parcel.paymentMethod == PaymentMethod.escrow
                      ? 'Escrow: released to your wallet after the delivery '
                            'code is verified.'
                      : 'Cash on delivery: collect from the recipient. FAHH '
                            'settles the platform fee from your float.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.stealthTextSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FahhCard(
            color: FahhColors.stealthSurface,
            borderColor: FahhColors.stealthBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Handoff safety',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const _SafetyLine(
                  icon: Icons.camera_alt_outlined,
                  text: 'Photograph the sealed parcel before loading.',
                ),
                const _SafetyLine(
                  icon: Icons.password_rounded,
                  text: 'Ask the Sender for the 4-digit pickup code.',
                ),
                const _SafetyLine(
                  icon: Icons.verified_user_outlined,
                  text: 'Capture proof and ask the recipient for the delivery code.',
                ),
              ],
            ),
          ),
          if (nextAction != null) ...[
            const SizedBox(height: 20),
            FahhPrimaryButton(
              label: delivered
                  ? 'Delivered'
                  : pickedUp
                  ? 'Complete delivery'
                  : 'Start pickup verification',
              icon: pickedUp
                  ? Icons.verified_rounded
                  : Icons.qr_code_scanner_rounded,
              onPressed: nextAction,
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Contact FAHH Safety immediately if a parcel does not match its '
            'declaration or you feel unsafe.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.subtleGrey,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.icon,
    required this.title,
    required this.label,
    required this.done,
    required this.active,
  });

  final IconData icon;
  final String title;
  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = done
        ? FahhColors.successDark
        : active
        ? FahhColors.goldenYellowElectric
        : FahhColors.subtleGrey;
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? FahhColors.successSurfaceDark
                : FahhColors.stealthSurfaceElevated,
            border: Border.all(color: color),
          ),
          child: Icon(
            done ? Icons.check_rounded : icon,
            size: 15,
            color: color,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 0.7,
                  color: FahhColors.subtleGrey,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: FahhColors.stealthTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SafetyLine extends StatelessWidget {
  const _SafetyLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: FahhColors.goldenYellowElectric),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: FahhColors.stealthTextSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
