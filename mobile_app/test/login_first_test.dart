import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_app/core/services/auth_service.dart';
import 'package:mobile_app/features/auth/account_screen.dart';
import 'package:mobile_app/features/home/home_screen.dart';
import 'package:mobile_app/features/onboarding/onboarding_screen.dart';
import 'package:mobile_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

ArthSaathiApp testApp({bool initialized = true}) => ArthSaathiApp(
  prefs: SharedPreferencesAsync(),
  initialLanguage: initialized ? 'en-IN' : null,
  initialCompleted: initialized,
  initialSettings: const {},
);

Future<void> fakeLogin() => http.runWithClient(
  () => AuthService.signIn(
    email: 'test@example.invalid',
    password: 'synthetic-password',
  ),
  () => MockClient((request) async {
    if (request.url.path.endsWith('/login')) {
      return http.Response(
        jsonEncode({
          'access_token': 'synthetic-test-token',
          'expires_in': 1800,
        }),
        200,
      );
    }
    return http.Response(
      jsonEncode({
        'id': 'test-id',
        'name': 'Test User',
        'email': 'test@example.invalid',
      }),
      200,
    );
  }),
);

void main() {
  setUp(AuthService.signOut);
  tearDown(AuthService.signOut);

  testWidgets('Launch shows login, not dashboard or language onboarding', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(initialized: false));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Return to home'), findsNothing);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('New here? Create an account'), findsOneWidget);
  });

  testWidgets(
    'Successful login shows dashboard; logout removes pushed private route',
    (tester) async {
      await tester.pumpWidget(testApp());
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);
      await fakeLogin();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AccountScreen), findsNothing);
      final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
      navigator.push(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Private test route')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Private test route'), findsOneWidget);
      AuthService.signOut();
      await tester.pumpAndSettle();
      expect(find.text('Private test route'), findsNothing);
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.byType(AccountScreen), findsOneWidget);
    },
  );

  testWidgets('First-time setup still follows login', (tester) async {
    await tester.pumpWidget(testApp(initialized: false));
    await tester.pumpAndSettle();
    await fakeLogin();
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(AccountScreen), findsNothing);
    AuthService.signOut();
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
  });
}
