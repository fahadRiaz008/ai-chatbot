import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/data/store.dart';
import 'package:ai_chatbot/screens/setup.dart';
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

  for (final width in [360.0, 390.0]) {
    testWidgets('leads section renders at ${width.toInt()}px', (tester) async {
      await pumpAt(tester, Size(width, 780));
      await tester.tap(find.byIcon(Icons.people_rounded).last);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Leads'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Follow-up pipeline'), findsOneWidget);
      expect(find.text('Total leads'), findsOneWidget);
      // Generic bot starts with no leads — owner captures their own.
      expect(find.text('Total leads'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('website widget preview renders at ${width.toInt()}px',
        (tester) async {
      await pumpAt(tester, Size(width, 780));
      await tester.tap(find.byIcon(Icons.people_rounded).last);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Widget'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Live website preview'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Chat with us').first,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Chat with us').first);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Request a callback'), findsOneWidget);
      expect(find.textContaining('I am Nova'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dashboard entry card opens the widget studio', (tester) async {
    await pumpAt(tester, const Size(390, 780));
    await tester.scrollUntilVisible(
      find.text('Set up widget'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Set up widget'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Live website preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('widget chat answers and callback saves a lead', (tester) async {
    await pumpAt(tester, const Size(390, 780));
    await tester.tap(find.byIcon(Icons.people_rounded).last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Widget'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
      find.text('Chat with us').first,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    // scrollUntilVisible overshoots; bring the launcher back down so
    // the panel opens inside the viewport, like a real user would.
    await tester.drag(find.byType(ListView).first, const Offset(0, 430));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Chat with us').first);
    // Step-pump so the panel morph animation fully settles.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Suggested question goes through the real brain. Tap the left
    // end of the chip: in the test font the chip is wider than the
    // panel and its centre sits under the panel edge.
    final chip = find.widgetWithText(ActionChip, 'Price kya hai?');
    final chipRect = tester.getRect(chip);
    await tester.tapAt(Offset(chipRect.left + 60, chipRect.center.dy));
    // Typing delay + reply + auto-scroll, stepped so frames run.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.textContaining('Monthly tuition'), findsOneWidget);

    // Callback form validates, then captures the lead.
    await tester.ensureVisible(find.text('Request a callback'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Request a callback'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('Call me back'));
    await tester.pump(const Duration(milliseconds: 500));
    // Test-font button text runs past the panel edge; tap its left end.
    var callRect = tester.getRect(find.text('Call me back'));
    await tester.tapAt(Offset(callRect.left + 16, callRect.center.dy));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Please enter'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'Your name'), 'Test Visitor');
    await tester.enterText(
        find.widgetWithText(TextField, '0300-1234567'), '0300-7776665');
    await tester.pump(const Duration(milliseconds: 400));
    // enterText scrolled the button under the header; pull it back down.
    await tester.drag(find.byType(ListView).first, const Offset(0, 260));
    await tester.pump(const Duration(milliseconds: 600));
    callRect = tester.getRect(find.text('Call me back'));
    await tester.tapAt(Offset(callRect.left + 16, callRect.center.dy));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('Lead saved'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The captured lead is waiting in the Leads section.
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Leads'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
      find.text('Test Visitor'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Test Visitor'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Flush the snackbar timer.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('add lead dialog validates before saving', (tester) async {
    await pumpAt(tester, const Size(390, 780));
    await tester.tap(find.byIcon(Icons.people_rounded).last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Leads'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
      find.text('Add lead'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Add lead'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Save lead'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
        find.textContaining('Please enter the customer name'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'Customer name *'), 'Dialog Lead');
    await tester.enterText(
        find.widgetWithText(TextField, 'Phone or email *'), '0321-5550001');
    await tester.tap(find.text('Save lead'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('added to your leads'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Flush the snackbar timer.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('desktop layout shows sidebar + bot inspector', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    expect(find.text('BotStudio'), findsWidgets);
    await tester.tap(find.text('Try My Bot').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Bot details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('setup wizard opens with type step and mascot choices',
      (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    expect(find.text('Apna chatbot banao'), findsWidgets);
    await tester
        .pumpWidget(MaterialApp(home: SetupScreen(store: ChatbotStore())));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('Step 1 of 5'), findsOneWidget);
    expect(find.text('Other'), findsWidgets);
    await tester.tap(find.text('Other').last);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Apna type likho'), findsWidgets);
    await tester.tap(find.text('Agla step'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('Step 2 of 5'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mascot chuno'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Emerald Sweet'), findsOneWidget);
    expect(find.text('Mono Minimal'), findsOneWidget);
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
    expect(find.textContaining('Monthly tuition'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
