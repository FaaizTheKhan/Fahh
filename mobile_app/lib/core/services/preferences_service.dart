import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/safety.dart';
import '../models/wallet.dart';

/// Local, non-financial preferences and safety data.
///
/// Nothing here duplicates server-owned state: active mode is mirrored only for
/// instant boot, KYC standing always comes from Supabase, and no wallet balance
/// is ever cached as truth.
class PreferencesService {
  static const _locationRadarKey = 'fahh.pref.location_radar';
  static const _savePaymentKey = 'fahh.pref.save_payment';
  static const _cityKey = 'fahh.pref.city';
  static const _dayNightKey = 'fahh.pref.day_night';
  static const _emergencyContactsKey = 'fahh.safety.emergency_contacts';
  static const _payoutRequestsKey = 'fahh.wallet.payout_requests';
  static const _localRatingsKey = 'fahh.ratings.local';

  Future<bool> locationRadarEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_locationRadarKey) ?? true;
  }

  Future<void> setLocationRadarEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_locationRadarKey, value);
  }

  Future<bool> savePaymentMethods() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_savePaymentKey) ?? true;
  }

  Future<void> setSavePaymentMethods(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_savePaymentKey, value);
  }

  Future<String?> city() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cityKey);
  }

  Future<void> setCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  Future<String?> dayNightOverride() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_dayNightKey);
  }

  Future<void> setDayNightOverride(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dayNightKey, value);
  }

  Future<List<EmergencyContact>> emergencyContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_emergencyContactsKey) ?? const [];
    return raw
        .map(_decodeMap)
        .whereType<Map<String, dynamic>>()
        .map(EmergencyContact.fromJson)
        .toList(growable: false);
  }

  Future<void> saveEmergencyContacts(List<EmergencyContact> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _emergencyContactsKey,
      contacts.map((contact) => jsonEncode(contact.toJson())).toList(),
    );
  }

  Future<List<PayoutRequest>> payoutRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_payoutRequestsKey) ?? const [];
    return raw
        .map(_decodeMap)
        .whereType<Map<String, dynamic>>()
        .map(PayoutRequest.fromJson)
        .toList(growable: false);
  }

  Future<void> addPayoutRequest(PayoutRequest request) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await payoutRequests();
    await prefs.setStringList(
      _payoutRequestsKey,
      [...current, request].map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  Future<void> saveLocalRating({
    required String parcelId,
    required int stars,
    String? note,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localRatingsKey);
    final map = raw == null
        ? <String, dynamic>{}
        : (_decodeMap(raw) ?? <String, dynamic>{});
    map[parcelId] = {
      'stars': stars,
      'note': note,
      'at': DateTime.now().toIso8601String(),
    };
    await prefs.setString(_localRatingsKey, jsonEncode(map));
  }

  Future<int?> localRatingFor(String parcelId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localRatingsKey);
    if (raw == null) return null;
    final map = _decodeMap(raw);
    final entry = map?[parcelId];
    if (entry is Map) return (entry['stars'] as num?)?.toInt();
    return null;
  }

  Map<String, dynamic>? _decodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    }
  }
}
