import 'package:flutter/material.dart';

import 'app.dart';
import 'services/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = await ThemeController.load();
  runApp(PdoLicenseIssuerApp(themeController: themeController));
}
