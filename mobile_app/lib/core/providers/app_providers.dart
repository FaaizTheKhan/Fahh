import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_client.dart';
import '../repositories/auth_repository.dart';
import '../repositories/kyc_repository.dart';
import '../repositories/parcel_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/route_repository.dart';
import '../repositories/trip_repository.dart';
import '../repositories/wallet_repository.dart';
import '../services/location_service.dart';
import '../services/osrm_service.dart';
import '../services/photon_service.dart';
import '../services/preferences_service.dart';
import '../services/storage_service.dart';

export '../services/external_actions.dart';

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => FahhSupabase.client,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseClientProvider)),
);

final kycRepositoryProvider = Provider<KycRepository>(
  (ref) => KycRepository(ref.watch(supabaseClientProvider)),
);

final parcelRepositoryProvider = Provider<ParcelRepository>(
  (ref) => ParcelRepository(ref.watch(supabaseClientProvider)),
);

final routeRepositoryProvider = Provider<RouteRepository>(
  (ref) => RouteRepository(ref.watch(supabaseClientProvider)),
);

final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => TripRepository(ref.watch(supabaseClientProvider)),
);

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref.watch(supabaseClientProvider)),
);

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(ref.watch(supabaseClientProvider)),
);

final photonServiceProvider = Provider<PhotonService>((ref) {
  final service = PhotonService();
  ref.onDispose(service.dispose);
  return service;
});

final osrmServiceProvider = Provider<OsrmService>((ref) {
  final service = OsrmService();
  ref.onDispose(service.dispose);
  return service;
});

final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);

final preferencesServiceProvider = Provider<PreferencesService>(
  (ref) => PreferencesService(),
);
