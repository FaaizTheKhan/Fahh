import 'package:intl/intl.dart';

/// FAHH money, phone, date and distance formatting.
///
/// Wireframe rules:
/// * integer rupees show no decimals (`PKR 420`),
/// * wallet balances always show two (`PKR 4,850.00`),
/// * tabular figures for every amount.
abstract final class FahhFormat {
  static final NumberFormat _integer = NumberFormat('#,##0', 'en_PK');
  static final NumberFormat _decimal = NumberFormat('#,##0.00', 'en_PK');
  static final DateFormat _shortDate = DateFormat('d MMM, h:mm a');
  static final DateFormat _day = DateFormat('d MMM');
  static final DateFormat _time = DateFormat('h:mm a');

  static String pkr(num? amount, {bool decimals = false}) {
    if (amount == null) return 'PKR —';
    return 'PKR ${decimals ? _decimal.format(amount) : _integer.format(amount)}';
  }

  static String amountOnly(num? amount, {bool decimals = false}) {
    if (amount == null) return '—';
    return decimals ? _decimal.format(amount) : _integer.format(amount);
  }

  static String signedPkr(num? amount, {bool decimals = false}) {
    if (amount == null) return 'PKR —';
    final sign = amount < 0 ? '−' : '+';
    return '$sign PKR ${decimals ? _decimal.format(amount.abs()) : _integer.format(amount.abs())}';
  }

  static String dateTime(DateTime? value) =>
      value == null ? '—' : _shortDate.format(value.toLocal());

  static String day(DateTime? value) =>
      value == null ? '—' : _day.format(value.toLocal());

  static String time(DateTime? value) =>
      value == null ? '—' : _time.format(value.toLocal());

  static String relative(DateTime? value) {
    if (value == null) return '—';
    final diff = DateTime.now().difference(value.toLocal());
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return day(value);
  }

  /// E.164-ish normaliser for +92 style numbers. Supabase phone auth requires
  /// E.164, and users type `0300...` locally.
  static String normalisePhone(String countryCode, String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final code = countryCode.replaceAll('+', '');
    var national = digits;
    if (countryCode == '+92' && national.startsWith('0')) {
      national = national.substring(1);
    }
    if (national.startsWith(code)) {
      national = national.substring(code.length);
    }
    return '+$code$national';
  }

  /// Normalise an email address: trim whitespace and lowercase.
  static String normaliseEmail(String raw) {
    return raw.trim().toLowerCase();
  }

  static String maskPhone(String? phone) {
    if (phone == null || phone.isEmpty) return '—';
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 6) return phone;
    final visible = digits.substring(digits.length - 3);
    return '${phone.startsWith('+') ? '+' : ''}••• ••• $visible';
  }

  static String initials(String? name) {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return 'F';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  static String titleCase(String value) {
    return value
        .toLowerCase()
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }
}
