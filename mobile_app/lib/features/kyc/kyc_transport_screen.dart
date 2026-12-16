import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/providers/kyc_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 12 — transport mode selection.
class KycTransportScreen extends ConsumerStatefulWidget {
  const KycTransportScreen({super.key});

  @override
  ConsumerState<KycTransportScreen> createState() => _KycTransportScreenState();
}

class _KycTransportScreenState extends ConsumerState<KycTransportScreen> {
  late final TextEditingController _plateController;
  VehicleType? _selected;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(kycDraftProvider);
    _plateController = TextEditingController(text: draft.vehiclePlate);
    _selected = draft.vehicleType;
  }

  @override
  void dispose() {
    _plateController.dispose();
    super.dispose();
  }

  void _next() {
    final vehicle = _selected;
    if (vehicle == null) return;
    HapticFeedback.mediumImpact();
    ref
        .read(kycDraftProvider.notifier)
        .update(
          (draft) => draft.copyWith(
            vehicleType: vehicle,
            vehiclePlate: _plateController.text.trim().toUpperCase(),
          ),
        );
    context.push('/captain/kyc/documents');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/captain/kyc'),
        ),
        title: const Text('Your Transport'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const FahhStepIndicator(
              current: 0,
              labels: ['Transport', 'Documents', 'Selfie', 'Review'],
            ),
            const SizedBox(height: 16),
            Text(
              'How will you fahh?',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick the vehicle you will actually use. You can add another '
              'later by contacting support.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: FahhColors.mutedSlate,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.15,
              children: [
                for (final vehicle in VehicleType.values)
                  _VehicleCard(
                    vehicle: vehicle,
                    selected: _selected == vehicle,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selected = vehicle);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _plateController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Vehicle plate (optional)',
                hintText: 'ABC-1234',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Plate details help recipients identify you at pickup. FAHH never '
              'shows your full plate publicly.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: FahhColors.mutedSlate,
              ),
            ),
            const SizedBox(height: 18),
            FahhCard(
              color: FahhColors.daylightSurfaceSubtle,
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: FahhColors.infoLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Commuter transit is for inter-city en-route parcels only. '
                      'Food drops need a bike, car or van.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: FahhColors.mutedSlate,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FahhPrimaryButton(
            label: 'Continue',
            icon: Icons.arrow_forward_rounded,
            onPressed: _selected == null ? null : _next,
          ),
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.selected,
    required this.onTap,
  });

  final VehicleType vehicle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FahhCard(
      onTap: onTap,
      borderColor: selected
          ? FahhColors.goldenYellowExact
          : FahhColors.daylightBorder,
      color: selected
          ? FahhColors.goldenYellowTintLight
          : FahhColors.daylightSurface,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            switch (vehicle) {
              VehicleType.bike => Icons.two_wheeler_rounded,
              VehicleType.car => Icons.directions_car_outlined,
              VehicleType.van => Icons.airport_shuttle_outlined,
              VehicleType.commuterTransit => Icons.train_outlined,
            },
            size: 40,
            color: FahhColors.jetBlack,
          ),
          const SizedBox(height: 8),
          Text(
            vehicle.label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            vehicle.subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
