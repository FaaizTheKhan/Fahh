import 'dart:async';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';
import 'supabase_client.dart';

/// One-time app bootstrap. Keeping this separate from `main` makes the setup
/// requirement testable and gives the splash a warm SharedPreferences cache.
abstract final class FahhBootstrap {
  static Future<void> initialize() async {
    await SharedPreferences.getInstance();
    await _loadEnvironment();
    await FahhSupabase.initialize();
    if (!AppConfig.isSupabaseConfigured) {
      // The app boots into a setup-required login screen rather than crashing;
      // every repository guards network access behind this flag.
      return;
    }
  }

  /// Loads `.env` from the bundled assets and applies it to [AppConfig].
  /// `--dart-define` values remain a fallback when `.env` is absent.
  static Future<void> _loadEnvironment() async {
    try {
      await dotenv.load(fileName: '.env');
    } on Object {
      // `.env` is optional; production builds may inject credentials with
      // --dart-define instead.
    }
    if (!dotenv.isInitialized) return;
    final env = dotenv.env;
    AppConfig.applyEnvironment(
      supabaseUrl: env['SUPABASE_URL'],
      supabaseAnonKey:
          env['SUPABASE_ANON_KEY'] ?? env['SUPABASE_PUBLISHABLE_KEY'],
      parcelPhotoBucket: env['SUPABASE_PARCEL_BUCKET'],
      kycBucket: env['SUPABASE_KYC_BUCKET'],
    );
  }
}
