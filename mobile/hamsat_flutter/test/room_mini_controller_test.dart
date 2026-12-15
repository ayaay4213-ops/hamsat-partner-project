// Regression coverage for the persistent room mini-bubble overlay.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamsat_flutter/src/services/room_mini_controller.dart';

void main() {
  tearDown(RoomMiniController.hide);

  testWidgets('mini room bubble displays the room and resumes it on tap', (
    tester,
  ) async {
    var resumed = false;
    RoomMiniController.show('غرفة الاختبار', () => resumed = true);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(child: SizedBox.expand()),
              RoomMiniBubbleOverlay(),
            ],
          ),
        ),
      ),
    );

    expect(find.text('غرفة الاختبار'), findsOneWidget);
    await tester.tap(find.text('غرفة الاختبار'));
    expect(resumed, isTrue);
  });

  testWidgets('hiding the mini room bubble removes it from the overlay', (
    tester,
  ) async {
    RoomMiniController.show('غرفة مؤقتة', () {});

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(child: SizedBox.expand()),
              RoomMiniBubbleOverlay(),
            ],
          ),
        ),
      ),
    );
    expect(find.text('غرفة مؤقتة'), findsOneWidget);

    RoomMiniController.hide();
    await tester.pump();

    expect(find.text('غرفة مؤقتة'), findsNothing);
  });
}
