import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamsat/features/auth/presentation/auth_screen.dart';
import 'package:hamsat/features/auth/presentation/password_recovery_screen.dart';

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
    expect(
      find.text('كلمة المرور يجب أن تكون 8 أحرف على الأقل'),
      findsOneWidget,
    );
  });

  testWidgets('requires at least eight characters for a new password',
      (tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.tap(find.text('ليس لديك حساب؟ إنشاء حساب'));
    await tester.pump();
    await tester.enterText(
        find.byType(TextFormField).at(0), 'member@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'short12');
    await tester.enterText(find.byType(TextFormField).at(2), 'short12');
    await tester.tap(find.text('إنشاء الحساب'));
    await tester.pump();

    expect(
        find.text('كلمة المرور يجب أن تكون 8 أحرف على الأقل'), findsOneWidget);
  });

  testWidgets(
    'password recovery validates the new password locally',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PasswordRecoveryScreen()),
      );

      await tester.tap(find.text('حفظ كلمة المرور'));
      await tester.pump();

      expect(
        find.text('كلمة المرور يجب أن تتكون من 8 أحرف على الأقل.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'password recovery rejects mismatched confirmation locally',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PasswordRecoveryScreen()),
      );

      await tester.enterText(
        find.byType(TextField).at(0),
        'StrongPass123',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'DifferentPass123',
      );
      await tester.tap(find.text('حفظ كلمة المرور'));
      await tester.pump();

      expect(find.text('كلمتا المرور غير متطابقتين.'), findsOneWidget);
    },
  );
}
