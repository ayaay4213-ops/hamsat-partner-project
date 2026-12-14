import 'package:flutter_test/flutter_test.dart';
import 'package:hamsat_flutter/src/app.dart';

void main() {
  testWidgets('HAMSAT app starts and shows its brand', (tester) async {
    await tester.pumpWidget(const HamsatApp());

    expect(find.text('HAMSAT'), findsOneWidget);
    expect(find.text('نحو تطبيق همسات الأصلي على Flutter'), findsOneWidget);
  });
}
