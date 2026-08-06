enum IssuanceMethod { qr, manual }

/// A row in the PDO's own local log of codes they've issued. Purely for
/// this app's record-keeping — never synced anywhere, and not consulted
/// by the license verification logic itself. Deliberately carries no
/// recipient identity — the PDO app doesn't collect who a code is for.
class IssuedLicenseRecord {
  final int? id;
  final String licenseId;
  final IssuanceMethod method;
  final int trialDays;
  final DateTime issuedAt;
  final int keyId;
  final int? manualShortRef;
  final String? manualCode;
  final String? qrPayload;

  const IssuedLicenseRecord({
    this.id,
    required this.licenseId,
    required this.method,
    required this.trialDays,
    required this.issuedAt,
    required this.keyId,
    this.manualShortRef,
    this.manualCode,
    this.qrPayload,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'license_id': licenseId,
        'method': method.name,
        'trial_days': trialDays,
        'issued_at': issuedAt.toUtc().toIso8601String(),
        'key_id': keyId,
        'manual_short_ref': manualShortRef,
        'manual_code': manualCode,
        'qr_payload': qrPayload,
      };

  factory IssuedLicenseRecord.fromMap(Map<String, Object?> map) {
    return IssuedLicenseRecord(
      id: map['id'] as int?,
      licenseId: map['license_id'] as String,
      method: IssuanceMethod.values.byName(map['method'] as String),
      trialDays: map['trial_days'] as int,
      issuedAt: DateTime.parse(map['issued_at'] as String),
      keyId: map['key_id'] as int,
      manualShortRef: map['manual_short_ref'] as int?,
      manualCode: map['manual_code'] as String?,
      qrPayload: map['qr_payload'] as String?,
    );
  }
}
