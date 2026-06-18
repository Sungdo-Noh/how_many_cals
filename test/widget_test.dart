// File description: Basic Flutter widget test entry file. It provides a starting point for verifying that
// important widgets render correctly in a test environment.

import 'package:flutter_test/flutter_test.dart';
import 'package:how_many_cals/main.dart';
import 'package:how_many_cals/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('renders the home screen', (tester) async {
    SharedPreferences.setMockInitialValues({'ocm_access_token': 'test-token'});

    await tester.pumpWidget(const OcalmonApp(initialRoute: '/'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
