import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/formatters.dart';
import '../utils/feedback.dart';
import 'mode_toggle.dart';

/// Golden Yellow emblem tile + italic wordmark (shared auth top bar).
class FahhBrandMark extends StatelessWidget {
  const FahhBrandMark({
    super.key,
    this.fontSize = 24,
    this.showTagline = false,
    this.showWordmark = true,
    this.ink,
  });

  final double fontSize;
  final bool showTagline;
  final bool showWordmark;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final color = ink ?? Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: fontSize + 14,
          height: fontSize + 14,
          decoration: BoxDecoration(
            color: FahhColors.goldenYellowExact,
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.all(3),
          child: Image.asset(
            FahhBrandingConfig.emblemAssetPath,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) =>
                const Icon(Icons.delivery_dining, color: FahhColors.jetBlack),
          ),
        ),
        if (showWordmark || showTagline) const SizedBox(width: 9),
        if (showWordmark || showTagline)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showWordmark)
                Text(
                  'FAHH',
                  style: FahhTypography.wordmarkStyle(
                    color: color,
                    fontSize: fontSize,
                  ),
                ),
              if (showTagline)
                Text(
                  "Don't cook, just fahh!",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: FahhColors.goldenYellowRich,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Branded shell app bar with the persistent mode toggle and wallet pill.
class FahhBrandAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const FahhBrandAppBar({
    super.key,
    this.showBack = false,
    this.showModeToggle = true,
    this.showWallet = true,
    this.onBack,
    this.actions,
    this.title,
    this.showLogo = true,
  });

  final bool showBack;
  final bool showModeToggle;
  final bool showWallet;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final String? title;
  final bool showLogo;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captain = context.isFahhCaptainMode;
    final wallet = ref.watch(walletProvider).value;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dense = screenWidth < 430;
    final veryDense = screenWidth < 360;
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 64,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leadingWidth: showBack ? 52 : null,
      leading: showBack
          ? IconButton(
              tooltip: 'Back',
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed:
                  onBack ??
                  () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/app/home');
                    }
                  },
            )
          : null,
      titleSpacing: showBack ? 0 : (dense ? 12 : 16),
      title: LayoutBuilder(
        builder: (context, constraints) {
          final showBrand = !showBack && showLogo;
          final showWordmark = constraints.maxWidth >= (dense ? 225 : 250);
          final brandWidth = showBrand ? (showWordmark ? 98.0 : 36.0) : 0.0;
          final brand = showBrand
              ? FahhBrandMark(
                  fontSize: dense ? 20 : 22,
                  showWordmark: showWordmark,
                )
              : null;

          if (title != null) {
            return Row(
              children: [
                if (brand != null) ...[brand, const SizedBox(width: 8)],
                Expanded(
                  child: Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            );
          }

          if (!showModeToggle) {
            return Row(children: [if (brand != null) brand, const Spacer()]);
          }

          final gap = brand != null ? 8.0 : 0.0;
          final available = math.max(
            0.0,
            constraints.maxWidth - brandWidth - gap,
          );
          final toggleWidth = math.min(188.0, math.max(106.0, available));
          return Row(
            children: [
              if (brand != null) ...[brand, SizedBox(width: gap)],
              Expanded(
                child: Center(
                  child: FahhModeToggle(
                    width: toggleWidth,
                    compact: toggleWidth < 154,
                    onLockedCaptain: () => context.go('/captain/kyc'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        if (showWallet)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(FahhRadii.pill),
              onTap: () => context.go('/app/wallet'),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: dense ? 8 : 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: captain
                      ? FahhColors.stealthSurfaceElevated
                      : FahhColors.daylightSurfaceSubtle,
                  borderRadius: BorderRadius.circular(FahhRadii.pill),
                  border: Border.all(
                    color: captain
                        ? FahhColors.stealthBorder
                        : FahhColors.daylightBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 14,
                      color: FahhColors.goldenYellowRich,
                    ),
                    if (!veryDense) ...[
                      const SizedBox(width: 4),
                      Text(
                        wallet == null
                            ? 'PKR —'
                            : FahhFormat.amountOnly(wallet.balance),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ...?actions,
        if (showWallet)
          IconButton(
            tooltip: 'Notifications',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 38, height: 40),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.notifications_none_rounded, size: 22),
            onPressed: () => showFahhSnack(
              context,
              'No new alerts. Live trip updates appear here.',
            ),
          ),
        SizedBox(width: dense ? 4 : 8),
      ],
    );
  }
}

/// Simple page header used by full-screen flows (no wallet/toggle).
class FahhStepScaffold extends StatelessWidget {
  const FahhStepScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.bottom,
    this.actions,
    this.showBack = true,
    this.padding = const EdgeInsets.fromLTRB(
      FahhSpacing.md,
      FahhSpacing.sm,
      FahhSpacing.md,
      FahhSpacing.lg,
    ),
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottom;
  final List<Widget>? actions;
  final bool showBack;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/app/home');
                  }
                },
              )
            : null,
        title: Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: padding,
                children: [
                  if (subtitle != null) ...[
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.isFahhCaptainMode
                            ? FahhColors.stealthTextSecondary
                            : FahhColors.mutedSlate,
                      ),
                    ),
                    const SizedBox(height: FahhSpacing.md),
                  ],
                  child,
                ],
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  FahhSpacing.md,
                  0,
                  FahhSpacing.md,
                  FahhSpacing.md,
                ),
                child: SafeArea(top: false, child: bottom!),
              ),
          ],
        ),
      ),
    );
  }
}

/// Branded numbered step indicator used in the create/KYC flows.
class FahhStepIndicator extends StatelessWidget {
  const FahhStepIndicator({
    super.key,
    required this.current,
    required this.labels,
  });

  final int current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    final inactive = captain
        ? FahhColors.stealthBorder
        : FahhColors.daylightBorder;
    final active = captain
        ? FahhColors.goldenYellowElectric
        : FahhColors.goldenYellowExact;
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: FahhMotion.modeSwitch,
                  height: 4,
                  decoration: BoxDecoration(
                    color: index <= current ? active : inactive,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: index == current
                        ? Theme.of(context).colorScheme.onSurface
                        : (captain
                              ? FahhColors.subtleGrey
                              : FahhColors.textMuted),
                    fontWeight: index == current
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (index != labels.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

/// Utility used by screens that show the app's setup requirement.
class FahhSetupBanner extends StatelessWidget {
  const FahhSetupBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (AppConfig.isSupabaseConfigured) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: FahhSpacing.md),
      padding: const EdgeInsets.all(FahhSpacing.sm),
      decoration: BoxDecoration(
        color: FahhColors.warningSurfaceLight,
        borderRadius: BorderRadius.circular(FahhRadii.md),
        border: Border.all(color: FahhColors.warningLight),
      ),
      child: const Text(
        'Setup required: start FAHH with --dart-define=SUPABASE_URL and '
        '--dart-define=SUPABASE_PUBLISHABLE_KEY.',
        style: TextStyle(
          color: FahhColors.warningLight,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
