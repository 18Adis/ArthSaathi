import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/features/home/home_screen.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

Widget app({String language = 'en', double textScale = 1.0}) => MaterialApp(
  theme: AppTheme.lightTheme,
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: HomeScreen(
    currentLanguage: '$language-IN',
    onLanguageChanged: (_) async {},
    onAccessibilityChanged: (_) async {},
  ),
);

void main() {
  testWidgets('Modern home and working money tab', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Money made simple.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Money'));
    await tester.pumpAndSettle();
    expect(find.text('Budget Planner'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    expect(find.text('Money made simple.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hindi and enlarged text do not overflow at narrow width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app(language: 'hi', textScale: 1.5));
    await tester.pumpAndSettle();
    expect(find.text('पैसों की समझ, अब आसान।'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Desktop uses the navigation rail and opens profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Guest'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
