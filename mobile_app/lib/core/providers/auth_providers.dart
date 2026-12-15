import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_client.dart';
import '../models/enums.dart';
import '../models/kyc.dart';
import '../models/user_profile.dart';
import '../utils/errors.dart';
import 'app_providers.dart';

/// Auth state straight from GoTrue; the app treats it as the source of truth
/// for whether a session exists.
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).onAuthStateChange;
});

final sessionProvider = Provider<Session?>((ref) {
  final asyncState = ref.watch(authStateProvider);
  return asyncState.value?.session ??
      FahhSupabase.client.auth.currentSession;
});

final currentUserProvider = Provider<User?>((ref) {
  final session = ref.watch(sessionProvider);
  return session?.user ?? FahhSupabase.client.auth.currentUser;
});

final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider)?.id,
);

/// Loads and mutates the signed-in user's `public.users` profile.
final profileProvider =
    AsyncNotifierProvider<ProfileController, UserProfile?>(
      ProfileController.new,
    );

class ProfileController extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    return ref.watch(profileRepositoryProvider).fetchRequired(userId);
  }

  Future<void> refresh() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      state = const AsyncData(null);
      return;
    }
    state = const AsyncLoading<UserProfile?>();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).fetchRequired(userId),
    );
  }

  Future<void> saveProfile({
    required String fullName,
    String? phone,
    String? email,
  }) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      throw const FahhException('AUTH_REQUIRED', 'Please sign in to continue.');
    }
    await ref
        .read(profileRepositoryProvider)
        .updateProfile(
          userId: userId,
          fullName: fullName,
          phone: phone,
          email: email,
        );
    await refresh();
  }

  /// Switches Sender ⇄ Captain without signing out. Captain mode is gated on an
  /// approved KYC because every Captain write is RLS-checked against the same
  /// `kyc_status`.
  Future<void> switchMode(AppMode target) async {
    final current = state.value;
    final userId = ref.read(currentUserIdProvider);
    if (current == null || userId == null) {
      throw const FahhException('AUTH_REQUIRED', 'Please sign in to continue.');
    }
    if (current.activeMode == target) return;

    if (target == AppMode.captain) {
      final verification = await ref.read(captainVerificationProvider.future);
      if (!verification.isApproved) {
        throw FahhException(
          'KYC_NOT_APPROVED',
          verification.isPending
              ? 'Your Captain verification is still under review.'
              : 'Verify your documents to unlock Captain mode.',
        );
      }
    }

    await ref
        .read(profileRepositoryProvider)
        .setActiveMode(userId: userId, mode: target);
    state = AsyncData(current.copyWith(activeMode: target));
  }
}

enum KycStage { unverified, pending, approved, suspended }

/// Effective Captain standing. `users.kyc_status` is trigger-protected, so a
/// freshly submitted KYC shows PENDING from the submission row even while the
/// profile column still reads UNVERIFIED.
class CaptainVerification {
  const CaptainVerification({
    required this.stage,
    required this.profileStatus,
    this.submission,
  });

  final KycStage stage;
  final KycStatus profileStatus;
  final KycSubmission? submission;

  bool get isApproved => stage == KycStage.approved;
  bool get isPending => stage == KycStage.pending;
  bool get isSuspended => stage == KycStage.suspended;
  bool get isUnverified => stage == KycStage.unverified;
  bool get canStartKyc => stage == KycStage.unverified || stage == KycStage.suspended;

  String get label => switch (stage) {
    KycStage.approved => 'Verified Captain',
    KycStage.pending => 'Verification pending',
    KycStage.suspended => 'Verification suspended',
    KycStage.unverified => 'Not verified',
  };
}

final captainVerificationProvider = FutureProvider<CaptainVerification>((
  ref,
) async {
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) {
    return const CaptainVerification(
      stage: KycStage.unverified,
      profileStatus: KycStatus.unverified,
    );
  }

  KycSubmission? submission;
  try {
    submission = await ref
        .read(kycRepositoryProvider)
        .latest(profile.id);
  } on Object {
    submission = null;
  }

  if (profile.kycStatus == KycStatus.approved) {
    return CaptainVerification(
      stage: KycStage.approved,
      profileStatus: profile.kycStatus,
      submission: submission,
    );
  }
  if (profile.kycStatus == KycStatus.suspended) {
    return CaptainVerification(
      stage: KycStage.suspended,
      profileStatus: profile.kycStatus,
      submission: submission,
    );
  }
  if (submission != null && submission.isRejected) {
    return CaptainVerification(
      stage: KycStage.unverified,
      profileStatus: profile.kycStatus,
      submission: submission,
    );
  }
  if (submission != null) {
    return CaptainVerification(
      stage: KycStage.pending,
      profileStatus: profile.kycStatus,
      submission: submission,
    );
  }
  return CaptainVerification(
    stage: KycStage.unverified,
    profileStatus: profile.kycStatus,
  );
});

/// Currently selected Sender/Captain surface; Sender until the profile loads.
final modeProvider = Provider<AppMode>((ref) {
  final profile = ref.watch(profileProvider).value;
  return profile?.activeMode ?? AppMode.sender;
});

final isCaptainProvider = Provider<bool>(
  (ref) => ref.watch(modeProvider) == AppMode.captain,
);

final isProfileCompleteProvider = Provider<bool>((ref) {
  final profile = ref.watch(profileProvider).value;
  return profile?.isProfileComplete ?? false;
});

final effectiveKycStatusProvider = Provider<KycStatus>((ref) {
  final stage = ref.watch(captainVerificationProvider).value?.stage;
  return switch (stage) {
    KycStage.approved => KycStatus.approved,
    KycStage.pending => KycStatus.pending,
    KycStage.suspended => KycStatus.suspended,
    _ => KycStatus.unverified,
  };
});
