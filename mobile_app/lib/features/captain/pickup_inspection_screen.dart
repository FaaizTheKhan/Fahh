import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/captain_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/otp_keypad.dart';

/// Screen 19 — pickup photo inspection + 4-digit pickup OTP.
class PickupInspectionScreen extends ConsumerStatefulWidget {
  const PickupInspectionScreen({super.key, required this.parcelId});

  final String parcelId;

  @override
  ConsumerState<PickupInspectionScreen> createState() =>
      _PickupInspectionScreenState();
}

class _PickupInspectionScreenState
    extends ConsumerState<PickupInspectionScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _photo;
  bool _busy = false;
  bool _submitting = false;
  String? _error;
  String? _otpError;

  Future<void> _capture() async {
    setState(() => _busy = true);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (file == null) return;
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _photo = file);
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify(String otp) async {
    setState(() {
      _submitting = true;
      _otpError = null;
    });
    try {
      await ref
          .read(tripRepositoryProvider)
          .verifyPickupOtp(parcelId: widget.parcelId, otp: otp);
      await ref.read(activeCaptainTripProvider.notifier).refresh();
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      showFahhSnack(context, 'Pickup verified. Head to the drop-off.');
      context.go('/captain/trip');
    } on Object catch (error) {
      HapticFeedback.heavyImpact();
      if (mounted) setState(() => _otpError = humanizeError(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tripAsync = ref.watch(activeCaptainTripProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => context.go('/captain/trip'),
        ),
        title: const Text('Pickup verification'),
      ),
      body: tripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(humanizeError(error), textAlign: TextAlign.center),
          ),
        ),
        data: (trip) {
          final parcel = trip?.parcel;
          if (parcel == null || parcel.id != widget.parcelId) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('This parcel is not your active trip.'),
                    const SizedBox(height: 12),
                    FahhPrimaryButton(
                      label: 'Back to active trip',
                      onPressed: () => context.go('/captain/trip'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (parcel.status == ParcelStatus.pickedUp) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      size: 56,
                      color: FahhColors.successDark,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pickup already verified',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FahhPrimaryButton(
                      label: 'Go to delivery confirmation',
                      onPressed: () => context.go(
                        '/captain/trip/${widget.parcelId}/delivery',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final hasPhoto = _photo != null && File(_photo!.path).existsSync();
          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                FahhCard(
                  color: FahhColors.stealthSurface,
                  borderColor: FahhColors.stealthBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${parcel.pickupLabel} → ${parcel.dropoffLabel}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${parcel.itemLabel} • ${parcel.recipientName} • '
                        '${FahhFormat.pkr(parcel.netRate)} net',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.stealthTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Capture package condition before loading.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: FahhColors.stealthTextSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                AspectRatio(
                  aspectRatio: 1.15,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(FahhRadii.lg),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasPhoto)
                          Image.file(File(_photo!.path), fit: BoxFit.cover)
                        else
                          Container(
                            color: FahhColors.stealthSurface,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 46,
                                  color: FahhColors.goldenYellowElectric,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Photograph the sealed parcel',
                                  style: TextStyle(
                                    color: FahhColors.stealthTextSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Positioned(
                          bottom: 12,
                          right: 12,
                          child: FahhPressable(
                            onTap: _busy ? null : _capture,
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: FahhColors.goldenYellowElectric,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: FahhColors.jetBlack,
                                  width: 2.5,
                                ),
                              ),
                              child: _busy
                                  ? const Padding(
                                      padding: EdgeInsets.all(17),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: FahhColors.jetBlack,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_rounded,
                                      color: FahhColors.jetBlack,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (hasPhoto) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: FahhColors.successDark,
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'Inspection photo captured',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: FahhColors.successDark,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setState(() => _photo = null),
                        child: const Text('Retake'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'This inspection photo stays on your device as your own '
                  'record. If the package looks tampered with, do not accept '
                  'the handoff — contact Safety.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.stealthTextSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                FahhCard(
                  color: FahhColors.stealthSurface,
                  borderColor: FahhColors.goldenYellowElectric,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.password_rounded,
                            size: 18,
                            color: FahhColors.goldenYellowElectric,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Enter 4-digit pickup OTP',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OtpKeypad(
                        onSubmit: _verify,
                        submitting: _submitting,
                        submitLabel: 'Confirm pickup',
                        helper:
                            'Ask the Sender for the 4 digits shown in their '
                            'FAHH app. Never guess.',
                        errorText: _otpError,
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: FahhColors.dangerDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
