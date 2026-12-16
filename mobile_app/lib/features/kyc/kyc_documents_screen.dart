import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/providers/kyc_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 13 — CNIC front/back and licence upload.
class KycDocumentsScreen extends ConsumerStatefulWidget {
  const KycDocumentsScreen({super.key});

  @override
  ConsumerState<KycDocumentsScreen> createState() => _KycDocumentsScreenState();
}

class _KycDocumentsScreenState extends ConsumerState<KycDocumentsScreen> {
  final ImagePicker _picker = ImagePicker();
  final _cnicController = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _cnicController.text = ref.read(kycDraftProvider).cnicNumber;
  }

  @override
  void dispose() {
    _cnicController.dispose();
    super.dispose();
  }

  Future<void> _pick({
    required bool front,
    required bool back,
    required bool license,
  }) async {
    setState(() => _busy = true);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 2000,
      );
      if (file == null) return;
      if (!mounted) return;
      HapticFeedback.lightImpact();
      ref
          .read(kycDraftProvider.notifier)
          .update(
            (draft) => draft.copyWith(
              cnicFront: front ? file : null,
              cnicBack: back ? file : null,
              license: license ? file : null,
            ),
          );
      setState(() {});
    } on Object catch (error) {
      if (mounted) showFahhSnack(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    ref
        .read(kycDraftProvider.notifier)
        .update(
          (draft) => draft.copyWith(cnicNumber: _cnicController.text.trim()),
        );
    HapticFeedback.mediumImpact();
    context.push('/captain/kyc/selfie');
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(kycDraftProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/captain/kyc/transport'),
        ),
        title: const Text('Documents'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const FahhStepIndicator(
              current: 1,
              labels: ['Transport', 'Documents', 'Selfie', 'Review'],
            ),
            const SizedBox(height: 16),
            Text(
              'Photograph your documents',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Place each document on a flat, well-lit surface. All four corners '
              'and the text must be readable. Files are stored privately.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: FahhColors.mutedSlate,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            _DocumentCard(
              title: 'CNIC Front',
              icon: Icons.badge_outlined,
              file: draft.cnicFront,
              busy: _busy,
              onPick: () => _pick(front: true, back: false, license: false),
            ),
            const SizedBox(height: 10),
            _DocumentCard(
              title: 'CNIC Back',
              icon: Icons.credit_card_outlined,
              file: draft.cnicBack,
              busy: _busy,
              onPick: () => _pick(front: false, back: true, license: false),
            ),
            const SizedBox(height: 10),
            _DocumentCard(
              title: 'Driving Licence',
              icon: Icons.drive_eta_outlined,
              file: draft.license,
              busy: _busy,
              onPick: () => _pick(front: false, back: false, license: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _cnicController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
              ],
              decoration: const InputDecoration(
                labelText: 'CNIC number (optional)',
                hintText: '42101-1234567-8',
                prefixIcon: Icon(Icons.numbers_rounded),
              ),
            ),
            const SizedBox(height: 12),
            FahhCard(
              color: FahhColors.daylightSurfaceSubtle,
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: FahhColors.mutedSlate,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your CNIC and licence are visible only to the FAHH '
                      'verification desk. They are never shown to other users.',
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
            label: draft.hasDocuments
                ? 'Continue to selfie'
                : 'Upload all three documents',
            icon: Icons.arrow_forward_rounded,
            onPressed: draft.hasDocuments ? _next : null,
          ),
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.title,
    required this.icon,
    required this.file,
    required this.busy,
    required this.onPick,
  });

  final String title;
  final IconData icon;
  final XFile? file;
  final bool busy;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasFile = file != null && File(file!.path).existsSync();
    return FahhCard(
      borderColor: hasFile
          ? FahhColors.successLight
          : FahhColors.daylightBorder,
      onTap: busy ? null : onPick,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(FahhRadii.sm),
            child: SizedBox(
              width: 74,
              height: 56,
              child: hasFile
                  ? Image.file(File(file!.path), fit: BoxFit.cover)
                  : Container(
                      color: FahhColors.goldenYellowTintLight,
                      child: Icon(icon, color: FahhColors.jetBlack),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  hasFile ? 'Captured — tap to retake' : 'Tap to photograph',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: hasFile
                        ? FahhColors.successLight
                        : FahhColors.mutedSlate,
                    fontWeight: hasFile ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (hasFile)
            const Icon(
              Icons.check_circle_rounded,
              color: FahhColors.successLight,
            )
          else
            Icon(
              Icons.camera_alt_outlined,
              color: busy
                  ? FahhColors.daylightBorder
                  : FahhColors.goldenYellowRich,
            ),
        ],
      ),
    );
  }
}
