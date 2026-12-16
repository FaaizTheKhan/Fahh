import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 15 — verification pending / approved acknowledgement.
class KycPendingScreen extends ConsumerStatefulWidget {
  const KycPendingScreen({super.key});

  @override
  ConsumerState<KycPendingScreen> createState() => _KycPendingScreenState();
}

class _KycPendingScreenState extends ConsumerState<KycPendingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _enterCaptainMode() async {
    setState(() => _switching = true);
    try {
      await ref.read(profileProvider.notifier).switchMode(AppMode.captain);
      if (!mounted) return;
      context.go('/captain/route');
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, humanizeError(error), error: true);
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verification = ref.watch(captainVerificationProvider).value;
    final approved = verification?.isApproved ?? false;
    final rejected = verification?.submission?.isRejected ?? false;
    final reason = verification?.submission?.rejectionReason;

    return Scaffold(
      appBar: const FahhBrandAppBar(showBack: true, showModeToggle: false),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(
              child: approved
                  ? const Icon(
                      Icons.verified_rounded,
                      size: 64,
                      color: FahhColors.successLight,
                    )
                  : rejected
                  ? const Icon(
                      Icons.report_gmailerrorred_rounded,
                      size: 64,
                      color: FahhColors.dangerLight,
                    )
                  : RotationTransition(
                      turns: _spin,
                      child: const Icon(
                        Icons.hourglass_top_rounded,
                        size: 64,
                        color: FahhColors.goldenYellowExact,
                      ),
                    ),
            ),
            const SizedBox(height: 14),
            Text(
              approved
                  ? 'You are a verified Captain.'
                  : rejected
                  ? 'We need clearer documents.'
                  : 'Your documents are under review.',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              approved
                  ? 'Captain mode is unlocked. Set your route and start earning '
                        'on trips you are already making.'
                  : rejected
                  ? (reason ??
                        'One or more documents could not be read. Please '
                            'resubmit clearer photos.')
                  : 'Usually approved within 2–24 hours. You will be notified '
                        'when the review desk completes the check.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: FahhColors.mutedSlate,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            FahhCard(
              child: Column(
                children: [
                  _DocChip(
                    label: 'CNIC front',
                    done: verification?.submission?.cnicFrontUrl != null,
                  ),
                  _DocChip(
                    label: 'CNIC back',
                    done: verification?.submission?.cnicBackUrl != null,
                  ),
                  _DocChip(
                    label: 'Licence',
                    done: verification?.submission?.licenseUrl != null,
                  ),
                  _DocChip(
                    label: 'Selfie',
                    done: verification?.submission?.selfieUrl != null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FahhHighlightCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.trending_up_rounded,
                    color: FahhColors.successLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      approved
                          ? 'Set a route to see parcels on your way.'
                          : 'Earn up to PKR 1,200/trip once verified.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (approved)
              FahhPrimaryButton(
                label: 'Switch to Captain mode',
                icon: Icons.delivery_dining_rounded,
                loading: _switching,
                onPressed: _enterCaptainMode,
              )
            else if (rejected)
              FahhPrimaryButton(
                label: 'Resubmit documents',
                icon: Icons.refresh_rounded,
                onPressed: () => context.go('/captain/kyc/transport'),
              )
            else
              FahhPrimaryButton(
                label: 'Continue as Sender',
                icon: Icons.shopping_bag_outlined,
                onPressed: () => context.go('/app/home'),
              ),
            const SizedBox(height: 10),
            FahhSecondaryButton(
              label: 'Refresh status',
              icon: Icons.refresh_rounded,
              onPressed: () => ref.invalidate(captainVerificationProvider),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => context.go('/app/home'),
                child: const Text(
                  'Back to Sender home',
                  style: TextStyle(color: FahhColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocChip extends StatelessWidget {
  const _DocChip({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? FahhColors.successSurfaceLight
                  : FahhColors.daylightSurfaceSubtle,
              border: Border.all(
                color: done
                    ? FahhColors.successLight
                    : FahhColors.daylightBorder,
              ),
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.more_horiz_rounded,
              size: 14,
              color: done ? FahhColors.successLight : FahhColors.subtleGrey,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: done ? FahhColors.jetBlack : FahhColors.mutedSlate,
              ),
            ),
          ),
          Text(
            done ? 'Uploaded' : 'Pending',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: done ? FahhColors.successLight : FahhColors.subtleGrey,
            ),
          ),
        ],
      ),
    );
  }
}
