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
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';
import '../../shared/widgets/otp_keypad.dart';

/// Screen 20 — proof-of-delivery photo + delivery OTP, then payout.
class DeliveryConfirmationScreen extends ConsumerStatefulWidget {
  const DeliveryConfirmationScreen({super.key, required this.parcelId});

  final String parcelId;

  @override
  ConsumerState<DeliveryConfirmationScreen> createState() =>
      _DeliveryConfirmationScreenState();
}

class _DeliveryConfirmationScreenState
    extends ConsumerState<DeliveryConfirmationScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _photo;
  bool _busy = false;
  bool _submitting = false;
  String? _error;
  String? _otpError;
  Map<String, dynamic>? _success;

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
    final photo = _photo;
    if (photo == null) {
      setState(() => _otpError = 'Capture the delivery photo first.');
      return;
    }
    setState(() {
      _submitting = true;
      _otpError = null;
      _error = null;
    });
    try {
      final path = await ref
          .read(storageServiceProvider)
          .uploadParcelPhoto(
            parcelId: widget.parcelId,
            file: photo,
            fileName: 'pod.jpg',
          );
      final result = await ref
          .read(tripRepositoryProvider)
          .verifyDeliveryOtp(
            parcelId: widget.parcelId,
            otp: otp,
            podPath: path,
          );
      await ref.read(activeCaptainTripProvider.notifier).refresh();
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _success = result);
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
        title: const Text('Delivery confirmation'),
      ),
      body: _success != null
          ? _SuccessView(payload: _success!)
          : tripAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    humanizeError(error),
                    textAlign: TextAlign.center,
                  ),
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
                if (parcel.status == ParcelStatus.matched) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.lock_clock_outlined,
                            size: 52,
                            color: FahhColors.goldenYellowElectric,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Verify pickup first',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'The delivery code is not accepted until the pickup '
                            'handshake is complete.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: FahhColors.stealthTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FahhPrimaryButton(
                            label: 'Open pickup verification',
                            onPressed: () => context.go(
                              '/captain/trip/${widget.parcelId}/pickup',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final hasPhoto =
                    _photo != null && File(_photo!.path).existsSync();
                return SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      FahhCard(
                        color: FahhColors.stealthSurface,
                        borderColor: FahhColors.stealthBorder,
                        child: Row(
                          children: [
                            const FahhIconBadge(
                              icon: Icons.location_on_outlined,
                              background: FahhColors.stealthSurfaceElevated,
                              foreground: FahhColors.goldenYellowElectric,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    parcel.dropoffLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'For ${parcel.recipientName}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: FahhColors.stealthTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              FahhFormat.pkr(parcel.netRate),
                              style: const TextStyle(
                                fontFamily: FahhTypography.monoFontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: FahhColors.successDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Capture package at drop-off location.',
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
                                Image.file(
                                  File(_photo!.path),
                                  fit: BoxFit.cover,
                                )
                              else
                                Container(
                                  color: FahhColors.stealthSurface,
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 46,
                                        color: FahhColors.goldenYellowElectric,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Proof of delivery photo',
                                        style: TextStyle(
                                          color:
                                              FahhColors.stealthTextSecondary,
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
                              'Proof ready — uploaded when you confirm',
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
                      const SizedBox(height: 12),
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
                                  'Enter 4-digit delivery OTP',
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
                              submitLabel: 'Complete delivery',
                              helper:
                                  'Ask the recipient for the 4 digits in their '
                                  'FAHH app. The code releases your payout.',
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
                      const SizedBox(height: 10),
                      Text(
                        'The photo is stored privately as proof. FAHH releases '
                        'escrow to your wallet only after this step succeeds.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: FahhColors.subtleGrey,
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
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.payload});
  final Map<String, dynamic> payload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final net = _double(payload['net_earnings']);
    final balance = _double(payload['balance'] ?? payload['wallet_balance']);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 72,
              color: FahhColors.successDark,
            ),
            const SizedBox(height: 12),
            Text(
              'Delivered',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              net == null
                  ? 'Your trip is complete.'
                  : '+ ${FahhFormat.pkr(net, decimals: true)} added to your wallet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: FahhColors.successDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (balance != null) ...[
              const SizedBox(height: 6),
              Text(
                'New balance: ${FahhFormat.pkr(balance, decimals: true)}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: FahhColors.stealthTextSecondary,
                ),
              ),
            ],
            const SizedBox(height: 24),
            FahhPrimaryButton(
              label: 'Back to radar',
              icon: Icons.radar_rounded,
              onPressed: () => context.go('/app/home'),
            ),
            const SizedBox(height: 10),
            FahhSecondaryButton(
              label: 'View history',
              icon: Icons.receipt_long_outlined,
              onPressed: () => context.go('/app/history'),
            ),
          ],
        ),
      ),
    );
  }

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
