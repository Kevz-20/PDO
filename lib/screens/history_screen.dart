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
    return Scaffold(
      appBar: AppBar(title: const Text('Issued licenses')),
      body: RefreshIndicator(
        onRefresh: reload,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _records.isEmpty
                ? ListView(
                    padding: const EdgeInsets.symmetric(horizontal: spacingLg),
                    children: [
                      const SizedBox(height: 120),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            color: AppColors.pageBackground,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            size: 40,
                            color: AppColors.subtitleText,
                          ),
                        ),
                      ),
                      const SizedBox(height: spacingMd),
                      const Center(
                        child: Text(
                          'No licenses issued yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'Codes you generate on the Issue tab will show up here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.subtitleText, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(spacingMd),
                    itemCount: _records.length,
                    separatorBuilder: (_, _) => const SizedBox(height: spacingSm),
                    itemBuilder: (context, index) {
                      final record = _records[index];
                      final isQr = record.method == IssuanceMethod.qr;
                      final accent = isQr ? AppColors.primaryAccent : AppColors.success;
                      return InkWell(
                        borderRadius: BorderRadius.circular(cardRadius),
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
                          padding: const EdgeInsets.all(spacingSm),
                          decoration: appCardDecoration(),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  isQr ? Icons.qr_code_2_rounded : Icons.dialpad_rounded,
                                  size: 20,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: spacingMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${record.trialDays}-day trial',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppColors.titleText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      DateFormat.yMMMd()
                                          .add_jm()
                                          .format(record.issuedAt.toLocal()),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.subtitleText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  color: AppColors.subtitleText),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
