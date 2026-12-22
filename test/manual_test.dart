import 'package:ai_chatbot/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('manual opens in Urdu, toggles to English, navigates',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));

    await tester.tap(find.text('Manual').last);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('صارف رہنما'), findsOneWidget);
    expect(find.text('وہاں لے چلو'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('English'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('User Manual'), findsOneWidget);
    expect(find.text('Take me there'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('manual renders on mobile without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));

    await tester.tap(find.byIcon(Icons.auto_stories_rounded).last);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('صارف رہنما'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
