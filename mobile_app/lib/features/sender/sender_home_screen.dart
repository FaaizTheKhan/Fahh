import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/models/enums.dart';
import '../../core/models/parcel.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/providers/parcel_providers.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';
import '../../shared/widgets/status_chip.dart';
import '../captain/captain_home_screen.dart';

/// Screen 04 — Sender Map Home. Renders the Captain drive board when the
/// persistent toggle is on Captain.
class SenderHomeScreen extends ConsumerStatefulWidget {
  const SenderHomeScreen({super.key});

  @override
  ConsumerState<SenderHomeScreen> createState() => _SenderHomeScreenState();
}

class _SenderHomeScreenState extends ConsumerState<SenderHomeScreen> {
  static const double _sheetMin = 0.25;
  static const double _sheetInitial = 0.42;
  static const double _sheetMax = 0.82;
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final ValueNotifier<double> _sheetExtent = ValueNotifier(_sheetInitial);

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_onSheetExtentChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate(silent: true));
  }

  void _onSheetExtentChanged() {
    if (!_sheetController.isAttached) return;
    final size = _sheetController.size;
    if ((size - _sheetExtent.value).abs() > 0.001) {
      _sheetExtent.value = size;
    }
  }

  @override
  void dispose() {
    _sheetController.removeListener(_onSheetExtentChanged);
    _sheetController.dispose();
    _sheetExtent.dispose();
    super.dispose();
  }

  Future<void> _locate({bool silent = false}) async {
    final service = ref.read(locationServiceProvider);
    try {
      final existing = await service.lastKnown();
      if (existing != null) {
        if (!mounted) return;
        ref
            .read(senderMapCenterProvider.notifier)
            .set(LatLng(existing.latitude, existing.longitude));
        return;
      }
      if (silent) {
        final permission = await service.permissionStatus();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          return;
        }
      }
      final point = await service.currentPoint();
      if (!mounted) return;
      ref.read(senderMapCenterProvider.notifier).set(point);
    } on Object catch (error) {
      if (!silent && mounted) {
        showFahhSnack(context, error.toString(), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final captain = ref.watch(isCaptainProvider);
    if (captain) return const CaptainHomeScreen();

    final theme = Theme.of(context);
    final center = ref.watch(senderMapCenterProvider);
    final nearby = ref.watch(nearbyCaptainsProvider).value ?? const [];
    final parcelsAsync = ref.watch(senderParcelsProvider);
    final wallet = ref.watch(walletProvider).value;
    final profile = ref.watch(profileProvider).value;
    final active = parcelsAsync.value
        ?.where((parcel) => parcel.status.isActive)
        .firstOrNull;

    return Scaffold(
      appBar: FahhBrandAppBar(
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _showAccountSheet(context),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: FahhColors.goldenYellowExact,
                  child: Text(
                    FahhFormat.initials(profile?.displayName),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: FahhColors.jetBlack,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: FahhMapView(
              center: center,
              zoom: 13.8,
              markers: [
                Marker(
                  point: center,
                  width: 56,
                  height: 56,
                  child: const FahhMapPin(icon: Icons.trip_origin, pulse: true),
                ),
                for (final presence in nearby.take(8))
                  Marker(
                    point: presence.route.originGeo,
                    width: 56,
                    height: 56,
                    child: FahhRiderPin(
                      size: 36,
                      badge: GeoMath.distanceLabel(
                        presence.distanceFromUserMeters,
                      ),
                    ),
                  ),
              ],
              polylines: [
                for (final presence in nearby.take(3))
                  if (presence.route.routePolyline.length >= 2)
                    routePolyline(
                      presence.route.routePolyline,
                      color: FahhColors.goldenYellowRich.withValues(
                        alpha: 0.55,
                      ),
                      width: 3,
                    ),
              ],
              onTap: (point) =>
                  ref.read(senderMapCenterProvider.notifier).set(point),
              padding: 80,
            ),
          ),
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: FahhColors.daylightSurface,
                    borderRadius: BorderRadius.circular(FahhRadii.pill),
                    border: Border.all(color: FahhColors.daylightBorder),
                    boxShadow: FahhShadows.consumerCard,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: FahhColors.successLight,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${nearby.length} Captains nearby',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: FahhColors.jetBlack,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                _MapButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Locate Me',
                  onTap: () => _locate(),
                ),
              ],
            ),
          ),
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: _sheetInitial,
            minChildSize: _sheetMin,
            maxChildSize: _sheetMax,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: FahhColors.daylightCanvas,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  boxShadow: FahhShadows.consumerFloatingPill,
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 132),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: FahhColors.daylightBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Fahh something today?',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (wallet != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: FahhColors.daylightSurfaceSubtle,
                              borderRadius: BorderRadius.circular(
                                FahhRadii.pill,
                              ),
                            ),
                            child: Text(
                              FahhFormat.pkr(wallet.balance, decimals: true),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (active != null) ...[
                      _ActiveParcelCard(parcel: active),
                      const SizedBox(height: 14),
                    ],
                    _QuickLaunchCard(
                      title: 'Cravings / Food Drop',
                      subtitle: "Don't cook, just fahh!",
                      icon: Icons.ramen_dining_rounded,
                      background: FahhColors.goldenYellowTintLight,
                      border: FahhColors.goldenYellowExact,
                      badge: 'HOT',
                      badgeBackground: FahhColors.goldenYellowExact,
                      badgeForeground: FahhColors.jetBlack,
                      onTap: () => context.push('/create?type=FOOD_EXPRESS'),
                    ),
                    const SizedBox(height: 10),
                    _QuickLaunchCard(
                      title: 'Local Express Parcel',
                      subtitle: 'Same-city door-to-door',
                      icon: Icons.inventory_2_outlined,
                      background: FahhColors.daylightSurface,
                      border: FahhColors.daylightBorder,
                      badge: 'CITY',
                      badgeBackground: FahhColors.jetBlack,
                      badgeForeground: FahhColors.goldenYellowExact,
                      onTap: () => context.push('/create?type=LOCAL_PARCEL'),
                    ),
                    const SizedBox(height: 10),
                    _QuickLaunchCard(
                      title: 'Inter-City En-Route Saver',
                      subtitle: 'Save up to 60% via commuters',
                      icon: Icons.train_outlined,
                      background: FahhColors.infoSurfaceLight,
                      border: const Color(0xFFBFDBFE),
                      badge: 'SAVE',
                      badgeBackground: FahhColors.infoLight,
                      badgeForeground: Colors.white,
                      onTap: () =>
                          context.push('/create?type=INTERCITY_ENROUTE'),
                    ),
                    const SizedBox(height: 16),
                    FahhCard(
                      color: FahhColors.daylightSurface,
                      child: Row(
                        children: [
                          const FahhIconBadge(
                            icon: Icons.shield_outlined,
                            size: 38,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pre-seal every parcel',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'A photo baseline protects you if the parcel is opened.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: FahhColors.mutedSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/app/safety'),
                            child: const Text('Safety'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Positioned(
            right: 18,
            bottom: 0,
            child: AnimatedBuilder(
              animation: _sheetExtent,
              builder: (context, child) {
                final extent = _sheetExtent.value;
                final t = (((extent - 0.46) / (0.74 - 0.46))).clamp(0.0, 1.0);
                final width = 164 - (164 - 52) * t;
                final height = 50 + 2 * t;
                final lift = 24 + 44 * t;
                return Padding(
                  padding: EdgeInsets.only(bottom: lift),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: _NewDeliveryButton(
                      collapsedProgress: t,
                      onPressed: () =>
                          context.push('/create?type=LOCAL_PARCEL'),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAccountSheet(BuildContext context) {
    final profile = ref.read(profileProvider).value;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: FahhColors.goldenYellowExact,
                      child: Text(
                        FahhFormat.initials(profile?.displayName),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: FahhColors.jetBlack,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?.displayName ?? 'FAHH member',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            FahhFormat.maskPhone(
                              profile?.phone ?? profile?.email,
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delivery_dining_rounded),
                  title: const Text('Captain verification'),
                  subtitle: const Text('Unlock earning with KYC'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push('/captain/kyc');
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('Safety center'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.go('/app/safety');
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Sign out'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await ref.read(authRepositoryProvider).signOut();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NewDeliveryButton extends StatelessWidget {
  const _NewDeliveryButton({
    required this.collapsedProgress,
    required this.onPressed,
  });

  final double collapsedProgress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = collapsedProgress.clamp(0.0, 1.0);
    return Tooltip(
      message: 'New Delivery',
      child: Material(
        color: FahhColors.goldenYellowExact,
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(FahhRadii.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(FahhRadii.pill),
          onTap: onPressed,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.pill),
            child: OverflowBox(
              alignment: Alignment.center,
              maxWidth: 220,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_rounded,
                    size: 24,
                    color: FahhColors.jetBlack,
                  ),
                  if (t < 1)
                    Opacity(
                      opacity: (1 - t).clamp(0.0, 1.0),
                      child: Padding(
                        padding: EdgeInsets.only(left: 8 * (1 - t)),
                        child: const Text(
                          'New Delivery',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: FahhColors.jetBlack,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: FahhColors.daylightSurface,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, size: 20, color: FahhColors.jetBlack),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class _QuickLaunchCard extends StatelessWidget {
  const _QuickLaunchCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.background,
    required this.border,
    required this.badge,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color border;
  final String badge;
  final Color badgeBackground;
  final Color badgeForeground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FahhPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(FahhRadii.lg),
          border: Border.all(color: border),
          boxShadow: FahhShadows.consumerCard,
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: FahhColors.goldenYellowExact.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: FahhColors.jetBlack, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: FahhColors.jetBlack,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.mutedSlate,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBackground,
                borderRadius: BorderRadius.circular(FahhRadii.pill),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: badgeForeground,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: FahhColors.jetBlack),
          ],
        ),
      ),
    );
  }
}

class _ActiveParcelCard extends StatelessWidget {
  const _ActiveParcelCard({required this.parcel});
  final Parcel parcel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FahhHighlightCard(
      child: Row(
        children: [
          const FahhIconBadge(icon: Icons.local_shipping_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        parcel.itemLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => context.push(
              parcel.status == ParcelStatus.searching
                  ? '/parcel/${parcel.id}/searching'
                  : '/parcel/${parcel.id}/tracking',
            ),
            child: const Text('Track'),
          ),
        ],
      ),
    );
  }
}
