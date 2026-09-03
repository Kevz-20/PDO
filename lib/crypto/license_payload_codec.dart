import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../models/license_payload.dart';

/// Encodes/decodes the fixed-order binary payload used for QR-code
/// licenses. This is the exact byte layout to hand to the EMPOWER
/// inventory app team so their verifier can be built independently:
///
/// | field           | bytes | type                        |
/// |-----------------|-------|-----------------------------|
/// | schema_version  | 1     | uint8, currently 0x02       |
/// | key_id          | 1     | uint8 (selects verify key)  |
/// | license_id      | 16    | raw UUID bytes (not string) |
/// | issued_at       | 8     | int64 big-endian, Unix secs, UTC |
/// | trial_days      | 2     | uint16 big-endian, 0 = lifetime (never expires) |
///
/// All multi-byte integers are big-endian. The payload is fixed-length
/// (28 bytes) — there is no recipient-identity field; the PDO app does
/// not collect or transmit who a code is issued to. This codec only
/// covers the fields above ("payload_bytes"); the Ed25519 signature is
/// appended separately by SignedLicenseCodec and is NOT part of what
/// this class encodes/decodes.
///
/// schema_version 0x01 (superseded) additionally carried a
/// length-prefixed UTF-8 store_name field after trial_days. It has been
/// removed — verifiers only need to support 0x02 going forward.
class LicensePayloadCodec {
  const LicensePayloadCodec._();

  static const int schemaVersion = 2;
  static const int payloadLength = 1 + 1 + 16 + 8 + 2; // 28 bytes, fixed

  static Uint8List encode(LicensePayload payload) {
    if (payload.keyId < 0 || payload.keyId > 0xFF) {
      throw ArgumentError.value(payload.keyId, 'keyId', 'must be 0..255');
    }
    if (payload.trialDays < 0 || payload.trialDays > 0xFFFF) {
      throw ArgumentError.value(
        payload.trialDays,
        'trialDays',
        'must be 0..65535 (0 means lifetime, never expires)',
      );
    }

    final licenseIdBytes = Uuid.parseAsByteList(payload.licenseId);
    final issuedAtSeconds =
        payload.issuedAt.toUtc().millisecondsSinceEpoch ~/ 1000;

    final out = BytesBuilder(copy: false);
    out.addByte(schemaVersion);
    out.addByte(payload.keyId);
    out.add(licenseIdBytes);
    out.add(_bigEndian(issuedAtSeconds, 8));
    out.add(_bigEndian(payload.trialDays, 2));
    return out.toBytes();
  }

  static LicensePayload decode(Uint8List payloadBytes) {
    if (payloadBytes.length != payloadLength) {
      throw FormatException(
        'license payload must be exactly $payloadLength bytes '
        '(got ${payloadBytes.length})',
      );
    }
    final data = ByteData.sublistView(payloadBytes);
    var offset = 0;

    final version = data.getUint8(offset);
    offset += 1;
    if (version != schemaVersion) {
      throw FormatException('unsupported schema_version $version');
    }

    final keyId = data.getUint8(offset);
    offset += 1;

    final licenseIdBytes = payloadBytes.sublist(offset, offset + 16);
    offset += 16;
    final licenseId = Uuid.unparse(licenseIdBytes);

    final issuedAtSeconds = data.getInt64(offset, Endian.big);
    offset += 8;
    final issuedAt = DateTime.fromMillisecondsSinceEpoch(
      issuedAtSeconds * 1000,
      isUtc: true,
    );

    final trialDays = data.getUint16(offset, Endian.big);

    return LicensePayload(
      keyId: keyId,
      licenseId: licenseId,
      issuedAt: issuedAt,
      trialDays: trialDays,
    );
  }

  static Uint8List _bigEndian(int value, int byteLength) {
    final data = ByteData(byteLength);
    switch (byteLength) {
      case 2:
        data.setUint16(0, value, Endian.big);
        break;
      case 8:
        data.setInt64(0, value, Endian.big);
        break;
      default:
        throw ArgumentError('unsupported byteLength $byteLength');
    }
    return data.buffer.asUint8List();
  }
}
