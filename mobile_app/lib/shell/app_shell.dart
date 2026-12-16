import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/auth_providers.dart';
import '../core/theme/fahh_theme.dart';
import '../shared/utils/feedback.dart';

/// Shell around the four primary destinations. The same route set is used by
/// both modes; the labels and home dashboard swap with `modeProvider`.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  static const _senderRoutes = [
    '/app/home',
    '/app/history',
    '/app/wallet',
    '/app/safety',
  ];
  static const _captainRoutes = [
    '/app/home',
    '/app/history',
    '/app/wallet',
    '/app/safety',
  ];

  int _indexFor(bool captain) {
    final routes = captain ? _captainRoutes : _senderRoutes;
    final index = routes.indexWhere((route) => location.startsWith(route));
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captain = ref.watch(isCaptainProvider);
    final verification = ref.watch(captainVerificationProvider).value;
    final index = _indexFor(captain);
    final accent = captain
        ? FahhColors.goldenYellowElectric
        : FahhColors.goldenYellowExact;
    final labels = captain
        ? const [
            _NavItem(
              'Drive',
              Icons.delivery_dining_outlined,
              Icons.delivery_dining_rounded,
            ),
            _NavItem('Trips', Icons.receipt_long_outlined, Icons.receipt_long),
            _NavItem(
              'Earnings',
              Icons.account_balance_wallet_outlined,
              Icons.account_balance_wallet,
            ),
            _NavItem('Safety', Icons.shield_outlined, Icons.shield),
          ]
        : const [
            _NavItem('Home', Icons.explore_outlined, Icons.explore),
            _NavItem('History', Icons.history_rounded, Icons.history_rounded),
            _NavItem(
              'Wallet',
              Icons.account_balance_wallet_outlined,
              Icons.account_balance_wallet,
            ),
            _NavItem('Safety', Icons.shield_outlined, Icons.shield),
          ];

    void onDestination(int destination) {
      if (captain && verification != null && !verification.isApproved) {
        showFahhSnack(
          context,
          'Verify your Captain documents before driving.',
          error: true,
        );
        context.go('/captain/kyc');
        return;
      }
      context.go(_senderRoutes[destination]);
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onDestination,
        height: 68,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: 0.18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final item in labels)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon, color: accent),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
