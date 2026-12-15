import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/providers/parcel_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';

/// Screen 06 — mandatory pre-seal photo.
class PreSealCameraScreen extends ConsumerStatefulWidget {
  const PreSealCameraScreen({super.key});

  @override
  ConsumerState<PreSealCameraScreen> createState() =>
      _PreSealCameraScreenState();
}

class _PreSealCameraScreenState extends ConsumerState<PreSealCameraScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _path;
  bool _busy = false;
  String? _error;

  Future<void> _capture(ImageSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null) return;
      if (!mounted) return;
      setState(() => _path = file.path);
      ref
          .read(parcelDraftProvider.notifier)
          .update((draft) => draft.copyWith(localPreviewPath: file.path));
    } on Object catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _usePhoto() {
    if (_path == null) return;
    HapticFeedback.lightImpact();
    context.push('/create/safety');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FahhStepScaffold(
      title: 'Pre-seal capture',
      subtitle:
          'Photograph the item before sealing. This baseline protects both you '
          'and the Captain if anything is disputed.',
      bottom: FahhPrimaryButton(
        label: _path == null ? 'Take a photo to continue' : 'Use this photo',
        icon: _path == null ? Icons.camera_alt_outlined : Icons.check_rounded,
        onPressed: _path == null ? null : _usePhoto,
      ),
      child: Column(
        children: [
          FahhStepIndicator(
            current: 1,
            labels: const ['Details', 'Seal', 'Declare', 'Fare'],
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(FahhRadii.lg),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_path != null && File(_path!).existsSync())
                    Image.file(File(_path!), fit: BoxFit.cover)
                  else
                    Container(
                      color: FahhColors.jetBlack,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 54,
                            color: FahhColors.goldenYellowExact,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Center the sealed item in the frame',
                            style: TextStyle(
                              color: FahhColors.daylightCanvas,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Ensure lighting is even and labels are visible.',
                            style: TextStyle(
                              color: FahhColors.subtleGrey,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _CornerBracketsPainter(
                        color: _path == null
                            ? FahhColors.goldenYellowExact
                            : FahhColors.successDark,
                      ),
                    ),
                  ),
                  if (_path != null)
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
          if (_error != null) ...[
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _capture(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Gallery'),
              ),
              const SizedBox(width: 12),
              FahhPressable(
                onTap: _busy ? null : () => _capture(ImageSource.camera),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: FahhColors.goldenYellowExact,
                    shape: BoxShape.circle,
                    border: Border.all(color: FahhColors.jetBlack, width: 3),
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
                      : const Icon(
                          Icons.camera_alt_rounded,
                          size: 28,
                          color: FahhColors.jetBlack,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: _path == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _path = null);
                      },
                child: const Text('Retake'),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
