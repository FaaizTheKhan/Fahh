import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/pricing_rule.dart';
import '../models/wallet.dart';
import '../utils/errors.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

class WalletSnapshot {
  const WalletSnapshot({
    required this.balance,
    required this.entries,
    required this.codFloat,
    required this.payoutRequests,
  });

  final double balance;
  final List<WalletEntry> entries;
  final CodFloat codFloat;
  final List<PayoutRequest> payoutRequests;

  WalletSnapshot copyWith({
    double? balance,
    List<WalletEntry>? entries,
    CodFloat? codFloat,
    List<PayoutRequest>? payoutRequests,
  }) {
    return WalletSnapshot(
      balance: balance ?? this.balance,
      entries: entries ?? this.entries,
      codFloat: codFloat ?? this.codFloat,
      payoutRequests: payoutRequests ?? this.payoutRequests,
    );
  }
}

/// Unified balance, ledger and COD float for both modes.
final walletProvider =
    AsyncNotifierProvider<WalletController, WalletSnapshot>(
      WalletController.new,
    );

class WalletController extends AsyncNotifier<WalletSnapshot> {
  @override
  Future<WalletSnapshot> build() async {
    final userId = ref.watch(currentUserIdProvider);
    final profile = await ref.watch(profileProvider.future);
    return _load(userId, profile?.trustTier ?? 1);
  }

  Future<WalletSnapshot> _load(String? userId, int trustTier) async {
    if (userId == null) {
      return const WalletSnapshot(
        balance: 0,
        entries: [],
        codFloat: CodFloat(outstanding: 0, limit: 10000, trustTier: 1),
        payoutRequests: [],
      );
    }

    final wallet = ref.read(walletRepositoryProvider);
    final preferences = ref.read(preferencesServiceProvider);
    final balance = await wallet.balance();
    final entries = await wallet.ledger();
    final codFloat = await wallet.codFloat(
      captainId: userId,
      trustTier: trustTier,
    );
    final payouts = await preferences.payoutRequests();
    return WalletSnapshot(
      balance: balance,
      entries: entries,
      codFloat: codFloat,
      payoutRequests: payouts.reversed.toList(growable: false),
    );
  }

  Future<void> refresh() async {
    final userId = ref.read(currentUserIdProvider);
    final profile = await ref.read(profileProvider.future);
    state = await AsyncValue.guard(
      () => _load(userId, profile?.trustTier ?? 1),
    );
  }

  /// The schema has no client-facing withdrawal table or RPC; the request is
  /// queued locally and surfaced to the settlement desk through support. It
  /// never changes the ledger or the displayed balance.
  Future<PayoutRequest> requestPayout({
    required double amount,
    required String destination,
    required String account,
  }) async {
    final snapshot = state.value;
    if (snapshot == null) {
      throw const FahhException('WALLET_NOT_READY', 'Wallet is still loading.');
    }
    if (amount <= 0) {
      throw const FahhException(
        'INVALID_AMOUNT',
        'Enter an amount greater than zero.',
      );
    }
    if (amount > snapshot.balance) {
      throw const FahhException(
        'INSUFFICIENT_BALANCE',
        'Your available balance is lower than that amount.',
      );
    }
    final request = PayoutRequest(
      id: const Uuid().v4(),
      amount: amount,
      destination: destination,
      account: account.trim(),
      createdAt: DateTime.now(),
    );
    await ref.read(preferencesServiceProvider).addPayoutRequest(request);
    state = AsyncData(
      snapshot.copyWith(
        payoutRequests: [request, ...snapshot.payoutRequests],
      ),
    );
    return request;
  }
}

final walletEntriesProvider =
    StreamProvider.autoDispose<List<WalletEntry>>((ref) {
      return ref.watch(walletRepositoryProvider).watchLedger();
    });

final senderPricingRulesProvider =
    FutureProvider.autoDispose<List<PricingRule>>((ref) {
      return ref.watch(parcelRepositoryProvider).fetchPricingRules();
    });

/// Ledger currency direction helper used by both wallet and receipts.
String walletEntryLabel(WalletEntry entry) => entry.entryType.label;

double signedWalletAmount(WalletEntry entry) =>
    entry.entryType.isCredit ? entry.amount.abs() : -entry.amount.abs();

bool isCredit(WalletEntry entry) => entry.entryType.isCredit;

enum WithdrawalDestination {
  jazzCash('JazzCash'),
  easyPaisa('EasyPaisa'),
  bankTransfer('Bank Transfer');

  const WithdrawalDestination(this.label);
  final String label;
}
