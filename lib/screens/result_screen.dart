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
    final dateStr = DateFormat.yMMMd().add_jm().format(issuedAt.toLocal());

    return Scaffold(
      appBar: AppBar(title: const Text('License issued')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(spacingMd),
          child: Column(
            children: [
              // Hero summary card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(spacingMd),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.heroGradientStart, AppColors.heroGradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(cardRadius),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x332D5BE3),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Colors.white24,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$trialDays-day trial license',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Issued $dateStr',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: spacingXl),
              if (qrString != null) ...[
                Container(
                  padding: const EdgeInsets.all(spacingLg),
                  decoration: appCardDecoration(),
                  child: QrImageView(
                    data: qrString!,
                    version: QrVersions.auto,
                    size: 240,
                    gapless: true,
                    // Pure black (not the navy brand color) — QR scanners
                    // key off luminance contrast, and this code has to
                    // scan reliably on low-end phones in poor lighting,
                    // so maximum contrast wins over brand-color purity here.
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
                const SizedBox(height: spacingLg),
                const Text(
                  'Have the member scan this in the EMPOWER app to activate '
                  'the trial.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.subtitleText, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: spacingLg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _shareQr(context),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: const Text('Share / Save / Print'),
                  ),
                ),
              ],
              if (manualCode != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: spacingMd,
                    vertical: spacingLg,
                  ),
                  decoration: appCardDecoration(),
                  child: Text(
                    manualCode!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: AppColors.titleText,
                    ),
                  ),
                ),
                const SizedBox(height: spacingMd),
                const Text(
                  'Have the member type this into the EMPOWER app to '
                  'activate the trial.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.subtitleText, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: spacingLg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _copyManualCode(context),
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copy'),
                      ),
                    ),
                    const SizedBox(width: spacingSm),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _shareManualCode(context),
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Share'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: spacingLg),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
