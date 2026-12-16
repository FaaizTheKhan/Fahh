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

  /// OpenStreetMap standard street tiles — free, no API key, no watermark.
  static const String lightTileUrl =
      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String tileFallbackUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Esri World Dark Gray Canvas — keyless dark slate/charcoal night basemap
  /// with a separate crisp street/label reference layer.
  static const String nightTileUrl =
      'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
  static const String nightLabelTileUrl =
      'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}';

  static const List<String> tileSubdomains = ['a', 'b', 'c'];

  static const String osmAttribution = 'OpenStreetMap contributors';
  static const String nightAttribution = 'Esri, HERE, Garmin, © OpenStreetMap';
  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';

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

  /// Geographic centre of Pakistan — used until the device grants location
  /// access, so the map is never biased toward a single city.
  static const double defaultLat = 30.3753;
  static const double defaultLng = 69.3451;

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

  /// Nationwide city centres offered during profile setup.
  static const Map<String, ({double lat, double lng})> cities = {
    'Karachi': (lat: 24.8607, lng: 67.0011),
    'Lahore': (lat: 31.5204, lng: 74.3587),
    'Islamabad': (lat: 33.6844, lng: 73.0479),
    'Rawalpindi': (lat: 33.5651, lng: 73.0169),
    'Faisalabad': (lat: 31.4504, lng: 73.1350),
    'Gujranwala': (lat: 32.1877, lng: 74.1945),
    'Multan': (lat: 30.1575, lng: 71.5249),
    'Peshawar': (lat: 34.0151, lng: 71.5249),
    'Hyderabad': (lat: 25.3960, lng: 68.3578),
    'Quetta': (lat: 30.1798, lng: 66.9750),
    'Sialkot': (lat: 32.4945, lng: 74.5229),
    'Bahawalpur': (lat: 29.3956, lng: 71.6836),
    'Sargodha': (lat: 32.0836, lng: 72.6711),
    'Sukkur': (lat: 27.7052, lng: 68.8574),
    'Larkana': (lat: 27.5600, lng: 68.2264),
    'Sheikhupura': (lat: 31.7131, lng: 73.9783),
    'Jhelum': (lat: 32.9425, lng: 73.7257),
    'Mardan': (lat: 34.1989, lng: 72.0231),
    'Kasur': (lat: 31.1174, lng: 74.4503),
    'Okara': (lat: 30.8138, lng: 73.4534),
    'Sahiwal': (lat: 30.6682, lng: 73.1114),
    'Dera Ghazi Khan': (lat: 30.0459, lng: 70.6403),
    'Mirpur': (lat: 33.1478, lng: 73.7519),
    'Muzaffarabad': (lat: 34.3700, lng: 73.4711),
    'Abbottabad': (lat: 34.1688, lng: 73.2215),
    'Gilgit': (lat: 35.9208, lng: 74.3144),
  };
}
