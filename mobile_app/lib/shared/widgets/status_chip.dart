import 'package:flutter/material.dart';

import '../../core/models/enums.dart';
import '../../core/theme/fahh_theme.dart';

/// Small status pill with mode-aware semantic colors.
class FahhStatusChip extends StatelessWidget {
  const FahhStatusChip({
    super.key,
    required this.label,
    this.tone = FahhStatusTone.neutral,
    this.icon,
  });

  final String label;
  final FahhStatusTone tone;
  final IconData? icon;

  factory FahhStatusChip.parcel(ParcelStatus status) {
    return FahhStatusChip(
      label: status.label,
      tone: switch (status) {
        ParcelStatus.searching => FahhStatusTone.warning,
        ParcelStatus.matched => FahhStatusTone.info,
        ParcelStatus.pickedUp => FahhStatusTone.accent,
        ParcelStatus.delivered => FahhStatusTone.success,
        ParcelStatus.cancelled ||
        ParcelStatus.disputed => FahhStatusTone.danger,
      },
      icon: switch (status) {
        ParcelStatus.searching => Icons.radar,
        ParcelStatus.matched => Icons.person_pin_circle_outlined,
        ParcelStatus.pickedUp => Icons.inventory_2_outlined,
        ParcelStatus.delivered => Icons.check_circle_outline,
        ParcelStatus.cancelled => Icons.cancel_outlined,
        ParcelStatus.disputed => Icons.report_outlined,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhDarkUi;
    final (background, foreground, border) = switch (tone) {
      FahhStatusTone.success => (
        captain
            ? FahhColors.successSurfaceDark
            : FahhColors.successSurfaceLight,
        captain ? FahhColors.successDark : FahhColors.successLight,
        captain ? FahhColors.successDark : FahhColors.successLight,
      ),
      FahhStatusTone.warning => (
        captain
            ? FahhColors.warningSurfaceDark
            : FahhColors.warningSurfaceLight,
        captain ? FahhColors.warningDark : FahhColors.warningLight,
        captain ? FahhColors.warningDark : FahhColors.warningLight,
      ),
      FahhStatusTone.danger => (
        captain ? FahhColors.dangerSurfaceDark : FahhColors.dangerSurfaceLight,
        captain ? FahhColors.dangerDark : FahhColors.dangerLight,
        captain ? FahhColors.dangerDark : FahhColors.dangerLight,
      ),
      FahhStatusTone.info => (
        captain ? FahhColors.infoSurfaceDark : FahhColors.infoSurfaceLight,
        captain ? FahhColors.infoDark : FahhColors.infoLight,
        captain ? FahhColors.infoDark : FahhColors.infoLight,
      ),
      FahhStatusTone.accent => (
        captain
            ? FahhColors.goldenYellowTintDark
            : FahhColors.goldenYellowTintLight,
        captain ? FahhColors.goldenYellowElectric : FahhColors.warningLight,
        captain ? FahhColors.goldenYellowElectric : FahhColors.goldenYellowRich,
      ),
      FahhStatusTone.neutral => (
        captain
            ? FahhColors.stealthSurfaceSubtle
            : FahhColors.daylightSurfaceSubtle,
        captain ? FahhColors.stealthTextSecondary : FahhColors.mutedSlate,
        captain ? FahhColors.stealthBorder : FahhColors.daylightBorder,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(FahhRadii.pill),
        border: Border.all(color: border.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

enum FahhStatusTone { neutral, success, warning, danger, info, accent }
