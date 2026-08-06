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

  @override
  void initState() {
    super.initState();
    _refresh();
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
                FilledButton.icon(
                  onPressed: _generateEd25519,
                  icon: const Icon(Icons.autorenew_rounded),
                  label: Text(
                      _hasEd25519 ? 'Regenerate keypair' : 'Generate keypair'),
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
                FilledButton.icon(
                  onPressed: _generateManualKey,
                  icon: const Icon(Icons.autorenew_rounded),
                  label: Text(_hasManualKey
                      ? 'Regenerate manual-code key'
                      : 'Generate manual-code key'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
