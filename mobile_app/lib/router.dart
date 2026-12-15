import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/models/enums.dart';
import 'core/providers/auth_providers.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/profile_setup_screen.dart';
import 'features/captain/active_trip_screen.dart';
import 'features/captain/delivery_confirmation_screen.dart';
import 'features/captain/enroute_radar_screen.dart';
import 'features/captain/pickup_inspection_screen.dart';
import 'features/captain/route_setup_screen.dart';
import 'features/history/history_screen.dart';
import 'features/kyc/kyc_documents_screen.dart';
import 'features/kyc/kyc_pending_screen.dart';
import 'features/kyc/kyc_preview_screen.dart';
import 'features/kyc/kyc_selfie_screen.dart';
import 'features/kyc/kyc_transport_screen.dart';
import 'features/safety/safety_center_screen.dart';
import 'features/sender/active_tracking_screen.dart';
import 'features/sender/fare_estimator_screen.dart';
import 'features/sender/live_searching_screen.dart';
import 'features/sender/parcel_details_screen.dart';
import 'features/sender/pre_seal_camera_screen.dart';
import 'features/sender/safety_declaration_screen.dart';
import 'features/sender/sender_home_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/wallet/wallet_screen.dart';
import 'shell/app_shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'fahh-root');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(profileProvider, (_, _) => refresh.value++);
  ref.listen(captainVerificationProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final session = ref.read(sessionProvider);
      final profileAsync = ref.read(profileProvider);
      final profile = profileAsync.value;
      final onSplash = location == '/splash';
      final onLogin = location == '/login';
      final onProfileSetup = location == '/profile-setup';

      if (onSplash) return null;

      if (session == null) {
        return onLogin ? null : '/login';
      }

      if (profileAsync.isLoading && profile == null) {
        // The profile trigger can take a moment on first sign-in; keep the
        // current route and let screens render their loading state.
        return null;
      }

      if (profile == null || !profile.isProfileComplete) {
        return onProfileSetup ? null : '/profile-setup';
      }

      if (onLogin || onProfileSetup) return '/app/home';

      if (location == '/app' || location == '/app/') return '/app/home';

      if (location.startsWith('/captain/') &&
          !location.startsWith('/captain/kyc')) {
        final verification = ref.read(captainVerificationProvider).value;
        if (verification != null && !verification.isApproved) {
          return '/captain/kyc';
        }
        if (ref.read(modeProvider) != AppMode.captain) {
          return '/captain/kyc/pending';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/app/home',
            builder: (context, state) => const SenderHomeScreen(),
          ),
          GoRoute(
            path: '/app/history',
            builder: (context, state) => const HistoryScreen(),
          ),
          GoRoute(
            path: '/app/wallet',
            builder: (context, state) => const WalletScreen(),
          ),
          GoRoute(
            path: '/app/safety',
            builder: (context, state) => const SafetyCenterScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/create',
        builder: (context, state) {
          final type = state.uri.queryParameters['type'];
          return ParcelDetailsScreen(
            initialType: DeliveryType.fromDb(type),
          );
        },
      ),
      GoRoute(
        path: '/create/pre-seal',
        builder: (context, state) => const PreSealCameraScreen(),
      ),
      GoRoute(
        path: '/create/safety',
        builder: (context, state) => const SafetyDeclarationScreen(),
      ),
      GoRoute(
        path: '/create/fare',
        builder: (context, state) => const FareEstimatorScreen(),
      ),
      GoRoute(
        path: '/parcel/:id/searching',
        builder: (context, state) => LiveSearchingScreen(
          parcelId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/parcel/:id/tracking',
        builder: (context, state) => ActiveTrackingScreen(
          parcelId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/captain/kyc',
        builder: (context, state) => const KycPreviewScreen(),
      ),
      GoRoute(
        path: '/captain/kyc/transport',
        builder: (context, state) => const KycTransportScreen(),
      ),
      GoRoute(
        path: '/captain/kyc/documents',
        builder: (context, state) => const KycDocumentsScreen(),
      ),
      GoRoute(
        path: '/captain/kyc/selfie',
        builder: (context, state) => const KycSelfieScreen(),
      ),
      GoRoute(
        path: '/captain/kyc/pending',
        builder: (context, state) => const KycPendingScreen(),
      ),
      GoRoute(
        path: '/captain/route',
        builder: (context, state) => const RouteSetupScreen(),
      ),
      GoRoute(
        path: '/captain/radar/:routeId',
        builder: (context, state) => EnRouteRadarScreen(
          routeId: state.pathParameters['routeId']!,
        ),
      ),
      GoRoute(
        path: '/captain/trip',
        builder: (context, state) => const ActiveTripScreen(),
      ),
      GoRoute(
        path: '/captain/trip/:parcelId/pickup',
        builder: (context, state) => PickupInspectionScreen(
          parcelId: state.pathParameters['parcelId']!,
        ),
      ),
      GoRoute(
        path: '/captain/trip/:parcelId/delivery',
        builder: (context, state) => DeliveryConfirmationScreen(
          parcelId: state.pathParameters['parcelId']!,
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off_outlined, size: 48),
              const SizedBox(height: 12),
              const Text(
                'That FAHH route does not exist.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/app/home'),
                child: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  ref.onDispose(() {
    refresh.dispose();
    router.dispose();
  });
  return router;
});
