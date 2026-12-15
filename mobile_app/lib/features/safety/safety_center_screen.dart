import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/providers/safety_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/validators.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 23 — shared Safety Center: SOS, live share, contacts and support.
class SafetyCenterScreen extends ConsumerStatefulWidget {
  const SafetyCenterScreen({super.key});

  @override
  ConsumerState<SafetyCenterScreen> createState() => _SafetyCenterScreenState();
}

class _SafetyCenterScreenState extends ConsumerState<SafetyCenterScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold;
  bool _sosTriggered = false;

  @override
  void initState() {
    super.initState();
    _hold = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _triggerSos();
      });
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  Future<void> _triggerSos() async {
    if (_sosTriggered) return;
    setState(() => _sosTriggered = true);
    HapticFeedback.heavyImpact();
    final profile = ref.read(profileProvider).value;
    final location = ref.read(locationServiceProvider);
    try {
      final point = await location.currentPoint();
      final message = ExternalActions.sosMessage(
        userName: profile?.displayName ?? 'A FAHH user',
        point: point,
      );
      await Clipboard.setData(ClipboardData(text: message));
      await ExternalActions.call(AppConfig.emergencyNumber);
      if (!mounted) return;
      await _showSosSheet(message);
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, humanizeError(error), error: true);
    } finally {
      _hold.reset();
      if (mounted) setState(() => _sosTriggered = false);
    }
  }

  Future<void> _showSosSheet(String message) async {
    final contacts = ref.read(emergencyContactsProvider).value ?? const [];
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
                'SOS started',
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: FahhColors.dangerLight,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your live location is copied and ready to share. Rescue 1122 '
                'was dialled. Send the alert to your emergency contacts now.',
                style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              if (contacts.isEmpty)
                FahhHighlightCard(
                  child: Text(
                    'No emergency contacts saved yet. Add one below so future '
                    'SOS messages have a destination.',
                    style: Theme.of(sheetContext).textTheme.bodySmall,
                  ),
                )
              else
                for (final contact in contacts)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.sms_outlined),
                    title: Text(contact.name),
                    subtitle: Text(contact.phone),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await ExternalActions.sms(
                        contact.phone,
                        body: message,
                      );
                    },
                  ),
              const SizedBox(height: 8),
              FahhPrimaryButton(
                label: 'Share SOS on WhatsApp',
                icon: Icons.share_outlined,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  ExternalActions.whatsapp(message: message);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleLiveShare(bool enabled) async {
    try {
      if (enabled) {
        final point = await ref
            .read(locationServiceProvider)
            .currentPoint();
        final profile = ref.read(profileProvider).value;
        await ref.read(liveTripShareProvider.notifier).setEnabled(true);
        final link = ExternalActions.liveTripLink(
          point,
          reference: profile?.displayName,
        );
        if (!mounted) return;
        await ExternalActions.shareText(
          'Follow my live FAHH trip: $link',
          subject: 'FAHH live trip',
        );
      } else {
        await ref.read(liveTripShareProvider.notifier).setEnabled(false);
      }
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, humanizeError(error), error: true);
    }
  }

  Future<void> _addContact() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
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
                'Add emergency contact',
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: '+923001234567',
                  prefixIcon: Icon(Icons.phone_iphone_rounded),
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
                label: 'Save contact',
                icon: Icons.person_add_alt_1_rounded,
                onPressed: () async {
                  final nameError = Validators.name(nameController.text);
                  if (nameError != null) {
                    setSheetState(() => error = nameError);
                    return;
                  }
                  final phoneError = Validators.phoneNational(
                    phoneController.text,
                  );
                  if (phoneError != null) {
                    setSheetState(() => error = phoneError);
                    return;
                  }
                  await ref
                      .read(emergencyContactsProvider.notifier)
                      .add(nameController.text, phoneController.text);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
    nameController.dispose();
    phoneController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(emergencyContactsProvider).value ?? const [];
    final share = ref.watch(liveTripShareProvider).value ?? false;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const FahhBrandAppBar(showModeToggle: false, showWallet: false),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text(
              'Safety Center',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'One hold for emergencies, one link for your family, one tap to '
              'FAHH support.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: FahhColors.mutedSlate,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _SosButton(
              controller: _hold,
              onStart: () {
                HapticFeedback.mediumImpact();
                _hold.forward();
              },
              onCancel: () => _hold.reverse(from: _hold.value),
            ),
            const SizedBox(height: 18),
            FahhCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const FahhIconBadge(icon: Icons.share_location_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Share live trip',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Send a live OpenStreetMap link to a trusted '
                              'contact.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: FahhColors.mutedSlate,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: share,
                        activeThumbColor: FahhColors.goldenYellowExact,
                        onChanged: _toggleLiveShare,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Location links are generated on demand and never stored on '
                    'FAHH servers.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: FahhColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FahhSectionHeader(
              title: 'Emergency contacts',
              actionLabel: 'Add',
              action: _addContact,
            ),
            if (contacts.isEmpty)
              FahhCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.contact_phone_outlined,
                      color: FahhColors.goldenYellowRich,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Add someone you trust. They will receive your SOS '
                        'location if you ever need help.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.mutedSlate,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final contact in contacts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FahhCard(
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: FahhColors.goldenYellowTintLight,
                          child: Text(
                            contact.name.isEmpty
                                ? 'F'
                                : contact.name[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: FahhColors.jetBlack,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      contact.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  if (contact.isPrimary) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: FahhColors.goldenYellowTintLight,
                                        borderRadius: BorderRadius.circular(
                                          FahhRadii.pill,
                                        ),
                                      ),
                                      child: const Text(
                                        'PRIMARY',
                                        style: TextStyle(
                                          fontSize: 8,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                contact.phone,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: FahhColors.mutedSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Make primary',
                          onPressed: contact.isPrimary
                              ? null
                              : () => ref
                                    .read(emergencyContactsProvider.notifier)
                                    .setPrimary(contact.id),
                          icon: Icon(
                            contact.isPrimary
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 19,
                            color: FahhColors.goldenYellowRich,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          onPressed: () => ref
                              .read(emergencyContactsProvider.notifier)
                              .remove(contact.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: FahhColors.dangerLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 18),
            const FahhSectionHeader(title: 'Safety tips'),
            SizedBox(
              height: 124,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: const [
                  _TipCard(
                    icon: Icons.password_rounded,
                    title: 'Verify OTP before handoff',
                    body: 'Never hand over a parcel without the 4-digit code.',
                  ),
                  _TipCard(
                    icon: Icons.photo_camera_outlined,
                    title: 'Check photo proof',
                    body: 'Pre-seal and POD photos protect both sides.',
                  ),
                  _TipCard(
                    icon: Icons.family_restroom_rounded,
                    title: 'Share trip with family',
                    body: 'Send a live link for late-night deliveries.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FahhPrimaryButton(
              label: 'Chat with FAHH Safety',
              icon: Icons.chat_outlined,
              onPressed: () => ExternalActions.whatsapp(
                message: 'Hi FAHH Safety, I need help with a delivery.',
              ),
            ),
            const SizedBox(height: 8),
            FahhSecondaryButton(
              label: 'Call FAHH Safety',
              icon: Icons.call_outlined,
              onPressed: () =>
                  ExternalActions.call('+${AppConfig.supportWhatsApp}'),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => context.go('/app/home'),
                child: const Text(
                  'Back to home',
                  style: TextStyle(color: FahhColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SosButton extends StatelessWidget {
  const _SosButton({
    required this.controller,
    required this.onStart,
    required this.onCancel,
  });

  final AnimationController controller;
  final VoidCallback onStart;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => onStart(),
      onTapUp: (_) => onCancel(),
      onTapCancel: onCancel,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) => Stack(
          alignment: Alignment.center,
          children: [
            if (controller.value > 0)
              SizedBox(
                width: 90 + (controller.value * 18),
                height: 66,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(FahhRadii.md),
                    border: Border.all(
                      color: FahhColors.dangerLight.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                ),
              ),
            child!,
          ],
        ),
        child: Container(
          height: 64,
          width: double.infinity,
          decoration: BoxDecoration(
            color: FahhColors.dangerLight,
            borderRadius: BorderRadius.circular(FahhRadii.md),
            boxShadow: [
              BoxShadow(
                color: FahhColors.dangerLight.withValues(alpha: 0.3),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(FahhRadii.md),
                  child: LinearProgressIndicator(
                    value: controller.value,
                    backgroundColor: Colors.transparent,
                    color: Colors.white.withValues(alpha: 0.28),
                  ),
                ),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sos_rounded, color: Colors.white, size: 26),
                  SizedBox(width: 8),
                  Text(
                    'EMERGENCY SOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 190,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: FahhColors.daylightSurface,
        borderRadius: BorderRadius.circular(FahhRadii.md),
        border: Border.all(color: FahhColors.daylightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FahhIconBadge(icon: icon, size: 32),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
              fontSize: 10,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
