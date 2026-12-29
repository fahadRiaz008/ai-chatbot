import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/quick_questions.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Business business(List<String> chips) => Business(
  id: 'mine',
  type: BusinessType.other,
  name: 'My Website',
  tagline: '',
  greeting: 'Hello!',
  botName: 'Nova',
  suggestedQuestions: chips,
);

KnowledgeEntry entry(
  String category,
  String question,
  String answer,
  List<String> keywords, {
  bool enabled = true,
  int timesUsed = 0,
}) => KnowledgeEntry(
  id: 'kb-$question',
  businessId: 'mine',
  category: category,
  question: question,
  answer: answer,
  keywords: keywords,
  enabled: enabled,
  timesUsed: timesUsed,
);

List<KnowledgeEntry> seedKnowledge() => [
  entry('About', 'What do you offer?', 'Quality products and services.', [
    'services',
    'products',
    'about',
  ]),
  entry('Pricing', 'How much does it cost?', 'Prices depend on your choice.', [
    'price',
    'cost',
    'fee',
  ]),
  entry('Contact', 'How can I contact you?', 'Leave your number here.', [
    'contact',
    'phone',
    'number',
  ]),
  entry('Hours', 'What are your opening hours?', 'Mon to Sat, 9 AM to 8 PM.', [
    'hours',
    'timings',
    'open',
  ]),
  entry('Location', 'Where are you located?', 'See the contact page.', [
    'location',
    'address',
    'where',
  ]),
];

void main() {
  group('smart quick questions', () {
    test('recommends best four in visitor order, one per topic', () {
      final report = SmartQuickQuestions.evaluate(
        business: business(const ['Request a callback']),
        knowledge: seedKnowledge(),
      );
      expect(report.recommended.map((p) => p.question).toList(), [
        'What do you offer?',
        'How much does it cost?',
        'How can I contact you?',
        'What are your opening hours?',
      ]);
      expect(report.recommended.first.reason, contains('what you offer'));
      expect(report.recommended[1].reason, contains('Price'));
    });

    test('flags a chip the bot cannot answer', () {
      final report = SmartQuickQuestions.evaluate(
        business: business(const [
          'What do you offer?',
          'How much does it cost?',
          'How can I contact you?',
          'Do you sell aeroplane tickets?',
        ]),
        knowledge: seedKnowledge(),
      );
      expect(report.answerableCount, 3);
      final stuck = report.items.last;
      expect(stuck.answerable, isFalse);
      expect(stuck.issues.join(), contains('cannot answer'));
      expect(report.score, lessThan(90));
    });

    test('healthy four chips score 100 and are already best', () {
      final report = SmartQuickQuestions.evaluate(
        business: business(const [
          'What do you offer?',
          'How much does it cost?',
          'How can I contact you?',
          'What are your opening hours?',
        ]),
        knowledge: seedKnowledge(),
      );
      expect(report.healthyCount, 4);
      expect(report.score, 100);
      expect(report.grade, 'Tap-ready');
      expect(report.alreadyBest, isTrue);
    });

    test('flags duplicates and over-long chips', () {
      const long =
          'Please tell me everything about your complete price list today?';
      final report = SmartQuickQuestions.evaluate(
        business: business(const [
          'How much does it cost?',
          'how much does it cost',
          long,
        ]),
        knowledge: seedKnowledge(),
      );
      final issues = report.items.expand((i) => i.issues).join();
      expect(issues, contains('Same chip twice'));
      expect(issues, contains('Long for a tap chip'));
    });

    test('never recommends blank, switched-off or unanswerable answers', () {
      final knowledge = seedKnowledge()
        ..add(entry('Pricing', 'Any secret discount?', '', ['discount']))
        ..add(
          entry('Offers', 'Are there any offers?', 'Yes, today only.', [
            'offer',
            'discount',
          ], enabled: false),
        );
      final report = SmartQuickQuestions.evaluate(
        business: business(const []),
        knowledge: knowledge,
      );
      final questions = report.recommended.map((p) => p.question).join();
      expect(questions, isNot(contains('secret')));
      expect(questions, isNot(contains('offers')));
      expect(report.score, 0);
      expect(report.recommended, hasLength(4));
    });

    test('empty knowledge recommends nothing and does not crash', () {
      final report = SmartQuickQuestions.evaluate(
        business: business(const ['What do you offer?']),
        knowledge: const [],
      );
      expect(report.recommended, isEmpty);
      expect(report.alreadyBest, isFalse);
      expect(report.answerableCount, 0);
    });
  });

  testWidgets('smart quick questions shows and applies at 360px', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));

    await Scrollable.ensureVisible(
      tester.element(find.text('Smart Quick Questions')),
      alignment: 0.25,
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Smart Quick Questions'), findsOneWidget);
    expect(find.text('Best four for your bot'), findsOneWidget);
    expect(find.text('What visitors see now'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final useBest = find.textContaining('Use best');
    if (useBest.evaluate().isNotEmpty) {
      final button = tester.widget<FilledButton>(
        find.ancestor(of: useBest.first, matching: find.byType(FilledButton)),
      );
      button.onPressed!();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.textContaining('Best quick questions are on'), findsWidgets);
      expect(find.textContaining('already the best four'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    for (var i = 0; i < 3; i++) {
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
  });
}
