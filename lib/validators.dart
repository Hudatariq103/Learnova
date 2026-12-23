part of 'main.dart';

/// Format checks for the sign-up and login forms.
///
/// Every function returns `null` when the value is valid, or an error
/// message when it is not. This is exactly the shape Flutter's
/// `TextFormField.validator` expects, so the forms can use them directly.
/// AuthService runs the same checks again before saving anything, so
/// bad data cannot get in even if a screen forgets to validate.
class Validators {
  Validators._();

  /// Only emails that end with one of these are accepted.
  /// Change this list to match your university (for example '@students.au.edu.pk').
  static const universityDomains = ['.edu', '.edu.pk'];

  static final _emailPattern = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');
  static final _namePattern = RegExp(r"^[A-Za-z]+(?:(?:[.'-] ?| )[A-Za-z]+)*\.?$");
  static final _digitsOnly = RegExp(r'^[0-9]+$');

  static String? fullName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your full name';
    if (v.length < 3) return 'Name must be at least 3 characters';
    if (v.length > 50) return 'Name must be 50 characters or less';
    if (!_namePattern.hasMatch(v))
      return 'Use letters only (spaces, . \' - allowed between words)';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim().toLowerCase();
    if (v.isEmpty) return 'Please enter your university email';
    if (v.length > 100) return 'Email is too long';
    if (v.contains('..') || !_emailPattern.hasMatch(v))
      return 'Enter a valid email, e.g. name@university.edu';
    if (!universityDomains.any(v.endsWith))
      return 'Use your university email (ending in ${universityDomains.join(' or ')})';
    return null;
  }

  static String? registrationNumber(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your registration number';
    if (!_digitsOnly.hasMatch(v))
      return 'Registration number must contain digits only';
    if (v.length < 6 || v.length > 8)
      return 'Registration number must be 6 to 8 digits';
    return null;
  }

  static String? program(String? value) {
    if (value == null || value.trim().isEmpty)
      return 'Please choose your program and semester';
    return null;
  }

  /// Strong password rules used when creating an account.
  static String? newPassword(String? value, {String? email}) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please create a password';
    if (v.length < 8) return 'Password must be at least 8 characters';
    if (v.length > 64) return 'Password must be 64 characters or less';
    if (v.contains(' ')) return 'Password cannot contain spaces';
    if (!RegExp(r'[A-Z]').hasMatch(v))
      return 'Add at least one capital letter (A-Z)';
    if (!RegExp(r'[a-z]').hasMatch(v))
      return 'Add at least one small letter (a-z)';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Add at least one number (0-9)';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v))
      return 'Add at least one symbol, e.g. ! @ # \$';
    final user = (email ?? '').split('@').first.toLowerCase();
    if (user.length >= 3 && v.toLowerCase().contains(user))
      return 'Password should not contain your email name';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Please type your password again';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  /// Login only checks that a password was typed. Its strength was
  /// checked at sign-up, and a detailed rule here would leak hints.
  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Please enter your password';
    return null;
  }
}
