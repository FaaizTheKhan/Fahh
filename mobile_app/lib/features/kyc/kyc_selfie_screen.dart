import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/providers/kyc_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 14 — live selfie check, then atomic KYC submission.
class KycSelfieScreen extends ConsumerStatefulWidget {
  const KycSelfieScreen({super.key});

  @override
  ConsumerState<KycSelfieScreen> createState() => _KycSelfieScreenState();
}

class _KycSelfieScreenState extends ConsumerState<KycSelfieScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selfie;
  bool _busy = false;
  bool _submitting = false;
  String? _error;

  Future<void> _capture({bool gallery = false}) async {
    setState(() => _busy = true);
    try {
      final file = await _picker.pickImage(
        source: gallery ? ImageSource.gallery : ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 86,
        maxWidth: 1400,
      );
      if (file == null) return;
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() => _selfie = file);
      ref
          .read(kycDraftProvider.notifier)
          .update((draft) => draft.copyWith(selfie: file));
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final draft = ref.read(kycDraftProvider);
    if (!draft.isReady) {
      setState(
        () => _error =
            'Upload your CNIC, licence and selfie before submitting.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();
    try {
      await ref.read(kycSubmissionProvider.notifier).submit(draft);
      if (!mounted) return;
      ref.read(kycDraftProvider.notifier).reset();
      context.go('/captain/kyc/pending');
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final draft = ref.watch(kycDraftProvider);
    final hasSelfie = _selfie != null && File(_selfie!.path).existsSync();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/captain/kyc/documents'),
        ),
        title: const Text('Live selfie'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const FahhStepIndicator(
              current: 2,
              labels: ['Transport', 'Documents', 'Selfie', 'Review'],
            ),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(FahhRadii.lg),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasSelfie)
                      Image.file(File(_selfie!.path), fit: BoxFit.cover)
                    else
                      Container(
                        color: FahhColors.jetBlack,
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.face_retouching_natural_outlined,
                              size: 64,
                              color: FahhColors.goldenYellowExact,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Look straight and blink once.',
                              style: TextStyle(
                                color: FahhColors.daylightCanvas,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Remove hats, glasses and masks.',
                              style: TextStyle(
                                color: FahhColors.subtleGrey,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    IgnorePointer(
                      child: Center(
                        child: FractionallySizedBox(
                          widthFactor: 0.62,
                          heightFactor: 0.78,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(120),
                              border: Border.all(
                                color: hasSelfie
                                    ? FahhColors.successDark
                                    : FahhColors.goldenYellowExact,
                                width: 2.4,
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
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: FahhColors.dangerLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _capture(gallery: true),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Gallery'),
                ),
                const SizedBox(width: 12),
                FahhPressable(
                  onTap: _busy ? null : _capture,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: FahhColors.goldenYellowExact,
                      shape: BoxShape.circle,
                      border: Border.all(color: FahhColors.jetBlack, width: 3),
                    ),
                    child: _busy
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: FahhColors.jetBlack,
                            ),
                          )
                        : const Icon(
                            Icons.camera_front_rounded,
                            size: 28,
                            color: FahhColors.jetBlack,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: hasSelfie
                      ? () {
                          HapticFeedback.selectionClick();
                          setState(() => _selfie = null);
                        }
                      : null,
                  child: const Text('Retake'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FahhCard(
              color: FahhColors.daylightSurfaceSubtle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Submission checklist',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _CheckRow(label: 'CNIC front', done: draft.cnicFront != null),
                  _CheckRow(label: 'CNIC back', done: draft.cnicBack != null),
                  _CheckRow(
                    label: 'Driving licence',
                    done: draft.license != null,
                  ),
                  _CheckRow(label: 'Live selfie', done: _selfie != null),
                ],
              ),
            ),
            if (!draft.hasDocuments) ...[
              const SizedBox(height: 10),
              Text(
                'Some documents are missing. Go back to upload them before '
                'submitting.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: FahhColors.warningLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FahhPrimaryButton(
              label: 'Submit for verification',
              icon: Icons.verified_user_outlined,
              loading: _submitting,
              onPressed: draft.isReady && !_submitting ? _submit : null,
            ),
            const SizedBox(height: 8),
            Text(
              'Submitting shares these documents only with the FAHH review '
              'desk. You stay in Sender mode until approval.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: FahhColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: done ? FahhColors.successLight : FahhColors.subtleGrey,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: done ? FahhColors.jetBlack : FahhColors.mutedSlate,
              fontWeight: done ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
