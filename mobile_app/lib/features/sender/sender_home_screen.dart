import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/models/enums.dart';
import '../../core/models/parcel.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/providers/day_night_providers.dart';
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
  int _sheetFeelZone = 1;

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
      // Subtle nudge feedback when the sheet crosses a rest zone, mirroring the
      // light haptic detents of the reference ride-hailing sheet.
      final zone = size < 0.34 ? 0 : (size < 0.62 ? 1 : 2);
      if (zone != _sheetFeelZone) {
        _sheetFeelZone = zone;
        HapticFeedback.selectionClick();
      }
    }
  }

  @override
  void dispose() {
    _sheetController.removeListener(_onSheetExtentChanged);
    _sheetController.dispose();
    _sheetExtent.dispose();
    super.dispose();
  }

  void _setCenter(LatLng point) {
    final current = ref.read(senderMapCenterProvider);
    if ((current.latitude - point.latitude).abs() < 1e-7 &&
        (current.longitude - point.longitude).abs() < 1e-7) {
      return;
    }
    ref.read(senderMapCenterProvider.notifier).set(point);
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
    final dark = context.isFahhDarkUi;
    final border = context.fahhBorder;
    final surface = context.fahhSurface;
    final canvas = context.fahhCanvas;
    final textPrimary = context.fahhTextPrimary;
    final textSecondary = context.fahhTextSecondary;
    final dayNight = ref.watch(dayNightProvider);
    final night = ref.watch(isNightProvider);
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final sheetHeight = constraints.maxHeight;
          return Stack(
            children: [
              Positioned.fill(
                child: FahhMapView(
                  center: center,
                  zoom: 13.8,
                  markers: [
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
                            alpha: dark ? 0.8 : 0.55,
                          ),
                          width: 3,
                        ),
                  ],
                  onTap: _setCenter,
                  onCenterChanged: _setCenter,
                  padding: 80,
                ),
              ),
              // Fixed centre pin/crosshair: drag the map underneath it to move
              // the pickup point, like the inDrive-style home map.
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: FahhMapPin(icon: Icons.trip_origin, pulse: true),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 16,
                child: _NearbyCaptainsPill(count: nearby.length),
              ),
              Positioned(
                top: 12,
                right: 16,
                child: Row(
                  children: [
                    _MapButton(
                      icon: night
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      tooltip: 'Appearance: ${dayNight.override.label}',
                      onTap: () async {
                        await ref
                            .read(dayNightProvider.notifier)
                            .cycleOverride();
                        final next = ref.read(dayNightProvider).override;
                        if (context.mounted) {
                          showFahhSnack(
                            context,
                            next == DayNightOverride.auto
                                ? 'Appearance set to Auto — switches at 6 PM and 6 AM.'
                                : 'Appearance set to ${next.label}.',
                          );
                        }
                      },
                      dark: dark,
                      surface: surface,
                      border: border,
                    ),
                    const SizedBox(width: 8),
                    _MapButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Locate Me',
                      onTap: () => _locate(),
                      dark: dark,
                      surface: surface,
                      border: border,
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
                      color: canvas,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(26),
                      ),
                      border: Border.all(
                        color: border.withValues(alpha: dark ? 1 : 0.6),
                      ),
                      boxShadow: dark
                          ? FahhShadows.captainCard
                          : FahhShadows.consumerFloatingPill,
                    ),
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                      children: [
                        Center(
                          child: AnimatedBuilder(
                            animation: _sheetExtent,
                            builder: (context, _) {
                              final expanded =
                                  ((_sheetExtent.value - _sheetInitial) /
                                          (_sheetMax - _sheetInitial))
                                      .clamp(0.0, 1.0);
                              return Container(
                                width: 38 + 12 * expanded,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                    border,
                                    FahhColors.goldenYellowExact,
                                    expanded * 0.85,
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            },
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
                                  color: context.fahhSurfaceSubtle,
                                  borderRadius: BorderRadius.circular(
                                    FahhRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  FahhFormat.pkr(
                                    wallet.balance,
                                    decimals: true,
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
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
                          onTap: () =>
                              context.push('/create?type=FOOD_EXPRESS'),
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
                          onTap: () =>
                              context.push('/create?type=LOCAL_PARCEL'),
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
                          color: surface,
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
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      'A photo baseline protects you if the parcel is opened.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: textSecondary),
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
              // The FAB rides the top edge of the draggable sheet and morphs
              // from "+ New Delivery" into a compact "+" as the sheet expands.
              AnimatedBuilder(
                animation: _sheetExtent,
                builder: (context, child) {
                  final extent = _sheetExtent.value;
                  final sheetTopEdge = sheetHeight * extent;
                  final bottom = math.min(
                    sheetTopEdge + 10,
                    math.max(72.0, sheetHeight - 128),
                  );
                  final t =
                      (((extent - _sheetInitial) / (_sheetMax - _sheetInitial)))
                          .clamp(0.0, 1.0);
                  final width = 170 - (170 - 54) * t;
                  final height = 50 - 2 * t;
                  return Positioned(
                    right: 16,
                    bottom: bottom,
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
            ],
          );
        },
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
                  leading: Icon(
                    ref.read(isNightProvider)
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                  ),
                  title: const Text('Appearance'),
                  subtitle: const Text('Automatic day/night (6 PM – 6 AM)'),
                  trailing: Text(
                    ref.read(dayNightProvider).override.label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  onTap: () async {
                    await ref.read(dayNightProvider.notifier).cycleOverride();
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    if (context.mounted) {
                      final next = ref.read(dayNightProvider).override;
                      showFahhSnack(context, 'Appearance: ${next.label}');
                    }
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

class _NearbyCaptainsPill extends StatelessWidget {
  const _NearbyCaptainsPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final dark = context.isFahhDarkUi;
    final label = count == 1 ? '1 Captain nearby' : '$count Captains nearby';
    return Container(
      constraints: const BoxConstraints(maxWidth: 210),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: context.fahhSurface,
        borderRadius: BorderRadius.circular(FahhRadii.pill),
        border: Border.all(color: context.fahhBorder),
        boxShadow: dark ? FahhShadows.captainCard : FahhShadows.consumerCard,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dark ? FahhColors.successDark : FahhColors.successLight,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.fahhTextPrimary,
              ),
            ),
          ),
        ],
      ),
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
    final horizontal = 16 - (16 - 15) * t;
    return Tooltip(
      message: 'New Delivery',
      child: Material(
        color: FahhColors.goldenYellowExact,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(FahhRadii.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(FahhRadii.pill),
          onTap: onPressed,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.pill),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontal),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_rounded,
                    size: 22,
                    color: FahhColors.jetBlack,
                  ),
                  if (t < 0.999)
                    ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: (1 - t).clamp(0.0, 1.0),
                        child: Padding(
                          padding: EdgeInsets.only(left: 8 * (1 - t)),
                          child: const Text(
                            'New Delivery',
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: FahhColors.jetBlack,
                            ),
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
  const _MapButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.dark = false,
    this.surface,
    this.border,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool dark;
  final Color? surface;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color:
          surface ??
          (dark ? FahhColors.stealthSurface : FahhColors.daylightSurface),
      shape: CircleBorder(
        side: BorderSide(
          color:
              border ??
              (dark ? FahhColors.stealthBorder : FahhColors.daylightBorder),
        ),
      ),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(
            icon,
            size: 20,
            color: dark ? FahhColors.goldenYellowElectric : FahhColors.jetBlack,
          ),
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
    final dark = context.isFahhDarkUi;
    final resolvedBackground = dark
        ? switch (background) {
            FahhColors.daylightSurface => FahhColors.stealthSurface,
            FahhColors.infoSurfaceLight => FahhColors.infoSurfaceDark,
            _ => FahhColors.goldenYellowTintDark,
          }
        : background;
    final resolvedBorder = dark
        ? switch (border) {
            FahhColors.daylightBorder => FahhColors.stealthBorder,
            FahhColors.goldenYellowExact => FahhColors.goldenYellowElectric,
            _ => FahhColors.infoDark.withValues(alpha: 0.45),
          }
        : border;
    return FahhPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: resolvedBackground,
          borderRadius: BorderRadius.circular(FahhRadii.lg),
          border: Border.all(color: resolvedBorder),
          boxShadow: dark ? FahhShadows.captainCard : FahhShadows.consumerCard,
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
                      color: context.fahhTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.fahhTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: dark && badgeBackground == FahhColors.jetBlack
                    ? FahhColors.stealthSurfaceElevated
                    : badgeBackground,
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
            Icon(Icons.chevron_right_rounded, color: context.fahhTextPrimary),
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
                    color: context.fahhTextSecondary,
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
