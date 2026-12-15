import 'package:flutter/material.dart';

import '../../core/theme/fahh_theme.dart';
import 'fahh_buttons.dart';

class FahhEmptyState extends StatelessWidget {
  const FahhEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final captain = context.isFahhCaptainMode;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(FahhSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: captain
                    ? FahhColors.stealthSurfaceElevated
                    : FahhColors.goldenYellowTintLight,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 38,
                color: captain
                    ? FahhColors.goldenYellowElectric
                    : FahhColors.jetBlack,
              ),
            ),
            const SizedBox(height: FahhSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: FahhSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: captain
                    ? FahhColors.stealthTextSecondary
                    : FahhColors.mutedSlate,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: FahhSpacing.lg),
              SizedBox(
                width: 220,
                child: FahhPrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Inline error with retry, used for async screens.
class FahhErrorState extends StatelessWidget {
  const FahhErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.cloud_off_outlined,
  });

  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(FahhSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 42,
              color: context.isFahhCaptainMode
                  ? FahhColors.stealthTextSecondary
                  : FahhColors.mutedSlate,
            ),
            const SizedBox(height: FahhSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: FahhSpacing.md),
              SizedBox(
                width: 180,
                child: FahhSecondaryButton(
                  label: 'Try again',
                  onPressed: onRetry,
                  icon: Icons.refresh_rounded,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
