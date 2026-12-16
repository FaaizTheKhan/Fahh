import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/providers/history_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/status_chip.dart';

/// Screen 22 — shared order & trip history.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(historyProvider);
    final captain = ref.watch(isCaptainProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const FahhBrandAppBar(showModeToggle: false, showWallet: false),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => FahhErrorState(
          message: humanizeError(error),
          onRetry: () => ref.read(historyProvider.notifier).refresh(),
        ),
        data: (history) {
          final entries = history.entries
              .where((entry) {
                return switch (_filter) {
                  1 => !entry.isEarning,
                  2 => entry.isEarning,
                  3 => entry.isEarning,
                  _ => true,
                };
              })
              .toList(growable: false);

          return RefreshIndicator(
            color: FahhColors.goldenYellowExact,
            onRefresh: () => ref.read(historyProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        captain ? 'Trips & earnings' : 'Your fahhs',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    FahhStatusChip(
                      label: '${history.entries.length} records',
                      tone: FahhStatusTone.neutral,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (index, label) in const [
                        (0, 'All'),
                        (1, 'Deliveries'),
                        (2, 'Pickups'),
                        (3, 'Earnings'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _filter == index,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _filter = index);
                            },
                            selectedColor: captain
                                ? FahhColors.goldenYellowElectric
                                : FahhColors.goldenYellowExact,
                            backgroundColor: captain
                                ? FahhColors.stealthSurface
                                : FahhColors.daylightSurface,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _filter == index
                                  ? FahhColors.jetBlack
                                  : (captain
                                        ? FahhColors.stealthTextSecondary
                                        : FahhColors.mutedSlate),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (entries.isEmpty)
                  FahhEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: captain ? 'No trips yet' : 'No history yet',
                    message: captain
                        ? 'Accept a parcel on your route and completed trips '
                              'will appear here with earnings.'
                        : 'Your deliveries will appear here with receipts and '
                              'status updates.',
                    actionLabel: captain
                        ? 'Set your route'
                        : 'Start your first fahh',
                    onAction: () =>
                        context.go(captain ? '/captain/route' : '/app/home'),
                  )
                else
                  for (final entry in entries) ...[
                    _HistoryTile(
                      entry: entry,
                      onTap: () => _showDetail(context, entry),
                    ),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 8),
                Text(
                  captain
                      ? 'Net earnings subtract the FAHH platform fee. Escrow is '
                            'released after delivery confirmation.'
                      : 'Receipts show the locked fare. Escrow spend is released '
                            'only after your delivery code is verified.',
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

  void _showDetail(BuildContext context, HistoryEntry entry) {
    final parcel = entry.parcel;
    final captain = ref.read(isCaptainProvider);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  FahhIconBadge(
                    icon: entry.isEarning
                        ? Icons.delivery_dining_rounded
                        : Icons.inventory_2_outlined,
                    size: 42,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.title,
                      style: Theme.of(sheetContext).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (parcel != null) FahhStatusChip.parcel(parcel.status),
                ],
              ),
              const SizedBox(height: 14),
              if (parcel != null) ...[
                FahhDetailRow(
                  label: 'Pickup',
                  value: parcel.pickupLabel,
                  icon: Icons.storefront_outlined,
                ),
                FahhDetailRow(
                  label: 'Drop-off',
                  value: parcel.dropoffLabel,
                  icon: Icons.location_on_outlined,
                ),
                FahhDetailRow(
                  label: 'Item',
                  value: parcel.itemLabel,
                  icon: Icons.inventory_2_outlined,
                ),
                FahhDetailRow(
                  label: 'Payment',
                  value: parcel.paymentMethod.label,
                  icon: Icons.payments_outlined,
                ),
                FahhDetailRow(
                  label: 'Fare',
                  value: FahhFormat.pkr(parcel.fareAmount),
                ),
                if (parcel.fareAmount != null)
                  FahhDetailRow(
                    label: entry.isEarning ? 'You earned' : 'Platform fee',
                    value: FahhFormat.pkr(
                      entry.isEarning ? parcel.netRate : parcel.platformFee,
                    ),
                    emphasize: true,
                    valueColor: entry.isEarning
                        ? FahhColors.successLight
                        : null,
                  ),
              ],
              FahhDetailRow(
                label: 'Updated',
                value: FahhFormat.dateTime(entry.createdAt),
                icon: Icons.schedule_rounded,
              ),
              const SizedBox(height: 14),
              if (parcel != null && parcel.status.isActive)
                FahhPrimaryButton(
                  label: 'Track live delivery',
                  icon: Icons.radar_rounded,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push(
                      parcel.status == ParcelStatus.searching
                          ? '/parcel/${parcel.id}/searching'
                          : '/parcel/${parcel.id}/tracking',
                    );
                  },
                ),
              if (parcel != null && !captain)
                FahhSecondaryButton(
                  label: 'Fahh this again',
                  icon: Icons.replay_rounded,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push('/create?type=${parcel.deliveryType.dbValue}');
                  },
                ),
              const SizedBox(height: 8),
              FahhSecondaryButton(
                label: 'Share receipt',
                icon: Icons.share_outlined,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  ExternalActions.shareText(
                    'FAHH receipt\n${entry.title}\n${entry.subtitle}\n'
                    '${FahhFormat.pkr(entry.amount)}\n'
                    'Status: ${parcel?.status.label ?? 'Completed'}',
                    subject: 'FAHH receipt',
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

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, required this.onTap});
  final HistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parcel = entry.parcel;
    return FahhCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          FahhIconBadge(
            icon: entry.isEarning
                ? Icons.delivery_dining_rounded
                : switch (parcel?.deliveryType) {
                    DeliveryType.foodExpress => Icons.ramen_dining_rounded,
                    DeliveryType.intercityEnroute => Icons.train_outlined,
                    _ => Icons.inventory_2_outlined,
                  },
            size: 40,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${FahhFormat.relative(entry.createdAt)} • ${entry.subtitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                FahhFormat.pkr(entry.amount),
                style: TextStyle(
                  fontFamily: FahhTypography.monoFontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: entry.isEarning
                      ? FahhColors.successLight
                      : theme.colorScheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              if (parcel != null) FahhStatusChip.parcel(parcel.status),
            ],
          ),
        ],
      ),
    );
  }
}
