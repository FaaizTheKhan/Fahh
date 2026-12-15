import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/auth_providers.dart';
import '../../core/providers/captain_providers.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Captain-mode home (the "Drive" tab). Sender mode never renders this.
class CaptainHomeScreen extends ConsumerWidget {
  const CaptainHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider).value;
    final verification = ref.watch(captainVerificationProvider).value;
    final activeRoute = ref.watch(captainActiveRouteProvider).value;
    final activeTrip = ref.watch(activeCaptainTripProvider).value;
    final wallet = ref.watch(walletProvider).value;
    final today = ref.watch(captainTripsTodayProvider).value ?? 0;
    final approved = verification?.isApproved ?? false;

    return Scaffold(
      appBar: FahhBrandAppBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AOA, ${profile?.displayName.split(' ').first ?? 'Captain'}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeRoute == null
                            ? 'Broadcast a route and earn en route.'
                            : 'Your corridor is live. Stay safe out there.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.stealthTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: approved
                        ? FahhColors.successSurfaceDark
                        : FahhColors.goldenYellowTintDark,
                    borderRadius: BorderRadius.circular(FahhRadii.pill),
                    border: Border.all(
                      color: approved
                          ? FahhColors.successDark
                          : FahhColors.goldenYellowElectric,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        approved
                            ? Icons.verified_rounded
                            : Icons.hourglass_top_rounded,
                        size: 13,
                        color: approved
                            ? FahhColors.successDark
                            : FahhColors.goldenYellowElectric,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        verification?.label ?? 'Not verified',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: approved
                              ? FahhColors.successDark
                              : FahhColors.goldenYellowElectric,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!approved) _KycGateCard(verification: verification),
            if (!approved) const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Today',
                    value: FahhFormat.pkr(today),
                    icon: Icons.trending_up_rounded,
                    accent: FahhColors.successDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Wallet',
                    value: FahhFormat.pkr(wallet?.balance, decimals: true),
                    icon: Icons.account_balance_wallet_outlined,
                    accent: FahhColors.goldenYellowElectric,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (activeTrip != null && activeTrip.parcel != null) ...[
              FahhCard(
                borderColor: FahhColors.successDark,
                color: FahhColors.successSurfaceDark,
                onTap: () => context.push('/captain/trip'),
                child: Row(
                  children: [
                    const FahhIconBadge(
                      icon: Icons.local_shipping_rounded,
                      background: FahhColors.successSurfaceDark,
                      foreground: FahhColors.successDark,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active trip · ${activeTrip.parcel!.status.label}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: FahhColors.successDark,
                            ),
                          ),
                          Text(
                            '${activeTrip.parcel!.pickupLabel} → '
                            '${activeTrip.parcel!.dropoffLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: FahhColors.stealthTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: FahhColors.successDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            FahhSectionHeader(
              title: activeRoute == null ? 'Start earning' : 'Live corridor',
            ),
            if (activeRoute == null)
              FahhCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const FahhIconBadge(icon: Icons.route_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Where are you heading anyway?',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tell FAHH your route and max detour. We only show parcels '
                      'that sit on your way — no backtracking, no guessing.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: FahhColors.stealthTextSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FahhPrimaryButton(
                      label: 'Set your route',
                      icon: Icons.near_me_outlined,
                      onPressed: () => context.push('/captain/route'),
                    ),
                  ],
                ),
              )
            else
              FahhCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: FahhColors.successDark,
                            shape: BoxShape.circle,
                          ),
                        ),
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
                          FahhFormat.time(activeRoute.departureTime),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _RouteLine(
                      origin: activeRoute.originLabel,
                      destination: activeRoute.destLabel,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _MiniChip(
                          label: GeoMath.distanceLabel(
                            GeoMath.polylineLengthMeters(
                              activeRoute.routePolyline,
                            ),
                          ),
                          icon: Icons.straighten_rounded,
                        ),
                        const SizedBox(width: 6),
                        _MiniChip(
                          label:
                              '≤ ${activeRoute.maxDetourKm.toStringAsFixed(0)} km detour',
                          icon: Icons.alt_route_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FahhPrimaryButton(
                      label: 'Open live radar',
                      icon: Icons.radar_rounded,
                      onPressed: () =>
                          context.push('/captain/radar/${activeRoute.id}'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.push('/captain/route'),
                      child: const Text('Change route'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            FahhSectionHeader(title: 'Today at a glance'),
            FahhCard(
              child: Column(
                children: [
                  FahhDetailRow(
                    label: 'Deliveries completed',
                    value: '${ref.watch(captainHistoryProvider).value?.where((trip) => trip.isDelivered).length ?? 0}',
                    icon: Icons.check_circle_outline,
                  ),
                  FahhDetailRow(
                    label: 'COD float available',
                    value: wallet == null
                        ? '—'
                        : FahhFormat.pkr(wallet.codFloat.available),
                    icon: Icons.payments_outlined,
                  ),
                  FahhDetailRow(
                    label: 'FAHH commission',
                    value: '${_commissionFor('INTRA_CITY')}%',
                    icon: Icons.receipt_long_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FahhHighlightCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.tips_and_updates_outlined,
                    color: FahhColors.goldenYellowElectric,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Only accept parcels that fit your vehicle and route. '
                      'The pickup OTP is your proof of handoff.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: FahhColors.stealthTextSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _commissionFor(String type) => switch (type) {
    'FOOD_EXPRESS' => '12',
    'INTER_CITY' => '10',
    _ => '15',
  };
}

class _KycGateCard extends StatelessWidget {
  const _KycGateCard({required this.verification});
  final dynamic verification;

  @override
  Widget build(BuildContext context) {
    final pending = verification?.isPending == true;
    final theme = Theme.of(context);
    return FahhCard(
      borderColor: FahhColors.goldenYellowElectric,
      color: FahhColors.goldenYellowTintDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FahhIconBadge(
                icon: Icons.badge_outlined,
                background: FahhColors.goldenYellowTintDark,
                foreground: FahhColors.goldenYellowElectric,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  pending
                      ? 'Verification under review'
                      : 'Unlock Captain mode',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: FahhColors.goldenYellowElectric,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            pending
                ? 'Your documents usually clear within 2–24 hours. You can keep '
                      'sending parcels as a Sender while you wait.'
                : 'Add your CNIC, licence and a live selfie. Approval unlocks '
                      'en-route earning.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.stealthTextSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          FahhPrimaryButton(
            label: pending ? 'View verification' : 'Become a Captain',
            icon: Icons.arrow_forward_rounded,
            height: 48,
            onPressed: () => context.push(
              pending ? '/captain/kyc/pending' : '/captain/kyc',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return FahhCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 5),
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: FahhColors.subtleGrey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: FahhTypography.monoFontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({required this.origin, required this.destination});
  final String origin;
  final String destination;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: FahhColors.goldenYellowElectric,
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 1.5,
              height: 26,
              color: FahhColors.stealthBorder,
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: FahhColors.stealthSurfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(
                  color: FahhColors.goldenYellowElectric,
                  width: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                origin,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                destination,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: FahhColors.stealthTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: FahhColors.stealthSurfaceSubtle,
        borderRadius: BorderRadius.circular(FahhRadii.sm),
        border: Border.all(color: FahhColors.stealthBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: FahhColors.stealthTextSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: FahhColors.stealthTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
