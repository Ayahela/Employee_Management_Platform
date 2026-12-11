import 'package:flutter_test/flutter_test.dart';
import 'package:ems/main.dart';

void main() {
  testWidgets('EMS application root builds', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(MyApp), findsOneWidget);
  });
}
