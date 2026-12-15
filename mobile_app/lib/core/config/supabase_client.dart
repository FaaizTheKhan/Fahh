import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

/// Single Supabase bootstrap point.
///
/// The app still boots when credentials are absent so a developer sees actionable
/// setup copy instead of a white screen; repositories block network calls and
/// surface a `SETUP_REQUIRED` message.
abstract final class FahhSupabase {
  static bool _initialised = false;

  static Future<void> initialize() async {
    if (_initialised) return;
    await Supabase.initialize(
      url: AppConfig.isSupabaseConfigured
          ? AppConfig.supabaseUrl
          : AppConfig.placeholderSupabaseUrl,
      publishableKey: AppConfig.isSupabaseConfigured
          ? AppConfig.supabaseKey
          : AppConfig.placeholderSupabaseKey,
      debug: kDebugMode && AppConfig.isSupabaseConfigured,
    );
    _initialised = true;
  }

  static SupabaseClient get client => Supabase.instance.client;

  static bool get hasSession => client.auth.currentSession != null;

  static String? get userId => client.auth.currentUser?.id;

  /// Removes every realtime channel owned by the app (used on sign-out).
  static Future<void> removeAllChannels() async {
    for (final channel in client.getChannels()) {
      await client.removeChannel(channel);
    }
  }
}
