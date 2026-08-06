import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/key_storage_service.dart';
import '../theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/section_card.dart';
import '../widgets/status_badge.dart';

/// key_id is always 0 for now — the field exists in the payload/storage
/// layer to support future key rotation (see LicensePayloadCodec docs),
/// but there's no UI for it: exposing it just risks an MPDO accidentally
/// typing a wrong value and silently breaking verification. If rotation
/// is ever needed for real, that's a deliberate code change, not a
/// button someone taps by mistake.
const _defaultKeyId = 0;

String _toHex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Accepts either 64 hex characters or base64 for a 32-byte key. Returns
/// null if the text doesn't parse to exactly 32 bytes either way.
Uint8List? _parseKeyBytes(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  try {
    if (RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(trimmed)) {
      return Uint8List.fromList(List.generate(
        32,
        (i) => int.parse(trimmed.substring(i * 2, i * 2 + 2), radix: 16),
      ));
    }
    final decoded = base64Decode(trimmed);
    return decoded.length == 32 ? decoded : null;
  } catch (_) {
    return null;
  }
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.keyStorage});

  final KeyStorageService keyStorage;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _loading = true;
  bool _hasEd25519 = false;
  bool _hasManualKey = false;
  Uint8List? _publicKeyBytes;

  final _importSeedController = TextEditingController();
  final _importManualKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _importSeedController.dispose();
    _importManualKeyController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final hasEd25519 = await widget.keyStorage.hasEd25519KeyPair();
    final hasManualKey = await widget.keyStorage.hasManualCodeKey();
    final publicKey = await widget.keyStorage.loadEd25519PublicKeyBytes();
    if (!mounted) return;
    setState(() {
      _hasEd25519 = hasEd25519;
      _hasManualKey = hasManualKey;
      _publicKeyBytes = publicKey;
      _loading = false;
    });
  }

  Future<bool> _confirm({
    required String title,
    required String message,
  }) async {
    final result = await showAppBottomSheet<bool>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.titleText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.subtitleText,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: spacingLg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: spacingSm),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Shared "here's a secret, handle it carefully" bottom sheet used by
  /// both key exports. Shows the hex value selectable + a copy button,
  /// behind an explicit warning tap.
  Future<void> _showExportedSecret({
    required String title,
    required String warning,
    required Uint8List bytes,
  }) async {
    final proceed = await _confirm(
      title: title,
      message: warning,
    );
    if (!proceed || !mounted) return;

    final hex = _toHex(bytes);
    await showAppBottomSheet<void>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.titleText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(spacingSm),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              hex,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
          const SizedBox(height: spacingSm),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: hex));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text('Copied — paste it into the other device\'s Import dialog'),
                ));
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _generateEd25519() async {
    final hadKey = _hasEd25519;
    if (hadKey) {
      final ok = await _confirm(
        title: 'Replace signing key?',
        message:
            'A signing key already exists. Generating a new one means codes '
            'you issue afterward will NOT verify against the public key '
            'currently hardcoded in the EMPOWER app, until that app is '
            'updated with the new public key. Only do this as a deliberate '
            'key rotation (e.g. after a lost/compromised device) — see the '
            'agreed key-rotation plan. Codes already issued under the old '
            'key are unaffected.',
      );
      if (!ok) return;
    }
    await widget.keyStorage.generateEd25519KeyPair(keyId: _defaultKeyId);
    await _refresh();
  }

  Future<void> _exportEd25519Seed() async {
    final seed = await widget.keyStorage.loadEd25519SeedBytes();
    if (seed == null || !mounted) return;
    await _showExportedSecret(
      title: 'Signing key seed',
      warning:
          'This reveals your private signing key. Only share it with '
          'another PDO device you personally trust, through a secure '
          'channel (not SMS/email/chat/cloud notes). Anyone who gets '
          'this value can forge trial licenses that EMPOWER will accept '
          'as genuine. Use this only to set up a second PDO device that '
          'should share this exact key.',
      bytes: seed,
    );
  }

  Future<void> _importEd25519() async {
    final seed = _parseKeyBytes(_importSeedController.text);
    if (seed == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Could not parse seed — expected 32 bytes as 64 hex characters '
          'or base64.',
        ),
      ));
      return;
    }
    final hadKey = _hasEd25519;
    if (hadKey) {
      final ok = await _confirm(
        title: 'Replace signing key?',
        message:
            'A signing key already exists. Importing this one will replace '
            'it for all future issuances. Make sure this is the intended '
            'shared keypair — the whole point of importing is for this '
            'device to match every other PDO device using the same key.',
      );
      if (!ok) return;
    }
    await widget.keyStorage.importEd25519KeyPair(
      seed: seed,
      keyId: _defaultKeyId,
    );
    _importSeedController.clear();
    await _refresh();
  }

  Future<void> _generateManualKey() async {
    final hadKey = _hasManualKey;
    if (hadKey) {
      final ok = await _confirm(
        title: 'Replace manual-code key?',
        message:
            'A manual-code key already exists. Generating a new one '
            'invalidates every manual code issued so far — the EMPOWER '
            'app must also be updated with the new key for future manual '
            'codes to verify. QR-code licenses are unaffected.',
      );
      if (!ok) return;
    }
    await widget.keyStorage.generateManualCodeKey();
    await _refresh();
  }

  Future<void> _exportManualKey() async {
    final keyBytes = await widget.keyStorage.loadManualCodeKeyBytes();
    if (keyBytes == null || !mounted) return;
    await _showExportedSecret(
      title: 'Manual-code key',
      warning:
          'This reveals the manual-code secret. Only share it with '
          'another PDO device you personally trust, through a secure '
          'channel. Anyone who gets this value can forge manual codes '
          'that EMPOWER will accept as genuine. Use this only to set up '
          'a second PDO device that should share this exact key.',
      bytes: keyBytes,
    );
  }

  Future<void> _importManualKey() async {
    final keyBytes = _parseKeyBytes(_importManualKeyController.text);
    if (keyBytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Could not parse key — expected 32 bytes as 64 hex characters '
          'or base64.',
        ),
      ));
      return;
    }
    final hadKey = _hasManualKey;
    if (hadKey) {
      final ok = await _confirm(
        title: 'Replace manual-code key?',
        message:
            'A manual-code key already exists. Importing this one will '
            'replace it for all future manual codes. Make sure this is '
            'the intended shared key.',
      );
      if (!ok) return;
    }
    await widget.keyStorage.importManualCodeKey(keyBytes: keyBytes);
    _importManualKeyController.clear();
    await _refresh();
  }

  void _copyPublicKey() {
    final bytes = _publicKeyBytes;
    if (bytes == null) return;
    Clipboard.setData(ClipboardData(text: base64Encode(bytes)));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Public key copied (base64)'),
      ),
    );
  }

  Future<void> _showImportDialog({
    required String title,
    required TextEditingController controller,
    required VoidCallback onImport,
  }) async {
    await showAppBottomSheet<void>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.titleText,
            ),
          ),
          const SizedBox(height: spacingMd),
          TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Key (32 bytes)',
              helperText: '64 hex characters, or base64 — paste the value '
                  'exported from the other PDO device',
            ),
          ),
          const SizedBox(height: spacingLg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: spacingSm),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onImport();
                  },
                  child: const Text('Import'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Setup')),
      body: ListView(
        padding: const EdgeInsets.all(spacingMd),
        children: [
          Container(
            padding: const EdgeInsets.all(spacingSm),
            margin: const EdgeInsets.only(bottom: spacingMd),
            decoration: BoxDecoration(
              color: AppColors.warningBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warningBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 16, color: AppColors.warningText),
                const SizedBox(width: spacingXs),
                Expanded(
                  child: Text(
                    'Multiple PDO devices must share the SAME keys to all '
                    'issue codes EMPOWER accepts. Generate once on one '
                    'device, then use Export/Import on every other device '
                    '— don\'t tap Generate on each one separately.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.warningText,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            icon: Icons.vpn_key_rounded,
            title: 'Ed25519 signing key',
            trailing: StatusBadge(ready: _hasEd25519),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _hasEd25519
                      ? 'Configured.'
                      : 'QR licenses cannot be issued until a keypair '
                          'exists.',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                if (_publicKeyBytes != null) ...[
                  const SizedBox(height: spacingMd),
                  Text(
                    'Public key (base64) — give this to the EMPOWER app '
                    'team to hardcode as the verification constant:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: spacingSm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(spacingSm),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      base64Encode(_publicKeyBytes!),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _copyPublicKey,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy'),
                    ),
                  ),
                ],
                const SizedBox(height: spacingMd),
                Wrap(
                  spacing: spacingSm,
                  runSpacing: spacingSm,
                  children: [
                    FilledButton.icon(
                      onPressed: _generateEd25519,
                      icon: const Icon(Icons.autorenew_rounded),
                      label: Text(_hasEd25519
                          ? 'Regenerate keypair'
                          : 'Generate keypair'),
                    ),
                    if (_hasEd25519)
                      OutlinedButton.icon(
                        onPressed: _exportEd25519Seed,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Export seed'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _showImportDialog(
                        title: 'Import Ed25519 seed',
                        controller: _importSeedController,
                        onImport: _importEd25519,
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Import seed'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: spacingMd),
          SectionCard(
            icon: Icons.dialpad_rounded,
            title: 'Manual-code key',
            iconColor: AppColors.success,
            trailing: StatusBadge(ready: _hasManualKey),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _hasManualKey
                      ? 'Configured.'
                      : 'Manual (typed) codes cannot be issued until this '
                          'key exists.',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: spacingSm),
                Container(
                  padding: const EdgeInsets.all(spacingSm),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 16, color: AppColors.subtitleText),
                      const SizedBox(width: spacingXs),
                      Expanded(
                        child: Text(
                          'Weaker than the Ed25519 key above: it must also '
                          'live inside the EMPOWER app, and unlike a public '
                          'key it is a real secret a determined reverse '
                          'engineer could extract. Manual codes resist '
                          'casual tampering/guessing, not reverse '
                          'engineering — see ManualCodeCodec for the full '
                          'tradeoff.',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: spacingMd),
                Wrap(
                  spacing: spacingSm,
                  runSpacing: spacingSm,
                  children: [
                    FilledButton.icon(
                      onPressed: _generateManualKey,
                      icon: const Icon(Icons.autorenew_rounded),
                      label: Text(_hasManualKey
                          ? 'Regenerate manual-code key'
                          : 'Generate manual-code key'),
                    ),
                    if (_hasManualKey)
                      OutlinedButton.icon(
                        onPressed: _exportManualKey,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Export key'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _showImportDialog(
                        title: 'Import manual-code key',
                        controller: _importManualKeyController,
                        onImport: _importManualKey,
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Import key'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
