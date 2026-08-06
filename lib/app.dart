import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'theme.dart';

class PdoLicenseIssuerApp extends StatelessWidget {
  const PdoLicenseIssuerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EMPOWER Trial License Issuer',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}
