import 'package:fahh_app/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.required', () {
    test('rejects null, empty and whitespace-only values', () {
      expect(Validators.required(null), 'This field is required');
      expect(Validators.required(''), 'This field is required');
      expect(Validators.required('   '), 'This field is required');
    });

    test('accepts a non-empty value', () {
      expect(Validators.required('Ali'), isNull);
    });
  });

  group('Validators.name', () {
    test('requires at least two characters', () {
      expect(Validators.name('A'), 'Use at least 2 characters');
      expect(Validators.name('Ali'), isNull);
    });
  });

  group('Validators.email', () {
    test('accepts common addresses', () {
      expect(Validators.email('ali@example.com'), isNull);
      expect(Validators.email('a.b+tag@fahh.pk'), isNull);
    });

    test('rejects malformed addresses', () {
      expect(Validators.email('ali'), isNotNull);
      expect(Validators.email('ali@'), isNotNull);
      expect(Validators.email('ali @example.com'), isNotNull);
    });
  });

  group('Validators.phoneNational', () {
    test('accepts 9 to 12 digits with separators', () {
      expect(Validators.phoneNational('0300-1234567'), isNull);
      expect(Validators.phoneNational('+92 300 1234567'), isNull);
    });

    test('rejects too few digits', () {
      expect(Validators.phoneNational('12345'), isNotNull);
      expect(Validators.phoneNational('abcdefghij'), isNotNull);
    });
  });

  group('Validators.otp', () {
    test('accepts exactly six digits for login', () {
      expect(Validators.otp('123456'), isNull);
      expect(Validators.otp('12345'), isNotNull);
      expect(Validators.otp('12345a'), isNotNull);
    });

    test('honours a custom handshake length of four', () {
      expect(Validators.otp('1234', length: 4), isNull);
      expect(Validators.otp('12345', length: 4), isNotNull);
    });
  });

  group('Validators.pkrAmount', () {
    test('accepts positive amounts within the balance', () {
      expect(Validators.pkrAmount('500', max: 1000), isNull);
      expect(Validators.pkrAmount('1,250', max: 2000), isNull);
    });

    test('rejects zero, negatives, garbage and over-balance amounts', () {
      expect(Validators.pkrAmount('0', max: 1000), isNotNull);
      expect(Validators.pkrAmount('-5', max: 1000), isNotNull);
      expect(Validators.pkrAmount('abc', max: 1000), isNotNull);
      expect(Validators.pkrAmount('1500', max: 1000), isNotNull);
    });
  });

  group('Validators.cnic', () {
    test('requires exactly 13 digits regardless of separators', () {
      expect(Validators.cnic('42101-1234567-8'), isNull);
      expect(Validators.cnic('4210112345678'), isNull);
      expect(Validators.cnic('42101-1234567'), isNotNull);
    });
  });
}
