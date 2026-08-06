import 'package:flutter/material.dart';

import '../services/license_issuer_service.dart';
import '../theme.dart';
import '../widgets/section_card.dart';
import 'result_screen.dart';

enum _Method { qr, manual }

const _presetTrialDays = [30, 60, 90, 180];

class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key, required this.issuerService});

  final LicenseIssuerService issuerService;

  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customDaysController = TextEditingController();

  int? _selectedPreset = 30;
  bool _useCustomDays = false;
  _Method _method = _Method.qr;
  bool _submitting = false;

  @override
  void dispose() {
    _customDaysController.dispose();
    super.dispose();
  }

  int? get _trialDays {
    if (_useCustomDays) {
      return int.tryParse(_customDaysController.text.trim());
    }
    return _selectedPreset;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final trialDays = _trialDays;
    if (trialDays == null || trialDays < 1) return;

    setState(() => _submitting = true);
    try {
      if (_method == _Method.qr) {
        final issued = await widget.issuerService.issueQrLicense(
          trialDays: trialDays,
        );
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(
          builder: (_) => ResultScreen(
            trialDays: issued.record.trialDays,
            issuedAt: issued.record.issuedAt,
            qrString: issued.qrString,
          ),
        ));
      } else {
        final issued = await widget.issuerService.issueManualLicense(
          trialDays: trialDays,
        );
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(
          builder: (_) => ResultScreen(
            trialDays: issued.record.trialDays,
            issuedAt: issued.record.issuedAt,
            manualCode: issued.manualCode,
          ),
        ));
      }
      if (!mounted) return;
      _customDaysController.clear();
      setState(() => _useCustomDays = false);
    } on LicenseIssuerNotReadyException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(e.message),
        duration: const Duration(seconds: 5),
      ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Issue Trial License')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(spacingMd),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Generate a signed trial-activation code for EMPOWER.',
                  style: const TextStyle(
                    color: AppColors.subtitleText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: spacingLg),
                SectionCard(
                  icon: Icons.timelapse_rounded,
                  title: 'Trial length',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: spacingSm,
                        runSpacing: spacingSm,
                        children: [
                          for (final days in _presetTrialDays)
                            ChoiceChip(
                              label: Text('$days days'),
                              selected: !_useCustomDays && _selectedPreset == days,
                              onSelected: (_) => setState(() {
                                _useCustomDays = false;
                                _selectedPreset = days;
                              }),
                            ),
                          ChoiceChip(
                            label: const Text('Custom'),
                            selected: _useCustomDays,
                            onSelected: (_) => setState(() => _useCustomDays = true),
                          ),
                        ],
                      ),
                      if (_useCustomDays) ...[
                        const SizedBox(height: spacingMd),
                        TextFormField(
                          controller: _customDaysController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Days',
                            hintText: '1–255',
                          ),
                          validator: (value) {
                            if (!_useCustomDays) return null;
                            final n = int.tryParse(value?.trim() ?? '');
                            if (n == null || n < 1 || n > 255) {
                              return 'Enter 1–255';
                            }
                            return null;
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: spacingMd),
                SectionCard(
                  icon: Icons.send_to_mobile_rounded,
                  title: 'Issue as',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SegmentedButton<_Method>(
                        segments: const [
                          ButtonSegment(
                            value: _Method.qr,
                            label: Text('QR code'),
                            icon: Icon(Icons.qr_code_2_rounded),
                          ),
                          ButtonSegment(
                            value: _Method.manual,
                            label: Text('Manual code'),
                            icon: Icon(Icons.dialpad_rounded),
                          ),
                        ],
                        selected: {_method},
                        onSelectionChanged: (s) => setState(() => _method = s.first),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _method == _Method.manual
                            ? Padding(
                                key: const ValueKey('manual-note'),
                                padding: const EdgeInsets.only(top: spacingSm),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.info_outline_rounded,
                                        size: 16, color: AppColors.subtitleText),
                                    const SizedBox(width: spacingXs),
                                    Expanded(
                                      child: Text(
                                        'Weaker fallback for phones without a '
                                        'camera — resists casual tampering, not '
                                        'a determined attacker. Prefer QR when '
                                        'possible.',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.subtitleText,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox(key: ValueKey('no-note')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: spacingXl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.bolt_rounded),
                    label: Text(_submitting ? 'Generating…' : 'Generate license'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
