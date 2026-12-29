import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/services/api_service.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/features/chat/chat_widgets.dart';
import 'package:mobile_app/l10n/chat_copy.dart';
import 'package:mobile_app/l10n/generated/app_localizations.dart';

void main() {
  test('Basic bold formatting preserves answer text', () {
    expect(
      answerSpans('A **budget** is a plan.').map((span) => span.text).join(),
      'A budget is a plan.',
    );
    expect(answerSpans('No formatting.').single.text, 'No formatting.');
  });

  Widget shell(Widget child) => MaterialApp(
    theme: AppTheme.lightTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 720),
          textScaler: TextScaler.linear(1.5),
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 360,
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    ),
  );

  testWidgets('Source and listen use their real callbacks', (tester) async {
    const source = ChatSource(
      id: 'S1',
      source: 'RBI sample',
      url: 'https://rbi.org.in/sample.pdf',
      page: 19,
    );
    ChatSource? tapped;
    var listened = false;
    await tester.pumpWidget(
      shell(
        SaathiChatBubble(
          text: 'A **budget** is a plan.',
          isUser: false,
          sources: const [source],
          onListen: () => listened = true,
          onOpenSource: (value) => tapped = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('RBI sample'));
    expect(tapped, same(source));
    await tester.ensureVisible(find.byType(OutlinedButton));
    await tester.tap(find.byType(OutlinedButton));
    expect(listened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Suggestions contain original question and use selection callback',
    (tester) async {
      String? received;
      const question = 'What is a budget?';
      await tester.pumpWidget(
        shell(
          Builder(
            builder: (context) {
              final copy = ChatCopy.of(context);
              return SaathiSuggestionList(
                label: copy.followUp,
                questions: [copy.simple(question)],
                onSelect: (value) => received = value,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(question));
      expect(received, contains(question));
      expect(tester.takeException(), isNull);
    },
  );
}
