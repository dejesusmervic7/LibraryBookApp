import '../sanitizers/input_sanitizer.dart';

// Re-export so the auth screen can still import from one place.
export '../sanitizers/input_sanitizer.dart' show InputSanitizer;

class ValidationResult {
  const ValidationResult.valid(this.message)
      : isValid = true,
        error = null;

  const ValidationResult.invalid(this.error)
      : isValid = false,
        message = null;

  final bool isValid;
  final String? message;
  final String? error;
}

class BookValidators {
  const BookValidators._();

  static const minTitleLength = 2;
  static const maxTitleLength = 150;
  static const minAuthorLength = 2;
  static const maxAuthorLength = 100;
  static const minGenreLength = 2;
  static const maxGenreLength = 60;
  static const maxDescriptionLength = 3000;

  static ValidationResult title(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Title contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.isEmpty) {
      return const ValidationResult.invalid('Title is required.');
    }
    if (sanitized.length < minTitleLength) {
      return const ValidationResult.invalid('Title too short (min 2 chars).');
    }
    if (sanitized.length > maxTitleLength) {
      return const ValidationResult.invalid('Title too long (max 150 chars).');
    }
    return const ValidationResult.valid('Valid title.');
  }

  static ValidationResult author(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Author contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.isEmpty) {
      return const ValidationResult.invalid('Author is required.');
    }
    if (sanitized.length < minAuthorLength) {
      return const ValidationResult.invalid('Author too short (min 2 chars).');
    }
    if (sanitized.length > maxAuthorLength) {
      return const ValidationResult.invalid('Author too long (max 100 chars).');
    }
    return const ValidationResult.valid('Valid author.');
  }

  static ValidationResult genre(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Genre contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.isEmpty) {
      return const ValidationResult.invalid('Genre is required.');
    }
    if (sanitized.length < minGenreLength) {
      return const ValidationResult.invalid('Genre too short (min 2 chars).');
    }
    if (sanitized.length > maxGenreLength) {
      return const ValidationResult.invalid('Genre too long (max 60 chars).');
    }
    return const ValidationResult.valid('Valid genre.');
  }

  static ValidationResult description(String value) {
    if (InputSanitizer.containsBlockedPattern(value)) {
      return const ValidationResult.invalid('Description contains unsafe text.');
    }
    final sanitized = InputSanitizer.sanitize(value);
    if (sanitized.length > maxDescriptionLength) {
      return const ValidationResult.invalid('Description too long (max 3000 chars).');
    }
    return const ValidationResult.valid('Description is valid.');
  }

  static ValidationResult rating(int? value) {
    if (value == null) return const ValidationResult.valid('No rating set.');
    if (value < 1 || value > 5) {
      return const ValidationResult.invalid('Rating must be between 1 and 5.');
    }
    return const ValidationResult.valid('Valid rating.');
  }

  static bool canSave({
    required String title,
    required String author,
    required String genre,
    String description = '',
    int? rating,
  }) {
    return BookValidators.title(title).isValid &&
        BookValidators.author(author).isValid &&
        BookValidators.genre(genre).isValid &&
        BookValidators.description(description).isValid &&
        BookValidators.rating(rating).isValid;
  }
}
