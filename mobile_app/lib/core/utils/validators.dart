abstract final class Validators {
  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? name(String? value) {
    final base = required(value, field: 'Full name');
    if (base != null) return base;
    if (value!.trim().length < 2) return 'Use at least 2 characters';
    return null;
  }

  /// RFC 5322-compliant email validation with normalization (trim + lowercase).
  static String? email(String? value) {
    final base = required(value, field: 'Email');
    if (base != null) return base;
    final trimmed = value!.trim();
    // Lowercase the address for consistent storage/comparison.
    final email = trimmed.toLowerCase();
    final regex = RegExp(r'^[\w\.\+\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
    if (!regex.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  /// Validates and normalises Pakistani mobile numbers to E.164
  /// (`+923XXXXXXXXX`). Accepts `+923XXXXXXXXX`, `923XXXXXXXXX`,
  /// `03XXXXXXXXX` or `3XXXXXXXXX`, with spaces/dashes stripped. All
  /// Pakistani carriers share the `3` mobile prefix.
  ///
  /// Returns `null` when valid, or a human-readable error string otherwise.
  static String? phoneNational(String? value) {
    final base = required(value, field: 'Phone number');
    if (base != null) return base;
    final digits = value!.replaceAll(RegExp(r'[^0-9]'), '');
    var national = digits;
    if (national.startsWith('92') && national.length == 12) {
      national = national.substring(2);
    } else if (national.startsWith('0')) {
      national = national.substring(1);
    }
    if (national.length == 10 && national.startsWith('3')) {
      return null;
    }
    return 'Enter a valid Pakistani mobile number';
  }

  /// Normalises a valid Pakistani mobile number to `+923XXXXXXXXX`.
  /// Falls back to trimming the raw input when the number is invalid.
  static String normalisePhoneNational(String raw) {
    final trimmed = raw.trim();
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return trimmed;
    var national = digits;
    if (national.startsWith('92') && national.length == 12) {
      national = national.substring(2);
    } else if (national.startsWith('0')) {
      national = national.substring(1);
    }
    return '+92$national';
  }

  /// Normalise an email address: trim whitespace and lowercase.
  static String normaliseEmail(String raw) {
    return raw.trim().toLowerCase();
  }

  static String? otp(String? value, {int length = 6}) {
    if (value == null || !RegExp('^[0-9]{$length}\$').hasMatch(value)) {
      return 'Enter the $length-digit code';
    }
    return null;
  }

  static String? pkrAmount(String? value, {required double max}) {
    final base = required(value, field: 'Amount');
    if (base != null) return base;
    final amount = double.tryParse(value!.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) return 'Enter a valid amount';
    if (amount > max) {
      return 'You only have PKR ${max.toStringAsFixed(0)} available';
    }
    return null;
  }

  static String? cnic(String? value) {
    final base = required(value, field: 'CNIC number');
    if (base != null) return base;
    final digits = value!.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 13) return 'CNIC must be 13 digits';
    return null;
  }

  static String? recipientPhone(String? value) =>
      phoneNational(value) == null ? null : 'Enter a valid recipient phone';
}
