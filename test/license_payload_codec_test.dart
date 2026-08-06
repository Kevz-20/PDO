import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdo_license_issuer/crypto/license_payload_codec.dart';
import 'package:pdo_license_issuer/models/license_payload.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('LicensePayloadCodec', () {
    test('round-trips all fields exactly', () {
      final payload = LicensePayload(
        keyId: 3,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 8, 6, 12, 30, 45),
        trialDays: 90,
      );

      final bytes = LicensePayloadCodec.encode(payload);
      final decoded = LicensePayloadCodec.decode(bytes);

      expect(decoded.keyId, payload.keyId);
      expect(decoded.licenseId, payload.licenseId);
      expect(decoded.issuedAt, payload.issuedAt);
      expect(decoded.trialDays, payload.trialDays);
    });

    test('encoding is deterministic for the same input', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 30,
      );

      expect(
        LicensePayloadCodec.encode(payload),
        LicensePayloadCodec.encode(payload),
      );
    });

    test('encodes to the fixed 28-byte length', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 30,
      );
      expect(LicensePayloadCodec.encode(payload).length, 28);
      expect(LicensePayloadCodec.payloadLength, 28);
    });

    test('rejects trialDays out of range', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 0,
      );
      expect(() => LicensePayloadCodec.encode(payload), throwsArgumentError);
    });

    test('rejects unsupported schema_version on decode', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 30,
      );
      final bytes = LicensePayloadCodec.encode(payload);
      bytes[0] = 0xFF; // corrupt schema_version
      expect(() => LicensePayloadCodec.decode(bytes), throwsFormatException);
    });

    test('rejects the old (v1) variable-length format', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 30,
      );
      final bytes = LicensePayloadCodec.encode(payload);
      bytes[0] = 0x01; // v1 schema_version, no longer supported
      expect(() => LicensePayloadCodec.decode(bytes), throwsFormatException);
    });

    test('rejects truncated payload', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 30,
      );
      final bytes = LicensePayloadCodec.encode(payload);
      expect(
        () => LicensePayloadCodec.decode(bytes.sublist(0, 20)),
        throwsFormatException,
      );
    });

    test('rejects oversized payload', () {
      final payload = LicensePayload(
        keyId: 0,
        licenseId: const Uuid().v4(),
        issuedAt: DateTime.utc(2026, 1, 1),
        trialDays: 30,
      );
      final bytes = LicensePayloadCodec.encode(payload);
      final padded = Uint8List.fromList([...bytes, 0xAA]);
      expect(
        () => LicensePayloadCodec.decode(padded),
        throwsFormatException,
      );
    });
  });
}
