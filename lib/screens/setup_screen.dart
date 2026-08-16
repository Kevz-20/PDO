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
  static const darkBg = Color(0xFF0a0e16);
  static const darkPanel = Color(0xFF131a29);
  static const darkBorder = Color(0xFF232e46);
  static const lightText = Color(0xFFEAEDF5);
  static const mutedText = Color(0xFF8a93ac);
  static const cyan = Color(0xFF4fe0c8);
  static const amber = Color(0xFFf5a93f);
  static const green = Color(0xFF4fd88a);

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
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: lightText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Text(
            message,
            style: const TextStyle(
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
                    side: const BorderSide(color: darkBorder),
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
                    foregroundColor: darkBg,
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
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: lightText,
            ),
          ),
          const SizedBox(height: spacingSm),
          Text(
            'Copy this value now. It will not be shown again unless you export it a second time.',
            style: const TextStyle(
              fontSize: 13,
              color: mutedText,
              height: 1.55,
            ),
          ),
          const SizedBox(height: spacingMd),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(spacingMd),
            decoration: BoxDecoration(
              color: darkBg,
              border: Border.all(color: darkBorder),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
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
                  hex,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: lightText,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: spacingMd),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: hex));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: darkPanel,
                    content: const Text(
                      'Copied — paste it into the other device\'s Import dialog',
                      style: TextStyle(color: lightText),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy'),
              style: FilledButton.styleFrom(
                backgroundColor: cyan,
                foregroundColor: darkBg,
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
          content: const Text(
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: darkPanel,
          content: const Text(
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
        content: const Text(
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
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: lightText,
            ),
          ),
          const SizedBox(height: spacingMd),
          Text(
            'Paste the 32-byte value exported from another device.',
            style: const TextStyle(
              fontSize: 13,
              color: mutedText,
              height: 1.55,
            ),
          ),
          const SizedBox(height: spacingMd),
          TextField(
            controller: controller,
            maxLines: 3,
            style: const TextStyle(color: lightText),
            decoration: InputDecoration(
              labelText: 'Key (32 bytes)',
              labelStyle: const TextStyle(color: mutedText),
              helperText: '64 hex characters, or base64 — paste the value exported from the other PDO device',
              helperMaxLines: 2,
              filled: true,
              fillColor: darkBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: darkBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: darkBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: cyan),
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
                    side: const BorderSide(color: darkBorder),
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
                    foregroundColor: darkBg,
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
        backgroundColor: darkBg,
        body: const Center(
          child: CircularProgressIndicator(color: cyan),
        ),
      );
    }

    return Scaffold(
      backgroundColor: darkBg,
      appBar: AppBar(
        title: const Text(
          'Setup',
          style: TextStyle(color: lightText, fontWeight: FontWeight.w600),
        ),
        backgroundColor: darkBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: lightText),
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
        borderRadius: BorderRadius.circular(16),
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: lightText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: isConfigured
                      ? cyan.withOpacity(0.14)
                      : darkBorder,
                  border: Border.all(
                    color: isConfigured
                        ? cyan.withOpacity(0.3)
                        : darkBorder,
                  ),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  isConfigured ? 'CONFIGURED' : 'NOT CONFIGURED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: isConfigured ? cyan : mutedText,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingLg),

              const SizedBox(height: spacingLg),

              // Public key display (Ed25519 only)
          if (publicKeyDisplay != null) ...[
            Container(
              padding: const EdgeInsets.all(spacingMd),
              decoration: BoxDecoration(
                color: darkBg,
                border: Border.all(color: darkBorder),
                borderRadius: BorderRadius.circular(11),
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
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: lightText,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: spacingMd),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: onCopyPublicKey,
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      label: const Text('Copy'),
                      style: FilledButton.styleFrom(
                        backgroundColor: darkBorder,
                        foregroundColor: mutedText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: spacingMd,
                          vertical: spacingSm,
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
                  foregroundColor: darkBg,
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
                    side: const BorderSide(color: darkBorder),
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
                  side: const BorderSide(color: darkBorder),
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
