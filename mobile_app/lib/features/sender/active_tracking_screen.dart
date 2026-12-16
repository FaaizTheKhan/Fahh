import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/models/enums.dart';
import '../../core/models/parcel.dart';
import '../../core/models/trip.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/parcel_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';
import '../../shared/widgets/network_photo.dart';
import '../../shared/widgets/status_chip.dart';

/// Handshake codes are only readable by the Sender (`get_parcel_otp`), which is
/// exactly this screen. They are fetched lazily and never persisted.
final _parcelOtpProvider =
    FutureProvider.autoDispose.family<String?, ({String parcelId, String kind})>(
      (ref, key) => ref
          .watch(parcelRepositoryProvider)
          .parcelOtp(parcelId: key.parcelId, kind: key.kind),
    );

/// Screen 10 — Active tracking + dual-OTP handshake + delivery receipt/rating.
class ActiveTrackingScreen extends ConsumerStatefulWidget {
  const ActiveTrackingScreen({super.key, required this.parcelId});

  final String parcelId;

  @override
  ConsumerState<ActiveTrackingScreen> createState() =>
      _ActiveTrackingScreenState();
}

class _ActiveTrackingScreenState extends ConsumerState<ActiveTrackingScreen> {
  bool _pickupRevealed = false;
  bool _deliveryRevealed = false;
  int _stars = 5;
  final Set<String> _tags = {};
  final _noteController = TextEditingController();
  bool _submittingRating = false;
  String? _ratingError;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trackingAsync = ref.watch(parcelTrackingProvider(widget.parcelId));
    final theme = Theme.of(context);

    return trackingAsync.when(
      loading: () => Scaffold(
        appBar: const FahhBrandAppBar(showBack: true, showModeToggle: false),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const FahhBrandAppBar(showBack: true, showModeToggle: false),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              humanizeError(error),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ),
      ),
      data: (tracking) {
        final parcel = tracking.parcel;
        if (parcel.status == ParcelStatus.searching) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go('/parcel/${widget.parcelId}/searching');
          });
        }
        if (parcel.status.isComplete) {
          return _ReceiptView(
            parcel: parcel,
            assignment: tracking.assignment,
            stars: _stars,
            tags: _tags,
            noteController: _noteController,
            submitting: _submittingRating,
            error: _ratingError,
            onStar: (value) {
              HapticFeedback.selectionClick();
              setState(() => _stars = value);
            },
            onTag: (tag) {
              HapticFeedback.selectionClick();
              setState(() {
                if (!_tags.add(tag)) _tags.remove(tag);
              });
            },
            onSubmit: () => _submitRating(parcel),
          );
        }
        return _TrackingView(
          parcel: parcel,
          assignment: tracking.assignment,
          captainName: tracking.captain?.displayName,
          captainRating: tracking.captain?.ratingAvg,
          pickupRevealed: _pickupRevealed,
          deliveryRevealed: _deliveryRevealed,
          onRevealPickup: () {
            HapticFeedback.selectionClick();
            setState(() => _pickupRevealed = !_pickupRevealed);
          },
          onRevealDelivery: () {
            HapticFeedback.selectionClick();
            setState(() => _deliveryRevealed = !_deliveryRevealed);
          },
        );
      },
    );
  }

  Future<void> _submitRating(Parcel parcel) async {
    setState(() {
      _submittingRating = true;
      _ratingError = null;
    });
    try {
      await ref
          .read(preferencesServiceProvider)
          .saveLocalRating(
            parcelId: parcel.id,
            stars: _stars,
            note: _noteController.text.trim(),
          );
      if (!mounted) return;
      showFahhSnack(context, 'Thanks! Your rating keeps FAHH safe.');
      context.go('/app/history');
    } on Object catch (error) {
      if (mounted) setState(() => _ratingError = humanizeError(error));
    } finally {
      if (mounted) setState(() => _submittingRating = false);
    }
  }
}

class _TrackingView extends ConsumerStatefulWidget {
  const _TrackingView({
    required this.parcel,
    required this.assignment,
    required this.captainName,
    required this.captainRating,
    required this.pickupRevealed,
    required this.deliveryRevealed,
    required this.onRevealPickup,
    required this.onRevealDelivery,
  });

  final Parcel parcel;
  final TripAssignment? assignment;
  final String? captainName;
  final double? captainRating;
  final bool pickupRevealed;
  final bool deliveryRevealed;
  final VoidCallback onRevealPickup;
  final VoidCallback onRevealDelivery;

  @override
  ConsumerState<_TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends ConsumerState<_TrackingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _captainAnim;
  LatLng? _fromPoint;
  LatLng? _toPoint;
  LatLng? _animatedPoint;

  @override
  void initState() {
    super.initState();
    _captainAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..addListener(_onAnimTick);
  }

  void _onAnimTick() {
    final from = _fromPoint;
    final to = _toPoint;
    if (from == null || to == null) return;
    final t = Curves.easeOutCubic.transform(_captainAnim.value);
    setState(() {
      _animatedPoint = LatLng(
        from.latitude + (to.latitude - from.latitude) * t,
        from.longitude + (to.longitude - from.longitude) * t,
      );
    });
  }

  void _animateCaptainTo(LatLng point) {
    final current = _animatedPoint;
    if (current == null) {
      _animatedPoint = point;
      _fromPoint = point;
      _toPoint = point;
      return;
    }
    if (current.latitude == point.latitude &&
        current.longitude == point.longitude) {
      return;
    }
    _fromPoint = current;
    _toPoint = point;
    _captainAnim.forward(from: 0);
  }

  @override
  void dispose() {
    _captainAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final captainId = widget.assignment?.captainId;
    final live = captainId == null
        ? null
        : ref.watch(captainLocationProvider(captainId));
    final livePoint = live?.value?.point;
    if (captainId != null) {
      ref.listen(captainLocationProvider(captainId), (previous, next) {
        final point = next.value?.point;
        if (point != null) _animateCaptainTo(point);
      });
    }
    if (_animatedPoint == null && livePoint != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _animatedPoint == null) {
          setState(() => _animateCaptainTo(livePoint));
        }
      });
    }
    final captainPoint = _animatedPoint ?? livePoint;
    final center = captainPoint ?? widget.parcel.pickupGeo;
    final pickupOtp = ref.watch(
      _parcelOtpProvider((
        parcelId: widget.parcel.id,
        kind: 'PICKUP',
      )),
    );
    final deliveryOtp = ref.watch(
      _parcelOtpProvider((
        parcelId: widget.parcel.id,
        kind: 'DELIVERY',
      )),
    );
    final isPickedUp = widget.parcel.status == ParcelStatus.pickedUp;

    return Scaffold(
      appBar: const FahhBrandAppBar(showBack: true, showModeToggle: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.lg),
            child: SizedBox(
              height: 230,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FahhMapView(
                      center: center,
                      zoom: 14.4,
                      interactive: false,
                      markers: [
                        Marker(
                          point: widget.parcel.pickupGeo,
                          width: 46,
                          height: 46,
                          child: const FahhMapPin(
                            icon: Icons.storefront_outlined,
                            size: 34,
                          ),
                        ),
                        Marker(
                          point: widget.parcel.dropoffGeo,
                          width: 46,
                          height: 46,
                          child: const FahhMapPin(
                            icon: Icons.location_on_outlined,
                            pickup: false,
                            size: 34,
                          ),
                        ),
                        if (captainPoint != null)
                          Marker(
                            point: captainPoint,
                            width: 54,
                            height: 54,
                            child: FahhMapPin(
                              icon: Icons.two_wheeler,
                              pickup: false,
                              size: 36,
                              pulse: true,
                              badge: isPickedUp ? 'Drop' : 'Pickup',
                            ),
                          ),
                      ],
                      polylines: [
                        routePolyline(
                          [
                            if (captainPoint != null) captainPoint,
                            isPickedUp
                                ? widget.parcel.dropoffGeo
                                : widget.parcel.pickupGeo,
                          ],
                          color: FahhColors.goldenYellowRich,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: FahhColors.daylightSurface,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: Tooltip(
                        message: 'Navigate in maps',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            final target = isPickedUp
                                ? widget.parcel.dropoffGeo
                                : widget.parcel.pickupGeo;
                            final label = isPickedUp
                                ? widget.parcel.dropoffLabel
                                : widget.parcel.pickupLabel;
                            ExternalActions.navigateTo(target, label: label);
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(9),
                            child: Icon(
                              Icons.navigation_rounded,
                              size: 20,
                              color: FahhColors.jetBlack,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FahhStatusChip.parcel(widget.parcel.status),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: FahhColors.goldenYellowTintLight,
                  borderRadius: BorderRadius.circular(FahhRadii.pill),
                  border: Border.all(color: FahhColors.goldenYellowExact),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: FahhColors.jetBlack,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _etaLabel(captainPoint),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: FahhColors.jetBlack,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FahhCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: FahhColors.goldenYellowExact,
                  child: Text(
                    FahhFormat.initials(widget.captainName),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: FahhColors.jetBlack,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.captainName ?? 'FAHH Captain',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Verified Captain · '
                        '${(widget.captainRating ?? 5).toStringAsFixed(1)} ★'
                        '${live?.isLoading ?? false ? ' · locating…' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.mutedSlate,
                        ),
                      ),
                    ],
                  ),
                ),
                FahhSecondaryButton(
                  label: 'Call',
                  icon: Icons.call_outlined,
                  height: 40,
                  onPressed: () {
                    // The schema intentionally never exposes the Captain's
                    // phone to the Sender; support relays contact.
                    showFahhSnack(
                      context,
                      'FAHH relays calls privately. Contact support to reach '
                      'your Captain.',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FahhCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FahhDetailRow(
                  label: 'Item',
                  value: widget.parcel.itemLabel,
                  icon: Icons.inventory_2_outlined,
                ),
                FahhDetailRow(
                  label: 'Pickup',
                  value: widget.parcel.pickupLabel,
                  icon: Icons.storefront_outlined,
                ),
                FahhDetailRow(
                  label: 'Drop-off',
                  value: widget.parcel.dropoffLabel,
                  icon: Icons.location_on_outlined,
                ),
                FahhDetailRow(
                  label: 'Payment',
                  value: widget.parcel.paymentMethod.label,
                  icon: Icons.payments_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FahhHighlightCard(
            color: FahhColors.jetBlack,
            borderColor: FahhColors.goldenYellowExact,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: FahhColors.goldenYellowExact,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Your handoff codes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: FahhColors.daylightCanvas,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _OtpRow(
                  label: 'Pickup code',
                  helper: isPickedUp ? 'Verified at pickup' : 'Share at pickup only',
                  revealed: widget.pickupRevealed,
                  highlighted: isPickedUp,
                  value: pickupOtp.value,
                  loading: pickupOtp.isLoading,
                  isDark: true,
                  onTap: widget.onRevealPickup,
                ),
                const SizedBox(height: 10),
                _OtpRow(
                  label: 'Delivery code',
                  helper: isPickedUp
                      ? 'Share only when the parcel is in your hand'
                      : 'Locked until the Captain collects the parcel',
                  revealed: widget.deliveryRevealed && isPickedUp,
                  highlighted: false,
                  value: deliveryOtp.value,
                  loading: deliveryOtp.isLoading,
                  isDark: true,
                  onTap: isPickedUp
                      ? widget.onRevealDelivery
                      : () => showFahhSnack(
                          context,
                          'The delivery code unlocks after pickup is verified.',
                        ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Share the pickup code at pickup. Share the delivery code '
                  'only when the parcel is in your hand.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.subtleGrey,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                FahhSecondaryButton(
                  label: 'Copy pickup code',
                  icon: Icons.copy_rounded,
                  height: 44,
                  onPressed: (pickupOtp.value ?? '').isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: pickupOtp.value!),
                          );
                          if (context.mounted) {
                            showFahhSnack(context, 'Pickup code copied.');
                          }
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FahhCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const FahhIconBadge(icon: Icons.receipt_long_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Fare is held safely',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.parcel.paymentMethod == PaymentMethod.escrow
                      ? 'FAHH holds your fare in escrow and releases it to the '
                            'Captain only after the delivery code is verified.'
                      : 'Pay the Captain cash when the parcel arrives. The '
                            'delivery code confirms the handoff either way.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _etaLabel(LatLng? captainPoint) {
    if (captainPoint == null) return 'Locating…';
    final target = widget.parcel.status == ParcelStatus.pickedUp
        ? widget.parcel.dropoffGeo
        : widget.parcel.pickupGeo;
    final meters = GeoMath.haversineMeters(captainPoint, target);
    final minutes = (meters / (24000 / 60)).ceil().clamp(1, 240);
    return '~$minutes min';
  }
}

class _OtpRow extends StatelessWidget {
  const _OtpRow({
    required this.label,
    required this.helper,
    required this.revealed,
    required this.highlighted,
    required this.value,
    required this.loading,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final String helper;
  final bool revealed;
  final bool highlighted;
  final String? value;
  final bool loading;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label ${revealed ? value ?? '' : 'hidden'}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1F2230)
                : FahhColors.daylightSurfaceSubtle,
            borderRadius: BorderRadius.circular(FahhRadii.md),
            border: Border.all(
              color: highlighted
                  ? FahhColors.successDark
                  : (isDark
                        ? FahhColors.goldenYellowExact
                        : FahhColors.daylightBorder),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? FahhColors.stealthTextPrimary
                            : FahhColors.jetBlack,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      helper,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: FahhColors.subtleGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Text(
                  revealed
                      ? ((value ?? '').isEmpty ? '—' : value!)
                      : '••••',
                  style: TextStyle(
                    fontFamily: FahhTypography.monoFontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                    color: highlighted
                        ? FahhColors.successDark
                        : (isDark
                              ? FahhColors.goldenYellowExact
                              : FahhColors.jetBlack),
                  ),
                ),
              const SizedBox(width: 6),
              Icon(
                revealed
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 17,
                color: FahhColors.subtleGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptView extends StatelessWidget {
  const _ReceiptView({
    required this.parcel,
    required this.assignment,
    required this.stars,
    required this.tags,
    required this.noteController,
    required this.submitting,
    required this.error,
    required this.onStar,
    required this.onTag,
    required this.onSubmit,
  });

  final Parcel parcel;
  final TripAssignment? assignment;
  final int stars;
  final Set<String> tags;
  final TextEditingController noteController;
  final bool submitting;
  final String? error;
  final ValueChanged<int> onStar;
  final ValueChanged<String> onTag;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const FahhBrandAppBar(showBack: true, showModeToggle: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          const Center(
            child: Icon(
              Icons.check_circle_rounded,
              size: 62,
              color: FahhColors.successLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Delivery Complete',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Delivered ${FahhFormat.relative(assignment?.deliveredAt)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
            ),
          ),
          const SizedBox(height: 18),
          FahhHighlightCard(
            child: Column(
              children: [
                Text(
                  FahhFormat.pkr(parcel.fareAmount, decimals: true),
                  style: const TextStyle(
                    fontFamily: FahhTypography.monoFontFamily,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: FahhColors.jetBlack,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  parcel.paymentMethod == PaymentMethod.escrow
                      ? 'Paid from your FAHH Wallet'
                      : 'Paid in cash to your Captain',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ParcelPhoto(
                        path: parcel.podPhotoUrl,
                        width: 80,
                        height: 80,
                        borderRadius: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Proof of delivery',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Your Captain captured the parcel at drop-off. '
                            'This photo is stored privately.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: FahhColors.mutedSlate,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'How was your FAHH experience?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 1; index <= 5; index++)
                IconButton(
                  onPressed: () => onStar(index),
                  icon: Icon(
                    index <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 34,
                    color: index <= stars
                        ? FahhColors.goldenYellowExact
                        : FahhColors.daylightBorder,
                  ),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final tag in const ['Fast', 'Friendly', 'Careful'])
                FilterChip(
                  label: Text(tag),
                  selected: tags.contains(tag),
                  onSelected: (_) => onTag(tag),
                  selectedColor: FahhColors.goldenYellowTintLight,
                  checkmarkColor: FahhColors.jetBlack,
                  side: BorderSide(
                    color: tags.contains(tag)
                        ? FahhColors.goldenYellowExact
                        : FahhColors.daylightBorder,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteController,
            maxLines: 3,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Add a note (optional)',
              hintText: 'Great handling, clear updates…',
              alignLabelWithHint: true,
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: FahhColors.dangerLight,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FahhPrimaryButton(
            label: 'Rate & Finish',
            icon: Icons.star_rounded,
            loading: submitting,
            onPressed: onSubmit,
          ),
          const SizedBox(height: 10),
          FahhSecondaryButton(
            label: 'View all history',
            icon: Icons.receipt_long_outlined,
            onPressed: () => context.go('/app/history'),
          ),
        ],
      ),
    );
  }
}
