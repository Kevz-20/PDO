import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// The typed-in fallback code for phones without a working camera.
///
/// ============================================================
/// HONEST SECURITY NOTE — read before relying on this for anything
/// ============================================================
/// A real Ed25519 signature is 64 bytes (512 bits) and cannot be
/// meaningfully truncated: Ed25519 verification needs the *entire*
/// signature to do its elliptic-curve check, so there is no way to
/// check "part of a signature" the way you can check part of a hash.
/// A 20-character typeable code is nowhere close to fitting one.
///
/// So this scheme is a **symmetric HMAC**, not asymmetric crypto. The
/// distinction matters:
///   - The Ed25519 *public* key (used for QR codes) is safe to ship
///     inside the EMPOWER app by design — knowing it does not let
///     anyone forge a signature.
///   - This HMAC key, by contrast, MUST be embedded in the EMPOWER app
///     for on-device verification to work, and any value embedded in a
///     shipped APK can be extracted by a moderately determined reverse
///     engineer (decompilation, or hooking the verify call at
///     runtime). There is no way around this for a fully offline,
///     no-server design.
///
/// What this buys you:
///   - Protection against a member hand-editing a code (e.g. changing
///     "30" to "90" days) or guessing a random valid code by typing —
///     the 68-bit tag makes blind guessing infeasible.
///   - Typo/tamper detection in normal use.
///
/// What this does NOT buy you:
///   - Resistance to someone who reverse-engineers the EMPOWER app and
///     extracts the HMAC key. Once that happens, they can mint valid
///     manual codes of any trial length, for any store, indefinitely,
///     until the key is rotated (which requires an EMPOWER app
///     update).
///
/// Treat the manual code path as "resists casual tampering," not as
/// cryptographically equivalent to the QR path.
/// ============================================================
///
/// Bit layout (100 bits total, packed MSB-first into 20 base-32
/// characters, grouped as XXXXX-XXXXX-XXXXX-XXXXX):
///
/// | field       | bits | notes                                    |
/// |-------------|------|-------------------------------------------|
/// | short_ref   | 24   | random reference number, PDO's own lookup only — not security-relevant |
/// | trial_days  | 8    | 0..255 days; 0 = lifetime (never expires) |
/// | mac_tag     | 68   | top 68 bits of HMAC-SHA256(key, short_ref \|\| trial_days) |
class ManualCodeCodec {
  const ManualCodeCodec._();

  /// 32 symbols: digits 2-9 and A-Z excluding O and I (visually
  /// confusable with 0 and 1, which are excluded entirely rather than
  /// mapped, so there is never an ambiguous character to misread).
  static const String alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

  static const int shortRefBits = 24;
  static const int trialDaysBits = 8;
  static const int macBits = 68;
  static const int totalBits = shortRefBits + trialDaysBits + macBits; // 100
  static const int symbolBits = 5; // log2(32)
  static const int symbolCount = totalBits ~/ symbolBits; // 20
  static const int groupSize = 5;

  static const int maxShortRef = (1 << shortRefBits) - 1;
  static const int maxTrialDays = (1 << trialDaysBits) - 1;

  /// Builds and formats a manual code for [shortRef]/[trialDays], MACed
  /// with [key]. Returns the grouped, human-typeable string.
  static Future<String> encode({
    required int shortRef,
    required int trialDays,
    required SecretKey key,
  }) async {
    if (shortRef < 0 || shortRef > maxShortRef) {
      throw ArgumentError.value(shortRef, 'shortRef', 'must be 0..$maxShortRef');
    }
    if (trialDays < 0 || trialDays > maxTrialDays) {
      throw ArgumentError.value(
        trialDays,
        'trialDays',
        'must be 0..$maxTrialDays',
      );
    }

    final macTag = await _computeMacTag(
      shortRef: shortRef,
      trialDays: trialDays,
      key: key,
    );

    var packed = BigInt.from(shortRef);
    packed = (packed << trialDaysBits) | BigInt.from(trialDays);
    packed = (packed << macBits) | macTag;

    return _formatGrouped(_toSymbols(packed));
  }

  /// Parses and verifies a manual code typed by the user. Throws
  /// [FormatException] if the format is invalid, and returns
  /// `isValid: false` (rather than throwing) if the format is fine but
  /// the MAC does not match — that's the "this code was tampered with
  /// or fabricated" case the caller should show as a clear error.
  static Future<ManualCodeDecodeResult> decodeAndVerify({
    required String typedCode,
    required SecretKey key,
  }) async {
    final normalized = typedCode.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (normalized.length != symbolCount) {
      throw FormatException(
        'expected $symbolCount characters (got ${normalized.length})',
      );
    }

    var packed = BigInt.zero;
    for (final char in normalized.split('')) {
      final index = alphabet.indexOf(char);
      if (index == -1) {
        throw FormatException(
          "invalid character '$char' — allowed set is: $alphabet",
        );
      }
      packed = (packed << symbolBits) | BigInt.from(index);
    }

    final macTag = packed & ((BigInt.one << macBits) - BigInt.one);
    packed >>= macBits;
    final trialDays = (packed & BigInt.from(maxTrialDays)).toInt();
    packed >>= trialDaysBits;
    final shortRef = (packed & BigInt.from(maxShortRef)).toInt();

    final expectedMacTag = await _computeMacTag(
      shortRef: shortRef,
      trialDays: trialDays,
      key: key,
    );

    return ManualCodeDecodeResult(
      shortRef: shortRef,
      trialDays: trialDays,
      isValid: macTag == expectedMacTag,
    );
  }

  static Future<BigInt> _computeMacTag({
    required int shortRef,
    required int trialDays,
    required SecretKey key,
  }) async {
    final message = Uint8List(4)
      ..[0] = (shortRef >> 16) & 0xFF
      ..[1] = (shortRef >> 8) & 0xFF
      ..[2] = shortRef & 0xFF
      ..[3] = trialDays & 0xFF;

    final mac = await Hmac.sha256().calculateMac(message, secretKey: key);
    final fullHash = mac.bytes.fold<BigInt>(
      BigInt.zero,
      (acc, byte) => (acc << 8) | BigInt.from(byte),
    );
    final hashBits = mac.bytes.length * 8;
    return fullHash >> (hashBits - macBits);
  }

  static List<String> _toSymbols(BigInt packed) {
    final symbols = List<String>.filled(symbolCount, '');
    var value = packed;
    final mask = BigInt.from(0x1F);
    for (var i = symbolCount - 1; i >= 0; i--) {
      symbols[i] = alphabet[(value & mask).toInt()];
      value >>= symbolBits;
    }
    return symbols;
  }

  static String _formatGrouped(List<String> symbols) {
    final groups = <String>[];
    for (var i = 0; i < symbols.length; i += groupSize) {
      groups.add(symbols.sublist(i, i + groupSize).join());
    }
    return groups.join('-');
  }
}

class ManualCodeDecodeResult {
  final int shortRef;
  final int trialDays;
  final bool isValid;

  const ManualCodeDecodeResult({
    required this.shortRef,
    required this.trialDays,
    required this.isValid,
  });
}
