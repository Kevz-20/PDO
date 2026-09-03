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
  bool _lifetime = false;
  _Method _method = _Method.qr;
  bool _submitting = false;
  bool _showCustomError = false;

  Color get darkPanel => context.palette.panel;
  Color get darkBorder => context.palette.border;
  Color get surfaceSunken => context.palette.surfaceSunken;
  Color get lightText => context.palette.textPrimary;
  Color get mutedText => context.palette.textMuted;
  Color get cyan => context.palette.accent;
  Color get onCyan => context.palette.onAccent;
  Color get danger => context.palette.danger;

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
    if (_lifetime) return 0;
    if (_useCustomDays) {
      return int.tryParse(_customDaysController.text.trim());
    }
    return _selectedPreset;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final trialDays = _trialDays;
    if (trialDays == null || trialDays < 0) return;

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
      _lifetime = false;
      _customDaysController.clear();
      _showCustomError = false;
    });
  }

  void _setLifetime() {
    setState(() {
      _lifetime = true;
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue Trial License'),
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
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: _lifetime ? 0.4 : 1,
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
                      Divider(color: darkBorder, height: 1),
                      const SizedBox(height: spacingMd),

                      // Lifetime (no-expiry) option
                      _buildLifetimeOption(),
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
                    ],
                  ),
                ),

                const SizedBox(height: spacingXl),

                // Generate button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(controlRadius),
                      color: _submitting ? Colors.grey.shade600 : null,
                      gradient: _submitting
                          ? null
                          : LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(cyan, Colors.white, 0.25)!,
                                cyan,
                                Color.lerp(cyan, Colors.black, 0.15)!,
                              ],
                            ),
                      boxShadow: _submitting
                          ? null
                          : [
                              BoxShadow(
                                color: cyan.withValues(alpha: 0.4),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(controlRadius),
                        onTap: _submitting ? null : _handleGeneratePress,
                        child: Center(
                          child: _submitting
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(onCyan),
                                      ),
                                    ),
                                    const SizedBox(width: spacingSm),
                                    Text(
                                      'Generating…',
                                      style: TextStyle(
                                        color: onCyan,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.bolt_rounded, color: onCyan),
                                    const SizedBox(width: spacingSm),
                                    Text(
                                      'Generate license',
                                      style: TextStyle(
                                        color: onCyan,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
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
    return Container(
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
                    color: cyan.withValues(alpha: 0.15),
                    border: Border.all(color: cyan.withValues(alpha: 0.35)),
                    borderRadius: BorderRadius.circular(10),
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
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: cyan,
                        letterSpacing: 1.4,
                      ),
                    ),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: lightText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: spacingMd),
            Divider(color: darkBorder, height: 1),
            const SizedBox(height: spacingMd),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildPresetButton(int days) {
    final isSelected = !_useCustomDays && !_lifetime && _selectedPreset == days;
    return GestureDetector(
      onTap: () => _setPreset(days),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: spacingMd,
          vertical: spacingSm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? cyan.withValues(alpha: 0.14) : surfaceSunken,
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
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: isSelected ? cyan : lightText,
              ),
            ),
            Text(
              'DAYS',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: isSelected ? cyan.withValues(alpha: 0.8) : mutedText,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _customMin = 1;
  static const _customMax = 255;

  int get _customValue {
    final val = int.tryParse(_customDaysController.text.trim());
    if (val == null) return 45;
    return val.clamp(_customMin, _customMax);
  }

  void _adjustCustom(int delta) {
    final next = (_customValue + delta).clamp(_customMin, _customMax);
    setState(() {
      _useCustomDays = true;
      _lifetime = false;
      _customDaysController.text = '$next';
      _showCustomError = false;
    });
  }

  Widget _buildCustomInput() {
    final borderColor = _showCustomError
        ? danger
        : _useCustomDays
            ? cyan
            : darkBorder;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: spacingMd,
        vertical: spacingSm,
      ),
      decoration: BoxDecoration(
        color: _useCustomDays ? surfaceSunken : Colors.transparent,
        border: Border.all(
          color: borderColor,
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
          Container(
            decoration: BoxDecoration(
              color: surfaceSunken,
              border: Border.all(color: darkBorder),
              borderRadius: BorderRadius.circular(controlRadius - 4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _stepperButton(
                  icon: Icons.remove_rounded,
                  onTap: () => _adjustCustom(-1),
                ),
                Container(width: 1, height: 22, color: darkBorder),
                SizedBox(
                  width: 44,
                  child: TextField(
                    controller: _customDaysController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    onTap: () => setState(() {
                      _useCustomDays = true;
                      _lifetime = false;
                    }),
                    onChanged: (_) {
                      setState(() {
                        _useCustomDays = true;
                        _lifetime = false;
                      });
                      _validateCustomInput();
                    },
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: lightText,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      hintText: '$_customValue',
                      hintStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: mutedText,
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 22, color: darkBorder),
                _stepperButton(
                  icon: Icons.add_rounded,
                  onTap: () => _adjustCustom(1),
                ),
              ],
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
    );
  }

  Widget _stepperButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Icon(icon, size: 18, color: cyan),
      ),
    );
  }

  Widget _buildLifetimeOption() {
    return GestureDetector(
      onTap: _lifetime ? () => setState(() => _lifetime = false) : _setLifetime,
      child: Container(
        padding: const EdgeInsets.all(spacingMd),
        decoration: BoxDecoration(
          color: _lifetime ? cyan.withValues(alpha: 0.12) : surfaceSunken,
          border: Border.all(
            color: _lifetime ? cyan : darkBorder,
            width: _lifetime ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(controlRadius),
          boxShadow: _lifetime
              ? [
                  BoxShadow(
                    color: cyan.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _lifetime ? cyan.withValues(alpha: 0.15) : darkBorder,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.all_inclusive_rounded,
                color: _lifetime ? cyan : mutedText,
                size: 20,
              ),
            ),
            const SizedBox(width: spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lifetime license',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: lightText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Never expires — no trial length applies',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (_lifetime)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: cyan,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check,
                  size: 14,
                  color: onCyan,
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
    final isSelected = _method == method;
    return GestureDetector(
      onTap: () => setState(() => _method = method),
      child: Container(
        padding: const EdgeInsets.all(spacingMd),
        decoration: BoxDecoration(
          color: isSelected ? cyan.withValues(alpha: 0.12) : surfaceSunken,
          border: Border.all(
            color: isSelected ? cyan : darkBorder,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(controlRadius),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: cyan.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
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
                    color: isSelected ? cyan.withValues(alpha: 0.15) : darkBorder,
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
                    decoration: BoxDecoration(
                      color: cyan,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check,
                      size: 12,
                      color: onCyan,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: spacingMd),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: lightText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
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
