import 'package:flutter/material.dart';

import '../../core/theme/fahh_theme.dart';
import 'fahh_map.dart';

/// Balanced route-step + navigation control used by live Sender tracking and
/// the Captain active-trip screen.
class FahhRouteNavigator extends StatelessWidget {
  const FahhRouteNavigator({
    super.key,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.headingToDropoff,
    required this.onNavigate,
    this.distanceLabel,
    this.etaLabel,
  });

  final String pickupLabel;
  final String dropoffLabel;
  final bool headingToDropoff;
  final VoidCallback onNavigate;
  final String? distanceLabel;
  final String? etaLabel;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    final surface = captain
        ? FahhColors.stealthSurface
        : FahhColors.daylightSurface;
    final border = captain
        ? FahhColors.stealthBorder
        : FahhColors.daylightBorder;
    final primary = captain
        ? FahhColors.stealthTextPrimary
        : FahhColors.jetBlack;
    final secondary = captain
        ? FahhColors.stealthTextSecondary
        : FahhColors.mutedSlate;
    final accent = captain
        ? FahhColors.goldenYellowElectric
        : FahhColors.goldenYellowExact;
    final activeFill = captain
        ? FahhColors.goldenYellowTintDark
        : FahhColors.goldenYellowTintLight;
    final theme = Theme.of(context);

    final meta = [
      if ((distanceLabel ?? '').isNotEmpty) distanceLabel!,
      if ((etaLabel ?? '').isNotEmpty) etaLabel!,
    ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(FahhRadii.lg),
        border: Border.all(color: border),
        boxShadow: captain ? FahhShadows.captainCard : FahhShadows.consumerCard,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StopChip(
                  icon: Icons.storefront_outlined,
                  label: 'Pickup',
                  value: pickupLabel,
                  active: !headingToDropoff,
                  accent: accent,
                  activeFill: activeFill,
                  border: border,
                  primary: primary,
                  secondary: secondary,
                  captain: captain,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: secondary,
                ),
              ),
              Expanded(
                child: _StopChip(
                  icon: Icons.location_on_outlined,
                  label: 'Drop-off',
                  value: dropoffLabel,
                  active: headingToDropoff,
                  accent: accent,
                  activeFill: activeFill,
                  border: border,
                  primary: primary,
                  secondary: secondary,
                  captain: captain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FahhRiderBadge(size: 36, dark: captain),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headingToDropoff
                          ? 'Heading to drop-off'
                          : 'Heading to pickup',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      meta.isEmpty ? 'Rider navigation ready' : meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: onNavigate,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: FahhColors.jetBlack,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(FahhRadii.md),
                  ),
                ),
                icon: const Icon(Icons.navigation_rounded, size: 16),
                label: const Text(
                  'Navigate',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StopChip extends StatelessWidget {
  const _StopChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    required this.accent,
    required this.activeFill,
    required this.border,
    required this.primary,
    required this.secondary,
    required this.captain,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final Color accent;
  final Color activeFill;
  final Color border;
  final Color primary;
  final Color secondary;
  final bool captain;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: active
            ? activeFill
            : (captain
                  ? FahhColors.stealthSurfaceSubtle
                  : FahhColors.daylightSurfaceSubtle),
        borderRadius: BorderRadius.circular(FahhRadii.md),
        border: Border.all(color: active ? accent : border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: active ? accent : secondary),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: active ? accent : secondary,
                  ),
                ),
                Text(
                  value.isEmpty ? 'Not set' : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
