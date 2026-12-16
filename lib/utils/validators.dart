/// Simple, reusable form validators. Each returns an error text or null if valid.
class Validators {
  Validators._();

  static String? requiredField(String? v, [String field = 'This field']) {
    if (v == null || v.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? fullName(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your full name';
    if (v.trim().length < 2) return 'Name is too short';
    if (v.trim().length > 60) return 'Name is too long';
    return null;
  }

  static String? age(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your age';
    final n = int.tryParse(v.trim());
    if (n == null) return 'Age must be a number';
    if (n < 14 || n > 70) return 'Enter an age between 14 and 70';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your email';
    final ok = RegExp(r'^[\w\-.+]+@([\w\-]+\.)+[\w\-]{2,}$').hasMatch(v.trim());
    return ok ? null : 'Enter a valid email address';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Please enter your password';
    if (v.length < 6) return 'Use at least 6 characters';
    return null;
  }

  /// Local phone number without country code (7 to 12 digits).
  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your phone number';
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 12) return 'Enter a valid phone number';
    return null;
  }

  static String? company(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Enter a company name (or type "General")';
    }
    if (v.trim().length < 2) return 'Company name is too short';
    return null;
  }

  /// Optional 6-character referral code.
  static String? referral(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final ok = RegExp(r'^[A-Za-z0-9]{6}$').hasMatch(v.trim());
    return ok ? null : 'Referral code has 6 letters or numbers';
  }

  static String? otp(String? v) {
    if (v == null || v.length != 6) return 'Enter the 6-digit code';
    return null;
  }
}
