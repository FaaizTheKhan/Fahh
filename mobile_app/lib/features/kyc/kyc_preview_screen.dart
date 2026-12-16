import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/auth_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 11 — "Earn on the route you already travel" KYC preview.
class KycPreviewScreen extends ConsumerWidget {
  const KycPreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final verification = ref.watch(captainVerificationProvider).value;
    final pending = verification?.isPending ?? false;
    final approved = verification?.isApproved ?? false;

    return Scaffold(
      appBar: const FahhBrandAppBar(showBack: true, showModeToggle: false),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Container(
              height: 190,
              decoration: BoxDecoration(
                color: FahhColors.goldenYellowExact,
                borderRadius: BorderRadius.circular(FahhRadii.lg),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    FahhBrandingConfig.emblemAssetPath,
                    height: 92,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) => const Icon(
                      Icons.delivery_dining_rounded,
                      size: 72,
                      color: FahhColors.jetBlack,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    FahhBrandingConfig.splashTagline,
                    style: FahhTypography.wordmarkStyle(
                      color: FahhColors.jetBlack,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Earn on the route you already travel',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Going somewhere anyway? Pick up a delivery en-route and get '
              'paid. No extra trips, no empty seats.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: FahhColors.mutedSlate,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            FahhHighlightCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.trending_up_rounded,
                    color: FahhColors.successLight,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Up to PKR 1,200 / trip',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'on long routes',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.mutedSlate,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _RouteExamples(theme: theme),
            const SizedBox(height: 18),
            const FahhSectionHeader(title: 'What FAHH checks'),
            FahhCard(
              child: Column(
                children: const [
                  _Requirement(
                    icon: Icons.badge_outlined,
                    title: 'CNIC front & back',
                    subtitle: 'As issued, all four corners visible',
                  ),
                  _Requirement(
                    icon: Icons.drive_eta_outlined,
                    title: 'Driving licence',
                    subtitle: 'Required for bike, car and van',
                  ),
                  _Requirement(
                    icon: Icons.face_retouching_natural_outlined,
                    title: 'Live selfie',
                    subtitle: 'Matched to your CNIC photo',
                  ),
                  _Requirement(
                    icon: Icons.verified_user_outlined,
                    title: 'Back-office review',
                    subtitle: 'Usually within 2–24 hours',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (approved)
              FahhPrimaryButton(
                label: 'Set your Captain route',
                icon: Icons.route_rounded,
                onPressed: () => context.go('/captain/route'),
              )
            else
              FahhPrimaryButton(
                label: pending
                    ? 'View pending verification'
                    : 'Become a Captain',
                icon: pending
                    ? Icons.hourglass_top_rounded
                    : Icons.arrow_forward_rounded,
                onPressed: () => context.go(
                  pending ? '/captain/kyc/pending' : '/captain/kyc/transport',
                ),
              ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => context.go('/app/home'),
                child: Text(
                  approved ? 'Back to home' : 'Not now',
                  style: const TextStyle(color: FahhColors.textMuted),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'You stay in Sender mode until verification is approved. '
              'Switching modes never signs you out.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: FahhColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteExamples extends StatelessWidget {
  const _RouteExamples({required this.theme});
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 78,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final route in const [
            ('Gulberg → DHA', 'PKR 450'),
            ('Clifton → Saddar', 'PKR 380'),
            ('Airport → Bahria', 'PKR 720'),
          ])
            Container(
              width: 168,
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FahhColors.daylightSurface,
                borderRadius: BorderRadius.circular(FahhRadii.md),
                border: Border.all(color: FahhColors.daylightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    route.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    route.$2,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: FahhColors.goldenYellowRich,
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

class _Requirement extends StatelessWidget {
  const _Requirement({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          FahhIconBadge(icon: icon, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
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
