import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/models/wallet.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 21 — unified FAHH wallet.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _masked = false;

  @override
  Widget build(BuildContext context) {
    final walletAsync = ref.watch(walletProvider);
    final captain = ref.watch(isCaptainProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const FahhBrandAppBar(showModeToggle: false, showWallet: false),
      body: walletAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => FahhErrorState(
          message: humanizeError(error),
          onRetry: () => ref.read(walletProvider.notifier).refresh(),
        ),
        data: (wallet) {
          return RefreshIndicator(
            color: FahhColors.goldenYellowExact,
            onRefresh: () => ref.read(walletProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                _BalanceCard(
                  balance: wallet.balance,
                  masked: _masked,
                  onToggle: () {
                    HapticFeedback.selectionClick();
                    setState(() => _masked = !_masked);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ActionPill(
                        label: 'Add money',
                        icon: Icons.add_rounded,
                        onTap: () => _showTopUpSheet(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionPill(
                        label: 'Send money',
                        icon: Icons.north_east_rounded,
                        onTap: () {
                          showFahhSnack(
                            context,
                            'Use your wallet at checkout: choose “FAHH '
                            'Wallet (Escrow)” when creating a delivery.',
                          );
                          context.go('/app/home');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionPill(
                        label: 'Withdraw',
                        icon: Icons.south_west_rounded,
                        onTap: () => _showWithdrawSheet(context, wallet),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const FahhSectionHeader(title: 'COD float'),
                FahhCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'COD Float Available',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            FahhFormat.pkr(wallet.codFloat.available),
                            style: const TextStyle(
                              fontFamily: FahhTypography.monoFontFamily,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(FahhRadii.pill),
                        child: LinearProgressIndicator(
                          minHeight: 9,
                          value: wallet.codFloat.ratio,
                          backgroundColor: FahhColors.daylightSurfaceSubtle,
                          color: wallet.codFloat.isCritical
                              ? FahhColors.dangerLight
                              : wallet.codFloat.isWarning
                              ? FahhColors.warningLight
                              : FahhColors.successLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            '${FahhFormat.pkr(wallet.codFloat.outstanding)} held',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: FahhColors.mutedSlate,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Limit ${FahhFormat.pkr(wallet.codFloat.limit)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: FahhColors.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        wallet.codFloat.isCritical
                            ? 'Critical: settle cash before accepting another COD '
                                  'parcel.'
                            : wallet.codFloat.isWarning
                            ? 'Heads up: your cash float is getting high.'
                            : 'Healthy. You can accept cash-on-delivery parcels.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: wallet.codFloat.isCritical
                              ? FahhColors.dangerLight
                              : wallet.codFloat.isWarning
                              ? FahhColors.warningLight
                              : FahhColors.successLight,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (wallet.payoutRequests.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const FahhSectionHeader(title: 'Payout requests'),
                  for (final request in wallet.payoutRequests)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FahhCard(
                        padding: const EdgeInsets.all(11),
                        child: Row(
                          children: [
                            const FahhIconBadge(
                              icon: Icons.schedule_rounded,
                              size: 34,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${request.destination} • ${request.account}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Queued ${FahhFormat.relative(request.createdAt)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: FahhColors.mutedSlate,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              FahhFormat.pkr(request.amount, decimals: true),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Text(
                    'Payout requests are queued on this device for the FAHH '
                    'settlement desk. Apply the production payout migration to '
                    'move money server-side.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FahhSectionHeader(
                  title: 'Recent activity',
                  actionLabel: 'History',
                  action: () => context.go('/app/history'),
                ),
                if (wallet.entries.isEmpty)
                  const FahhEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    message:
                        'Deliveries, top-ups and earnings will appear here '
                        'with a running balance.',
                  )
                else
                  for (final entry in wallet.entries.take(40))
                    _LedgerTile(entry: entry),
                const SizedBox(height: 10),
                Text(
                  captain
                      ? 'Captain earnings are credited after each delivery OTP '
                            'is verified. The ledger is append-only.'
                      : 'Escrow spend is held safely and released only when the '
                            'delivery OTP is verified.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showWithdrawSheet(
    BuildContext context,
    WalletSnapshot wallet,
  ) async {
    final amountController = TextEditingController();
    final accountController = TextEditingController();
    var destination = WithdrawalDestination.jazzCash;
    var busy = false;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Withdraw earnings',
                style: Theme.of(sheetContext).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Available ${FahhFormat.pkr(wallet.balance, decimals: true)}',
                style: Theme.of(sheetContext).textTheme.bodySmall
                    ?.copyWith(color: FahhColors.mutedSlate),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in WithdrawalDestination.values)
                    ChoiceChip(
                      label: Text(option.label),
                      selected: destination == option,
                      onSelected: (_) =>
                          setSheetState(() => destination = option),
                      selectedColor: FahhColors.goldenYellowExact,
                      labelStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: FahhColors.jetBlack,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: accountController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Account / IBAN',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: 'PKR ',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: const TextStyle(
                    color: FahhColors.dangerLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FahhPrimaryButton(
                label: 'Request payout',
                icon: Icons.south_west_rounded,
                loading: busy,
                onPressed: () async {
                  final amount = double.tryParse(
                    amountController.text.replaceAll(',', ''),
                  );
                  if (accountController.text.trim().length < 6) {
                    setSheetState(
                      () => error = 'Enter the destination account details.',
                    );
                    return;
                  }
                  setSheetState(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    await ref
                        .read(walletProvider.notifier)
                        .requestPayout(
                          amount: amount ?? 0,
                          destination: destination.label,
                          account: accountController.text,
                        );
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    showFahhSnack(
                      context,
                      'Payout requested. The settlement desk will confirm by '
                      'SMS/WhatsApp.',
                    );
                  } on Object catch (failure) {
                    setSheetState(() => error = humanizeError(failure));
                  } finally {
                    setSheetState(() => busy = false);
                  }
                },
              ),
              const SizedBox(height: 8),
              Text(
                'FAHH queues payout requests for manual settlement because no '
                'client withdrawal RPC exists yet. Your balance is unchanged '
                'until the desk confirms.',
                textAlign: TextAlign.center,
                style: Theme.of(sheetContext).textTheme.bodySmall
                    ?.copyWith(color: FahhColors.textMuted, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
    amountController.dispose();
    accountController.dispose();
  }

  Future<void> _showTopUpSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add money',
                style: Theme.of(sheetContext).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'FAHH top-ups are confirmed by the payments desk so the wallet '
                'ledger stays server-authoritative. The client never mints '
                'balance.',
                style: Theme.of(sheetContext).textTheme.bodyMedium
                    ?.copyWith(color: FahhColors.mutedSlate, height: 1.45),
              ),
              const SizedBox(height: 14),
              FahhHighlightCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: FahhColors.goldenYellowRich,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Send a top-up request on WhatsApp and attach your '
                        'payment screenshot.',
                        style: Theme.of(sheetContext).textTheme.bodySmall
                            ?.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FahhPrimaryButton(
                label: 'Message FAHH support',
                icon: Icons.chat_outlined,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  ExternalActions.whatsapp(
                    message: 'Hi FAHH, I would like to top up my wallet.',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.masked,
    required this.onToggle,
  });

  final double balance;
  final bool masked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhDarkUi;
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: captain
                ? const [
                    FahhColors.stealthSurfaceElevated,
                    FahhColors.stealthSurface,
                  ]
                : const [
                    FahhColors.goldenYellowTintLight,
                    FahhColors.daylightSurface,
                  ],
          ),
          borderRadius: BorderRadius.circular(FahhRadii.xl),
          border: Border.all(
            color: captain
                ? FahhColors.stealthBorder
                : FahhColors.goldenYellowExact,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'FAHH Wallet',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
                const Spacer(),
                Icon(
                  masked
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: FahhColors.mutedSlate,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  masked
                      ? 'PKR ••••••'
                      : FahhFormat.pkr(balance, decimals: true),
                  style: const TextStyle(
                    fontFamily: FahhTypography.monoFontFamily,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Tap balance to ${masked ? 'show' : 'hide'} · one wallet for both modes',
              style: theme.textTheme.bodySmall?.copyWith(
                color: FahhColors.mutedSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FahhCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, size: 20, color: FahhColors.goldenYellowRich),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _LedgerTile extends StatelessWidget {
  const _LedgerTile({required this.entry});
  final WalletEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final credit = entry.entryType.isCredit;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FahhCard(
        padding: const EdgeInsets.all(11),
        child: Row(
          children: [
            FahhIconBadge(
              icon: switch (entry.entryType) {
                WalletEntryType.topUp => Icons.add_card_rounded,
                WalletEntryType.escrowHold => Icons.lock_outline_rounded,
                WalletEntryType.captainEarning => Icons.trending_up_rounded,
                WalletEntryType.platformFee => Icons.receipt_long_outlined,
                WalletEntryType.codCollected => Icons.payments_outlined,
                WalletEntryType.codSettled => Icons.price_check_rounded,
                WalletEntryType.withdrawal => Icons.south_west_rounded,
                WalletEntryType.senderSpend => Icons.shopping_bag_outlined,
              },
              size: 36,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.entryType.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    FahhFormat.dateTime(entry.createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.mutedSlate,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${credit ? '+' : '−'} ${FahhFormat.amountOnly(entry.amount.abs())}',
                  style: TextStyle(
                    fontFamily: FahhTypography.monoFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: credit
                        ? FahhColors.successLight
                        : theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Bal ${FahhFormat.amountOnly(entry.balanceAfter)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 9,
                    color: FahhColors.subtleGrey,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
