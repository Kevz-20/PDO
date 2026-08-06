import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../models/license_payload.dart';
import 'license_payload_codec.dart';

/// Combines a [LicensePayload] with its Ed25519 signature into the exact
/// string that gets rendered as a QR code, and reverses that process.
///
/// Wire format: base64url_nopad(payload_bytes + signature_bytes)
///
/// The signature is always exactly 64 bytes, so the split on decode is
/// unambiguous: the last 64 bytes are the signature, everything before
/// that is payload_bytes (which is itself self-terminating via its
/// store_name_len field — see LicensePayloadCodec).
class SignedLicenseCodec {
  const SignedLicenseCodec._();

  static const int signatureLength = 64;

  /// Signs [payload] with [keyPair] and returns the QR-code string.
  static Future<String> signAndEncode({
    required LicensePayload payload,
    required SimpleKeyPair keyPair,
  }) async {
    final payloadBytes = LicensePayloadCodec.encode(payload);
    final signature = await Ed25519().sign(payloadBytes, keyPair: keyPair);
    final combined = Uint8List(payloadBytes.length + signatureLength)
      ..setRange(0, payloadBytes.length, payloadBytes)
      ..setRange(payloadBytes.length, payloadBytes.length + signatureLength,
          signature.bytes);
    return base64Url.encode(combined).replaceAll('=', '');
  }

  /// Splits a decoded QR string back into payload + raw signature bytes,
  /// without checking the signature. Use [verify] to check authenticity.
  static (LicensePayload payload, Uint8List payloadBytes, Uint8List signature)
      decodeUnverified(String qrString) {
    final combined = base64Url.decode(_restorePadding(qrString));
    if (combined.length <= signatureLength) {
      throw const FormatException('license code too short to contain a signature');
    }
    final splitAt = combined.length - signatureLength;
    final payloadBytes = combined.sublist(0, splitAt);
    final signature = combined.sublist(splitAt);
    final payload = LicensePayloadCodec.decode(payloadBytes);
    return (payload, payloadBytes, signature);
  }

  /// Decodes and verifies a QR-code string against [publicKeyBytes].
  /// Returns the payload if, and only if, the signature is valid.
  /// This mirrors what the EMPOWER inventory app must do to verify a
  /// code — kept here for round-trip testing within this app.
  static Future<LicensePayload> decodeAndVerify({
    required String qrString,
    required Uint8List publicKeyBytes,
  }) async {
    final (payload, payloadBytes, signatureBytes) = decodeUnverified(qrString);
    final signature = Signature(
      signatureBytes,
      publicKey: SimplePublicKey(publicKeyBytes, type: KeyPairType.ed25519),
    );
    final isValid = await Ed25519().verify(payloadBytes, signature: signature);
    if (!isValid) {
      throw const FormatException('signature verification failed');
    }
    return payload;
  }

  static String _restorePadding(String base64UrlNoPad) {
    final remainder = base64UrlNoPad.length % 4;
    if (remainder == 0) return base64UrlNoPad;
    return base64UrlNoPad + ('=' * (4 - remainder));
  }
}
