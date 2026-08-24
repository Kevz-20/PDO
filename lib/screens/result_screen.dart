import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../theme.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.trialDays,
    required this.issuedAt,
    this.qrString,
    this.manualCode,
  }) : assert(qrString != null || manualCode != null);

  final int trialDays;
  final DateTime issuedAt;
  final String? qrString;
  final String? manualCode;

  Future<void> _shareQr(BuildContext context) async {
    final data = qrString;
    if (data == null) return;
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: true,
    );
    final imageData = await painter.toImageData(1024);
    if (imageData == null) return;

    final dir = await getTemporaryDirectory();
    final timestamp = issuedAt.toUtc().millisecondsSinceEpoch;
    final file = File('${dir.path}/license_$timestamp.png');
    await file.writeAsBytes(imageData.buffer.asUint8List());

    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      text: 'EMPOWER trial license ($trialDays days)',
      subject: 'EMPOWER trial license',
    ));
  }

  Future<void> _shareManualCode(BuildContext context) async {
    final code = manualCode;
    if (code == null) return;
    await SharePlus.instance.share(ShareParams(
      text: 'EMPOWER trial license code ($trialDays days): $code',
      subject: 'EMPOWER trial license',
    ));
  }

  void _copyManualCode(BuildContext context) {
    final code = manualCode;
    if (code == null) return;
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Code copied'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final darkPanel = palette.panel;
    final darkBorder = palette.border;
    final lightText = palette.textPrimary;
    final mutedText = palette.textMuted;
    final cyan = palette.accent;
    final onCyan = palette.onAccent;
    final green = palette.accentGreen;

    final isQr = qrString != null;
    final methodLabel = isQr ? 'QR CODE' : 'MANUAL CODE';
    final accentColor = isQr ? cyan : green;
    final expiryDate =
        issuedAt.add(Duration(days: trialDays));

    return Scaffold(
      appBar: AppBar(
        title: const Text('License issued'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(spacingMd),
          child: Column(
            children: [
              // Professional result card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(spacingLg),
                decoration: BoxDecoration(
                  color: darkPanel,
                  border: Border.all(color: darkBorder),
                  borderRadius: BorderRadius.circular(cardRadius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: spacingMd,
                        vertical: spacingSm,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.14),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.3),
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        methodLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: spacingLg),

                    // QR or Manual Code Display
                    if (isQr) ...[
                      Container(
                        width: 184,
                        height: 184,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: cyan.withValues(alpha: 0.35),
                              blurRadius: 34,
                              offset: const Offset(0, 14),
                            ),
                            BoxShadow(
                              color: cyan.withValues(alpha: 0.25),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: qrString!,
                          version: QrVersions.auto,
                          gapless: true,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Colors.black,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: spacingMd,
                          vertical: spacingLg,
                        ),
                        decoration: BoxDecoration(
                          color: green.withValues(alpha: 0.12),
                          border: Border.all(
                            color: green.withValues(alpha: 0.4),
                            strokeAlign: BorderSide.strokeAlignOutside,
                            style: BorderStyle.solid,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          manualCode!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'JetBrains Mono',
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 4,
                            color: green,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: spacingLg),

                    // Title and subtitle
                    Text(
                      '$trialDays-day trial',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: lightText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Issued ${DateFormat.yMMMd().add_jm().format(issuedAt.toLocal())}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: spacingLg),

                    // Metadata grid
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: darkBorder),
                        borderRadius: BorderRadius.circular(controlRadius),
                      ),
                      child: Column(
                        children: [
                          // Row 1
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(spacingMd),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      right: BorderSide(color: darkBorder),
                                      bottom: BorderSide(color: darkBorder),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'TRIAL LENGTH',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        '$trialDays days',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: lightText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(spacingMd),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: darkBorder),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ISSUE DATE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        DateFormat.yMMMd().format(issuedAt),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: lightText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Row 2
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(spacingMd),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      right: BorderSide(color: darkBorder),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'EXPIRES',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        DateFormat.yMMMd()
                                            .format(expiryDate),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: lightText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(spacingMd),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'METHOD',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        isQr ? 'QR Code' : 'Manual',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: lightText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: spacingLg),

              // Action buttons
              if (isQr) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _shareQr(context),
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Share / Save / Print'),
                    style: FilledButton.styleFrom(
                      backgroundColor: cyan,
                      foregroundColor: onCyan,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(controlRadius),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _copyManualCode(context),
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copy'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: green,
                          side: BorderSide(color: darkBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(controlRadius),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: spacingSm),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _shareManualCode(context),
                        icon: const Icon(Icons.share_rounded),
                        label: const Text('Share'),
                        style: FilledButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: palette.onAccentGreen,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(controlRadius),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: spacingMd),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Back',
                  style: TextStyle(color: cyan),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
