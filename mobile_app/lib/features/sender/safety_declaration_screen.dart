import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/enums.dart';
import '../../core/providers/parcel_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 07 — safety declaration (step 3 of 4).
class SafetyDeclarationScreen extends ConsumerStatefulWidget {
  const SafetyDeclarationScreen({super.key});

  @override
  ConsumerState<SafetyDeclarationScreen> createState() =>
      _SafetyDeclarationScreenState();
}

class _SafetyDeclarationScreenState
    extends ConsumerState<SafetyDeclarationScreen> {
  final Set<int> _checked = {};

  List<String> _declarations(bool food) => [
    'The item is sealed and uses tamper-evident packaging.',
    'No prohibited, hazardous or illegal items are inside.',
    'The recipient is reachable and their details are accurate.',
    if (food) 'Food is packed spill-proof with utensils where needed.',
  ];

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(parcelDraftProvider);
    final theme = Theme.of(context);
    final declarations = _declarations(
      draft.deliveryType == DeliveryType.foodExpress,
    );
    final allChecked = _checked.length == declarations.length;
    return FahhStepScaffold(
      title: 'Safety declaration',
      subtitle:
          'Every FAHH parcel passes a safety checkpoint. Check each statement '
          'truthfully before we search for a Captain.',
      bottom: FahhPrimaryButton(
        label: 'I declare & continue',
        icon: Icons.verified_user_outlined,
        onPressed: allChecked
            ? () {
                HapticFeedback.mediumImpact();
                ref
                    .read(parcelDraftProvider.notifier)
                    .update((d) => d.copyWith(safetyAccepted: true));
                context.push('/create/fare');
              }
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FahhStepIndicator(
            current: 2,
            labels: const ['Details', 'Seal', 'Declare', 'Fare'],
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < declarations.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FahhCard(
                padding: const EdgeInsets.all(12),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (!_checked.add(index)) _checked.remove(index);
                  });
                },
                borderColor: _checked.contains(index)
                    ? FahhColors.goldenYellowExact
                    : FahhColors.daylightBorder,
                color: _checked.contains(index)
                    ? FahhColors.goldenYellowTintLight
                    : FahhColors.daylightSurface,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: FahhMotion.tapFeedback,
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _checked.contains(index)
                            ? FahhColors.goldenYellowExact
                            : FahhColors.daylightSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _checked.contains(index)
                              ? FahhColors.goldenYellowPressed
                              : FahhColors.daylightBorder,
                        ),
                      ),
                      child: _checked.contains(index)
                          ? const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: FahhColors.jetBlack,
                            )
                          : null,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        declarations[index],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: FahhColors.mutedSlate,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => _showPolicy(context),
            icon: const Icon(Icons.policy_outlined, size: 17),
            label: const Text('View FAHH safety policy'),
            style: TextButton.styleFrom(
              foregroundColor: FahhColors.infoLight,
              padding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 12),
          FahhHighlightCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: FahhColors.goldenYellowRich,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'False declarations can suspend your account. Captains may '
                    'refuse any parcel that does not match its description.',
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
    );
  }

  void _showPolicy(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                'FAHH safety policy',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Prohibited items include weapons, explosives, narcotics, '
                'counterfeit goods, live animals without approval, cash over the '
                'declared limit, and anything illegal in Pakistan.\n\n'
                'Every parcel must be sealed before handoff. The pre-seal photo '
                'is the tamper baseline. Captains verify package condition at '
                'pickup and capture proof at delivery.\n\n'
                'SOS and live-trip sharing are available from the Safety Center. '
                'FAHH may share trip data with emergency services or law '
                'enforcement when there is an immediate safety risk.',
                style: TextStyle(height: 1.5, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FahhPrimaryButton(
                label: 'Understood',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
