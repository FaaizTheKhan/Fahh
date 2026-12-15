import 'package:flutter/material.dart';

import '../../core/theme/fahh_theme.dart';

/// Adaptive surface card used across both themes.
class FahhCard extends StatelessWidget {
  const FahhCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(FahhSpacing.md),
    this.color,
    this.borderColor,
    this.radius = FahhRadii.lg,
    this.onTap,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    final surface = color ??
        (captain
            ? FahhColors.stealthSurface
            : FahhColors.daylightSurface);
    final border = borderColor ??
        (captain ? FahhColors.stealthBorder : FahhColors.daylightBorder);
    final decorated = AnimatedContainer(
      duration: FahhMotion.modeSwitch,
      curve: FahhMotion.modeSwitchCurve,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: borderWidth),
        boxShadow: captain ? FahhShadows.captainCard : FahhShadows.consumerCard,
      ),
      padding: padding,
      child: child,
    );
    if (onTap == null) return decorated;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: decorated,
      ),
    );
  }
}

/// Branded highlight card (Golden Yellow tint).
class FahhHighlightCard extends StatelessWidget {
  const FahhHighlightCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(FahhSpacing.md),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    return FahhCard(
      color:
          color ??
          (captain
              ? FahhColors.goldenYellowTintDark
              : FahhColors.goldenYellowTintLight),
      borderColor:
          borderColor ??
          (captain
              ? FahhColors.goldenYellowElectric
              : FahhColors.goldenYellowRich),
      padding: padding,
      child: child,
    );
  }
}

class FahhSectionHeader extends StatelessWidget {
  const FahhSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.actionLabel,
    this.padding = const EdgeInsets.only(bottom: FahhSpacing.sm),
  });

  final String title;
  final VoidCallback? action;
  final String? actionLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (action != null && actionLabel != null)
            TextButton(
              onPressed: action,
              style: TextButton.styleFrom(
                foregroundColor: context.isFahhCaptainMode
                    ? FahhColors.goldenYellowElectric
                    : FahhColors.jetBlack,
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Icon in a rounded brand tile; used in cards and list rows.
class FahhIconBadge extends StatelessWidget {
  const FahhIconBadge({
    super.key,
    required this.icon,
    this.size = 40,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final double size;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color:
            background ??
            (captain
                ? FahhColors.stealthSurfaceElevated
                : FahhColors.goldenYellowTintLight),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.52,
        color:
            foreground ??
            (captain
                ? FahhColors.goldenYellowElectric
                : FahhColors.jetBlack),
      ),
    );
  }
}

/// Label + value row used in receipts, fare breakdowns and wallet statements.
class FahhDetailRow extends StatelessWidget {
  const FahhDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueColor,
    this.icon,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final captain = context.isFahhCaptainMode;
    final muted = captain
        ? FahhColors.stealthTextSecondary
        : FahhColors.mutedSlate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: muted),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                color:
                    valueColor ??
                    theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
