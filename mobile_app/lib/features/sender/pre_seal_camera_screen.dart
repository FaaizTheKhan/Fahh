import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/parcel_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';

/// Screen 06 — mandatory pre-seal photo (step 2 of 4).
class PreSealCameraScreen extends ConsumerStatefulWidget {
  const PreSealCameraScreen({super.key});

  @override
  ConsumerState<PreSealCameraScreen> createState() =>
      _PreSealCameraScreenState();
}

class _PreSealCameraScreenState extends ConsumerState<PreSealCameraScreen>
    with WidgetsBindingObserver {
  String? _path;
  bool _busy = false;
  bool _cameraInitialized = false;
  bool _initializing = true;
  bool _permissionDenied = false;
  String? _error;
  CameraController? _cameraController;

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
        if (camera.lensDirection == CameraLensDirection.back) {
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
              ? 'Camera permission is required to take the pre-seal photo.'
              : 'Could not start the camera: '
                    '${exception.description ?? exception.code}';
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _takePhoto() async {
    final controller = _cameraController;
    if (controller == null || !_cameraInitialized || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();
    try {
      final image = await controller.takePicture();
      if (!mounted) return;
      setState(() => _path = image.path);
      ref
          .read(parcelDraftProvider.notifier)
          .update((draft) => draft.copyWith(localPreviewPath: image.path));
    } on Object catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retake() {
    HapticFeedback.selectionClick();
    setState(() {
      _path = null;
      _error = null;
    });
  }

  void _usePhoto() {
    if (_path == null) return;
    HapticFeedback.lightImpact();
    context.push('/create/safety');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cameraReady = _cameraInitialized && _cameraController != null;
    final hasPhoto = _path != null;

    return FahhStepScaffold(
      title: 'Pre-seal capture',
      subtitle:
          'Photograph the item before sealing. This baseline protects both you '
          'and the Captain if anything is disputed.',
      bottom: FahhPrimaryButton(
        label: hasPhoto ? 'Use photo & continue' : 'Take a photo to continue',
        icon: hasPhoto ? Icons.check_rounded : Icons.camera_alt_outlined,
        onPressed: hasPhoto
            ? _usePhoto
            : (cameraReady && !_busy ? _takePhoto : null),
      ),
      child: Column(
        children: [
          const FahhStepIndicator(
            current: 1,
            labels: ['Details', 'Seal', 'Declare', 'Fare'],
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(FahhRadii.lg),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: FahhColors.jetBlack),
                  if (hasPhoto && !kIsWeb)
                    Image.file(File(_path!), fit: BoxFit.cover)
                  else if (cameraReady)
                    CameraPreview(_cameraController!)
                  else
                    _CameraStatus(
                      initializing: _initializing,
                      permissionDenied: _permissionDenied,
                      error: _error,
                      onRetry: _initializeCamera,
                    ),
                  if (!hasPhoto && cameraReady)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _CornerBracketsPainter(
                          color: FahhColors.goldenYellowExact,
                        ),
                      ),
                    ),
                  if (hasPhoto)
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
                              'Captured',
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
          if (_error != null && (cameraReady || hasPhoto)) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: FahhColors.dangerLight,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (hasPhoto)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : _retake,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retake'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: _usePhoto,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Use photo & continue'),
                ),
              ],
            )
          else
            Column(
              children: [
                FahhPressable(
                  onTap: (_busy || !cameraReady) ? null : _takePhoto,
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
                      boxShadow: FahhShadows.consumerCard,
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
                            Icons.camera_alt_rounded,
                            size: 28,
                            color: cameraReady
                                ? FahhColors.jetBlack
                                : FahhColors.mutedSlate,
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Center the sealed item in the frame',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FahhColors.mutedSlate,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Text(
            'FAHH stores this photo privately. Only you and the Captain assigned '
            'to the parcel can open it.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: FahhColors.mutedSlate,
              height: 1.4,
            ),
          ),
        ],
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
                  : Icons.inventory_2_outlined,
              size: 54,
              color: FahhColors.goldenYellowExact,
            ),
            const SizedBox(height: 12),
            Text(
              error ?? 'Center the sealed item in the frame',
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

class _CornerBracketsPainter extends CustomPainter {
  const _CornerBracketsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const length = 28.0;
    const inset = 14.0;
    final corners = [
      (Offset(inset, inset), const Offset(1, 1)),
      (Offset(size.width - inset, inset), const Offset(-1, 1)),
      (Offset(inset, size.height - inset), const Offset(1, -1)),
      (Offset(size.width - inset, size.height - inset), const Offset(-1, -1)),
    ];
    for (final (origin, direction) in corners) {
      canvas.drawLine(
        origin,
        origin + Offset(direction.dx * length, 0),
        paint,
      );
      canvas.drawLine(
        origin,
        origin + Offset(0, direction.dy * length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CornerBracketsPainter oldDelegate) =>
      oldDelegate.color != color;
}
