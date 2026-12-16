import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/fahh_theme.dart';

/// Signed, short-lived URL for a private storage object.
///
/// Both buckets are private, so DB columns store object paths and every display
/// mints a signed URL. The result is cached for the widget's lifetime by
/// Riverpod (auto-disposed when the image leaves the tree).
final signedStorageUrlProvider = FutureProvider.autoDispose
    .family<String?, ({String bucket, String path})>(
      (ref, key) =>
          ref.watch(storageServiceProvider).signedUrl(key.bucket, key.path),
    );

class NetworkStorageImage extends ConsumerWidget {
  const NetworkStorageImage({
    super.key,
    required this.bucket,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
    this.placeholderIcon = Icons.image_outlined,
  });

  final String bucket;
  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = (path ?? '').trim();
    final radius = BorderRadius.circular(borderRadius);
    if (value.isEmpty || value == 'pending') {
      return _Placeholder(
        width: width,
        height: height,
        radius: radius,
        icon: placeholderIcon,
        label: 'No photo',
      );
    }

    final asyncUrl = ref.watch(
      signedStorageUrlProvider((bucket: bucket, path: value)),
    );

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: asyncUrl.when(
          loading: () => const _Loading(),
          error: (error, stack) => _Placeholder(
            width: width,
            height: height,
            radius: radius,
            icon: Icons.broken_image_outlined,
            label: 'Photo unavailable',
          ),
          data: (url) {
            if (url == null) {
              return _Placeholder(
                width: width,
                height: height,
                radius: radius,
                icon: Icons.lock_outline,
                label: 'Photo access expired',
              );
            }
            return Image.network(
              url,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (context, error, stack) => _Placeholder(
                width: width,
                height: height,
                radius: radius,
                icon: Icons.image_not_supported_outlined,
                label: 'Could not load',
              ),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const _Loading();
              },
            );
          },
        ),
      ),
    );
  }
}

class ParcelPhoto extends StatelessWidget {
  const ParcelPhoto({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
  });

  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return NetworkStorageImage(
      bucket: AppConfig.parcelPhotoBucket,
      path: path,
      width: width,
      height: height,
      fit: fit,
      borderRadius: borderRadius,
      placeholderIcon: Icons.inventory_2_outlined,
    );
  }
}

class KycDocumentPhoto extends StatelessWidget {
  const KycDocumentPhoto({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
  });

  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return NetworkStorageImage(
      bucket: AppConfig.kycBucket,
      path: path,
      width: width,
      height: height,
      fit: fit,
      borderRadius: borderRadius,
      placeholderIcon: Icons.badge_outlined,
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      color: context.isFahhDarkUi
          ? FahhColors.stealthSurfaceSubtle
          : FahhColors.daylightSurfaceSubtle,
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.label,
    required this.radius,
    this.width,
    this.height,
  });

  final IconData icon;
  final String label;
  final BorderRadius radius;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhDarkUi;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: captain
            ? FahhColors.stealthSurfaceSubtle
            : FahhColors.daylightSurfaceSubtle,
        borderRadius: radius,
        border: Border.all(
          color: captain ? FahhColors.stealthBorder : FahhColors.daylightBorder,
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: FahhColors.subtleGrey),
          if ((height ?? 0) >= 60 || (width ?? 0) >= 90) ...[
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: FahhColors.subtleGrey,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
