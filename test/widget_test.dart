import 'package:flutter_test/flutter_test.dart';
import 'package:adi_shakti_app/app/app.dart';

void main() {
  testWidgets('Adi Shakti app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const AdiShaktiApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(AdiShaktiApp), findsOneWidget);
  });
}
