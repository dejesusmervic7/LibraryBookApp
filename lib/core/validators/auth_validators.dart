import '../sanitizers/input_sanitizer.dart';
import 'book_validators.dart';

class AuthValidators {
  const AuthValidators._();

  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String normalizeEmail(String value) {
    return InputSanitizer.sanitize(value).toLowerCase();
  }

  static ValidationResult email(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Email contains unsafe text.');
    }
    final normalized = normalizeEmail(value);
    if (normalized.isEmpty) {
      return const ValidationResult.invalid('Email required.');
    }
    if (!_emailPattern.hasMatch(normalized)) {
      return const ValidationResult.invalid('Enter a valid email address.');
    }
    return const ValidationResult.valid('Valid email.');
  }

  static ValidationResult name(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Name contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.isEmpty) {
      return const ValidationResult.invalid('Name required.');
    }
    if (sanitized.length < 2) {
      return const ValidationResult.invalid('Name too short.');
    }
    if (sanitized.length > 80) {
      return const ValidationResult.invalid('Name too long.');
    }
    return const ValidationResult.valid('Valid name.');
  }

  static PasswordValidation password(String value) {
    return PasswordValidation(
      hasMinLength: value.length >= 8,
      hasMaxLength: value.length <= 64,
      hasUppercase: RegExp(r'[A-Z]').hasMatch(value),
      hasLowercase: RegExp(r'[a-z]').hasMatch(value),
      hasNumber: RegExp(r'\d').hasMatch(value),
      hasSpecial: RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\;/`~]').hasMatch(value),
    );
  }

  static ValidationResult confirmPassword(String password, String confirm) {
    if (confirm.isEmpty) {
      return const ValidationResult.invalid('Confirm your password.');
    }
    if (password != confirm) {
      return const ValidationResult.invalid('Passwords do not match.');
    }
    return const ValidationResult.valid('Passwords match.');
  }
}

class PasswordValidation {
  const PasswordValidation({
    required this.hasMinLength,
    required this.hasMaxLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasNumber,
    required this.hasSpecial,
  });

  final bool hasMinLength;
  final bool hasMaxLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasNumber;
  final bool hasSpecial;

  bool get isValid {
    return hasMinLength &&
        hasMaxLength &&
        hasUppercase &&
        hasLowercase &&
        hasNumber &&
        hasSpecial;
  }
}
