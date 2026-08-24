import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/issued_license_record.dart';
import '../services/license_issuer_service.dart';
import '../theme.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.issuerService});

  final LicenseIssuerService issuerService;

  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

/// Public so HomeShell can hold a GlobalKey and force a [reload] when the
/// user switches back to this tab — it's kept alive via IndexedStack, so
/// initState only runs once and won't pick up licenses issued while the
/// user was on another tab.
class HistoryScreenState extends State<HistoryScreen> {
  Color get darkPanel => context.palette.panel;
  Color get darkBorder => context.palette.border;
  Color get lightText => context.palette.textPrimary;
  Color get mutedText => context.palette.textMuted;
  Color get cyan => context.palette.accent;
  Color get onCyan => context.palette.onAccent;
  Color get green => context.palette.accentGreen;

  List<IssuedLicenseRecord> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() => _loading = true);
    final records = await widget.issuerService.history();
    if (!mounted) return;
    setState(() {
      _records = records;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {

    final qrCount = _records.where((r) => r.method == IssuanceMethod.qr).length;
    final manualCount =
        _records.where((r) => r.method == IssuanceMethod.manual).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issued licenses'),
      ),
      body: RefreshIndicator(
        onRefresh: reload,
        backgroundColor: darkPanel,
        color: cyan,
        child: _loading
            ? Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(cyan),
                ),
              )
            : CustomScrollView(
                slivers: [
                  // Stats header
                  if (_records.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          spacingMd,
                          spacingMd,
                          spacingMd,
                          spacingLg,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: darkBorder),
                                  borderRadius:
                                      BorderRadius.circular(controlRadius),
                                  color: darkPanel,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: cyan,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: cyan.withValues(alpha: 0.15),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: spacingSm),
                                    Text(
                                      'QR ',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: mutedText,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    Text(
                                      '$qrCount',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: lightText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: spacingSm),
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: darkBorder),
                                  borderRadius:
                                      BorderRadius.circular(controlRadius),
                                  color: darkPanel,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: green,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: green.withValues(alpha: 0.15),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: spacingSm),
                                    Text(
                                      'Manual ',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: mutedText,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    Text(
                                      '$manualCount',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: lightText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // List or empty state
                  if (_records.isEmpty)
                    SliverFillRemaining(
                      child: _buildEmptyState(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: spacingMd,
                        vertical: spacingMd,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final record = _records[index];
                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: spacingSm),
                              child: _buildLicenseItem(record),
                            );
                          },
                          childCount: _records.length,
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildLicenseItem(IssuedLicenseRecord record) {
    final isQr = record.method == IssuanceMethod.qr;
    final accentColor = isQr ? cyan : green;
    final methodLabel = isQr ? 'QR CODE' : 'MANUAL';

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => ResultScreen(
            trialDays: record.trialDays,
            issuedAt: record.issuedAt,
            qrString: record.qrPayload,
            manualCode: record.manualCode,
          ),
        ));
      },
      child: Container(
        padding: const EdgeInsets.all(spacingMd),
        decoration: BoxDecoration(
          color: darkPanel,
          border: Border.all(color: darkBorder),
          borderRadius: BorderRadius.circular(controlRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isQr
                    ? Icons.qr_code_2_rounded
                    : Icons.dialpad_rounded,
                color: accentColor,
                size: 19,
              ),
            ),
            const SizedBox(width: spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${record.trialDays}-day trial',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: lightText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          methodLabel,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: spacingSm),
                      Text(
                        '• ${DateFormat.yMMMd().add_jm().format(record.issuedAt.toLocal())}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: mutedText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: darkPanel,
                border: Border.all(color: darkBorder),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                size: 32,
                color: mutedText,
              ),
            ),
            const SizedBox(height: spacingLg),
            Text(
              'No licenses yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: lightText,
              ),
            ),
            const SizedBox(height: spacingSm),
            Text(
              'Trial licenses you issue will show up here with their full audit trail.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: mutedText,
                fontWeight: FontWeight.w500,
                height: 1.55,
              ),
            ),
            const SizedBox(height: spacingLg),
            FilledButton.icon(
              onPressed: () {
                // Navigate to Issue tab via HomeShell
              },
              icon: const Icon(Icons.bolt_rounded),
              label: const Text('Go to Issue tab'),
              style: FilledButton.styleFrom(
                backgroundColor: cyan,
                foregroundColor: onCyan,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(controlRadius),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
