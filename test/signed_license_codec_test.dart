import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdo_license_issuer/crypto/signed_license_codec.dart';
import 'package:pdo_license_issuer/models/license_payload.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('SignedLicenseCodec', () {
    late SimpleKeyPair keyPair;
    late SimplePublicKey publicKey;

    setUp(() async {
      keyPair = await Ed25519().newKeyPair();
      publicKey = await keyPair.extractPublicKey();
    });

    LicensePayload buildPayload({int trialDays = 30}) {
      return LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 8, 6),
        trialDays: trialDays,
      );
    }

    test('a code signed with the matching key verifies successfully', () async {
      final payload = buildPayload();
      final qr = await SignedLicenseCodec.signAndEncode(
        payload: payload,
        keyPair: keyPair,
      );

      final verified = await SignedLicenseCodec.decodeAndVerify(
        qrString: qr,
        publicKeyBytes: Uint8List.fromList(publicKey.bytes),
      );

      expect(verified.licenseId, payload.licenseId);
      expect(verified.trialDays, payload.trialDays);
    });

    test('verification fails against the wrong public key', () async {
      final payload = buildPayload();
      final qr = await SignedLicenseCodec.signAndEncode(
        payload: payload,
        keyPair: keyPair,
      );

      final otherKeyPair = await Ed25519().newKeyPair();
      final otherPublicKey = await otherKeyPair.extractPublicKey();

      expect(
        () => SignedLicenseCodec.decodeAndVerify(
          qrString: qr,
          publicKeyBytes: Uint8List.fromList(otherPublicKey.bytes),
        ),
        throwsFormatException,
      );
    });

    test('tampering with the payload (e.g. bumping trial_days) invalidates the signature', () async {
      final payload = buildPayload(trialDays: 30);
      final qr = await SignedLicenseCodec.signAndEncode(
        payload: payload,
        keyPair: keyPair,
      );

      // Flip a character in the middle of the base64url string, simulating
      // an attempt to hand-edit an issued code.
      final tampered = qr.substring(0, 10) +
          (qr[10] == 'A' ? 'B' : 'A') +
          qr.substring(11);

      expect(
        () => SignedLicenseCodec.decodeAndVerify(
          qrString: tampered,
          publicKeyBytes: Uint8List.fromList(publicKey.bytes),
        ),
        anyOf(throwsFormatException, throwsA(isA<Exception>())),
      );
    });
  });
}
