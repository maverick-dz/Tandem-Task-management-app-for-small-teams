import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/constraints/neon_constraints.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';

void main() {
  group('constants', () {
    test('the invite alphabet has 32 characters and no I, O, 0, 1', () {
      expect(inviteCodeAlphabet, hasLength(32));
      for (final excluded in <String>['I', 'O', '0', '1']) {
        expect(inviteCodeAlphabet.contains(excluded), isFalse);
      }
    });

    test('every alphabet character is accepted by the pattern', () {
      for (final char in inviteCodeAlphabet.split('')) {
        expect(inviteCodePattern.hasMatch(char * inviteCodeLength), isTrue);
      }
    });
  });

  group('validateFullName', () {
    test('empty and blank are required', () {
      expect(validateFullName(''), FieldIssue.required);
      expect(validateFullName('   '), FieldIssue.required);
    });

    test('one character is too short, two are fine (Neon: 2 to 120)', () {
      expect(validateFullName('A'), FieldIssue.tooShort);
      expect(validateFullName(' A '), FieldIssue.tooShort);
      expect(validateFullName('Al'), isNull);
    });

    test('120 characters pass, 121 are too long, after trimming', () {
      expect(validateFullName('a' * 120), isNull);
      expect(validateFullName('  ${'a' * 120}  '), isNull);
      expect(validateFullName('a' * 121), FieldIssue.tooLong);
    });

    test('characters are counted as code points, so emoji count once', () {
      expect(validateFullName('😀' * 120), isNull);
      expect(validateFullName('😀' * 121), FieldIssue.tooLong);
    });

    test('accepts Arabic and mixed Arabic and Latin names', () {
      expect(validateFullName('أمينة بن علي'), isNull);
      expect(validateFullName('أمينة Ben Ali'), isNull);
    });
  });

  group('validateEmail and normalizeEmail', () {
    test('empty is required', () {
      expect(validateEmail(''), FieldIssue.required);
      expect(validateEmail('   '), FieldIssue.required);
    });

    test('accepts simple addresses and trims', () {
      expect(validateEmail('a@b.c'), isNull);
      expect(validateEmail('  amina@tandem.example  '), isNull);
    });

    test('rejects what the Neon pattern rejects', () {
      for (final bad in <String>[
        'amina',
        'amina@',
        '@tandem.example',
        'amina@tandem',
        'amina@@tandem.example',
        'am ina@tandem.example',
        'amina@tan dem.example',
      ]) {
        expect(validateEmail(bad), FieldIssue.invalidFormat, reason: bad);
      }
    });

    test('normalizeEmail trims and lower-cases', () {
      expect(normalizeEmail('  Amina@Tandem.EXAMPLE '), 'amina@tandem.example');
    });
  });

  group('validatePassword', () {
    test('empty is required', () {
      expect(validatePassword(''), FieldIssue.required);
    });

    test('shorter than $passwordMinLength is too short', () {
      expect(validatePassword('1234567'), FieldIssue.tooShort);
    });

    test('$passwordMinLength characters pass, with no composition rules', () {
      expect(validatePassword('12345678'), isNull);
      expect(validatePassword('aaaaaaaa'), isNull);
    });

    test('is not trimmed: spaces count', () {
      expect(validatePassword('       '), FieldIssue.tooShort);
      expect(validatePassword('        '), isNull);
    });
  });

  group('validatePasswordConfirmation', () {
    test('empty is required', () {
      expect(validatePasswordConfirmation('abcdefgh', ''), FieldIssue.required);
    });

    test('different values mismatch, equal values pass', () {
      expect(
        validatePasswordConfirmation('abcdefgh', 'abcdefgH'),
        FieldIssue.mismatch,
      );
      expect(validatePasswordConfirmation('abcdefgh', 'abcdefgh'), isNull);
    });
  });

  group('validateTeamName', () {
    test('empty and blank are required', () {
      expect(validateTeamName(''), FieldIssue.required);
      expect(validateTeamName('   '), FieldIssue.required);
    });

    test('one character passes (Neon: 1 to 80)', () {
      expect(validateTeamName('A'), isNull);
    });

    test('80 characters pass, 81 are too long, after trimming', () {
      expect(validateTeamName('a' * 80), isNull);
      expect(validateTeamName(' ${'a' * 80} '), isNull);
      expect(validateTeamName('a' * 81), FieldIssue.tooLong);
    });

    test('accepts Arabic names', () {
      expect(validateTeamName('مشروع التخرج'), isNull);
    });
  });

  group('invite codes', () {
    test('normalizeInviteCode removes spaces and hyphens and upper-cases', () {
      expect(normalizeInviteCode('qx47mp'), 'QX47MP');
      expect(normalizeInviteCode(' QX4-7MP '), 'QX47MP');
      expect(normalizeInviteCode('qx 47 mp'), 'QX47MP');
    });

    test('normalizeInviteCode upper-cases only ASCII letters', () {
      expect(normalizeInviteCode('ßßßßßß'), 'ßßßßßß');
    });

    test('valid codes pass, also pasted ones', () {
      for (final code in <String>['QX47MP', 'HT6NQ2', 'qx47mp', ' QX4-7MP ']) {
        expect(validateInviteCode(code), isNull, reason: code);
      }
    });

    test('empty is required', () {
      expect(validateInviteCode(''), FieldIssue.required);
      expect(validateInviteCode(' - '), FieldIssue.required);
    });

    test(
      'excluded characters, wrong length and odd characters are invalid',
      () {
        for (final bad in <String>[
          'AB10OI',
          'ABCDE',
          'ABCDEFG',
          'QX47M!',
          'ßßßßßß',
          'ٱلعربية',
        ]) {
          expect(
            validateInviteCode(bad),
            FieldIssue.invalidFormat,
            reason: bad,
          );
        }
      },
    );
  });
}
