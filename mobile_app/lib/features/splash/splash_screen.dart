import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/theme/fahh_theme.dart';

/// Screen 01 — Golden Yellow splash with the supplied scooter artwork.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _timer = Timer(const Duration(milliseconds: 2200), _continue);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_navigating || !mounted) return;
    _navigating = true;
    _timer?.cancel();

    if (ref.read(sessionProvider) == null) {
      if (mounted) context.go('/login');
      return;
    }

    try {
      final profile = await ref
          .read(profileProvider.future)
          .timeout(const Duration(seconds: 6));
      if (!mounted) return;
      context.go(
        profile != null && profile.isProfileComplete
            ? '/app/home'
            : '/profile-setup',
      );
    } on Object {
      if (mounted) context.go('/profile-setup');
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Scaffold(
      backgroundColor: FahhBrandingConfig.splashBackground,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: FahhBrandingConfig.splashOverlayStyle,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _continue,
          child: SafeArea(
            child: Center(
              child: SizedBox.expand(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),
                    FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _controller,
                        curve: const Interval(0, 0.7, curve: Curves.easeOut),
                      ),
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.92, end: 1).animate(
                          CurvedAnimation(
                            parent: _controller,
                            curve: Curves.easeOutBack,
                          ),
                        ),
                        child: Image.asset(
                          FahhBrandingConfig.splashArtworkAssetPath,
                          height: 210,
                          fit: BoxFit.contain,
                          semanticLabel: 'FAHH scooter emblem',
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // FAHH wordmark — rendered only once, below the scooter logo.
                    Text(
                      'FAHH',
                      style: FahhTypography.wordmarkStyle(
                        color: FahhBrandingConfig.splashInk,
                        fontSize: 62,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0, 0.4),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: _controller,
                              curve: const Interval(
                                0.25,
                                1,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                          ),
                      child: FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _controller,
                          curve: const Interval(0.25, 1),
                        ),
                        child: Text(
                          FahhBrandingConfig.splashTagline,
                          textAlign: TextAlign.center,
                          style: FahhTypography.taglineStyle(
                            color: FahhBrandingConfig.splashInk,
                            fontSize: 15,
                          ).copyWith(letterSpacing: 1.2),
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    if (!AppConfig.isSupabaseConfigured)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: FahhColors.jetBlack.withValues(alpha: 0.16),
                          ),
                        ),
                        child: const Text(
                          'Supabase is not configured. Add SUPABASE_URL and '
                          'SUPABASE_PUBLISHABLE_KEY to connect FAHH.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: FahhColors.jetBlack,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Loading spinner with guaranteed timeout fallback.
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: reduceMotion
                          ? const _SplashDot()
                          : const CircularProgressIndicator(
                              strokeWidth: 2.6,
                              valueColor: AlwaysStoppedAnimation(
                                FahhColors.jetBlack,
                              ),
                              backgroundColor: Color(0x33FFFFFF),
                            ),
                    ),
                    const SizedBox(height: 12),
                    // Full-width tap prompt — tap once initialization finishes.
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _navigating || !mounted ? null : _continue,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 8,
                          ),
                        ),
                        child: Text(
                          'Tap to continue',
                          style: TextStyle(
                            color: FahhColors.jetBlack.withValues(alpha: 0.6),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashDot extends StatelessWidget {
  const _SplashDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: FahhColors.jetBlack,
        shape: BoxShape.circle,
      ),
    );
  }
}
