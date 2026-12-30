import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamsat/features/auth/presentation/auth_screen.dart';

void main() {
  Widget buildSubject() => const MaterialApp(home: AuthScreen());

  testWidgets('shows the HAMSAT sign-in form in Arabic', (tester) async {
    await tester.pumpWidget(buildSubject());

    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(find.text('البريد الإلكتروني'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
  });

  testWidgets('switches to account creation and shows confirmation field',
      (tester) async {
    await tester.pumpWidget(buildSubject());

    await tester.tap(find.text('ليس لديك حساب؟ إنشاء حساب'));
    await tester.pump();

    expect(find.text('إنشاء حساب جديد'), findsOneWidget);
    expect(find.text('تأكيد كلمة المرور'), findsOneWidget);
    expect(find.text('إنشاء الحساب'), findsOneWidget);
  });

  testWidgets('validates an empty email and password without calling Auth',
      (tester) async {
    await tester.pumpWidget(buildSubject());

    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pump();

    expect(find.text('أدخلي بريداً إلكترونياً صحيحاً'), findsOneWidget);
    expect(find.text('كلمة المرور يجب أن تكون 6 أحرف على الأقل'),
        findsOneWidget);
  });
}
