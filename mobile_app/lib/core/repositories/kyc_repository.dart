import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import '../models/kyc.dart';

class KycRepository {
  KycRepository(this._client);
  final SupabaseClient _client;

  Future<KycSubmission?> latest(String userId) async {
    final row = await _client
        .from('captain_kyc')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : KycSubmission.fromMap(row);
  }

  /// Insert is the only client mutation permitted on `captain_kyc`. Review
  /// columns are intentionally omitted; the row's presence is the client-side
  /// "pending" signal until the back office flips `users.kyc_status` to APPROVED
  /// (the trigger blocks client writes to that column).
  Future<KycSubmission> submit({
    required String userId,
    required VehicleType vehicleType,
    String? vehiclePlate,
    String? cnicNumber,
    required String cnicFrontUrl,
    required String cnicBackUrl,
    required String licenseUrl,
    required String selfieUrl,
  }) async {
    final row = await _client
        .from('captain_kyc')
        .insert({
          'user_id': userId,
          'vehicle_type': vehicleType.dbValue,
          'vehicle_plate': _clean(vehiclePlate),
          'cnic_number': _clean(cnicNumber),
          'cnic_front_url': cnicFrontUrl,
          'cnic_back_url': cnicBackUrl,
          'license_url': licenseUrl,
          'selfie_url': selfieUrl,
        })
        .select()
        .single();
    return KycSubmission.fromMap(row);
  }

  String? _clean(String? value) {
    final trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
