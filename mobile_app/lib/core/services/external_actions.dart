import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

/// External intents: dialler, SMS, WhatsApp, email and the open-source
/// navigation hand-off (`geo:` first, OpenStreetMap web as fallback).
abstract final class ExternalActions {
  static Future<bool> open(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    try {
      return await launchUrl(uri, mode: mode);
    } on Object {
      return false;
    }
  }

  static Future<bool> call(String phone) =>
      open(Uri(scheme: 'tel', path: phone));

  static Future<bool> sms(String phone, {String? body}) {
    return open(
      Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: body == null ? null : {'body': body},
      ),
    );
  }

  static Future<bool> whatsapp({String? phone, required String message}) {
    final digits = (phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final uri = digits.isEmpty
        ? Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}')
        : Uri.parse(
            'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
          );
    return open(uri);
  }

  static Future<bool> email(String to, {String? subject, String? body}) {
    return open(
      Uri(
        scheme: 'mailto',
        path: to,
        queryParameters: {
          if (subject != null) 'subject': subject,
          if (body != null) 'body': body,
        },
      ),
    );
  }

  static Future<bool> openOsm(LatLng point, {String? label}) {
    final encodedLabel = label == null
        ? ''
        : '&q=${Uri.encodeComponent(label)}';
    return open(
      Uri.parse(
        'https://www.openstreetmap.org/?mlat=${point.latitude}'
        '&mlon=${point.longitude}#map=17/${point.latitude}/${point.longitude}'
        '$encodedLabel',
      ),
    );
  }

  /// Open the device's maps app. Android receives a standards-based `geo:`
  /// URI; iOS receives Apple Maps because iOS has no `geo:` handler.
  /// Both are open-source-stack friendly (OSM web is the fallback).
  static Future<bool> navigateTo(LatLng point, {String? label}) async {
    final query = label == null
        ? '${point.latitude},${point.longitude}'
        : '${point.latitude},${point.longitude}(${Uri.encodeComponent(label)})';
    final geo = Uri.parse('geo:0,0?q=$query');
    if (await canLaunchUrl(geo)) {
      return open(geo);
    }
    final apple = Uri.parse(
      'https://maps.apple.com/?daddr=${point.latitude},${point.longitude}',
    );
    if (await canLaunchUrl(apple)) {
      return open(apple, mode: LaunchMode.platformDefault);
    }
    return openOsm(point, label: label);
  }

  static String liveTripLink(LatLng point, {String? reference}) {
    final id = reference == null
        ? ''
        : '&ref=${Uri.encodeComponent(reference)}';
    return 'https://www.openstreetmap.org/?mlat=${point.latitude}'
        '&mlon=${point.longitude}#map=17/${point.latitude}/${point.longitude}$id';
  }

  static Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  static Future<void> shareWhatsAppText(String text) =>
      shareText(text, subject: 'FAHH');

  static String sosMessage({
    required String userName,
    required LatLng point,
    String? tripReference,
  }) {
    final link = liveTripLink(point, reference: tripReference);
    return 'FAHH EMERGENCY SOS — $userName needs help. '
        'Live location: $link';
  }

  static String supportWhatsAppUrl() =>
      'https://wa.me/${AppConfig.supportWhatsApp}';
}
