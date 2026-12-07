import 'package:cinelog/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateEmail', () {
    test('valid email', () {
      expect(validateEmail('user@example.com'), null);
    });

    test('valid email with subdomain', () {
      expect(validateEmail('a.b@sub.example.co.uk'), null);
    });

    test('required', () {
      expect(validateEmail(null), 'Email is required.');
      expect(validateEmail(''), 'Email is required.');
      expect(validateEmail('   '), 'Email is required.');
    });

    test('too long', () {
      expect(validateEmail('a${'b' * 250}@c.com'), 'Email is too long.');
    });

    test('no at sign', () {
      expect(validateEmail('userexample.com'), 'Enter a valid email address.');
    });

    test('multiple at signs', () {
      expect(validateEmail('a@b@c.com'), 'Enter a valid email address.');
    });

    test('dot missing in domain', () {
      expect(validateEmail('user@examplecom'), 'Enter a valid email address.');
    });
  });

  group('validateRegisterPassword', () {
    test('valid password', () {
      expect(validateRegisterPassword('Abcdef12'), null);
      expect(validateRegisterPassword('A' * 63 + '1'), null);
    });

    test('required', () {
      expect(validateRegisterPassword(null), 'Password is required.');
      expect(validateRegisterPassword(''), 'Password is required.');
    });

    test('too short', () {
      expect(
        validateRegisterPassword('Abc1'),
        'Password must be 8-64 characters.',
      );
    });

    test('too long', () {
      expect(
        validateRegisterPassword('A' * 65 + '1'),
        'Password must be 8-64 characters.',
      );
    });

    test('no letter', () {
      expect(
        validateRegisterPassword('12345678'),
        'Password must contain at least one letter.',
      );
    });

    test('no digit', () {
      expect(
        validateRegisterPassword('Abcdefgh'),
        'Password must contain at least one digit.',
      );
    });
  });

  group('validateLoginPassword', () {
    test('valid non-empty', () {
      expect(validateLoginPassword('x'), null);
    });

    test('required', () {
      expect(validateLoginPassword(null), 'Password is required.');
      expect(validateLoginPassword(''), 'Password is required.');
    });
  });

  group('validateDisplayName', () {
    test('valid display name', () {
      expect(validateDisplayName('Ada'), null);
      expect(validateDisplayName('Ada Lovelace'), null);
    });

    test('required', () {
      expect(validateDisplayName(null), 'Display name is required.');
      expect(validateDisplayName(''), 'Display name is required.');
      expect(validateDisplayName('   '), 'Display name is required.');
    });

    test('too short', () {
      expect(validateDisplayName('A'), 'Display name must be 2-40 characters.');
    });

    test('too long', () {
      expect(
        validateDisplayName('A' * 41),
        'Display name must be 2-40 characters.',
      );
    });

    test('boundary lengths', () {
      expect(validateDisplayName('A' * 2), null);
      expect(validateDisplayName('A' * 40), null);
    });
  });

  group('validateBio', () {
    test('valid bio', () {
      expect(validateBio(null), null);
      expect(validateBio(''), null);
      expect(validateBio('A short bio.'), null);
    });

    test('too long', () {
      expect(validateBio('A' * 161), 'Bio is too long.');
    });

    test('boundary', () {
      expect(validateBio('A' * 160), null);
    });
  });

  group('validateReviewText', () {
    test('valid review text', () {
      expect(validateReviewText(null), null);
      expect(validateReviewText('Great film.'), null);
    });

    test('too long', () {
      expect(validateReviewText('A' * 2001), 'Review is too long.');
    });

    test('boundary', () {
      expect(validateReviewText('A' * 2000), null);
    });
  });

  group('validateRating', () {
    test('valid ratings', () {
      expect(validateRating(0.5), null);
      expect(validateRating(1.0), null);
      expect(validateRating(3.5), null);
      expect(validateRating(5.0), null);
    });

    test('required', () {
      expect(validateRating(null), 'Rating is required.');
    });

    test('below min', () {
      expect(validateRating(0.0), 'Rating must be between 0.5 and 5.0.');
    });

    test('above max', () {
      expect(validateRating(5.5), 'Rating must be between 0.5 and 5.0.');
    });

    test('not a multiple of 0.5', () {
      expect(validateRating(1.25), 'Rating must be in 0.5 steps.');
      expect(validateRating(2.3), 'Rating must be in 0.5 steps.');
    });

    test('boundary multiples', () {
      expect(validateRating(0.5), null);
      expect(validateRating(4.5), null);
      expect(validateRating(5.0), null);
    });
  });
}
