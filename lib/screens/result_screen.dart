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

  static const darkBg = Color(0xFF0a0e16);
  static const darkPanel = Color(0xFF131a29);
  static const darkBorder = Color(0xFF232e46);
  static const lightText = Color(0xFFEAEDF5);
  static const mutedText = Color(0xFF8a93ac);
  static const cyan = Color(0xFF4fe0c8);
  static const green = Color(0xFF4fd88a);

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
    final isQr = qrString != null;
    final methodLabel = isQr ? 'QR CODE' : 'MANUAL CODE';
    final accentColor = isQr ? cyan : green;
    final expiryDate =
        issuedAt.add(Duration(days: trialDays));

    return Scaffold(
      backgroundColor: darkBg,
      appBar: AppBar(
        title: const Text(
          'License issued',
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
                      color: Colors.black.withOpacity(0.3),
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
                        color: accentColor.withOpacity(0.14),
                        border: Border.all(
                          color: accentColor.withOpacity(0.3),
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
                              color: cyan.withOpacity(0.35),
                              blurRadius: 34,
                              offset: const Offset(0, 14),
                            ),
                            BoxShadow(
                              color: cyan.withOpacity(0.25),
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
                          color: green.withOpacity(0.12),
                          border: Border.all(
                            color: green.withOpacity(0.4),
                            strokeAlign: BorderSide.strokeAlignOutside,
                            style: BorderStyle.solid,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          manualCode!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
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
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: lightText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Issued ${DateFormat.yMMMd().add_jm().format(issuedAt.toLocal())}',
                      style: const TextStyle(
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
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        '$trialDays days',
                                        style: const TextStyle(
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
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        DateFormat.yMMMd().format(issuedAt),
                                        style: const TextStyle(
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
                                        style: const TextStyle(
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
                                        style: const TextStyle(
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
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: mutedText,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: spacingSm),
                                      Text(
                                        isQr ? 'QR Code' : 'Manual',
                                        style: const TextStyle(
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
                      foregroundColor: const Color(0xFF0a0e16),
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
                          side: const BorderSide(color: darkBorder),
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
                          foregroundColor: const Color(0xFF0a0e16),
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
                child: const Text(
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
