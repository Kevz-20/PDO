import 'dart:math';

import 'package:uuid/uuid.dart';

import '../crypto/manual_code_codec.dart';
import '../crypto/signed_license_codec.dart';
import '../models/issued_license_record.dart';
import '../models/license_payload.dart';
import 'key_storage_service.dart';
import 'license_log_service.dart';

/// Thrown when trying to issue a license before a keypair (and, for the
/// manual path, the manual-code key) has been set up.
class LicenseIssuerNotReadyException implements Exception {
  final String message;
  const LicenseIssuerNotReadyException(this.message);
  @override
  String toString() => message;
}

class IssuedQrLicense {
  final String qrString;
  final IssuedLicenseRecord record;
  const IssuedQrLicense({required this.qrString, required this.record});
}

class IssuedManualLicense {
  final String manualCode;
  final IssuedLicenseRecord record;
  const IssuedManualLicense({required this.manualCode, required this.record});
}

/// Orchestrates issuing a license: builds the payload, signs/encodes it
/// via the appropriate path, and writes an entry to the local log.
class LicenseIssuerService {
  LicenseIssuerService({
    KeyStorageService? keyStorage,
    LicenseLogService? logService,
    Random? random,
  })  : _keyStorage = keyStorage ?? KeyStorageService(),
        _log = logService ?? LicenseLogService(),
        _random = random ?? Random.secure();

  final KeyStorageService _keyStorage;
  final LicenseLogService _log;
  final Random _random;
  static const _uuid = Uuid();

  Future<IssuedQrLicense> issueQrLicense({required int trialDays}) async {
    final keyPair = await _keyStorage.loadEd25519KeyPair();
    if (keyPair == null) {
      throw const LicenseIssuerNotReadyException(
        'No Ed25519 keypair set up yet — generate or import one in Setup first.',
      );
    }
    final keyId = await _keyStorage.loadEd25519KeyId();

    final licenseId = _uuid.v4();
    final issuedAt = DateTime.now().toUtc();

    final payload = LicensePayload(
      keyId: keyId,
      licenseId: licenseId,
      issuedAt: issuedAt,
      trialDays: trialDays,
    );

    final qrString = await SignedLicenseCodec.signAndEncode(
      payload: payload,
      keyPair: keyPair,
    );

    final record = IssuedLicenseRecord(
      licenseId: licenseId,
      method: IssuanceMethod.qr,
      trialDays: trialDays,
      issuedAt: issuedAt,
      keyId: keyId,
      qrPayload: qrString,
    );
    final id = await _log.insert(record);

    return IssuedQrLicense(
      qrString: qrString,
      record: IssuedLicenseRecord(
        id: id,
        licenseId: record.licenseId,
        method: record.method,
        trialDays: record.trialDays,
        issuedAt: record.issuedAt,
        keyId: record.keyId,
        qrPayload: record.qrPayload,
      ),
    );
  }

  Future<IssuedManualLicense> issueManualLicense({required int trialDays}) async {
    final manualKey = await _keyStorage.loadManualCodeKey();
    if (manualKey == null) {
      throw const LicenseIssuerNotReadyException(
        'No manual-code key set up yet — generate one in Setup first.',
      );
    }
    final keyId = await _keyStorage.loadEd25519KeyId();

    final licenseId = _uuid.v4(); // internal log correlation only; not embedded in the code
    final issuedAt = DateTime.now().toUtc();
    final shortRef = _random.nextInt(ManualCodeCodec.maxShortRef + 1);

    final manualCode = await ManualCodeCodec.encode(
      shortRef: shortRef,
      trialDays: trialDays,
      key: manualKey,
    );

    final record = IssuedLicenseRecord(
      licenseId: licenseId,
      method: IssuanceMethod.manual,
      trialDays: trialDays,
      issuedAt: issuedAt,
      keyId: keyId,
      manualShortRef: shortRef,
      manualCode: manualCode,
    );
    final id = await _log.insert(record);

    return IssuedManualLicense(
      manualCode: manualCode,
      record: IssuedLicenseRecord(
        id: id,
        licenseId: record.licenseId,
        method: record.method,
        trialDays: record.trialDays,
        issuedAt: record.issuedAt,
        keyId: record.keyId,
        manualShortRef: record.manualShortRef,
        manualCode: record.manualCode,
      ),
    );
  }

  Future<List<IssuedLicenseRecord>> history() {
    return _log.listAll();
  }
}
