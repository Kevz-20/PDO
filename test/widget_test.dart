import 'package:flutter_test/flutter_test.dart';

import 'package:pdo_license_issuer/app.dart';

void main() {
  testWidgets('app launches to the Issue tab', (WidgetTester tester) async {
    await tester.pumpWidget(const PdoLicenseIssuerApp());
    await tester.pumpAndSettle();

    expect(find.text('Issue Trial License'), findsOneWidget);
    expect(find.text('Trial length'), findsOneWidget);
    expect(find.text('Issue as'), findsOneWidget);
  });
}
