import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final darkPanel = palette.panel;
    final darkBorder = palette.border;
    final lightText = palette.textPrimary;
    final mutedText = palette.textMuted;
    final cyan = palette.accent;
    final green = palette.accentGreen;

    final isQr = qrString != null;
    final isLifetime = trialDays == 0;
    final methodLabel = isQr ? 'QR CODE' : 'MANUAL CODE';
    final accentColor = isQr ? cyan : green;
    final expiryDate =
        isLifetime ? null : issuedAt.add(Duration(days: trialDays));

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
                      isLifetime ? 'Lifetime license' : '$trialDays-day trial',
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
                                        isLifetime ? 'Lifetime' : '$trialDays days',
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
                                        isLifetime
                                            ? 'Never'
                                            : DateFormat.yMMMd()
                                                .format(expiryDate!),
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

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lightText,
                    side: BorderSide(color: darkBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(controlRadius),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
