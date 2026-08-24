import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pdo_license_issuer/app.dart';
import 'package:pdo_license_issuer/services/theme_controller.dart';

void main() {
  testWidgets('app launches to the Issue tab', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeController = await ThemeController.load();
    await tester.pumpWidget(PdoLicenseIssuerApp(themeController: themeController));
    await tester.pumpAndSettle();

    expect(find.text('Issue Trial License'), findsOneWidget);
    expect(find.text('Trial length'), findsOneWidget);
    expect(find.text('Issue method'), findsOneWidget);
  });
}
