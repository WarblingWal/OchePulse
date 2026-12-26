import 'package:flutter_test/flutter_test.dart';
import 'package:oche_pulse/main.dart';

void main() {
  testWidgets('OchePulse app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const OchePulseApp());
    expect(find.text('OCHEPULSE'), findsOneWidget);
  });
}
