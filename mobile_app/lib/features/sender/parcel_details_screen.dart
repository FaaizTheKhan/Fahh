import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' show MapCamera, Marker;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../core/models/enums.dart';
import '../../core/models/parcel_draft.dart';
import '../../core/models/place.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/parcel_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/address_search_field.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/fahh_map.dart';

/// Screen 05 — Item / Parcel details (step 1 of 4).
class ParcelDetailsScreen extends ConsumerStatefulWidget {
  const ParcelDetailsScreen({
    super.key,
    this.initialType = DeliveryType.localParcel,
  });

  final DeliveryType initialType;

  @override
  ConsumerState<ParcelDetailsScreen> createState() =>
      _ParcelDetailsScreenState();
}

class _ParcelDetailsScreenState extends ConsumerState<ParcelDetailsScreen> {
  final _itemController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _valueController = TextEditingController();
  final _instructionsController = TextEditingController();
  String _category = ParcelCategories.parcels;
  String? _error;
  List<LatLng> _routePoints = const [];
  LatLng _mapCenter = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  bool _draggingPin = false;
  bool _routing = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = ref.read(parcelDraftProvider);
      if (current.itemName.isEmpty &&
          current.deliveryType != widget.initialType) {
        ref.read(parcelDraftProvider.notifier).start(widget.initialType);
      } else if (current.itemName.isEmpty) {
        ref.read(parcelDraftProvider.notifier).start(widget.initialType);
      }
      final draft = ref.read(parcelDraftProvider);
      _itemController.text = draft.itemName;
      _recipientNameController.text = draft.recipientName;
      _recipientPhoneController.text = draft.recipientPhone;
      _valueController.text = draft.declaredValue?.toString() ?? '';
      _instructionsController.text = draft.instructions;
      if (mounted) {
        setState(() {
          _category = draft.categoryHint;
          _mapCenter =
              draft.pickupPoint ??
              draft.dropoffPoint ??
              const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
        });
      }
      _refreshRoute();
    });
  }

  /// Fetches the OSRM route between pickup and drop-off and stores distance and
  /// ETA in the parcel draft so the fare step prices the real route.
  Future<void> _refreshRoute() async {
    final draft = ref.read(parcelDraftProvider);
    final pickup = draft.pickupPoint;
    final dropoff = draft.dropoffPoint;
    if (pickup == null || dropoff == null) {
      if (mounted) setState(() => _routePoints = const []);
      return;
    }
    setState(() => _routing = true);
    try {
      final route = await ref.read(osrmServiceProvider).route([
        pickup,
        dropoff,
      ]);
      if (!mounted) return;
      setState(() => _routePoints = route.points);
      ref
          .read(parcelDraftProvider.notifier)
          .update(
            (d) => d.copyWith(
              estimatedDistanceMeters: route.distanceMeters,
              estimatedDurationSeconds: route.durationSeconds,
            ),
          );
    } on Object {
      if (mounted) setState(() => _routePoints = [pickup, dropoff]);
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  Future<PlaceResult> _resolvePoint(LatLng point) async {
    try {
      final place = await ref.read(photonServiceProvider).reverse(point);
      if (place != null) return place;
    } on Object {
      // Fall through to the coordinate label.
    }
    return PlaceResult(
      label: 'Dropped pin',
      lat: point.latitude,
      lng: point.longitude,
    );
  }

  /// Updates a pin's coordinates while it is being dragged.
  void _movePin({required bool pickup, required LatLng point}) {
    ref.read(parcelDraftProvider.notifier).update((d) {
      final existing = pickup ? d.pickup : d.dropoff;
      final place = existing == null
          ? PlaceResult(
              label: 'Dropped pin',
              lat: point.latitude,
              lng: point.longitude,
            )
          : PlaceResult(
              label: existing.label,
              name: existing.name,
              street: existing.street,
              city: existing.city,
              state: existing.state,
              postcode: existing.postcode,
              country: existing.country,
              lat: point.latitude,
              lng: point.longitude,
            );
      return pickup
          ? d.copyWith(
              pickup: place,
              pickupLabel: existing?.shortLabel ?? place.shortLabel,
            )
          : d.copyWith(
              dropoff: place,
              dropoffLabel: existing?.shortLabel ?? place.shortLabel,
            );
    });
    if (_routePoints.isNotEmpty) {
      setState(() => _routePoints = const []);
    }
  }

  /// Reverse-geocodes the dropped pin and recalculates the route.
  Future<void> _finishPinDrag({
    required bool pickup,
    required LatLng point,
  }) async {
    try {
      final place = await _resolvePoint(point);
      if (!mounted) return;
      ref
          .read(parcelDraftProvider.notifier)
          .update(
            (d) => pickup
                ? d.copyWith(pickup: place, pickupLabel: place.shortLabel)
                : d.copyWith(dropoff: place, dropoffLabel: place.shortLabel),
          );
      await _refreshRoute();
    } finally {
      if (mounted) setState(() => _draggingPin = false);
    }
  }

  Future<void> _locateMe() async {
    setState(() => _locating = true);
    try {
      final location = ref.read(locationServiceProvider);
      final permission = await location.ensurePermission();
      if (!permission.granted) {
        if (mounted) {
          showFahhSnack(
            context,
            permission.message ?? 'Location unavailable',
            error: true,
          );
        }
        return;
      }
      final point = await location.currentPoint();
      final draft = ref.read(parcelDraftProvider);
      if (draft.pickupPoint == null || draft.dropoffPoint == null) {
        final isPickup = draft.pickupPoint == null;
        final place = await _resolvePoint(point);
        if (!mounted) return;
        ref
            .read(parcelDraftProvider.notifier)
            .update(
              (d) => isPickup
                  ? d.copyWith(pickup: place, pickupLabel: place.shortLabel)
                  : d.copyWith(dropoff: place, dropoffLabel: place.shortLabel),
            );
        setState(() => _mapCenter = point);
        await _refreshRoute();
      } else {
        setState(() => _mapCenter = point);
      }
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  void dispose() {
    _itemController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    _valueController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    final itemError = _itemController.text.trim().length < 2
        ? 'Tell us what you are sending'
        : null;
    final nameError = Validators.name(_recipientNameController.text);
    final phoneError = Validators.recipientPhone(
      _recipientPhoneController.text,
    );
    final draft = ref.read(parcelDraftProvider);
    final routeError = !draft.hasRoute
        ? 'Choose pickup and drop-off locations'
        : null;
    final error = itemError ?? nameError ?? phoneError ?? routeError;
    if (error != null) {
      HapticFeedback.heavyImpact();
      setState(() => _error = error);
      return;
    }
    final value = double.tryParse(_valueController.text.replaceAll(',', ''));
    ref
        .read(parcelDraftProvider.notifier)
        .update(
          (current) => current.copyWith(
            itemName: _itemController.text.trim(),
            categoryHint: _category,
            recipientName: _recipientNameController.text.trim(),
            recipientPhone: _recipientPhoneController.text.trim(),
            instructions: _instructionsController.text.trim(),
            declaredValue: value,
          ),
        );
    setState(() => _error = null);
    context.push('/create/pre-seal');
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(parcelDraftProvider);
    final theme = Theme.of(context);
    final isFood = draft.deliveryType == DeliveryType.foodExpress;
    final pickupPoint = draft.pickupPoint;
    final dropoffPoint = draft.dropoffPoint;
    final fitPoints = <LatLng>[
      if (pickupPoint != null) pickupPoint,
      if (dropoffPoint != null) dropoffPoint,
    ];
    return FahhStepScaffold(
      title: isFood ? 'Food details' : 'Item details',
      subtitle: isFood
          ? "Tell the kitchen and Captain what to collect. Don't cook, just fahh!"
          : 'Everything the Captain needs for a clean, contact-free handoff.',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: FahhColors.dangerLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          FahhPrimaryButton(
            label: 'Continue to seal',
            icon: Icons.camera_alt_outlined,
            onPressed: _continue,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FahhStepIndicator(
            current: 0,
            labels: const ['Details', 'Seal', 'Declare', 'Fare'],
          ),
          const SizedBox(height: 18),
          Text(
            'What is it?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in ParcelCategories.all)
                ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _category = category);
                  },
                  selectedColor: FahhColors.goldenYellowExact,
                  backgroundColor: FahhColors.daylightSurface,
                  side: BorderSide(
                    color: _category == category
                        ? FahhColors.goldenYellowExact
                        : FahhColors.daylightBorder,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _category == category
                        ? FahhColors.jetBlack
                        : FahhColors.mutedSlate,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _itemController,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'What are you sending?',
              hintText: isFood
                  ? 'Chicken biryani, 2 boxes'
                  : 'Documents envelope, 1 folder',
              prefixIcon: const Icon(Icons.inventory_2_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Quantity',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Stepper(
                value: draft.quantity,
                onChanged: (value) => ref
                    .read(parcelDraftProvider.notifier)
                    .update((d) => d.copyWith(quantity: value)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Weight / size',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final tier in const [
                WeightTiers.small,
                WeightTiers.medium,
                WeightTiers.large,
              ])
                ChoiceChip(
                  label: Text(WeightTiers.label(tier)),
                  selected: draft.weightTier == tier,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(parcelDraftProvider.notifier)
                        .update((d) => d.copyWith(weightTier: tier));
                  },
                  selectedColor: FahhColors.goldenYellowExact,
                  side: BorderSide(
                    color: draft.weightTier == tier
                        ? FahhColors.goldenYellowExact
                        : FahhColors.daylightBorder,
                  ),
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const FahhSectionHeader(title: 'Recipient'),
          TextField(
            controller: _recipientNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Recipient name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _recipientPhoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 +-]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Recipient phone',
              hintText: 'They will not see your number',
              prefixIcon: Icon(Icons.phone_iphone_rounded),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'FAHH masks both numbers until pickup. The Captain calls through a '
            'protected relay.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
            ),
          ),
          const SizedBox(height: 20),
          const FahhSectionHeader(title: 'Route'),
          ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.lg),
            child: SizedBox(
              height: 220,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FahhMapView(
                      center: _mapCenter,
                      zoom: 13.5,
                      padding: 46,
                      fitPoints: !_draggingPin && fitPoints.length >= 2
                          ? fitPoints
                          : const [],
                      markers: [
                        if (pickupPoint != null)
                          Marker(
                            point: pickupPoint,
                            width: 52,
                            height: 52,
                            child: _DraggablePin(
                              point: pickupPoint,
                              pickup: true,
                              onMoveStart: () {
                                if (!_draggingPin) {
                                  setState(() => _draggingPin = true);
                                }
                              },
                              onMoved: (point) =>
                                  _movePin(pickup: true, point: point),
                              onMoveEnd: (point) =>
                                  _finishPinDrag(pickup: true, point: point),
                            ),
                          ),
                        if (dropoffPoint != null)
                          Marker(
                            point: dropoffPoint,
                            width: 52,
                            height: 52,
                            child: _DraggablePin(
                              point: dropoffPoint,
                              pickup: false,
                              onMoveStart: () {
                                if (!_draggingPin) {
                                  setState(() => _draggingPin = true);
                                }
                              },
                              onMoved: (point) =>
                                  _movePin(pickup: false, point: point),
                              onMoveEnd: (point) =>
                                  _finishPinDrag(pickup: false, point: point),
                            ),
                          ),
                      ],
                      polylines: [
                        if (_routePoints.length >= 2)
                          routePolyline(_routePoints)
                        else if (pickupPoint != null && dropoffPoint != null)
                          routePolyline(
                            [pickupPoint, dropoffPoint],
                            color: FahhColors.mutedSlate,
                            width: 3,
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: FahhColors.daylightSurface,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _locating ? null : _locateMe,
                        child: Padding(
                          padding: const EdgeInsets.all(9),
                          child: _locating
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  size: 20,
                                  color: FahhColors.jetBlack,
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (_routing)
                    const Positioned(
                      left: 10,
                      bottom: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: FahhColors.daylightSurface,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(6),
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap to place a pin or drag either pin to adjust. Distances update '
            'automatically for the fare estimate.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
            ),
          ),
          const SizedBox(height: 10),
          AddressSearchField(
            key: ValueKey('pickup-${draft.pickup?.lat}-${draft.pickup?.lng}'),
            label: 'Pickup',
            hint: 'Shop, kitchen or home',
            icon: Icons.storefront_outlined,
            initialValue: draft.pickupText,
            onSelected: (place) {
              ref
                  .read(parcelDraftProvider.notifier)
                  .update(
                    (d) => d.copyWith(
                      pickup: place,
                      pickupLabel: place.shortLabel,
                    ),
                  );
              setState(() {
                _draggingPin = false;
                _mapCenter = place.point;
                _routePoints = const [];
              });
              _refreshRoute();
            },
          ),
          const SizedBox(height: 6),
          AddressSearchField(
            key: ValueKey(
              'dropoff-${draft.dropoff?.lat}-${draft.dropoff?.lng}',
            ),
            label: 'Drop-off',
            hint: 'Where should the Captain deliver?',
            icon: Icons.location_on_outlined,
            initialValue: draft.dropoffText,
            bias: draft.pickupPoint,
            onSelected: (place) {
              ref
                  .read(parcelDraftProvider.notifier)
                  .update(
                    (d) => d.copyWith(
                      dropoff: place,
                      dropoffLabel: place.shortLabel,
                    ),
                  );
              setState(() {
                _draggingPin = false;
                _mapCenter = place.point;
                _routePoints = const [];
              });
              _refreshRoute();
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Declared value (optional)',
              hintText: 'e.g. 2500',
              prefixText: 'PKR ',
              prefixIcon: Icon(Icons.price_change_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Handle with care / Fragile',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Switch(
                value: draft.fragile,
                activeThumbColor: FahhColors.goldenYellowExact,
                onChanged: (value) {
                  HapticFeedback.selectionClick();
                  ref
                      .read(parcelDraftProvider.notifier)
                      .update((d) => d.copyWith(fragile: value));
                },
              ),
            ],
          ),
          TextField(
            controller: _instructionsController,
            maxLines: 3,
            maxLength: 180,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Special instructions',
              hintText: 'Leave at door, call on arrival',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Payment method',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final method in PaymentMethod.values) ...[
                Expanded(
                  child: FahhCard(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(parcelDraftProvider.notifier)
                          .update((d) => d.copyWith(paymentMethod: method));
                    },
                    borderColor: draft.paymentMethod == method
                        ? FahhColors.goldenYellowExact
                        : FahhColors.daylightBorder,
                    borderWidth: draft.paymentMethod == method ? 1.6 : 1,
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        Icon(
                          method == PaymentMethod.escrow
                              ? Icons.account_balance_wallet_outlined
                              : Icons.payments_outlined,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            method == PaymentMethod.escrow ? 'Wallet' : 'COD',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (draft.paymentMethod == method)
                          const Icon(
                            Icons.check_circle,
                            size: 16,
                            color: FahhColors.successLight,
                          ),
                      ],
                    ),
                  ),
                ),
                if (method != PaymentMethod.values.last)
                  const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            draft.paymentMethod == PaymentMethod.escrow
                ? 'The fare is held in escrow when a Captain accepts and released '
                      'on delivery. Top up your wallet before broadcasting.'
                : 'Pay the Captain cash on delivery. Captains have a COD float '
                      'limit for everyone’s safety.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
              height: 1.4,
            ),
          ),
          if (draft.estimatedDistanceMeters > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.straighten_rounded, size: 15),
                const SizedBox(width: 5),
                Text(
                  FahhFormat.amountOnly(0),
                  style: const TextStyle(fontSize: 0),
                ),
                Text(
                  '${(draft.estimatedDistanceMeters / 1000).toStringAsFixed(1)} km • '
                  '${(draft.estimatedDurationSeconds / 60).ceil()} min',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Map pin that can be dragged to reposition pickup or drop-off. Uses the
/// enclosing [MapCamera] to convert pan deltas into coordinates.
class _DraggablePin extends StatefulWidget {
  const _DraggablePin({
    required this.point,
    required this.pickup,
    required this.onMoveStart,
    required this.onMoved,
    required this.onMoveEnd,
  });

  final LatLng point;
  final bool pickup;
  final VoidCallback onMoveStart;
  final ValueChanged<LatLng> onMoved;
  final ValueChanged<LatLng> onMoveEnd;

  @override
  State<_DraggablePin> createState() => _DraggablePinState();
}

class _DraggablePinState extends State<_DraggablePin> {
  late LatLng _current;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _current = widget.point;
  }

  @override
  void didUpdateWidget(covariant _DraggablePin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging) _current = widget.point;
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) {
        _dragging = true;
        widget.onMoveStart();
      },
      onPanUpdate: (details) {
        final anchor = camera.latLngToScreenOffset(_current);
        final next = camera.screenOffsetToLatLng(anchor + details.delta);
        _current = next;
        widget.onMoved(next);
      },
      onPanEnd: (_) {
        _dragging = false;
        widget.onMoveEnd(_current);
      },
      onPanCancel: () {
        _dragging = false;
      },
      child: FahhMapPin(
        icon: widget.pickup
            ? Icons.storefront_outlined
            : Icons.location_on_outlined,
        pickup: widget.pickup,
        size: 42,
        pulse: _dragging,
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FahhRadii.md),
        border: Border.all(color: FahhColors.daylightBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          SizedBox(
            width: 26,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton(
            onPressed: value < 20 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
