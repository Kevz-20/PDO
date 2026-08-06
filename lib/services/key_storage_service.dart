import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the two secrets this app needs on-device:
///  - the Ed25519 keypair used to sign QR-code licenses (asymmetric —
///    only the private key here is sensitive; the public key ships in
///    the EMPOWER inventory app)
///  - the symmetric key used to tag manual (typed) codes (this key IS
///    the whole of the manual code path's forgery resistance, and it
///    is extractable from the EMPOWER app's APK by a determined
///    reverse engineer — see ManualCodeCodec for the full tradeoff)
///
/// Both are stored via flutter_secure_storage (Android Keystore-backed
/// on Android), never in plain SharedPreferences.
class KeyStorageService {
  KeyStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  static const _ed25519SeedKey = 'pdo_ed25519_seed_b64';
  static const _ed25519PublicKeyKey = 'pdo_ed25519_public_b64';
  static const _ed25519KeyIdKey = 'pdo_ed25519_key_id';
  static const _manualCodeKeyKey = 'pdo_manual_code_key_b64';

  final FlutterSecureStorage _storage;
  final _ed25519 = Ed25519();

  // --- Ed25519 keypair (QR path) ---

  Future<bool> hasEd25519KeyPair() async =>
      (await _storage.read(key: _ed25519SeedKey)) != null;

  /// Generates a brand-new Ed25519 keypair and stores it, replacing any
  /// existing one. [keyId] identifies this key for future rotation
  /// (embedded in every payload so the verifier picks the right public
  /// key) — use 0 for the first key ever issued by this org.
  Future<void> generateEd25519KeyPair({required int keyId}) async {
    final keyPair = await _ed25519.newKeyPair();
    await _storeEd25519KeyPair(keyPair, keyId: keyId);
  }

  /// Imports an existing 32-byte Ed25519 seed (e.g. one generated
  /// out-of-band and backed up) instead of generating a fresh one.
  Future<void> importEd25519KeyPair({
    required Uint8List seed,
    required int keyId,
  }) async {
    if (seed.length != 32) {
      throw ArgumentError.value(seed.length, 'seed.length', 'must be 32 bytes');
    }
    final keyPair = await _ed25519.newKeyPairFromSeed(seed);
    await _storeEd25519KeyPair(keyPair, keyId: keyId);
  }

  Future<void> _storeEd25519KeyPair(
    SimpleKeyPair keyPair, {
    required int keyId,
  }) async {
    final seed = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();
    await _storage.write(key: _ed25519SeedKey, value: base64Encode(seed));
    await _storage.write(
      key: _ed25519PublicKeyKey,
      value: base64Encode(publicKey.bytes),
    );
    await _storage.write(key: _ed25519KeyIdKey, value: keyId.toString());
  }

  Future<SimpleKeyPair?> loadEd25519KeyPair() async {
    final seedB64 = await _storage.read(key: _ed25519SeedKey);
    if (seedB64 == null) return null;
    return _ed25519.newKeyPairFromSeed(base64Decode(seedB64));
  }

  Future<Uint8List?> loadEd25519PublicKeyBytes() async {
    final b64 = await _storage.read(key: _ed25519PublicKeyKey);
    if (b64 == null) return null;
    return base64Decode(b64);
  }

  /// Raw 32-byte seed, for exporting to another PDO device that should
  /// share this same keypair (see importEd25519KeyPair). Handle with
  /// the same care as the private key itself — this IS the private key.
  Future<Uint8List?> loadEd25519SeedBytes() async {
    final b64 = await _storage.read(key: _ed25519SeedKey);
    if (b64 == null) return null;
    return base64Decode(b64);
  }

  Future<int> loadEd25519KeyId() async {
    final s = await _storage.read(key: _ed25519KeyIdKey);
    return s == null ? 0 : int.parse(s);
  }

  Future<void> deleteEd25519KeyPair() async {
    await _storage.delete(key: _ed25519SeedKey);
    await _storage.delete(key: _ed25519PublicKeyKey);
    await _storage.delete(key: _ed25519KeyIdKey);
  }

  // --- Manual code HMAC key (typed-code fallback path) ---

  Future<bool> hasManualCodeKey() async =>
      (await _storage.read(key: _manualCodeKeyKey)) != null;

  Future<void> generateManualCodeKey() async {
    final secretKey = SecretKeyData.random(length: 32);
    await _storage.write(
      key: _manualCodeKeyKey,
      value: base64Encode(secretKey.bytes),
    );
  }

  /// Imports an existing 32-byte manual-code key (e.g. shared from
  /// another PDO device) instead of generating a fresh one.
  Future<void> importManualCodeKey({required Uint8List keyBytes}) async {
    if (keyBytes.length != 32) {
      throw ArgumentError.value(
          keyBytes.length, 'keyBytes.length', 'must be 32 bytes');
    }
    await _storage.write(
      key: _manualCodeKeyKey,
      value: base64Encode(keyBytes),
    );
  }

  Future<SecretKey?> loadManualCodeKey() async {
    final b64 = await _storage.read(key: _manualCodeKeyKey);
    if (b64 == null) return null;
    return SecretKey(base64Decode(b64));
  }

  /// Raw 32-byte manual-code key, for exporting to another PDO device
  /// that should share this same key. This IS the secret whose
  /// confidentiality the manual-code path depends on.
  Future<Uint8List?> loadManualCodeKeyBytes() async {
    final b64 = await _storage.read(key: _manualCodeKeyKey);
    if (b64 == null) return null;
    return base64Decode(b64);
  }

  Future<void> deleteManualCodeKey() async {
    await _storage.delete(key: _manualCodeKeyKey);
  }

  Future<void> wipeAll() async {
    await deleteEd25519KeyPair();
    await deleteManualCodeKey();
  }
}
