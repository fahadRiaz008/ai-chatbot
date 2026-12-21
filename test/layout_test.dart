import 'package:ai_chatbot/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));
  }

  for (final width in [360.0, 390.0]) {
    testWidgets('dashboard has no overflow at ${width.toInt()}px',
        (tester) async {
      await pumpAt(tester, Size(width, 780));
      expect(find.textContaining('Assalam o alaikum'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('all mobile tabs render at ${width.toInt()}px', (tester) async {
      await pumpAt(tester, Size(width, 780));
      // Chat tab (icon order in the floating pill nav).
      await tester.tap(find.byIcon(Icons.chat_bubble_rounded).last);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('Online'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.menu_book_rounded).last);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('My Answers'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.bar_chart_rounded).last);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Reports'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.storefront_rounded).last);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('My Shop'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('desktop layout shows sidebar + bot inspector', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    expect(find.text('BotStudio'), findsWidgets);
    await tester.tap(find.text('Try My Bot').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Bot details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sending a chat message gets a bot reply with intent',
      (tester) async {
    await pumpAt(tester, const Size(390, 780));
    await tester.tap(find.byIcon(Icons.chat_bubble_rounded).last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.widgetWithText(TextField, 'Ask Nova anything…'),
        'What is the monthly fee?');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    // Typing indicator is showing.
    expect(find.textContaining('typing'), findsWidgets);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Monthly tuition'), findsOneWidget);
    expect(find.text('Fees'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
