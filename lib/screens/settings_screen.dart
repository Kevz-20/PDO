import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../services/theme_controller.dart';
import '../theme.dart';
import '../widgets/app_bottom_sheet.dart';

/// App-wide preferences: appearance (Light/Dark/System) and the account
/// session. Its own tab rather than nested in Setup, since Setup is about
/// signing keys — a different kind of "settings" a PDO shouldn't confuse
/// with display preferences.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _version;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() => _version = 'v${info.version} (${info.buildNumber})');
    });
  }

  Future<void> _confirmLogOut() async {
    final palette = context.palette;
    final confirmed = await showAppBottomSheet<bool>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: palette.danger.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.logout_rounded, color: palette.danger, size: 19),
              ),
              const SizedBox(width: spacingMd),
              Text(
                'Log out?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingMd),
          Text(
            'You\'ll need to sign back in on this device to issue or view licenses.',
            style: TextStyle(
              color: palette.textMuted,
              fontWeight: FontWeight.w500,
              height: 1.55,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: spacingLg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: spacingSm),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.danger,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Log out'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: palette.panel,
      content: Text('Logged out', style: TextStyle(color: palette.textPrimary)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(spacingMd),
          children: [
            _SectionLabel('APPEARANCE'),
            const SizedBox(height: spacingSm),
            _SettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.palette_rounded, color: palette.accent, size: 19),
                      ),
                      const SizedBox(width: spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Theme',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Choose how this device displays the app',
                              style: TextStyle(fontSize: 11.5, color: palette.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: spacingLg),
                  ListenableBuilder(
                    listenable: widget.themeController,
                    builder: (context, _) => SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.smartphone_rounded, size: 16),
                        ),
                      ],
                      selected: {widget.themeController.mode},
                      onSelectionChanged: (selected) =>
                          widget.themeController.setMode(selected.first),
                      showSelectedIcon: false,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: spacingLg),
            _SectionLabel('ACCOUNT'),
            const SizedBox(height: spacingSm),
            _SettingsCard(
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  onTap: _confirmLogOut,
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: palette.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.logout_rounded, color: palette.danger, size: 19),
                  ),
                  title: Text(
                    'Log out',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: palette.danger,
                    ),
                  ),
                  subtitle: Text(
                    'End this session on the current device',
                    style: TextStyle(fontSize: 11.5, color: palette.textMuted),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: palette.textMuted),
                ),
              ),
            ),

            const SizedBox(height: spacingXl),
            Center(
              child: Text(
                _version == null ? 'EMPOWER Trial License Issuer' : 'EMPOWER Trial License Issuer • $_version',
                style: TextStyle(fontSize: 11.5, color: palette.textMuted, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: spacingSm),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: spacingXs),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
          color: context.palette.textMuted,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child, this.padding = const EdgeInsets.all(spacingLg)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.panel,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: padding,
      child: child,
    );
  }
}
