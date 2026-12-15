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

  static String? email(String? value) {
    final base = required(value, field: 'Email');
    if (base != null) return base;
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value!.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? phoneNational(String? value) {
    final base = required(value, field: 'Phone number');
    if (base != null) return base;
    final digits = value!.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 12) {
      return 'Enter a valid phone number';
    }
    return null;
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
    if (amount > max) return 'You only have PKR ${max.toStringAsFixed(0)} available';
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
