import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/key_storage_service.dart';
import '../theme.dart';
import '../widgets/app_bottom_sheet.dart';
import 'qr_scan_screen.dart';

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
  Color get darkBg => context.palette.scaffold;
  Color get darkPanel => context.palette.panel;
  Color get darkBorder => context.palette.border;
  Color get lightText => context.palette.textPrimary;
  Color get mutedText => context.palette.textMuted;
  Color get cyan => context.palette.accent;
  Color get onCyan => context.palette.onAccent;
  Color get amber => context.palette.accentAmber;
  Color get onAmber => context.palette.onAccentAmber;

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
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: lightText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Text(
            message,
            style: TextStyle(
              color: mutedText,
              fontWeight: FontWeight.w500,
              height: 1.55,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: spacingLg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lightText,
                    side: BorderSide(color: darkBorder),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: spacingSm),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: cyan,
                    foregroundColor: onCyan,
                  ),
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
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: lightText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Text(
            'It will not be shown again unless you export it a second time.',
            style: TextStyle(
              fontSize: 13,
              color: mutedText,
              height: 1.55,
            ),
          ),
          const SizedBox(height: spacingLg),
          Text(
            'SCAN ON THE OTHER DEVICE (RECOMMENDED)',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: cyan,
            ),
          ),
          const SizedBox(height: spacingSm),
          Text(
            'Open Import on the other device and scan this — no typing, no transcription mistakes.',
            style: TextStyle(
              fontSize: 12,
              color: mutedText,
              height: 1.5,
            ),
          ),
          const SizedBox(height: spacingMd),
          Center(
            child: Container(
              width: 200,
              height: 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: hex,
                version: QrVersions.auto,
                gapless: true,
              ),
            ),
          ),
          const SizedBox(height: spacingLg),
          Text(
            'OR COPY THE RAW VALUE',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: mutedText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(spacingMd),
            decoration: BoxDecoration(
              color: darkBg,
              border: Border.all(color: darkBorder),
              borderRadius: BorderRadius.circular(11),
            ),
            child: SelectableText(
              hex,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: lightText,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: spacingMd),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: hex));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: darkPanel,
                    content: Text(
                      'Copied — paste it into the other device\'s Import dialog',
                      style: TextStyle(color: lightText),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy'),
              style: OutlinedButton.styleFrom(
                foregroundColor: lightText,
                side: BorderSide(color: darkBorder),
              ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: darkPanel,
          content: Text(
            'Could not parse seed — expected 32 bytes as 64 hex characters or base64.',
            style: TextStyle(color: lightText),
          ),
        ),
      );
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
          'This reveals the manual-code secret. Unlike the Ed25519 key, '
          'EMPOWER needs this exact value embedded in its own app build to '
          'verify manual codes — hand it to whoever builds EMPOWER, the '
          'same way you would to set up a second PDO device that should '
          'share this key. Only share it through a secure channel (not '
          'SMS/email/chat/cloud notes): anyone who gets this value can '
          'forge manual codes that EMPOWER will accept as genuine.',
      bytes: keyBytes,
    );
  }

  Future<void> _importManualKey() async {
    final keyBytes = _parseKeyBytes(_importManualKeyController.text);
    if (keyBytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: darkPanel,
          content: Text(
            'Could not parse key — expected 32 bytes as 64 hex characters or base64.',
            style: TextStyle(color: lightText),
          ),
        ),
      );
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
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkPanel,
        content: Text(
          'Public key copied (base64)',
          style: TextStyle(color: lightText),
        ),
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
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: lightText,
            ),
          ),
          const SizedBox(height: spacingMd),
          Text(
            'Scan the QR shown on the exporting device, or paste the value manually.',
            style: TextStyle(
              fontSize: 13,
              color: mutedText,
              height: 1.55,
            ),
          ),
          const SizedBox(height: spacingMd),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                final scanned = await Navigator.of(context, rootNavigator: true)
                    .push<String>(
                  MaterialPageRoute(
                    builder: (_) => QrScanScreen(title: title),
                  ),
                );
                if (scanned != null) controller.text = scanned;
              },
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan QR code'),
              style: FilledButton.styleFrom(
                backgroundColor: cyan,
                foregroundColor: onCyan,
              ),
            ),
          ),
          const SizedBox(height: spacingMd),
          TextField(
            controller: controller,
            maxLines: 3,
            style: TextStyle(color: lightText),
            decoration: InputDecoration(
              labelText: 'Key (32 bytes)',
              labelStyle: TextStyle(color: mutedText),
              helperText: '64 hex characters, or base64 — from a scan or pasted manually',
              helperMaxLines: 2,
              filled: true,
              fillColor: darkBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide(color: darkBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide(color: darkBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide(color: cyan),
              ),
            ),
          ),
          const SizedBox(height: spacingLg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lightText,
                    side: BorderSide(color: darkBorder),
                  ),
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
                  style: FilledButton.styleFrom(
                    backgroundColor: cyan,
                    foregroundColor: onCyan,
                  ),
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
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: cyan),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Setup'),
            const SizedBox(height: 2),
            Text(
              'Manage signing keys for license issuance',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: cyan.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: spacingSm),

              // Ed25519 Card
              _buildKeyCard(
                title: 'Ed25519 signing key',
                subtitle: 'Used for QR code license signing',
                isConfigured: _hasEd25519,
                iconColor: cyan,
                icon: Icons.vpn_key_rounded,
                onGenerate: _generateEd25519,
                onExport: _exportEd25519Seed,
                onImport: () => _showImportDialog(
                  title: 'Import Ed25519 seed',
                  controller: _importSeedController,
                  onImport: _importEd25519,
                ),
                publicKeyDisplay: _hasEd25519 && _publicKeyBytes != null
                    ? base64Encode(_publicKeyBytes!)
                    : null,
                onCopyPublicKey: _copyPublicKey,
              ),
              const SizedBox(height: spacingMd),

              // Manual-code Card
              _buildKeyCard(
                title: 'Manual-code key',
                subtitle: 'Used for typed manual code signing',
                isConfigured: _hasManualKey,
                iconColor: amber,
                icon: Icons.dialpad_rounded,
                onGenerate: _generateManualKey,
                onExport: _exportManualKey,
                onImport: () => _showImportDialog(
                  title: 'Import manual-code key',
                  controller: _importManualKeyController,
                  onImport: _importManualKey,
                ),
                isManualKey: true,
              ),
              const SizedBox(height: spacingXl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeyCard({
    required String title,
    required String subtitle,
    required bool isConfigured,
    required Color iconColor,
    required IconData icon,
    required VoidCallback onGenerate,
    required VoidCallback onExport,
    required VoidCallback onImport,
    String? publicKeyDisplay,
    VoidCallback? onCopyPublicKey,
    bool isManualKey = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: darkPanel,
        border: Border.all(color: darkBorder),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  border: Border.all(color: iconColor.withValues(alpha: 0.35)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: lightText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isConfigured
                      ? cyan.withValues(alpha: 0.14)
                      : darkBorder,
                  border: Border.all(
                    color: isConfigured
                        ? cyan.withValues(alpha: 0.5)
                        : darkBorder,
                    width: isConfigured ? 1.5 : 1,
                  ),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isConfigured) ...[
                      Icon(Icons.check_circle_rounded, size: 11, color: cyan),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      isConfigured ? 'CONFIGURED' : 'NOT CONFIGURED',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: isConfigured ? cyan : mutedText,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingMd),
          Divider(color: darkBorder, height: 1),
          const SizedBox(height: spacingMd),

          // Public key display (Ed25519 only)
          if (publicKeyDisplay != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(spacingMd),
              decoration: BoxDecoration(
                color: darkBg,
                border: Border.all(color: darkBorder),
                borderRadius: BorderRadius.circular(14),
              ),
              margin: const EdgeInsets.only(bottom: spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PUBLIC KEY (BASE64)',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: mutedText,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: spacingMd),
                  SelectableText(
                    publicKeyDisplay,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: lightText,
                      height: 1.7,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: spacingMd),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: onCopyPublicKey,
                      icon: Icon(Icons.copy_rounded, size: 14, color: cyan),
                      label: Text('Copy', style: TextStyle(color: cyan)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: cyan.withValues(alpha: 0.4)),
                        backgroundColor: cyan.withValues(alpha: 0.1),
                        padding: const EdgeInsets.symmetric(
                          horizontal: spacingMd,
                          vertical: spacingSm,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Action buttons
          Wrap(
            spacing: spacingSm,
            runSpacing: spacingSm,
            children: [
              FilledButton.icon(
                onPressed: onGenerate,
                icon: const Icon(Icons.add_rounded, size: 14),
                label: Text(
                  isConfigured ? 'Regenerate' : 'Generate ${isManualKey ? 'key' : 'keypair'}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: isManualKey ? amber : cyan,
                  foregroundColor: isManualKey ? onAmber : onCyan,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              if (isConfigured)
                OutlinedButton.icon(
                  onPressed: onExport,
                  icon: const Icon(Icons.share_rounded, size: 14),
                  label: Text('Export ${isManualKey ? 'key' : 'seed'}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lightText,
                    side: BorderSide(color: darkBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.download_rounded, size: 14),
                label: Text('Import ${isManualKey ? 'key' : 'seed'}'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: lightText,
                  side: BorderSide(color: darkBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
