import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/issued_license_record.dart';
import '../services/license_issuer_service.dart';
import '../theme.dart';
import 'result_screen.dart';

enum _MethodFilter { all, qr, manual }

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
  Color get surfaceSunken => context.palette.surfaceSunken;

  List<IssuedLicenseRecord> _records = [];
  bool _loading = true;
  _MethodFilter _filter = _MethodFilter.all;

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

    final now = DateTime.now();
    final thisMonthCount = _records
        .where((r) =>
            r.issuedAt.toLocal().year == now.year &&
            r.issuedAt.toLocal().month == now.month)
        .length;

    final filtered = switch (_filter) {
      _MethodFilter.all => _records,
      _MethodFilter.qr =>
        _records.where((r) => r.method == IssuanceMethod.qr).toList(),
      _MethodFilter.manual =>
        _records.where((r) => r.method == IssuanceMethod.manual).toList(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Issued licenses'),
            if (_records.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                '$thisMonthCount license${thisMonthCount == 1 ? '' : 's'} issued this month',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: cyan.withValues(alpha: 0.75),
                ),
              ),
            ],
          ],
        ),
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
                  // Filter pills
                  if (_records.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          spacingMd,
                          spacingMd,
                          spacingMd,
                          spacingLg,
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterPill(
                                label: 'All',
                                count: _records.length,
                                color: cyan,
                                showDot: false,
                                filter: _MethodFilter.all,
                              ),
                              const SizedBox(width: spacingSm),
                              _buildFilterPill(
                                label: 'QR',
                                count: qrCount,
                                color: cyan,
                                filter: _MethodFilter.qr,
                              ),
                              const SizedBox(width: spacingSm),
                              _buildFilterPill(
                                label: 'Manual',
                                count: manualCount,
                                color: green,
                                filter: _MethodFilter.manual,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // List or empty state
                  if (_records.isEmpty)
                    SliverFillRemaining(
                      child: _buildEmptyState(),
                    )
                  else if (filtered.isEmpty)
                    SliverFillRemaining(
                      child: _buildNoMatchState(),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: spacingMd,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final record = filtered[index];
                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: spacingSm),
                              child: _buildLicenseItem(record),
                            );
                          },
                          childCount: filtered.length,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(child: _buildEndMarker()),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required int count,
    required Color color,
    required _MethodFilter filter,
    bool showDot = true,
  }) {
    final selected = _filter == filter;
    return GestureDetector(
      onTap: () => setState(() => _filter = filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : darkPanel,
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : darkBorder,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? color : mutedText.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? color : mutedText,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? color : mutedText.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEndMarker() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: spacingLg),
      child: Column(
        children: [
          Container(width: 32, height: 1, color: darkBorder),
          const SizedBox(height: spacingSm),
          Text(
            'Beginning of history',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: mutedText.withValues(alpha: 0.6),
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMatchState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(spacingLg),
        child: Text(
          'No licenses match this filter.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: mutedText,
            fontWeight: FontWeight.w500,
          ),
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
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                border: Border.all(color: accentColor.withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isQr
                    ? Icons.qr_code_2_rounded
                    : Icons.dialpad_rounded,
                color: accentColor,
                size: 20,
              ),
            ),
            const SizedBox(width: spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.trialDays == 0
                        ? 'Lifetime license'
                        : '${record.trialDays}-day trial',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: lightText,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: spacingSm,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          methodLabel,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      Text(
                        DateFormat.yMMMd().add_jm().format(record.issuedAt.toLocal()),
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
            const SizedBox(width: spacingSm),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: surfaceSunken,
                shape: BoxShape.circle,
                border: Border.all(color: darkBorder),
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: mutedText,
                size: 16,
              ),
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
