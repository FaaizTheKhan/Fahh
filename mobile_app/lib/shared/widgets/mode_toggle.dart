import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/enums.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../utils/feedback.dart';

/// Persistent `[ Sender ⇄ Captain ]` control from the wireframes.
///
/// Switching never signs the user out. Captain mode is gated by the effective
/// KYC standing; a pending/unverified Captain is shown a lock and routed to the
/// verification flow by [onLockedCaptain].
class FahhModeToggle extends ConsumerWidget {
  const FahhModeToggle({
    super.key,
    this.onLockedCaptain,
    this.width = 188,
    this.compact = false,
  });

  final VoidCallback? onLockedCaptain;
  final double width;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(modeProvider);
    final verification = ref.watch(captainVerificationProvider).value;
    final approved = verification?.isApproved ?? false;
    final captain = mode == AppMode.captain;
    final height = compact ? 34.0 : 40.0;
    final track = context.isFahhCaptainMode
        ? const Color(0xFF1E1E24)
        : const Color(0xFFEFECE2);

    Future<void> switchTo(AppMode target) async {
      if (target == AppMode.captain && !approved) {
        HapticFeedback.selectionClick();
        onLockedCaptain?.call();
        return;
      }
      try {
        HapticFeedback.selectionClick();
        await ref.read(profileProvider.notifier).switchMode(target);
      } on Object catch (error) {
        if (context.mounted) {
          showFahhSnack(context, humanizeError(error), error: true);
        }
      }
    }

    return Semantics(
      container: true,
      label: 'Mode switch: ${mode.label} mode',
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: track,
          borderRadius: BorderRadius.circular(FahhRadii.pill),
          border: Border.all(
            color: context.isFahhCaptainMode
                ? FahhColors.stealthBorder
                : FahhColors.daylightBorder,
          ),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: FahhMotion.modeSwitch,
              curve: FahhMotion.modeSwitchCurve,
              alignment: captain ? Alignment.centerRight : Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.isFahhCaptainMode
                        ? FahhColors.goldenYellowElectric
                        : FahhColors.goldenYellowExact,
                    borderRadius: BorderRadius.circular(FahhRadii.pill),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                _Segment(
                  label: 'Sender',
                  icon: Icons.shopping_bag_outlined,
                  selected: !captain,
                  onTap: () => switchTo(AppMode.sender),
                  dark: context.isFahhCaptainMode,
                ),
                _Segment(
                  label: 'Captain',
                  icon: approved ? Icons.two_wheeler : Icons.lock_outline,
                  selected: captain,
                  onTap: () => switchTo(AppMode.captain),
                  dark: context.isFahhCaptainMode,
                  locked: !approved,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.dark,
    this.locked = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool dark;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? FahhColors.jetBlack
        : (dark ? FahhColors.stealthTextSecondary : FahhColors.mutedSlate);
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
