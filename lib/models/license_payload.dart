/// The data that gets signed and turned into a QR-code license.
///
/// Field set and order are part of the cross-app contract with the
/// EMPOWER inventory app — see LicensePayloadCodec for the exact wire
/// format. Changing this class's meaning without bumping
/// [LicensePayloadCodec.schemaVersion] will break verification on
/// already-issued codes.
class LicensePayload {
  final int keyId;
  final String licenseId; // canonical UUID string, e.g. 8-4-4-4-12
  final DateTime issuedAt; // stored/serialized as UTC, second precision
  final int trialDays;

  const LicensePayload({
    required this.keyId,
    required this.licenseId,
    required this.issuedAt,
    required this.trialDays,
  });
}
