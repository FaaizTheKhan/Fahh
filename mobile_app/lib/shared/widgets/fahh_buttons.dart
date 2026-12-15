import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fahh_theme.dart';

/// Primary FAHH action — full-width, 54dp, Golden Yellow.
class FahhPrimaryButton extends StatelessWidget {
  const FahhPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.height = 54,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final button = SizedBox(
      height: height,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: FahhColors.goldenYellowExact,
          foregroundColor: FahhColors.jetBlack,
          disabledBackgroundColor: context.isFahhCaptainMode
              ? FahhColors.stealthSurfaceElevated
              : FahhColors.daylightSurfaceSubtle,
          disabledForegroundColor: context.isFahhCaptainMode
              ? FahhColors.subtleGrey
              : FahhColors.textMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FahhRadii.md),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: FahhColors.jetBlack,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 10),
                  ],
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                ],
              ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Outline/ghost secondary action, mode-aware.
class FahhSecondaryButton extends StatelessWidget {
  const FahhSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 50,
    this.tone = FahhSecondaryTone.accent,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final FahhSecondaryTone tone;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    final accent = captain
        ? FahhColors.goldenYellowElectric
        : FahhColors.jetBlack;
    final color = switch (tone) {
      FahhSecondaryTone.accent => accent,
      FahhSecondaryTone.danger => captain
          ? FahhColors.dangerDark
          : FahhColors.dangerLight,
      FahhSecondaryTone.neutral => captain
          ? FahhColors.stealthTextSecondary
          : FahhColors.mutedSlate,
    };
    return SizedBox(
      height: height,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.55)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FahhRadii.md),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

enum FahhSecondaryTone { accent, danger, neutral }

/// A small press-scale wrapper that respects reduced-motion settings.
class FahhPressable extends StatefulWidget {
  const FahhPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final BorderRadius? borderRadius;

  @override
  State<FahhPressable> createState() => _FahhPressableState();
}

class _FahhPressableState extends State<FahhPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: widget.onTap != null,
      child: GestureDetector(
        onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
        onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
        onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                widget.onLongPress!();
              },
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? widget.scale : 1,
          duration: FahhMotion.tapFeedback,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Bottom action area with safe-area padding and an optional top border.
class FahhBottomBar extends StatelessWidget {
  const FahhBottomBar({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      padding:
          padding ??
          const EdgeInsets.fromLTRB(
            FahhSpacing.md,
            FahhSpacing.sm,
            FahhSpacing.md,
            FahhSpacing.sm,
          ),
      child: SafeArea(top: false, child: child),
    );
  }
}
