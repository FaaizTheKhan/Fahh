import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/parcel_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/utils/location_copy.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';
import '../../shared/widgets/status_chip.dart';

/// Screen 09 — live Captain radar while the parcel is SEARCHING.
class LiveSearchingScreen extends ConsumerWidget {
  const LiveSearchingScreen({super.key, required this.parcelId});

  final String parcelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackingAsync = ref.watch(parcelTrackingProvider(parcelId));
    final nearby = ref.watch(nearbyCaptainsProvider).value ?? const [];
    final theme = Theme.of(context);

    ref.listen(parcelTrackingProvider(parcelId), (previous, next) {
      final status = next.value?.parcel.status;
      if (status != null && status != ParcelStatus.searching) {
        context.go('/parcel/$parcelId/tracking');
      }
    });

    final tracking = trackingAsync.value;
    final parcel = tracking?.parcel;
    if (parcel == null) {
      return Scaffold(
        appBar: FahhBrandAppBar(showBack: true, showModeToggle: false),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FahhMapView(
              center: parcel.pickupGeo,
              zoom: 14.2,
              markers: [
                Marker(
                  point: parcel.pickupGeo,
                  width: 58,
                  height: 58,
                  child: const FahhMapPin(
                    icon: Icons.storefront_outlined,
                    pulse: true,
                  ),
                ),
                Marker(
                  point: parcel.dropoffGeo,
                  width: 46,
                  height: 46,
                  child: const FahhMapPin(
                    icon: Icons.location_on_outlined,
                    pickup: false,
                  ),
                ),
                for (final presence in nearby.take(6))
                  Marker(
                    point: presence.route.originGeo,
                    width: 50,
                    height: 50,
                    child: FahhRiderPin(
                      size: 34,
                      badge: GeoMath.distanceLabel(
                        presence.distanceFromUserMeters,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: FahhBrandAppBar(
                showBack: true,
                showModeToggle: false,
                onBack: () => _confirmCancel(context, ref),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 74,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: context.fahhSurface,
                borderRadius: BorderRadius.circular(FahhRadii.pill),
                border: Border.all(color: context.fahhBorder),
                boxShadow: context.isFahhDarkUi
                    ? FahhShadows.captainCard
                    : FahhShadows.consumerCard,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.radar_rounded,
                    size: 14,
                    color: context.isFahhDarkUi
                        ? FahhColors.successDark
                        : FahhColors.successLight,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    nearby.length == 1
                        ? '1 Captain nearby'
                        : '${nearby.length} Captains nearby',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.fahhTextPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.46,
            minChildSize: 0.28,
            maxChildSize: 0.88,
            builder: (context, controller) {
              return Container(
                decoration: BoxDecoration(
                  color: context.fahhCanvas,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  boxShadow: context.isFahhDarkUi
                      ? FahhShadows.captainCard
                      : FahhShadows.consumerFloatingPill,
                ),
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.fahhBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: FahhColors.goldenYellowExact,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            parcel.status == ParcelStatus.searching
                                ? 'Broadcasting your offer…'
                                : 'Captain found',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        FahhStatusChip.parcel(parcel.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${parcel.pickupLabel} → ${parcel.dropoffLabel}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.fahhTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(FahhRadii.pill),
                      child: LinearProgressIndicator(
                        minHeight: 5,
                        backgroundColor: context.fahhSurfaceSubtle,
                        color: FahhColors.goldenYellowExact,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          parcel.paymentMethod == PaymentMethod.escrow
                              ? 'Wallet escrow'
                              : 'Cash on delivery',
                          style: theme.textTheme.bodySmall,
                        ),
                        const Spacer(),
                        if (parcel.fareAmount != null)
                          Text(
                            FahhFormat.pkr(parcel.fareAmount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const FahhSectionHeader(title: 'Captains in your area'),
                    if (nearby.isEmpty)
                      FahhCard(
                        child: Row(
                          children: [
                            const FahhIconBadge(
                              icon: Icons.travel_explore_rounded,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                LocationCopy.searchingMessage(
                                  pickupLabel: parcel.pickupLabel,
                                  dropoffLabel: parcel.dropoffLabel,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: context.fahhTextSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final presence in nearby.take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: FahhCard(
                            padding: const EdgeInsets.all(11),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      FahhColors.goldenYellowTintLight,
                                  child: Text(
                                    FahhFormat.initials(
                                      presence.captain?.displayName,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: FahhColors.jetBlack,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        presence.captain?.displayName ??
                                            'FAHH Captain',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(
                                        'On a live corridor • '
                                        '${GeoMath.distanceLabel(presence.distanceFromUserMeters)} away',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: context.fahhTextSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const FahhStatusChip(
                                  label: 'En route',
                                  tone: FahhStatusTone.success,
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 10),
                    FahhSecondaryButton(
                      label: 'Cancel this delivery',
                      icon: Icons.close_rounded,
                      tone: FahhSecondaryTone.danger,
                      onPressed: () => _confirmCancel(context, ref),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No Captain yet? FAHH keeps searching. You can cancel at '
                      'any time before pickup and nothing is charged.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.fahhTextSecondary,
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

  Future<void> _confirmCancel(BuildContext context, WidgetRef ref) async {
    final cancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel delivery?'),
        content: const Text(
          'The broadcast stops immediately. No fare is charged while searching.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep searching'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel delivery'),
          ),
        ],
      ),
    );
    if (cancel != true) return;
    try {
      await ref.read(parcelRepositoryProvider).cancelParcel(parcelId);
      await ref.read(senderParcelsProvider.notifier).refresh();
      if (context.mounted) context.go('/app/home');
    } on Object catch (error) {
      if (context.mounted) {
        showFahhSnack(context, 'Could not cancel: $error', error: true);
      }
    }
  }
}
