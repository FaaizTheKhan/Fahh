import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

class _KycSelfieScreenState extends ConsumerState<KycSelfieScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  bool _busy = false;
  bool _submitting = false;
  bool _cameraInitialized = false;
  bool _initializing = true;
  bool _permissionDenied = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb) return;
    final controller = _cameraController;
    if (controller == null) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Release the camera while backgrounded so other apps can use it.
      setState(() {
        _cameraController = null;
        _cameraInitialized = false;
      });
      controller.dispose();
    } else if (state == AppLifecycleState.resumed && !_cameraInitialized) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    if (kIsWeb) {
      if (mounted) setState(() => _initializing = false);
      return;
    }
    if (mounted) {
      setState(() {
        _initializing = true;
        _error = null;
        _permissionDenied = false;
      });
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _initializing = false;
            _error = 'No camera found on this device.';
          });
        }
        return;
      }
      CameraDescription? selected;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          selected = camera;
          break;
        }
      }
      selected ??= cameras.first;
      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraInitialized = true;
        _initializing = false;
      });
    } on CameraException catch (exception) {
      final code = exception.code.toLowerCase();
      final denied = code.contains('accessdenied') ||
          code.contains('denied') ||
          code.contains('restricted') ||
          code.contains('permission');
      if (mounted) {
        setState(() {
          _initializing = false;
          _permissionDenied = denied;
          _error = denied
              ? 'Camera permission is required for a live selfie.'
              : 'Could not start the camera: '
                    '${exception.description ?? exception.code}';
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = humanizeError(error);
        });
      }
    }
  }

  Future<void> _capture() async {
    final controller = _cameraController;
    if (controller == null || !_cameraInitialized || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final image = await controller.takePicture();
      if (!mounted) return;
      HapticFeedback.lightImpact();
      ref
          .read(kycDraftProvider.notifier)
          .update((draft) => draft.copyWith(selfie: image));
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retake() {
    HapticFeedback.selectionClick();
    ref
        .read(kycDraftProvider.notifier)
        .update((draft) => draft.copyWith(clearSelfie: true));
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    final draft = ref.read(kycDraftProvider);
    if (!draft.isReady) {
      setState(
        () => _error = 'Upload your CNIC, licence and selfie before submitting.',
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
    final hasSelfie = draft.selfie != null;
    final cameraReady = _cameraInitialized && _cameraController != null;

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
                    Container(color: FahhColors.jetBlack),
                    if (hasSelfie && !kIsWeb)
                      Image.file(
                        File(draft.selfie!.path),
                        fit: BoxFit.cover,
                      )
                    else if (cameraReady)
                      ClipOval(
                        child: SizedBox.expand(
                          child: CameraPreview(_cameraController!),
                        ),
                      )
                    else
                      _CameraStatus(
                        initializing: _initializing,
                        permissionDenied: _permissionDenied,
                        error: _error,
                        onRetry: _initializeCamera,
                      ),
                    if (cameraReady && !hasSelfie)
                      IgnorePointer(
                        child: Center(
                          child: FractionallySizedBox(
                            widthFactor: 0.62,
                            heightFactor: 0.78,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(120),
                                border: Border.all(
                                  color: FahhColors.goldenYellowExact,
                                  width: 2.4,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (hasSelfie)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: FahhColors.successDark,
                            borderRadius: BorderRadius.circular(FahhRadii.pill),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 13,
                                color: Colors.white,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Selfie captured',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_error != null && (cameraReady || hasSelfie)) ...[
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
                if (!hasSelfie) ...[
                  FahhPressable(
                    onTap: (_busy || !cameraReady) ? null : _capture,
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: cameraReady
                            ? FahhColors.goldenYellowExact
                            : FahhColors.subtleGrey,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: FahhColors.jetBlack,
                          width: 3,
                        ),
                      ),
                      child: _busy
                          ? const Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: FahhColors.jetBlack,
                              ),
                            )
                          : Icon(
                              Icons.camera_front_rounded,
                              size: 28,
                              color: cameraReady
                                  ? FahhColors.jetBlack
                                  : FahhColors.mutedSlate,
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Capture live selfie',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: FahhColors.mutedSlate,
                    ),
                  ),
                ] else
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _retake,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retake'),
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
                  _CheckRow(
                    label: 'CNIC front',
                    done: draft.cnicFront != null,
                  ),
                  _CheckRow(
                    label: 'CNIC back',
                    done: draft.cnicBack != null,
                  ),
                  _CheckRow(
                    label: 'Driving licence',
                    done: draft.license != null,
                  ),
                  _CheckRow(label: 'Live selfie', done: hasSelfie),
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
              'Look straight and blink once. Remove hats, glasses and masks. '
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

class _CameraStatus extends StatelessWidget {
  const _CameraStatus({
    required this.initializing,
    required this.permissionDenied,
    required this.error,
    required this.onRetry,
  });

  final bool initializing;
  final bool permissionDenied;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (initializing) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          valueColor: AlwaysStoppedAnimation(FahhColors.goldenYellowExact),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              permissionDenied
                  ? Icons.no_photography_outlined
                  : Icons.face_retouching_natural_outlined,
              size: 56,
              color: FahhColors.goldenYellowExact,
            ),
            const SizedBox(height: 12),
            Text(
              error ?? 'Look straight and blink once.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: FahhColors.daylightCanvas,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(permissionDenied ? 'Retry permission' : 'Retry camera'),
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
