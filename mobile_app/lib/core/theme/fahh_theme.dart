import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Active operational mode for FAHH's dual-mode adaptive architecture.
enum FahhAppMode {
  /// Daylight High-Energy Theme for food/cravings & parcel senders.
  consumerSender,

  /// High-Contrast Stealth Dark Theme for en-route Captains.
  captain,
}

/// Core extracted brand, ink, surface, and semantic color tokens for FAHH.
///
/// Color audit source: `./fahh.jpeg` (copied to `assets/fahh.jpeg`).
/// - Dominant Golden/Amber Yellow background: `#FFC501` (spectrum `#F5C400`–`#FFC800`)
/// - Scooter emblem & italic FAHH wordmark ink: `#131625` / `#111111`
///
/// Contrast audit (WCAG 2.2):
/// - `#111111` on `#FFC501` = 11.90:1 (AAA)
/// - `#131625` on `#FFC501` = 11.32:1 (AAA)
/// - `#555866` on `#FAFAFA` = 6.77:1 (AA)
/// - `#FAFAFA` on `#0D0D0D` = 18.62:1 (AAA)
/// - `#FFC800` on `#0D0D0D` = 12.51:1 (AAA)
abstract final class FahhColors {
  // Brand Golden / Amber Yellow spectrum
  static const Color goldenYellowExact = Color(0xFFFFC501);
  static const Color goldenYellowRich = Color(0xFFF5C400);
  static const Color goldenYellowElectric = Color(0xFFFFC800);
  static const Color goldenYellowPressed = Color(0xFFE0AE00);
  static const Color goldenYellowSoft = Color(0xFFFFE066);
  static const Color goldenYellowTintLight = Color(0xFFFFF7D6);
  static const Color goldenYellowTintDark = Color(0xFF2A2100);

  // Primary Contrast / Ink
  static const Color jetBlack = Color(0xFF111111);
  static const Color emblemMidnight = Color(0xFF131625);
  static const Color charcoal = Color(0xFF252734);
  static const Color mutedSlate = Color(0xFF555866);
  static const Color textMuted = Color(0xFF6B7080);
  static const Color subtleGrey = Color(0xFF8E93A6);

  // Consumer / Sender Daylight Surfaces
  static const Color daylightCanvas = Color(0xFFFAFAFA);
  static const Color daylightSurface = Color(0xFFFFFFFF);
  static const Color daylightSurfaceSubtle = Color(0xFFF3F1E9);
  static const Color daylightBorder = Color(0xFFE6E3D8);
  static const Color daylightDivider = Color(0xFFECEAE2);

  // Captain High-Contrast Stealth Dark Surfaces
  static const Color stealthCanvas = Color(0xFF0D0D0D);
  static const Color stealthSurface = Color(0xFF181818);
  static const Color stealthSurfaceElevated = Color(0xFF222226);
  static const Color stealthSurfaceSubtle = Color(0xFF121215);
  static const Color stealthBorder = Color(0xFF2D2D34);
  static const Color stealthDivider = Color(0xFF232329);
  static const Color stealthTextPrimary = Color(0xFFFAFAFA);
  static const Color stealthTextSecondary = Color(0xFFB0B3C2);

  // Semantic Tokens
  static const Color successLight = Color(0xFF15803D);
  static const Color successSurfaceLight = Color(0xFFDCFCE7);
  static const Color successDark = Color(0xFF22C55E);
  static const Color successSurfaceDark = Color(0xFF0F291A);

  static const Color warningLight = Color(0xFFB45309);
  static const Color warningSurfaceLight = Color(0xFFFEF3C7);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color warningSurfaceDark = Color(0xFF2B2105);

  static const Color dangerLight = Color(0xFFB91C1C);
  static const Color dangerSurfaceLight = Color(0xFFFEE2E2);
  static const Color dangerDark = Color(0xFFEF4444);
  static const Color dangerSurfaceDark = Color(0xFF2D1114);

  static const Color infoLight = Color(0xFF2563EB);
  static const Color infoSurfaceLight = Color(0xFFEFF6FF);
  static const Color infoDark = Color(0xFF38BDF8);
  static const Color infoSurfaceDark = Color(0xFF0C2233);
}

/// 4pt spatial rhythm used across all 23 screens.
abstract final class FahhSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
  static const double screenHorizontal = 16;
  static const double bottomSheetTop = 20;
}

/// Corner radii for cards, sheets, inputs, and pills.
abstract final class FahhRadii {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double bottomSheetTop = 28;
  static const double pill = 999;
}

/// Shared motion tokens. All durations respect `MediaQuery.disableAnimations`.
abstract final class FahhMotion {
  static const Duration modeSwitch = Duration(milliseconds: 260);
  static const Curve modeSwitchCurve = Curves.easeInOutCubic;
  static const Duration radarPulse = Duration(milliseconds: 1800);
  static const Duration splashSequence = Duration(milliseconds: 1600);
  static const Duration otpConfirm = Duration(milliseconds: 320);
  static const Duration bottomSheetSnap = Duration(milliseconds: 280);
  static const Duration tapFeedback = Duration(milliseconds: 120);
}

/// Brand-aligned elevation presets (soft daylight vs. stealth glow).
abstract final class FahhShadows {
  static const List<BoxShadow> consumerCard = [
    BoxShadow(color: Color(0x0F111111), offset: Offset(0, 4), blurRadius: 16),
  ];

  static const List<BoxShadow> consumerFloatingPill = [
    BoxShadow(color: Color(0x1F111111), offset: Offset(0, 8), blurRadius: 24),
  ];

  static const List<BoxShadow> captainCard = [
    BoxShadow(color: Color(0x8C000000), offset: Offset(0, 4), blurRadius: 20),
  ];

  static const List<BoxShadow> captainYellowGlow = [
    BoxShadow(color: Color(0x40FFC800), offset: Offset.zero, blurRadius: 18),
  ];
}

/// Typography tokens aligned with FAHH's bold italic wordmark and tabular data.
abstract final class FahhTypography {
  static const String wordmarkFontFamily = 'Barlow Condensed';
  static const String displayFontFamily = 'Plus Jakarta Sans';
  static const String bodyFontFamily = 'Plus Jakarta Sans';
  static const String monoFontFamily = 'JetBrains Mono';

  static TextStyle wordmarkStyle({
    Color color = FahhColors.emblemMidnight,
    double fontSize = 26,
  }) {
    return TextStyle(
      fontFamily: wordmarkFontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: 0.2,
      height: 1.05,
      color: color,
    );
  }

  static TextStyle taglineStyle({
    Color color = FahhColors.emblemMidnight,
    double fontSize = 14,
  }) {
    return TextStyle(
      fontFamily: bodyFontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
      color: color,
    );
  }

  static TextStyle otpDigitStyle({
    Color color = FahhColors.goldenYellowElectric,
    double fontSize = 28,
  }) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: 4.0,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle currencyPkrStyle({
    required Color color,
    double fontSize = 20,
  }) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle detourPillStyle({
    Color color = FahhColors.goldenYellowElectric,
  }) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextTheme buildTextTheme({
    required Color primaryInk,
    required Color secondaryInk,
  }) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 32,
        height: 1.18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        color: primaryInk,
      ),
      headlineLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 24,
        height: 1.25,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: primaryInk,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 20,
        height: 1.30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: primaryInk,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 18,
        height: 1.33,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        color: primaryInk,
      ),
      titleMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 16,
        height: 1.37,
        fontWeight: FontWeight.w700,
        color: primaryInk,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        height: 1.46,
        fontWeight: FontWeight.w500,
        color: primaryInk,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 14,
        height: 1.42,
        fontWeight: FontWeight.w400,
        color: secondaryInk,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 14,
        height: 1.28,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: primaryInk,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12,
        height: 1.33,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: secondaryInk,
      ),
    );
  }
}

/// Dual-mode adaptive tokens exposed via `Theme.of(context).extension<FahhAdaptiveTokens>()`.
@immutable
class FahhAdaptiveTokens extends ThemeExtension<FahhAdaptiveTokens> {
  const FahhAdaptiveTokens({
    required this.mode,
    required this.cardBorder,
    required this.mapPolylinePrimary,
    required this.mapPolylineAccent,
    required this.mapPinPickupBg,
    required this.mapPinPickupFg,
    required this.mapPinDropoffBg,
    required this.mapPinDropoffFg,
    required this.detourPillBg,
    required this.detourPillBorder,
    required this.detourPillText,
    required this.payoutHighlightBg,
    required this.payoutHighlightBorder,
    required this.payoutHighlightText,
    required this.modeToggleTrack,
    required this.modeToggleActiveBg,
    required this.modeToggleActiveFg,
    required this.modeToggleInactiveFg,
    required this.otpCardBg,
    required this.otpDigitBoxBg,
    required this.otpDigitBoxBorder,
    required this.cravingsHeroSurface,
    required this.interCitySurface,
    required this.sosButtonBg,
    required this.sosButtonFg,
    required this.codFloatHealthy,
    required this.codFloatWarning,
    required this.codFloatCritical,
  });

  final FahhAppMode mode;
  final Color cardBorder;
  final Color mapPolylinePrimary;
  final Color mapPolylineAccent;
  final Color mapPinPickupBg;
  final Color mapPinPickupFg;
  final Color mapPinDropoffBg;
  final Color mapPinDropoffFg;
  final Color detourPillBg;
  final Color detourPillBorder;
  final Color detourPillText;
  final Color payoutHighlightBg;
  final Color payoutHighlightBorder;
  final Color payoutHighlightText;
  final Color modeToggleTrack;
  final Color modeToggleActiveBg;
  final Color modeToggleActiveFg;
  final Color modeToggleInactiveFg;
  final Color otpCardBg;
  final Color otpDigitBoxBg;
  final Color otpDigitBoxBorder;
  final Color cravingsHeroSurface;
  final Color interCitySurface;
  final Color sosButtonBg;
  final Color sosButtonFg;
  final Color codFloatHealthy;
  final Color codFloatWarning;
  final Color codFloatCritical;

  bool get isCaptainMode => mode == FahhAppMode.captain;

  static const FahhAdaptiveTokens consumer = FahhAdaptiveTokens(
    mode: FahhAppMode.consumerSender,
    cardBorder: FahhColors.daylightBorder,
    mapPolylinePrimary: FahhColors.jetBlack,
    mapPolylineAccent: FahhColors.goldenYellowRich,
    mapPinPickupBg: FahhColors.goldenYellowExact,
    mapPinPickupFg: FahhColors.jetBlack,
    mapPinDropoffBg: FahhColors.jetBlack,
    mapPinDropoffFg: FahhColors.goldenYellowExact,
    detourPillBg: FahhColors.goldenYellowTintLight,
    detourPillBorder: FahhColors.goldenYellowRich,
    detourPillText: FahhColors.jetBlack,
    payoutHighlightBg: FahhColors.successSurfaceLight,
    payoutHighlightBorder: FahhColors.successLight,
    payoutHighlightText: FahhColors.successLight,
    modeToggleTrack: Color(0xFFEFECE2),
    modeToggleActiveBg: FahhColors.goldenYellowExact,
    modeToggleActiveFg: FahhColors.jetBlack,
    modeToggleInactiveFg: FahhColors.mutedSlate,
    otpCardBg: FahhColors.jetBlack,
    otpDigitBoxBg: Color(0xFF1F2230),
    otpDigitBoxBorder: FahhColors.goldenYellowExact,
    cravingsHeroSurface: FahhColors.goldenYellowTintLight,
    interCitySurface: FahhColors.infoSurfaceLight,
    sosButtonBg: FahhColors.dangerLight,
    sosButtonFg: Colors.white,
    codFloatHealthy: FahhColors.successLight,
    codFloatWarning: FahhColors.warningLight,
    codFloatCritical: FahhColors.dangerLight,
  );

  static const FahhAdaptiveTokens captain = FahhAdaptiveTokens(
    mode: FahhAppMode.captain,
    cardBorder: FahhColors.stealthBorder,
    mapPolylinePrimary: FahhColors.goldenYellowElectric,
    mapPolylineAccent: FahhColors.infoDark,
    mapPinPickupBg: FahhColors.goldenYellowElectric,
    mapPinPickupFg: FahhColors.jetBlack,
    mapPinDropoffBg: FahhColors.stealthSurfaceElevated,
    mapPinDropoffFg: FahhColors.goldenYellowElectric,
    detourPillBg: FahhColors.goldenYellowTintDark,
    detourPillBorder: FahhColors.goldenYellowElectric,
    detourPillText: FahhColors.goldenYellowElectric,
    payoutHighlightBg: FahhColors.successSurfaceDark,
    payoutHighlightBorder: FahhColors.successDark,
    payoutHighlightText: FahhColors.successDark,
    modeToggleTrack: Color(0xFF1E1E24),
    modeToggleActiveBg: FahhColors.goldenYellowElectric,
    modeToggleActiveFg: FahhColors.jetBlack,
    modeToggleInactiveFg: FahhColors.stealthTextSecondary,
    otpCardBg: FahhColors.stealthSurface,
    otpDigitBoxBg: FahhColors.stealthSurfaceSubtle,
    otpDigitBoxBorder: FahhColors.goldenYellowElectric,
    cravingsHeroSurface: FahhColors.goldenYellowTintDark,
    interCitySurface: FahhColors.infoSurfaceDark,
    sosButtonBg: FahhColors.dangerDark,
    sosButtonFg: Colors.white,
    codFloatHealthy: FahhColors.successDark,
    codFloatWarning: FahhColors.goldenYellowElectric,
    codFloatCritical: FahhColors.dangerDark,
  );

  /// Night Sender surfaces use the same dark slate palette as Captain mode but
  /// keep Sender mode semantics so navigation/labels never flip at night.
  static final FahhAdaptiveTokens senderNight = captain.copyWith(
    mode: FahhAppMode.consumerSender,
  );

  @override
  FahhAdaptiveTokens copyWith({
    FahhAppMode? mode,
    Color? cardBorder,
    Color? mapPolylinePrimary,
    Color? mapPolylineAccent,
    Color? mapPinPickupBg,
    Color? mapPinPickupFg,
    Color? mapPinDropoffBg,
    Color? mapPinDropoffFg,
    Color? detourPillBg,
    Color? detourPillBorder,
    Color? detourPillText,
    Color? payoutHighlightBg,
    Color? payoutHighlightBorder,
    Color? payoutHighlightText,
    Color? modeToggleTrack,
    Color? modeToggleActiveBg,
    Color? modeToggleActiveFg,
    Color? modeToggleInactiveFg,
    Color? otpCardBg,
    Color? otpDigitBoxBg,
    Color? otpDigitBoxBorder,
    Color? cravingsHeroSurface,
    Color? interCitySurface,
    Color? sosButtonBg,
    Color? sosButtonFg,
    Color? codFloatHealthy,
    Color? codFloatWarning,
    Color? codFloatCritical,
  }) {
    return FahhAdaptiveTokens(
      mode: mode ?? this.mode,
      cardBorder: cardBorder ?? this.cardBorder,
      mapPolylinePrimary: mapPolylinePrimary ?? this.mapPolylinePrimary,
      mapPolylineAccent: mapPolylineAccent ?? this.mapPolylineAccent,
      mapPinPickupBg: mapPinPickupBg ?? this.mapPinPickupBg,
      mapPinPickupFg: mapPinPickupFg ?? this.mapPinPickupFg,
      mapPinDropoffBg: mapPinDropoffBg ?? this.mapPinDropoffBg,
      mapPinDropoffFg: mapPinDropoffFg ?? this.mapPinDropoffFg,
      detourPillBg: detourPillBg ?? this.detourPillBg,
      detourPillBorder: detourPillBorder ?? this.detourPillBorder,
      detourPillText: detourPillText ?? this.detourPillText,
      payoutHighlightBg: payoutHighlightBg ?? this.payoutHighlightBg,
      payoutHighlightBorder:
          payoutHighlightBorder ?? this.payoutHighlightBorder,
      payoutHighlightText: payoutHighlightText ?? this.payoutHighlightText,
      modeToggleTrack: modeToggleTrack ?? this.modeToggleTrack,
      modeToggleActiveBg: modeToggleActiveBg ?? this.modeToggleActiveBg,
      modeToggleActiveFg: modeToggleActiveFg ?? this.modeToggleActiveFg,
      modeToggleInactiveFg: modeToggleInactiveFg ?? this.modeToggleInactiveFg,
      otpCardBg: otpCardBg ?? this.otpCardBg,
      otpDigitBoxBg: otpDigitBoxBg ?? this.otpDigitBoxBg,
      otpDigitBoxBorder: otpDigitBoxBorder ?? this.otpDigitBoxBorder,
      cravingsHeroSurface: cravingsHeroSurface ?? this.cravingsHeroSurface,
      interCitySurface: interCitySurface ?? this.interCitySurface,
      sosButtonBg: sosButtonBg ?? this.sosButtonBg,
      sosButtonFg: sosButtonFg ?? this.sosButtonFg,
      codFloatHealthy: codFloatHealthy ?? this.codFloatHealthy,
      codFloatWarning: codFloatWarning ?? this.codFloatWarning,
      codFloatCritical: codFloatCritical ?? this.codFloatCritical,
    );
  }

  @override
  FahhAdaptiveTokens lerp(
    covariant ThemeExtension<FahhAdaptiveTokens>? other,
    double t,
  ) {
    if (other is! FahhAdaptiveTokens) return this;
    return FahhAdaptiveTokens(
      mode: t < 0.5 ? mode : other.mode,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      mapPolylinePrimary: Color.lerp(
        mapPolylinePrimary,
        other.mapPolylinePrimary,
        t,
      )!,
      mapPolylineAccent: Color.lerp(
        mapPolylineAccent,
        other.mapPolylineAccent,
        t,
      )!,
      mapPinPickupBg: Color.lerp(mapPinPickupBg, other.mapPinPickupBg, t)!,
      mapPinPickupFg: Color.lerp(mapPinPickupFg, other.mapPinPickupFg, t)!,
      mapPinDropoffBg: Color.lerp(mapPinDropoffBg, other.mapPinDropoffBg, t)!,
      mapPinDropoffFg: Color.lerp(mapPinDropoffFg, other.mapPinDropoffFg, t)!,
      detourPillBg: Color.lerp(detourPillBg, other.detourPillBg, t)!,
      detourPillBorder: Color.lerp(
        detourPillBorder,
        other.detourPillBorder,
        t,
      )!,
      detourPillText: Color.lerp(detourPillText, other.detourPillText, t)!,
      payoutHighlightBg: Color.lerp(
        payoutHighlightBg,
        other.payoutHighlightBg,
        t,
      )!,
      payoutHighlightBorder: Color.lerp(
        payoutHighlightBorder,
        other.payoutHighlightBorder,
        t,
      )!,
      payoutHighlightText: Color.lerp(
        payoutHighlightText,
        other.payoutHighlightText,
        t,
      )!,
      modeToggleTrack: Color.lerp(modeToggleTrack, other.modeToggleTrack, t)!,
      modeToggleActiveBg: Color.lerp(
        modeToggleActiveBg,
        other.modeToggleActiveBg,
        t,
      )!,
      modeToggleActiveFg: Color.lerp(
        modeToggleActiveFg,
        other.modeToggleActiveFg,
        t,
      )!,
      modeToggleInactiveFg: Color.lerp(
        modeToggleInactiveFg,
        other.modeToggleInactiveFg,
        t,
      )!,
      otpCardBg: Color.lerp(otpCardBg, other.otpCardBg, t)!,
      otpDigitBoxBg: Color.lerp(otpDigitBoxBg, other.otpDigitBoxBg, t)!,
      otpDigitBoxBorder: Color.lerp(
        otpDigitBoxBorder,
        other.otpDigitBoxBorder,
        t,
      )!,
      cravingsHeroSurface: Color.lerp(
        cravingsHeroSurface,
        other.cravingsHeroSurface,
        t,
      )!,
      interCitySurface: Color.lerp(
        interCitySurface,
        other.interCitySurface,
        t,
      )!,
      sosButtonBg: Color.lerp(sosButtonBg, other.sosButtonBg, t)!,
      sosButtonFg: Color.lerp(sosButtonFg, other.sosButtonFg, t)!,
      codFloatHealthy: Color.lerp(codFloatHealthy, other.codFloatHealthy, t)!,
      codFloatWarning: Color.lerp(codFloatWarning, other.codFloatWarning, t)!,
      codFloatCritical: Color.lerp(
        codFloatCritical,
        other.codFloatCritical,
        t,
      )!,
    );
  }
}

/// Brand asset, Splash Screen, Adaptive Launcher Icon, and Top App Bar specifications.
abstract final class FahhBrandingConfig {
  static const String brandName = 'FAHH';
  static const String officialTagline = "Don't cook, just fahh!";

  /// Uppercase lockup treatment used on the splash, matching `fahh.jpeg`.
  /// Body copy keeps the official sentence case from [officialTagline].
  static const String splashTagline = "DON'T COOK, JUST FAHH!";

  /// Canonical artwork exactly as supplied in `./fahh.jpeg`.
  static const String logoAssetPath = 'assets/fahh.jpeg';

  /// Transparent scooter + FAHH wordmark extracted from [logoAssetPath].
  /// Used on Splash so the live tagline can animate independently.
  static const String splashArtworkAssetPath =
      'assets/branding/fahh_splash_artwork.png';

  /// Compact square scooter mark for app-bar badges and dense surfaces.
  static const String emblemAssetPath = 'assets/branding/fahh_emblem.png';

  /// Native launcher/splash mappings used by `flutter_launcher_icons`
  /// and `flutter_native_splash`.
  static const String adaptiveIconForegroundAssetPath =
      'assets/branding/fahh_adaptive_foreground.png';
  static const String launcherIconAssetPath =
      'assets/branding/fahh_launcher_legacy.png';
  static const String android12SplashIconAssetPath =
      'assets/branding/fahh_android12_splash_icon.png';

  /// Matches `assets/fahh.jpeg` pixel-for-pixel so the logo blends seamlessly.
  static const Color splashBackground = FahhColors.goldenYellowExact;
  static const Color adaptiveIconBackground = FahhColors.goldenYellowExact;
  static const Color splashInk = FahhColors.emblemMidnight;

  static const double topAppBarHeight = 64.0;
  static const double modeToggleHeight = 40.0;
  static const Duration modeTransitionDuration = FahhMotion.modeSwitch;
  static const Curve modeTransitionCurve = FahhMotion.modeSwitchCurve;

  /// Full-bleed Golden Yellow status/navigation bar styling for Screen 01 Splash.
  static const SystemUiOverlayStyle splashOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: splashBackground,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// Daylight Consumer / Sender system bars.
  static const SystemUiOverlayStyle consumerOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: FahhColors.daylightSurface,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// High-Contrast Stealth Dark Captain system bars.
  static const SystemUiOverlayStyle captainOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: FahhColors.stealthCanvas,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  /// Seamless full-bleed Splash brand lockup on the exact `#FFC501` canvas.
  ///
  /// The artwork is a transparent extraction of `assets/fahh.jpeg`, so the
  /// official tagline can be rendered as live, animated type without a seam.
  static Widget buildSplashLogo({double widthFraction = 0.72}) {
    return Builder(
      builder: (context) {
        final width = MediaQuery.sizeOf(context).width * widthFraction;
        return ColoredBox(
          color: splashBackground,
          child: Center(
            child: Image.asset(
              splashArtworkAssetPath,
              width: width,
              fit: BoxFit.contain,
              semanticLabel: 'FAHH — Don\'t cook, just fahh!',
            ),
          ),
        );
      },
    );
  }

  /// Compact Top App Bar emblem badge (`36x36` rounded-10 `#FFC501` tile + italic wordmark).
  static Widget buildAppBarBrandBadge({required bool isCaptainMode}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            padding: const EdgeInsets.all(4),
            color: splashBackground,
            child: Image.asset(
              emblemAssetPath,
              fit: BoxFit.contain,
              semanticLabel: 'FAHH Emblem',
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          brandName,
          style: FahhTypography.wordmarkStyle(
            fontSize: 22,
            color: isCaptainMode
                ? FahhColors.goldenYellowElectric
                : FahhColors.jetBlack,
          ),
        ),
      ],
    );
  }
}

/// Screen 01 — full-bleed, seamless Golden Yellow splash.
///
/// The logo settles with a soft scale/fade, then the official tagline
/// "Don't cook, just fahh!" slides up and fades in. System bars take the
/// brand yellow behind them, so there is no white box or visible seam.
class FahhSplashBrand extends StatefulWidget {
  const FahhSplashBrand({
    super.key,
    this.onFinished,
    this.logoWidthFraction = 0.72,
  });

  /// Fired when the entrance sequence completes (default 1600ms).
  final VoidCallback? onFinished;

  /// Logo width as a fraction of the screen width. 0.72 is the brand default.
  final double logoWidthFraction;

  @override
  State<FahhSplashBrand> createState() => _FahhSplashBrandState();
}

class _FahhSplashBrandState extends State<FahhSplashBrand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FahhMotion.splashSequence,
    );
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.45, curve: Curves.easeOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.94, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
      ),
    );
    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.85, curve: Curves.easeOutCubic),
    );
    _taglineOffset =
        Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.45, 0.9, curve: Curves.easeOutCubic),
          ),
        );
    _controller.forward().whenComplete(() {
      if (mounted) widget.onFinished?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: FahhBrandingConfig.splashBackground,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: FahhBrandingConfig.splashOverlayStyle,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final logoWidth = constraints.maxWidth * widget.logoWidthFraction;
            return Stack(
              children: [
                Align(
                  alignment: const Alignment(0, -0.08),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Image.asset(
                            FahhBrandingConfig.splashArtworkAssetPath,
                            width: logoWidth,
                            fit: BoxFit.contain,
                            semanticLabel: 'FAHH emblem and wordmark',
                          ),
                        ),
                      ),
                      const SizedBox(height: FahhSpacing.lg),
                      FadeTransition(
                        opacity: _taglineOpacity,
                        child: SlideTransition(
                          position: _taglineOffset,
                          child: Text(
                            FahhBrandingConfig.splashTagline,
                            textAlign: TextAlign.center,
                            style: FahhTypography.taglineStyle(fontSize: 14)
                                .copyWith(letterSpacing: 1.6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 32,
                  child: FadeTransition(
                    opacity: _taglineOpacity,
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: FahhBrandingConfig.splashInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Master Flutter ThemeData factory for FAHH Dual-Mode Adaptive Styling.
abstract final class FahhTheme {
  static ThemeData byMode(FahhAppMode mode) => switch (mode) {
    FahhAppMode.consumerSender => consumerLight,
    FahhAppMode.captain => captainDark,
  };

  /// FAHH Consumer / Sender Mode — Daylight High-Energy Theme.
  static ThemeData get consumerLight {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: FahhColors.goldenYellowExact,
      onPrimary: FahhColors.jetBlack,
      primaryContainer: FahhColors.goldenYellowTintLight,
      onPrimaryContainer: FahhColors.jetBlack,
      secondary: FahhColors.jetBlack,
      onSecondary: FahhColors.goldenYellowExact,
      secondaryContainer: FahhColors.daylightSurfaceSubtle,
      onSecondaryContainer: FahhColors.jetBlack,
      tertiary: FahhColors.infoLight,
      onTertiary: Colors.white,
      tertiaryContainer: FahhColors.infoSurfaceLight,
      onTertiaryContainer: FahhColors.infoLight,
      error: FahhColors.dangerLight,
      onError: Colors.white,
      errorContainer: FahhColors.dangerSurfaceLight,
      onErrorContainer: FahhColors.dangerLight,
      surface: FahhColors.daylightSurface,
      onSurface: FahhColors.jetBlack,
      surfaceContainerLowest: FahhColors.daylightSurface,
      surfaceContainerLow: FahhColors.daylightCanvas,
      surfaceContainer: FahhColors.daylightSurfaceSubtle,
      surfaceContainerHigh: Color(0xFFEBE8DE),
      onSurfaceVariant: FahhColors.mutedSlate,
      outline: FahhColors.daylightBorder,
      outlineVariant: FahhColors.daylightDivider,
      shadow: Color(0x14111111),
      scrim: Color(0x73111111),
      inverseSurface: FahhColors.jetBlack,
      onInverseSurface: FahhColors.daylightCanvas,
      inversePrimary: FahhColors.goldenYellowElectric,
    );

    final textTheme = FahhTypography.buildTextTheme(
      primaryInk: FahhColors.jetBlack,
      secondaryInk: FahhColors.mutedSlate,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FahhColors.daylightCanvas,
      textTheme: textTheme,
      extensions: const [FahhAdaptiveTokens.consumer],
      appBarTheme: AppBarTheme(
        backgroundColor: FahhColors.daylightCanvas,
        foregroundColor: FahhColors.jetBlack,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: FahhBrandingConfig.topAppBarHeight,
        systemOverlayStyle: FahhBrandingConfig.consumerOverlayStyle,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: FahhColors.jetBlack, size: 22),
      ),
      cardTheme: CardThemeData(
        color: FahhColors.daylightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: FahhColors.daylightBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: FahhColors.goldenYellowExact,
          foregroundColor: FahhColors.jetBlack,
          disabledBackgroundColor: FahhColors.daylightSurfaceSubtle,
          disabledForegroundColor: FahhColors.subtleGrey,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FahhColors.goldenYellowExact,
          foregroundColor: FahhColors.jetBlack,
          disabledBackgroundColor: FahhColors.daylightSurfaceSubtle,
          disabledForegroundColor: FahhColors.textMuted,
          minimumSize: const Size(double.infinity, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FahhColors.jetBlack,
          side: const BorderSide(color: FahhColors.jetBlack, width: 1.5),
          minimumSize: const Size(double.infinity, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FahhColors.daylightSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: FahhColors.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FahhColors.daylightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FahhColors.daylightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FahhColors.jetBlack, width: 1.75),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: FahhColors.dangerLight,
            width: 1.5,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: FahhColors.goldenYellowExact,
        inactiveTrackColor: FahhColors.daylightBorder,
        thumbColor: FahhColors.jetBlack,
        overlayColor: FahhColors.goldenYellowExact.withValues(alpha: 0.22),
        trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: FahhColors.daylightSurfaceSubtle,
        selectedColor: FahhColors.goldenYellowExact,
        labelStyle: textTheme.labelLarge!,
        side: const BorderSide(color: FahhColors.daylightBorder),
        shape: const StadiumBorder(),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FahhColors.daylightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: FahhColors.daylightSurface,
        indicatorColor: FahhColors.goldenYellowTintLight,
        labelTextStyle: WidgetStatePropertyAll(textTheme.bodySmall),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: FahhColors.jetBlack, size: 22),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.jetBlack
              : FahhColors.daylightSurface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.goldenYellowExact
              : FahhColors.daylightBorder;
        }),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.goldenYellowExact
              : Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll<Color>(FahhColors.jetBlack),
        side: const BorderSide(color: FahhColors.daylightBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.goldenYellowExact
              : FahhColors.textMuted;
        }),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: FahhColors.jetBlack,
          minimumSize: const Size(48, 44),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: FahhColors.goldenYellowExact,
        foregroundColor: FahhColors.jetBlack,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? FahhColors.goldenYellowExact
                : Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? FahhColors.jetBlack
                : FahhColors.textMuted;
          }),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: FahhColors.daylightBorder),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          textStyle: WidgetStatePropertyAll<TextStyle?>(textTheme.labelLarge),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: FahhColors.daylightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: FahhColors.jetBlack,
        linearTrackColor: FahhColors.daylightBorder,
        circularTrackColor: FahhColors.daylightBorder,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: FahhColors.jetBlack,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: FahhColors.daylightCanvas,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FahhColors.daylightDivider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FahhColors.jetBlack,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: FahhColors.daylightCanvas,
        ),
        actionTextColor: FahhColors.goldenYellowExact,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  /// FAHH Captain Mode — High-Contrast Stealth Dark Theme.
  /// FAHH Sender Mode at Night — dark slate/charcoal surfaces for the automatic
  /// time-of-day switch (18:00–06:00), without changing the active app mode.
  static ThemeData get senderNight {
    final base = captainDark;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: FahhColors.goldenYellowExact,
      ),
      extensions: [FahhAdaptiveTokens.senderNight],
    );
  }

  static ThemeData get captainDark {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: FahhColors.goldenYellowElectric,
      onPrimary: FahhColors.jetBlack,
      primaryContainer: FahhColors.goldenYellowTintDark,
      onPrimaryContainer: FahhColors.goldenYellowElectric,
      secondary: FahhColors.stealthSurfaceElevated,
      onSecondary: FahhColors.stealthTextPrimary,
      secondaryContainer: FahhColors.stealthSurface,
      onSecondaryContainer: FahhColors.stealthTextPrimary,
      tertiary: FahhColors.infoDark,
      onTertiary: FahhColors.jetBlack,
      tertiaryContainer: FahhColors.infoSurfaceDark,
      onTertiaryContainer: FahhColors.infoDark,
      error: FahhColors.dangerDark,
      onError: Colors.white,
      errorContainer: FahhColors.dangerSurfaceDark,
      onErrorContainer: FahhColors.dangerDark,
      surface: FahhColors.stealthSurface,
      onSurface: FahhColors.stealthTextPrimary,
      surfaceContainerLowest: FahhColors.stealthCanvas,
      surfaceContainerLow: FahhColors.stealthSurfaceSubtle,
      surfaceContainer: FahhColors.stealthSurface,
      surfaceContainerHigh: FahhColors.stealthSurfaceElevated,
      onSurfaceVariant: FahhColors.stealthTextSecondary,
      outline: FahhColors.stealthBorder,
      outlineVariant: FahhColors.stealthDivider,
      shadow: Color(0x99000000),
      scrim: Color(0xB3000000),
      inverseSurface: FahhColors.stealthTextPrimary,
      onInverseSurface: FahhColors.stealthCanvas,
      inversePrimary: FahhColors.goldenYellowRich,
    );

    final textTheme = FahhTypography.buildTextTheme(
      primaryInk: FahhColors.stealthTextPrimary,
      secondaryInk: FahhColors.stealthTextSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FahhColors.stealthCanvas,
      textTheme: textTheme,
      extensions: const [FahhAdaptiveTokens.captain],
      appBarTheme: AppBarTheme(
        backgroundColor: FahhColors.stealthCanvas,
        foregroundColor: FahhColors.stealthTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: FahhBrandingConfig.topAppBarHeight,
        systemOverlayStyle: FahhBrandingConfig.captainOverlayStyle,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(
          color: FahhColors.stealthTextPrimary,
          size: 22,
        ),
      ),
      cardTheme: CardThemeData(
        color: FahhColors.stealthSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: FahhColors.stealthBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: FahhColors.goldenYellowElectric,
          foregroundColor: FahhColors.jetBlack,
          disabledBackgroundColor: FahhColors.stealthSurfaceElevated,
          disabledForegroundColor: FahhColors.subtleGrey,
          elevation: 0,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FahhColors.goldenYellowElectric,
          foregroundColor: FahhColors.jetBlack,
          disabledBackgroundColor: FahhColors.stealthSurfaceElevated,
          disabledForegroundColor: FahhColors.textMuted,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FahhColors.goldenYellowElectric,
          side: const BorderSide(
            color: FahhColors.goldenYellowElectric,
            width: 1.5,
          ),
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            color: FahhColors.goldenYellowElectric,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FahhColors.stealthSurfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: FahhColors.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FahhColors.stealthBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FahhColors.stealthBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: FahhColors.goldenYellowElectric,
            width: 1.75,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: FahhColors.dangerDark,
            width: 1.5,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: FahhColors.goldenYellowElectric,
        inactiveTrackColor: FahhColors.stealthSurfaceElevated,
        thumbColor: FahhColors.goldenYellowElectric,
        overlayColor: FahhColors.goldenYellowElectric.withValues(alpha: 0.24),
        trackHeight: 7,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: FahhColors.stealthSurfaceElevated,
        selectedColor: FahhColors.goldenYellowElectric,
        labelStyle: textTheme.labelLarge!,
        side: const BorderSide(color: FahhColors.stealthBorder),
        shape: const StadiumBorder(),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FahhColors.stealthSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: FahhColors.stealthSurface,
        indicatorColor: FahhColors.goldenYellowTintDark,
        labelTextStyle: WidgetStatePropertyAll(textTheme.bodySmall),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: FahhColors.goldenYellowElectric, size: 22),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.jetBlack
              : FahhColors.stealthTextSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.goldenYellowElectric
              : FahhColors.stealthSurfaceElevated;
        }),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.goldenYellowElectric
              : Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll<Color>(FahhColors.jetBlack),
        side: const BorderSide(color: FahhColors.stealthBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? FahhColors.goldenYellowElectric
              : FahhColors.stealthTextSecondary;
        }),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: FahhColors.goldenYellowElectric,
          minimumSize: const Size(48, 44),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: FahhColors.goldenYellowElectric,
        foregroundColor: FahhColors.jetBlack,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? FahhColors.goldenYellowElectric
                : Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? FahhColors.jetBlack
                : FahhColors.stealthTextSecondary;
          }),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: FahhColors.stealthBorder),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          textStyle: WidgetStatePropertyAll<TextStyle?>(textTheme.labelLarge),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: FahhColors.stealthSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: FahhColors.goldenYellowElectric,
        linearTrackColor: FahhColors.stealthBorder,
        circularTrackColor: FahhColors.stealthBorder,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: FahhColors.stealthSurfaceElevated,
          border: Border.all(color: FahhColors.stealthBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: FahhColors.stealthTextPrimary,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FahhColors.stealthDivider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FahhColors.stealthSurfaceElevated,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: FahhColors.stealthTextPrimary,
        ),
        actionTextColor: FahhColors.goldenYellowElectric,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

/// Ergonomic access to the active FAHH mode inside a widget tree.
extension FahhThemeContextX on BuildContext {
  /// Adaptive map, OTP, detour, and payout tokens for the active mode.
  FahhAdaptiveTokens get fahhTokens =>
      Theme.of(this).extension<FahhAdaptiveTokens>() ??
      FahhAdaptiveTokens.consumer;

  FahhAppMode get fahhMode => fahhTokens.mode;

  bool get isFahhCaptainMode => fahhTokens.isCaptainMode;

  /// True whenever the active theme uses dark surfaces — Captain mode or the
  /// automatic Night appearance for Senders.
  bool get isFahhDarkUi => Theme.of(this).brightness == Brightness.dark;

  /// Sender surface that switched to dark because of the time-of-day setting.
  bool get isFahhNightMode => isFahhDarkUi && !isFahhCaptainMode;

  /// Adaptive surface palette so shared widgets stay readable day and night.
  Color get fahhCanvas =>
      isFahhDarkUi ? FahhColors.stealthCanvas : FahhColors.daylightCanvas;
  Color get fahhSurface =>
      isFahhDarkUi ? FahhColors.stealthSurface : FahhColors.daylightSurface;
  Color get fahhSurfaceSubtle => isFahhDarkUi
      ? FahhColors.stealthSurfaceElevated
      : FahhColors.daylightSurfaceSubtle;
  Color get fahhBorder =>
      isFahhDarkUi ? FahhColors.stealthBorder : FahhColors.daylightBorder;
  Color get fahhTextPrimary =>
      isFahhDarkUi ? FahhColors.stealthTextPrimary : FahhColors.jetBlack;
  Color get fahhTextSecondary =>
      isFahhDarkUi ? FahhColors.stealthTextSecondary : FahhColors.mutedSlate;
}
