import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../config/supabase_client.dart';
import '../utils/errors.dart';

/// Uploads to the two PRIVATE buckets defined in `001_fahh_init.sql`.
///
/// Path conventions are contractual:
/// * `fahh-parcel-photos/{parcel_id}/pre_seal.jpg`
/// * `fahh-parcel-photos/{parcel_id}/pod.jpg`
/// * `fahh-kyc-docs/{auth.uid()}/cnic_front.jpg` etc.
///
/// The database columns are named `*_url` but store the object **path**; signed
/// URLs are minted on read because the buckets are private.
class StorageService {
  StorageService(this._client);
  final SupabaseClient _client;

  static const int signedUrlTtlSeconds = 3600;

  Future<String> uploadParcelPhoto({
    required String parcelId,
    required XFile file,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    _guardConfigured();
    return _upload(
      bucket: AppConfig.parcelPhotoBucket,
      path: '$parcelId/$fileName',
      file: file,
      maxBytes: AppConfig.photoMaxBytes,
      onProgress: onProgress,
    );
  }

  Future<String> uploadKycDocument({
    required String userId,
    required XFile file,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    _guardConfigured();
    return _upload(
      bucket: AppConfig.kycBucket,
      path: '$userId/$fileName',
      file: file,
      maxBytes: AppConfig.kycMaxBytes,
      onProgress: onProgress,
    );
  }

  Future<String> _upload({
    required String bucket,
    required String path,
    required XFile file,
    required int maxBytes,
    void Function(double progress)? onProgress,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const FahhException(
        'EMPTY_FILE',
        'That photo is empty. Try again.',
      );
    }
    if (bytes.length > maxBytes) {
      throw const FahhException(
        'PHOTO_TOO_LARGE',
        'That photo is larger than 10 MB. Retake it with a closer, clearer shot.',
      );
    }
    final contentType = _contentType(file, bytes);
    onProgress?.call(0.15);
    final storage = _client.storage.from(bucket);
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: true),
    );
    onProgress?.call(1);
    return path;
  }

  Future<String?> signedUrl(String bucket, String? path) async {
    final value = (path ?? '').trim();
    if (value.isEmpty || value == 'pending') return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    try {
      return await _client.storage
          .from(bucket)
          .createSignedUrl(value, signedUrlTtlSeconds);
    } on Object {
      return null;
    }
  }

  Future<String?> parcelPhotoUrl(String? path) =>
      signedUrl(AppConfig.parcelPhotoBucket, path);

  Future<String?> kycDocumentUrl(String? path) =>
      signedUrl(AppConfig.kycBucket, path);

  void _guardConfigured() {
    if (!AppConfig.isSupabaseConfigured) {
      throw const FahhException(
        'SETUP_REQUIRED',
        'FAHH is not connected to Supabase yet. Add SUPABASE_URL and '
            'SUPABASE_ANON_KEY to mobile_app/.env (or pass --dart-define).',
      );
    }
    if (FahhSupabase.userId == null) {
      throw const FahhException(
        'AUTH_REQUIRED',
        'Please sign in again to upload photos.',
      );
    }
  }

  String _contentType(XFile file, List<int> bytes) {
    final mime = file.mimeType?.toLowerCase();
    if (mime != null && mime.startsWith('image/')) return mime;
    if (bytes.length > 12) {
      if (bytes[0] == 0xFF && bytes[1] == 0xD8) return 'image/jpeg';
      if (bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47) {
        return 'image/png';
      }
      if (bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46) {
        return 'image/webp';
      }
    }
    final path = file.path.toLowerCase();
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
