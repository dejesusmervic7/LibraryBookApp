import 'package:flutter_test/flutter_test.dart';
import 'package:book_library/core/sanitizers/input_sanitizer.dart';
import 'package:book_library/core/validators/auth_validators.dart';
import 'package:book_library/core/validators/book_validators.dart';

void main() {
  group('BookValidators', () {
    test('rejects empty and spaces-only title', () {
      expect(BookValidators.title('').isValid, isFalse);
      expect(BookValidators.title('   ').isValid, isFalse);
    });

    test('accepts valid title, author, genre and description', () {
      expect(BookValidators.title('The Hobbit').isValid, isTrue);
      expect(BookValidators.author('J.R.R. Tolkien').isValid, isTrue);
      expect(BookValidators.genre('Fantasy').isValid, isTrue);
      expect(BookValidators.description('A short book description.').isValid, isTrue);
    });

    test('rejects dangerous script protocol', () {
      expect(BookValidators.title("javascript('test')").isValid, isFalse);
      expect(BookValidators.description('<script>alert(1)</script>').isValid,
          isFalse);
    });
  });

  group('InputSanitizer', () {
    test('trims and compacts excessive whitespace', () {
      expect(InputSanitizer.sanitize('  hello    world  '), 'hello world');
    });

    test('removes hidden control characters and html tags', () {
      expect(InputSanitizer.sanitize('Hi\x00 <b>there</b>'), 'Hi there');
    });
  });

  group('AuthValidators', () {
    test('normalizes valid email', () {
      expect(AuthValidators.normalizeEmail(' Student@Gmail.COM '),
          'student@gmail.com');
      expect(AuthValidators.email('student@gmail.com').isValid, isTrue);
    });

    test('rejects invalid email examples', () {
      expect(AuthValidators.email('student@gmail').isValid, isFalse);
      expect(AuthValidators.email('@gmail.com').isValid, isFalse);
    });

    test('validates strong password checklist', () {
      final weak = AuthValidators.password('password');
      expect(weak.isValid, isFalse);
      expect(weak.hasNumber, isFalse);
      expect(weak.hasSpecial, isFalse);

      final strong = AuthValidators.password('Password1!');
      expect(strong.isValid, isTrue);
    });

    test('validates password confirmation', () {
      expect(AuthValidators.confirmPassword('Password1!', 'Password1!').isValid,
          isTrue);
      expect(AuthValidators.confirmPassword('Password1!', 'Password2!').isValid,
          isFalse);
    });
  });
}
