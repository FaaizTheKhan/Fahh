/// Compile-time FAHH configuration with a runtime `.env` overlay.
///
/// Credentials are resolved in this order:
///
/// 1. `.env` loaded by `flutter_dotenv` during [FahhBootstrap.initialize]
/// 2. `--dart-define=SUPABASE_URL=...` /
///    `--dart-define=SUPABASE_PUBLISHABLE_KEY=...` (or `SUPABASE_ANON_KEY`)
///
/// The anon/publishable key is safe to embed in a mobile binary **only** when
/// every table is protected by the RLS policies in `001_fahh_init.sql`.
abstract final class AppConfig {
  static const String appName = 'FAHH';
  static const String tagline = "Don't cook, just fahh!";

  static const String _definedSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  /// Accepts either the new publishable key or the legacy anon key.
  static const String _definedSupabaseKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  static String? _envSupabaseUrl;
  static String? _envSupabaseKey;
  static String? _envParcelBucket;
  static String? _envKycBucket;

  /// Applies runtime values loaded from `.env` (or any other source).
  ///
  /// Placeholder values such as `<YOUR_ANON_KEY>` are ignored so the app boots
  /// into the actionable “not configured” state instead of issuing requests
  /// with an invalid key.
  static void applyEnvironment({
    String? supabaseUrl,
    String? supabaseAnonKey,
    String? parcelPhotoBucket,
    String? kycBucket,
  }) {
    _envSupabaseUrl = _clean(supabaseUrl);
    _envSupabaseKey = _clean(supabaseAnonKey);
    _envParcelBucket = _clean(parcelPhotoBucket);
    _envKycBucket = _clean(kycBucket);
  }

  static String get supabaseUrl => _envSupabaseUrl ?? _definedSupabaseUrl;

  static String get supabaseKey => _envSupabaseKey ?? _definedSupabaseKey;

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.contains('<') || trimmed.toUpperCase().contains('YOUR_')) {
      return null;
    }
    return trimmed;
  }

  /// Used only so the widget tree can boot and explain the setup error instead
  /// of crashing before `runApp`. Every repository refuses network calls while
  /// [isSupabaseConfigured] is false.
  static const String placeholderSupabaseUrl =
      'https://fahh-not-configured.supabase.co';
  static const String placeholderSupabaseKey = 'not-configured';

  // ---------------------------------------------------------------------------
  // Free OpenStreetMap stack (no Google Maps keys anywhere)
  // ---------------------------------------------------------------------------

  /// CartoDB Positron — Sender Daylight Light.
  static const String lightTileUrl =
      'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';

  /// CartoDB Dark Matter — Captain Stealth Dark.
  static const String darkTileUrl =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';

  static const List<String> tileSubdomains = ['a', 'b', 'c', 'd'];

  static const String osmAttribution = 'OpenStreetMap contributors';
  static const String cartoAttribution = 'CARTO';
  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';
  static const String cartoAttributionUrl = 'https://carto.com/attributions';

  /// Photon (Komoot) — free, no-key geocoding and autocomplete.
  static const String photonBaseUrl = 'https://photon.komoot.io';

  /// OSRM demo server — free routing. For high volume, self-host OSRM and
  /// override [osrmBaseUrl] with `--dart-define=OSRM_BASE_URL=...`.
  static const String osrmBaseUrl = String.fromEnvironment(
    'OSRM_BASE_URL',
    defaultValue: 'https://router.project-osrm.org',
  );

  static const String photonBaseUrlOverride = String.fromEnvironment(
    'PHOTON_BASE_URL',
    defaultValue: photonBaseUrl,
  );

  // ---------------------------------------------------------------------------
  // Product defaults
  // ---------------------------------------------------------------------------

  /// Karachi, Pakistan — used until the device grants location access.
  static const double defaultLat = 24.8607;
  static const double defaultLng = 67.0011;

  static const String emergencyNumber = '1122';
  static const String supportPhone = '+9221113244';
  static const String supportEmail = 'support@fahh.app';
  static const String supportWhatsApp = '923001234567';

  static const int photoMaxBytes = 10 * 1024 * 1024; // bucket limit
  static const int kycMaxBytes = 10 * 1024 * 1024;

  /// Bucket names default to the migrations in `supabase/migrations/001`.
  /// Override with `SUPABASE_PARCEL_BUCKET` / `SUPABASE_KYC_BUCKET` in `.env`
  /// if the live project uses different bucket names (RLS policies must match).
  static const String defaultParcelPhotoBucket = 'fahh-parcel-photos';
  static const String defaultKycBucket = 'fahh-kyc-docs';

  static String get parcelPhotoBucket =>
      _envParcelBucket ?? defaultParcelPhotoBucket;

  static String get kycBucket => _envKycBucket ?? defaultKycBucket;

  /// Default city centers offered during profile setup.
  static const Map<String, ({double lat, double lng})> cities = {
    'Karachi': (lat: 24.8607, lng: 67.0011),
    'Lahore': (lat: 31.5204, lng: 74.3587),
    'Islamabad': (lat: 33.6844, lng: 73.0479),
    'Rawalpindi': (lat: 33.5651, lng: 73.0169),
    'Peshawar': (lat: 34.0151, lng: 71.5249),
    'Multan': (lat: 30.1575, lng: 71.5249),
  };
}
