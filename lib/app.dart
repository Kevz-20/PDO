import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/theme_controller.dart';
import 'theme.dart';

class PdoLicenseIssuerApp extends StatelessWidget {
  const PdoLicenseIssuerApp({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) => MaterialApp(
        title: 'EMPOWER Trial License Issuer',
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: themeController.mode,
        home: HomeShell(themeController: themeController),
      ),
    );
  }
}
