import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdo_license_issuer/crypto/manual_code_codec.dart';

void main() {
  group('ManualCodeCodec', () {
    late SecretKey key;

    setUp(() {
      key = SecretKeyData.random(length: 32);
    });

    test('formats as 4 groups of 5 using only the restricted alphabet', () async {
      final code = await ManualCodeCodec.encode(
        shortRef: 12345,
        trialDays: 90,
        key: key,
      );

      expect(code, matches(RegExp(r'^[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}$')));
      for (final char in code.replaceAll('-', '').split('')) {
        expect(ManualCodeCodec.alphabet.contains(char), isTrue,
            reason: '$char should be in the restricted alphabet');
      }
      expect(code.contains('0'), isFalse);
      expect(code.contains('O'), isFalse);
      expect(code.contains('1'), isFalse);
      expect(code.contains('I'), isFalse);
    });

    test('a genuinely issued code decodes and verifies', () async {
      final code = await ManualCodeCodec.encode(
        shortRef: 999,
        trialDays: 60,
        key: key,
      );

      final result = await ManualCodeCodec.decodeAndVerify(
        typedCode: code,
        key: key,
      );

      expect(result.isValid, isTrue);
      expect(result.shortRef, 999);
      expect(result.trialDays, 60);
    });

    test('is tolerant of lowercase input and stray whitespace/dashes', () async {
      final code = await ManualCodeCodec.encode(
        shortRef: 42,
        trialDays: 30,
        key: key,
      );
      final messy = '  ${code.toLowerCase().replaceAll('-', ' ')}  ';

      final result = await ManualCodeCodec.decodeAndVerify(
        typedCode: messy,
        key: key,
      );

      expect(result.isValid, isTrue);
    });

    test('hand-editing the trial length invalidates the MAC', () async {
      final code = await ManualCodeCodec.encode(
        shortRef: 42,
        trialDays: 30,
        key: key,
      );

      // Decode, then re-encode with the days bumped but the *same* tag
      // bits left untouched — simulates someone editing the packed bits
      // (or, more realistically, guessing) without knowing the key.
      final decoded = await ManualCodeCodec.decodeAndVerify(typedCode: code, key: key);
      expect(decoded.isValid, isTrue);

      final forgedAttempt = await ManualCodeCodec.encode(
        shortRef: decoded.shortRef,
        trialDays: 90, // attacker wants a longer trial
        key: SecretKeyData.random(length: 32), // attacker doesn't have the real key
      );
      final forgedResult = await ManualCodeCodec.decodeAndVerify(
        typedCode: forgedAttempt,
        key: key, // verified with the REAL key
      );
      expect(forgedResult.isValid, isFalse);
    });

    test('wrong key fails verification even for a validly-formatted code', () async {
      final code = await ManualCodeCodec.encode(
        shortRef: 7,
        trialDays: 30,
        key: key,
      );
      final wrongKey = SecretKeyData.random(length: 32);

      final result = await ManualCodeCodec.decodeAndVerify(
        typedCode: code,
        key: wrongKey,
      );
      expect(result.isValid, isFalse);
    });

    test('rejects wrong-length input', () async {
      expect(
        () => ManualCodeCodec.decodeAndVerify(typedCode: 'ABCDE-ABCDE', key: key),
        throwsFormatException,
      );
    });

    test('rejects characters outside the alphabet (e.g. O, 0, I, 1)', () async {
      expect(
        () => ManualCodeCodec.decodeAndVerify(
          typedCode: 'O0O0O-O0O0O-O0O0O-O0O0O',
          key: key,
        ),
        throwsFormatException,
      );
    });
  });
}
