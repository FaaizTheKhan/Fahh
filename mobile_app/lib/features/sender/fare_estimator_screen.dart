import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/parcel_providers.dart';
import '../../core/providers/wallet_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';

/// Screen 08 — fare estimator + offer slider (step 4 of 4).
class FareEstimatorScreen extends ConsumerStatefulWidget {
  const FareEstimatorScreen({super.key});

  @override
  ConsumerState<FareEstimatorScreen> createState() =>
      _FareEstimatorScreenState();
}

class _FareEstimatorScreenState extends ConsumerState<FareEstimatorScreen> {
  double _offer = 1;
  bool _routing = false;
  bool _broadcasting = false;
  String? _error;
  List<LatLng> _routePoints = const [];

  @override
  void initState() {
    super.initState();
    _offer = ref.read(parcelDraftProvider).offerMultiplier;
    WidgetsBinding.instance.addPostFrameCallback((_) => _recalculate());
  }

  Future<void> _recalculate() async {
    final draft = ref.read(parcelDraftProvider);
    if (!draft.hasRoute) return;
    if (draft.estimatedDistanceMeters > 0 && _routePoints.isNotEmpty) return;
    setState(() => _routing = true);
    try {
      final route = await ref.read(osrmServiceProvider).route([
        draft.pickupPoint!,
        draft.dropoffPoint!,
      ]);
      if (!mounted) return;
      setState(() {
        _routePoints = route.points.length >= 2
            ? route.points
            : [draft.pickupPoint!, draft.dropoffPoint!];
      });
      ref
          .read(parcelDraftProvider.notifier)
          .update(
            (current) => current.copyWith(
              estimatedDistanceMeters: route.distanceMeters,
              estimatedDurationSeconds: route.durationSeconds,
            ),
          );
    } on Object {
      if (mounted) {
        final current = ref.read(parcelDraftProvider);
        if (current.pickupPoint != null && current.dropoffPoint != null) {
          setState(() {
            _routePoints = [current.pickupPoint!, current.dropoffPoint!];
          });
        }
      }
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  Future<void> _broadcast() async {
    final draft = ref.read(parcelDraftProvider);
    final photoPath = draft.localPreviewPath;
    if (photoPath == null) {
      showFahhSnack(
        context,
        'Take the pre-seal photo before broadcasting.',
        error: true,
      );
      context.push('/create/pre-seal');
      return;
    }
    if (!draft.safetyAccepted) {
      showFahhSnack(
        context,
        'Complete the safety declaration first.',
        error: true,
      );
      context.push('/create/safety');
      return;
    }
    setState(() {
      _broadcasting = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();
    try {
      final updated = draft.copyWith(offerMultiplier: _offer);
      final parcelId = await ref
          .read(parcelCreationProvider.notifier)
          .createFromDraft(draft: updated, photo: XFile(photoPath));
      if (!mounted) return;
      ref.read(parcelDraftProvider.notifier).reset();
      context.go('/parcel/$parcelId/searching');
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _broadcasting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(parcelDraftProvider);
    final theme = Theme.of(context);
    final rulesAsync = ref.watch(senderPricingRulesProvider);
    final wallet = ref.watch(walletProvider).value;
    final rule = rulesAsync.value
        ?.where((item) => item.corridorType == draft.deliveryType.corridorType)
        .firstOrNull;

    final distance = draft.estimatedDistanceMeters;
    final baseFare =
        rule?.fareForDetourMeters(distance) ??
        _fallbackFare(draft.deliveryType, distance);
    final offerFare = _round2(baseFare * _offer);
    final platformFee =
        rule?.feeForFare(offerFare) ?? _round2(offerFare * 0.15);
    final captainNet = offerFare - platformFee;
    final escrowShort =
        draft.paymentMethod == PaymentMethod.escrow &&
        wallet != null &&
        wallet.balance < offerFare;

    return FahhStepScaffold(
      title: 'Fare estimate',
      subtitle:
          'Transparent FAHH pricing. The final fare is locked server-side when '
          'a Captain accepts, so nobody can change it mid-trip.',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: FahhColors.dangerLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          FahhPrimaryButton(
            label: 'Broadcast offer',
            icon: Icons.campaign_outlined,
            loading: _broadcasting,
            onPressed: _routing ? null : _broadcast,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FahhStepIndicator(
            current: 3,
            labels: const ['Details', 'Seal', 'Declare', 'Fare'],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.lg),
            child: SizedBox(
              height: 150,
              child: draft.hasRoute
                  ? FahhMapView(
                      center: LatLng(
                        (draft.pickupPoint!.latitude +
                                draft.dropoffPoint!.latitude) /
                            2,
                        (draft.pickupPoint!.longitude +
                                draft.dropoffPoint!.longitude) /
                            2,
                      ),
                      zoom: 12.3,
                      interactive: false,
                      fitPoints: [
                        draft.pickupPoint!,
                        draft.dropoffPoint!,
                        ..._routePoints,
                      ],
                      padding: 30,
                      markers: routeMarkers(
                        pickup: draft.pickupPoint,
                        dropoff: draft.dropoffPoint,
                      ),
                      polylines: [
                        routePolyline(
                          _routePoints.length >= 2
                              ? _routePoints
                              : [draft.pickupPoint!, draft.dropoffPoint!],
                          color: FahhColors.goldenYellowRich,
                        ),
                      ],
                    )
                  : const ColoredBox(color: FahhColors.daylightSurfaceSubtle),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _RouteChip(
                  icon: Icons.storefront_outlined,
                  label: draft.pickupText,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: FahhRiderBadge(size: 26, showNavArrow: false),
              ),
              Expanded(
                child: _RouteChip(
                  icon: Icons.location_on_outlined,
                  label: draft.dropoffText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _routing
                ? 'Calculating the drivable route…'
                : '${GeoMath.distanceLabel(distance)} • '
                      '~${math.max(1, (draft.estimatedDurationSeconds / 60).ceil())} mins',
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          FahhCard(
            child: Column(
              children: [
                FahhDetailRow(
                  label: 'Base fare',
                  value: FahhFormat.pkr(
                    rule?.baseFare ?? _fallbackBase(draft.deliveryType),
                  ),
                ),
                FahhDetailRow(
                  label: 'Distance rate',
                  value:
                      '${FahhFormat.pkr(rule?.perKmRate ?? 40)}/km × '
                      '${math.max(distance, 100) / 1000 < 1 ? 0.1.toStringAsFixed(1) : ((distance / 1000)).toStringAsFixed(1)} km',
                ),
                FahhDetailRow(
                  label: 'Peak demand',
                  value: 'No surge',
                  valueColor: FahhColors.successLight,
                ),
                const Divider(height: 20),
                FahhDetailRow(
                  label: 'FAHH service fee',
                  value: FahhFormat.pkr(platformFee),
                ),
                FahhDetailRow(
                  label: 'Captain earns',
                  value: FahhFormat.pkr(captainNet),
                  emphasize: true,
                  valueColor: FahhColors.successLight,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FahhHighlightCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Your offer',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: FahhColors.daylightSurface,
                        borderRadius: BorderRadius.circular(FahhRadii.pill),
                        border: Border.all(color: FahhColors.goldenYellowRich),
                      ),
                      child: Text(
                        '${(_offer * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  FahhFormat.pkr(offerFare),
                  style: const TextStyle(
                    fontFamily: FahhTypography.monoFontFamily,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: FahhColors.jetBlack,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Slider(
                  value: _offer,
                  min: 0.7,
                  max: 1.3,
                  divisions: 12,
                  activeColor: FahhColors.goldenYellowPressed,
                  inactiveColor: FahhColors.daylightBorder,
                  label: '${(_offer * 100).round()}%',
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    setState(() => _offer = value);
                  },
                ),
                Text(
                  'Offer preview only. FAHH confirms the corridor price at '
                  'acceptance; the Captain sees the same locked amount.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (escrowShort) ...[
            const SizedBox(height: 12),
            FahhCard(
              borderColor: FahhColors.warningLight,
              color: FahhColors.warningSurfaceLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: FahhColors.warningLight,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Escrow balance is low',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: FahhColors.warningLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You have ${FahhFormat.pkr(wallet.balance, decimals: true)}. '
                    'Top up via support or switch this parcel to Cash on Delivery.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.warningLight,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      ref
                          .read(parcelDraftProvider.notifier)
                          .update(
                            (d) => d.copyWith(paymentMethod: PaymentMethod.cod),
                          );
                    },
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: const Text('Switch to Cash on Delivery'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            draft.paymentMethod == PaymentMethod.escrow
                ? 'FAHH holds the fare in escrow on acceptance and releases it '
                      'only after the delivery OTP is verified.'
                : 'The recipient pays the Captain cash on delivery. The platform '
                      'fee is settled from the Captain’s wallet.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  static double _round2(double value) => (value * 100).roundToDouble() / 100;

  static double _fallbackBase(DeliveryType type) => switch (type) {
    DeliveryType.foodExpress => 60,
    DeliveryType.localParcel => 100,
    DeliveryType.intercityEnroute => 350,
  };

  static double _fallbackRate(DeliveryType type) => switch (type) {
    DeliveryType.foodExpress => 25,
    DeliveryType.localParcel => 40,
    DeliveryType.intercityEnroute => 18,
  };

  static double _fallbackFare(DeliveryType type, double meters) {
    final km = math.max(meters, 100) / 1000;
    return _round2(_fallbackBase(type) + _fallbackRate(type) * km);
  }
}

class _RouteChip extends StatelessWidget {
  const _RouteChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: FahhColors.daylightSurfaceSubtle,
        borderRadius: BorderRadius.circular(FahhRadii.md),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: FahhColors.mutedSlate),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label.isEmpty ? 'Not set' : label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: FahhColors.jetBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
