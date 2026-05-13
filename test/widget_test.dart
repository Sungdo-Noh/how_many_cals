import 'package:flutter_test/flutter_test.dart';
import 'package:how_many_cals/main.dart';
import 'package:how_many_cals/screens/home_screen.dart';

void main() {
  testWidgets('renders the home screen', (tester) async {
    await tester.pumpWidget(const OcalmonApp(initialRoute: '/'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
