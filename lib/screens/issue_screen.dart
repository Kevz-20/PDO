import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/license_issuer_service.dart';
import '../theme.dart';
import 'result_screen.dart';

enum _Method { qr, manual }

const _presetTrialDays = [30, 60, 90, 180];

class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key, required this.issuerService});

  final LicenseIssuerService issuerService;

  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _customDaysController = TextEditingController();
  late AnimationController _fadeController;

  int? _selectedPreset = 60;
  bool _useCustomDays = false;
  _Method _method = _Method.qr;
  bool _submitting = false;
  bool _showCustomError = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _customDaysController.dispose();
    _fadeController.dispose();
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

  void _setPreset(int days) {
    setState(() {
      _selectedPreset = days;
      _useCustomDays = false;
      _customDaysController.clear();
      _showCustomError = false;
    });
  }

  void _validateCustomInput() {
    if (!_useCustomDays) return;
    final val = int.tryParse(_customDaysController.text.trim());
    setState(() {
      _showCustomError = _customDaysController.text.isNotEmpty &&
          (val == null || val < 1 || val > 255);
    });
  }

  @override
  Widget build(BuildContext context) {
    const darkBg = Color(0xFF0a0e16);
    const darkPanel = Color(0xFF131a29);
    const darkBorder = Color(0xFF232e46);
    const lightText = Color(0xFFEAEDF5);
    const mutedText = Color(0xFF8a93ac);
    const cyan = Color(0xFF4fe0c8);

    return Scaffold(
      backgroundColor: darkBg,
      appBar: AppBar(
        title: const Text(
          'Issue Trial License',
          style: TextStyle(color: lightText, fontWeight: FontWeight.w600),
        ),
        backgroundColor: darkBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: lightText),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: spacingMd,
            vertical: spacingLg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Trial length card
                _buildCard(
                  index: '01',
                  title: 'Trial length',
                  icon: Icons.timelapse_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Preset buttons
                      Wrap(
                        spacing: spacingSm,
                        runSpacing: spacingSm,
                        children: [
                          for (final days in _presetTrialDays)
                            _buildPresetButton(days),
                        ],
                      ),
                      const SizedBox(height: spacingMd),

                      // Custom duration input
                      _buildCustomInput(),
                    ],
                  ),
                ),

                const SizedBox(height: spacingMd),

                // Issue method card
                _buildCard(
                  index: '02',
                  title: 'Issue method',
                  icon: Icons.send_to_mobile_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildMethodCard(
                              method: _Method.qr,
                              icon: Icons.qr_code_2_rounded,
                              title: 'QR Code',
                              subtitle: 'Signed, scannable',
                            ),
                          ),
                          const SizedBox(width: spacingSm),
                          Expanded(
                            child: _buildMethodCard(
                              method: _Method.manual,
                              icon: Icons.dialpad_rounded,
                              title: 'Manual Code',
                              subtitle: 'No camera needed',
                            ),
                          ),
                        ],
                      ),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 250),
                        crossFadeState: _method == _Method.manual
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(top: spacingMd),
                          child: Container(
                            padding: const EdgeInsets.all(spacingMd),
                            decoration: BoxDecoration(
                              color: const Color(0xFFf5a93f).withOpacity(0.14),
                              border: Border.all(
                                color: const Color(0xFFf5a93f).withOpacity(0.3),
                              ),
                              borderRadius:
                                  BorderRadius.circular(controlRadius),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: Color(0xFFf5a93f),
                                ),
                                const SizedBox(width: spacingSm),
                                const Expanded(
                                  child: Text(
                                    'Manual codes resist casual tampering but are not as cryptographically robust as QR codes. Use only when a camera isn\'t available.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFe8c088),
                                      height: 1.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: spacingXl),

                // Generate button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _submitting ? null : _handleGeneratePress,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF4fe0c8),
                      foregroundColor: const Color(0xFF0a0e16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(controlRadius),
                      ),
                      disabledBackgroundColor: Colors.grey.shade600,
                    ),
                    child: _submitting
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF0a0e16),
                                  ),
                                ),
                              ),
                              const SizedBox(width: spacingSm),
                              const Text('Generating…'),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.bolt_rounded),
                              const SizedBox(width: spacingSm),
                              const Text('Generate license'),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: spacingXl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleGeneratePress() {
    if (_useCustomDays) {
      _validateCustomInput();
      if (_showCustomError) return;
    }
    _submit();
  }

  Widget _buildCard({
    required String index,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    const darkPanel = Color(0xFF131a29);
    const darkBorder = Color(0xFF232e46);
    const lightText = Color(0xFFEAEDF5);
    const mutedText = Color(0xFF8a93ac);
    const cyan = Color(0xFF4fe0c8);

    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card header
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cyan.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: cyan,
                    size: 20,
                  ),
                ),
                const SizedBox(width: spacingMd),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      index,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: mutedText,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: lightText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: spacingMd),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildPresetButton(int days) {
    const cyan = Color(0xFF4fe0c8);
    const darkBorder = Color(0xFF232e46);
    const darkBg = Color(0xFF0d1220);
    const lightText = Color(0xFFEAEDF5);
    const mutedText = Color(0xFF8a93ac);

    final isSelected = !_useCustomDays && _selectedPreset == days;
    return GestureDetector(
      onTap: () => _setPreset(days),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: spacingMd,
          vertical: spacingSm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? cyan.withOpacity(0.14) : darkBg,
          border: Border.all(
            color: isSelected ? cyan : darkBorder,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$days',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isSelected ? cyan : lightText,
              ),
            ),
            Text(
              'DAYS',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: isSelected ? cyan : mutedText,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomInput() {
    const cyan = Color(0xFF4fe0c8);
    const darkBorder = Color(0xFF232e46);
    const darkBg = Color(0xFF0d1220);
    const lightText = Color(0xFFEAEDF5);
    const mutedText = Color(0xFF8a93ac);
    const danger = Color(0xFFff6b6b);

    return GestureDetector(
      onTap: () {
        setState(() => _useCustomDays = true);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: spacingMd,
          vertical: spacingSm,
        ),
        decoration: BoxDecoration(
          color: _useCustomDays ? darkBg : Colors.transparent,
          border: Border.all(
            color: _showCustomError
                ? danger
                : _useCustomDays
                    ? cyan
                    : darkBorder,
            width: _useCustomDays || _showCustomError ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        child: Row(
          children: [
            Text(
              'Custom duration',
              style: TextStyle(
                color: _useCustomDays ? lightText : mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 60,
              child: TextField(
                controller: _customDaysController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                enabled: _useCustomDays,
                onChanged: (_) => _validateCustomInput(),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0a0e16),
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: '—',
                  hintStyle: TextStyle(
                    color: mutedText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: spacingSm),
            Text(
              'days',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodCard({
    required _Method method,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    const cyan = Color(0xFF4fe0c8);
    const darkBorder = Color(0xFF232e46);
    const darkBg = Color(0xFF0d1220);
    const lightText = Color(0xFFEAEDF5);
    const mutedText = Color(0xFF8a93ac);

    final isSelected = _method == method;
    return GestureDetector(
      onTap: () => setState(() => _method = method),
      child: Container(
        padding: const EdgeInsets.all(spacingMd),
        decoration: BoxDecoration(
          color: isSelected ? cyan.withOpacity(0.12) : darkBg,
          border: Border.all(
            color: isSelected ? cyan : darkBorder,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.topRight,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected ? cyan.withOpacity(0.15) : darkBorder,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: isSelected ? cyan : mutedText,
                    size: 20,
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: cyan,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 12,
                      color: Color(0xFF0a0e16),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: spacingMd),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: lightText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
