import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(Supabase.instance.client);
});

class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<void> sendEmailOtp(String email, {bool shouldCreateUser = true}) async {
    await _client.auth.signInWithOtp(
      email: email.trim().toLowerCase(),
      shouldCreateUser: shouldCreateUser,
    );
  }

  /// Re-sends the signup confirmation email when a password sign-in fails
  /// because the address has not been confirmed yet.
  Future<void> resendEmailOtp(String email) async {
    await _client.auth.resend(
      email: email.trim().toLowerCase(),
      type: OtpType.signup,
    );
  }

  Future<void> sendPhoneOtp(String phone) async {
    await _client.auth.signInWithOtp(phone: phone, shouldCreateUser: true);
  }

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    return _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
    OtpType type = OtpType.email,
  }) async {
    return _client.auth.verifyOTP(
      email: email.trim().toLowerCase(),
      token: token.trim(),
      type: type,
    );
  }

  Future<AuthResponse> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    return _client.auth.verifyOTP(
      phone: phone,
      token: token.trim(),
      type: OtpType.sms,
    );
  }

  /// Syncs the signed-in user's profile row (`public.users`, 1:1 with
  /// `auth.users`) with id/email/phone/role (`active_mode`) after auth.
  ///
  /// The database trigger creates the row on signup; retry briefly for the
  /// trigger to land, then fall back to an upsert.
  Future<void> syncProfile({
    String? email,
    String? phone,
    String? role,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final resolvedEmail = (email ?? user.email)?.trim().toLowerCase();
    final resolvedPhone = (phone ?? user.phone)?.trim();
    final payload = <String, dynamic>{
      if (resolvedEmail != null && resolvedEmail.isNotEmpty)
        'email': resolvedEmail,
      if (resolvedPhone != null && resolvedPhone.isNotEmpty)
        'phone': resolvedPhone,
      if (role != null && role.isNotEmpty)
        'active_mode': role.toUpperCase() == 'CAPTAIN' ? 'CAPTAIN' : 'SENDER',
    };
    if (payload.isEmpty) return;
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final rows = await _client
            .from('users')
            .update(payload)
            .eq('id', user.id)
            .select('id');
        if (rows.isNotEmpty) return;
      } on Object catch (error) {
        lastError = error;
      }
      await Future<void>.delayed(Duration(milliseconds: 250 * (attempt + 1)));
    }
    try {
      await _client
          .from('users')
          .upsert({'id': user.id, ...payload}, onConflict: 'id');
    } on Object {
      if (lastError != null) throw lastError;
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> updateUserMetadata(Map<String, dynamic> data) async {
    await _client.auth.updateUser(UserAttributes(data: data));
  }
}
