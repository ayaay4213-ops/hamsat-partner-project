import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hamsat_flutter/src/app.dart';

void main() {
  setUpAll(() async {
    WidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'hamsat_intro_seen_v1': true});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable-key',
    );
  });

  testWidgets('HAMSAT shows native sign-in screen when signed out', (tester) async {
    await tester.pumpWidget(const HamsatApp());
    await tester.pumpAndSettle();

    expect(find.text('HAMSAT'), findsOneWidget);
    expect(find.text('متابعة بالبريد الإلكتروني'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
  });
}
