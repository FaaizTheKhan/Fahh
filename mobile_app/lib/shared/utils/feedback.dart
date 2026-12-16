import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fahh_theme.dart';

/// Thin wrapper that standardises haptics plus the snack/toast style.
abstract final class FahhFeedback {
  static void tap() => HapticFeedback.selectionClick();
  static void impact() => HapticFeedback.lightImpact();
  static void success() => HapticFeedback.mediumImpact();
  static void warning() => HapticFeedback.heavyImpact();
}

/// Mode-aware floating snackbar used for every transient message.
void showFahhSnack(
  BuildContext context,
  String message, {
  bool error = false,
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 3),
}) {
  final captain = context.isFahhDarkUi;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        behavior: SnackBarBehavior.floating,
        backgroundColor: captain
            ? FahhColors.stealthSurfaceElevated
            : FahhColors.jetBlack,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FahhRadii.md),
          side: BorderSide(
            color: error
                ? (captain ? FahhColors.dangerDark : FahhColors.dangerLight)
                : Colors.transparent,
          ),
        ),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              size: 20,
              color: error
                  ? (captain
                        ? FahhColors.dangerDark
                        : FahhColors.dangerSurfaceLight)
                  : FahhColors.goldenYellowExact,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: FahhColors.daylightCanvas,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        action: action,
      ),
    );
}
