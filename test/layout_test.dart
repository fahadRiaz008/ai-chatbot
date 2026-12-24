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
    testWidgets('guided form renders at ${width.toInt()}px', (tester) async {
      await pumpAt(tester, Size(width, 780));
      expect(find.text('Build your website chatbot'), findsOneWidget);
      expect(find.text('Live preview'), findsWidgets);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 14; i++) {
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -700),
        );
        await tester.pump(const Duration(milliseconds: 120));
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Where is your website built?'), findsOneWidget);
      expect(find.text('WordPress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('desktop shows form with live preview beside it', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    expect(find.text('BotStudio'), findsWidgets);
    expect(find.text('Live preview'), findsOneWidget);
    expect(find.text('Step 1 of 6 · Basics'), findsOneWidget);
    expect(find.text('Autosaved'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextField, 'Type your question…'),
      'How much does it cost?',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('exact quote'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('premium full header with fade mask and easy form cues', (
    tester,
  ) async {
    await pumpAt(tester, const Size(390, 780));
    expect(find.byKey(const ValueKey('premium-full-header')), findsOneWidget);
    expect(find.byKey(const ValueKey('header-fade-mask')), findsOneWidget);
    expect(find.textContaining('Continue:'), findsOneWidget);
    expect(find.text('Done'), findsWidgets);
    await tester.tap(find.textContaining('Continue:'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('platform choice shows only that guide', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    for (var i = 0; i < 14; i++) {
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -700),
      );
      await tester.pump(const Duration(milliseconds: 120));
    }
    await Scrollable.ensureVisible(
      tester.element(find.text('WordPress')),
      alignment: 0.35,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('WordPress'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('WordPress dashboard'), findsOneWidget);
    expect(find.textContaining('theme.liquid'), findsNothing);
    expect(find.text('Copy embed code'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
