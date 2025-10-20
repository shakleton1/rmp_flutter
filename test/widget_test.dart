// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter/material.dart';

import 'package:supabase_project/screens/auth/sign_in_screen.dart';

void main() {
  testWidgets('Auth screen toggles between sign in and registration link flow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SignInScreen(onAuthenticated: _noop),
      ),
    );

    expect(find.text('Email'), findsOneWidget);
    final signInButtonFinder =
        find.widgetWithText(FilledButton, 'Отправить ссылку для входа');
    expect(signInButtonFinder, findsOneWidget);
    expect(tester.widget<FilledButton>(signInButtonFinder).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).first, 'user@example.com');
    await tester.pumpAndSettle();

    expect(tester.widget<FilledButton>(signInButtonFinder).onPressed, isNotNull);

    await tester.tap(find.text('Нет аккаунта? Зарегистрироваться'));
    await tester.pumpAndSettle();

    final registerButtonFinder =
        find.widgetWithText(FilledButton, 'Отправить ссылку для регистрации');
    expect(registerButtonFinder, findsOneWidget);
    expect(tester.widget<FilledButton>(registerButtonFinder).onPressed, isNotNull);
  });
}

void _noop() {}
