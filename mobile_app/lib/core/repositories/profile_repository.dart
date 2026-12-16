import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import '../models/kyc.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  ProfileRepository(this._client);
  final SupabaseClient _client;

  /// `auth.users` → `public.users` is synced by the trigger in 001. On a brand
  /// new sign-in the row can land a beat later, so retry briefly.
  Future<UserProfile> fetchRequired(String userId) async {
    Object? lastError;
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final row = await _client
            .from('users')
            .select()
            .eq('id', userId)
            .maybeSingle();
        if (row != null) return UserProfile.fromMap(row);
      } on Object catch (error) {
        lastError = error;
      }
      await Future<void>.delayed(Duration(milliseconds: 350 * (attempt + 1)));
    }
    throw Exception(
      lastError == null
          ? 'Your FAHH profile is still being created. Pull to refresh.'
          : lastError.toString(),
    );
  }

  Future<UserProfile?> fetch(String userId) async {
    final row = await _client
        .from('users')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : UserProfile.fromMap(row);
  }

  /// Only the granted columns (phone/email/full_name/avatar_url/active_mode)
  /// are written. `kyc_status` is trigger-protected and back-office owned.
  Future<void> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    String? email,
    AppMode? activeMode,
  }) async {
    final patch = <String, dynamic>{
      'full_name': fullName.trim(),
      'active_mode': (activeMode ?? AppMode.sender).dbValue,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (email != null && email.trim().isNotEmpty)
        'email': email.trim().toLowerCase(),
    };
    await _client.from('users').update(patch).eq('id', userId);
  }

  Future<void> setActiveMode({
    required String userId,
    required AppMode mode,
  }) async {
    await _client
        .from('users')
        .update({'active_mode': mode.dbValue})
        .eq('id', userId);
  }

  Future<KycSubmission?> latestKyc(String userId) async {
    final row = await _client
        .from('captain_kyc')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : KycSubmission.fromMap(row);
  }

  Future<UserProfile?> fetchPublicProfile(String userId) async {
    final row = await _client
        .from('user_public_profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : UserProfile.fromPublicMap(row);
  }

  Future<Map<String, UserProfile>> fetchPublicProfiles(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return const {};
    final rows = await _client
        .from('user_public_profiles')
        .select()
        .inFilter('id', userIds);
    return {
      for (final row in rows)
        row['id'] as String: UserProfile.fromPublicMap(row),
    };
  }
}
