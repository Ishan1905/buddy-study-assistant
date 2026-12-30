import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/core/utils/validators.dart';

void main() {
  group('AppValidators', () {
    test('requiredField rejects null, empty, and whitespace', () {
      expect(AppValidators.requiredField(null, fieldName: 'Title'), isNotNull);
      expect(AppValidators.requiredField('', fieldName: 'Title'), isNotNull);
      expect(AppValidators.requiredField('   ', fieldName: 'Title'), isNotNull);
      expect(AppValidators.requiredField('Study', fieldName: 'Title'), isNull);
    });

    test('email validates format correctly', () {
      expect(AppValidators.email(''), isNotNull);
      expect(AppValidators.email('not-an-email'), isNotNull);
      expect(AppValidators.email('alex@domain'), isNotNull);
      expect(AppValidators.email('alex@university.edu'), isNull);
      expect(AppValidators.email('  alex.r+study@mail.co.uk  '), isNull);
    });

    test('password enforces minimum length', () {
      expect(AppValidators.password(''), isNotNull);
      expect(AppValidators.password('12345'), isNotNull);
      expect(AppValidators.password('123456'), isNull);
      expect(AppValidators.password('short', minLength: 8), isNotNull);
    });

    test('confirmPassword checks exact equality', () {
      expect(AppValidators.confirmPassword('', 'secret1'), isNotNull);
      expect(AppValidators.confirmPassword('secret2', 'secret1'), isNotNull);
      expect(AppValidators.confirmPassword('secret1', 'secret1'), isNull);
    });
  });
}
