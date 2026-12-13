import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/utils/extensions.dart';

void main() {
  group('StringExtensions Tests', () {
    test('isValidEmail validates common email formats', () {
      expect('user@example.com'.isValidEmail, true);
      expect('first.last@domain.co'.isValidEmail, true);
      expect('invalid-email'.isValidEmail, false);
      expect('user@'.isValidEmail, false);
      expect('@domain.com'.isValidEmail, false);
      expect(''.isValidEmail, false);
    });

    test('capitalizeFirst capitalizes only the first character', () {
      expect('hello'.capitalizeFirst, 'Hello');
      expect('Hello'.capitalizeFirst, 'Hello');
      expect('a'.capitalizeFirst, 'A');
      expect(''.capitalizeFirst, '');
    });
  });

  group('NullableStringExtensions Tests', () {
    test('isNullOrBlank returns true for null, empty, or whitespace', () {
      const String? nullString = null;
      expect(nullString.isNullOrBlank, true);
      expect(''.isNullOrBlank, true);
      expect('   '.isNullOrBlank, true);
      expect('text'.isNullOrBlank, false);
      expect(' text '.isNullOrBlank, false);
    });
  });
}
