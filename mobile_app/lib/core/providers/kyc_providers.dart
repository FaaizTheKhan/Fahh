import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/enums.dart';
import '../models/kyc.dart';
import '../utils/errors.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

/// In-memory KYC wizard state. Documents stay local until the selfie step so
/// the user can retake or skip any of them before a single atomic submission.
class KycDraft {
  const KycDraft({
    this.vehicleType = VehicleType.bike,
    this.vehiclePlate = '',
    this.cnicNumber = '',
    this.cnicFront,
    this.cnicBack,
    this.license,
    this.selfie,
  });

  final VehicleType vehicleType;
  final String vehiclePlate;
  final String cnicNumber;
  final XFile? cnicFront;
  final XFile? cnicBack;
  final XFile? license;
  final XFile? selfie;

  bool get hasDocuments =>
      cnicFront != null && cnicBack != null && license != null;
  bool get isReady => hasDocuments && selfie != null;

  KycDraft copyWith({
    VehicleType? vehicleType,
    String? vehiclePlate,
    String? cnicNumber,
    XFile? cnicFront,
    XFile? cnicBack,
    XFile? license,
    XFile? selfie,
    bool clearSelfie = false,
  }) {
    return KycDraft(
      vehicleType: vehicleType ?? this.vehicleType,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      cnicNumber: cnicNumber ?? this.cnicNumber,
      cnicFront: cnicFront ?? this.cnicFront,
      cnicBack: cnicBack ?? this.cnicBack,
      license: license ?? this.license,
      selfie: clearSelfie ? null : (selfie ?? this.selfie),
    );
  }
}

final kycDraftProvider = NotifierProvider<KycDraftController, KycDraft>(
  KycDraftController.new,
);

class KycDraftController extends Notifier<KycDraft> {
  @override
  KycDraft build() => const KycDraft();

  void reset() => state = const KycDraft();

  void update(KycDraft Function(KycDraft draft) change) =>
      state = change(state);
}

/// Uploads the four documents to `fahh-kyc-docs/{auth.uid()}/…` and inserts the
/// single `captain_kyc` submission. Review fields are never written by clients.
final kycSubmissionProvider =
    AsyncNotifierProvider<KycSubmissionController, KycSubmission?>(
      KycSubmissionController.new,
    );

class KycSubmissionController extends AsyncNotifier<KycSubmission?> {
  @override
  Future<KycSubmission?> build() async => null;

  Future<KycSubmission> submit(KycDraft draft) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      throw const FahhException('AUTH_REQUIRED', 'Please sign in first.');
    }
    if (!draft.isReady) {
      throw const FahhException(
        'KYC_INCOMPLETE',
        'Upload your CNIC, licence and a live selfie to continue.',
      );
    }

    state = const AsyncLoading<KycSubmission?>();
    final storage = ref.read(storageServiceProvider);
    try {
      final front = await storage.uploadKycDocument(
        userId: userId,
        file: draft.cnicFront!,
        fileName: 'cnic_front.jpg',
      );
      final back = await storage.uploadKycDocument(
        userId: userId,
        file: draft.cnicBack!,
        fileName: 'cnic_back.jpg',
      );
      final license = await storage.uploadKycDocument(
        userId: userId,
        file: draft.license!,
        fileName: 'license.jpg',
      );
      final selfie = await storage.uploadKycDocument(
        userId: userId,
        file: draft.selfie!,
        fileName: 'selfie.jpg',
      );

      final submission = await ref
          .read(kycRepositoryProvider)
          .submit(
            userId: userId,
            vehicleType: draft.vehicleType,
            vehiclePlate: draft.vehiclePlate,
            cnicNumber: draft.cnicNumber,
            cnicFrontUrl: front,
            cnicBackUrl: back,
            licenseUrl: license,
            selfieUrl: selfie,
          );
      state = AsyncData(submission);
      ref.invalidate(profileProvider);
      return submission;
    } on Object catch (error, stack) {
      state = AsyncError<KycSubmission?>(error, stack);
      throw FahhException('KYC_SUBMIT_FAILED', humanizeError(error));
    }
  }
}
