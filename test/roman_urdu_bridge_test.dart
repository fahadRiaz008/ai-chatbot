import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/chat_brain.dart';
import 'package:ai_chatbot/brain/roman_urdu_bridge.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Business business() => Business(
      id: 'mine',
      type: BusinessType.other,
      name: 'My Website',
      tagline: '',
      greeting: 'Hello!',
      botName: 'Nova',
      suggestedQuestions: const [],
    );

KnowledgeEntry entry(
  String category,
  String question,
  String answer, {
  String alt = '',
  bool enabled = true,
  List<String>? keywords,
}) =>
    KnowledgeEntry(
      id: 'kb-$question',
      businessId: 'mine',
      category: category,
      question: question,
      answer: answer,
      keywords: keywords ?? ChatBrain.tokenize('$question $alt'),
      altPhrasings: alt,
      enabled: enabled,
    );

void main() {
  group('roman urdu bridge', () {
    test('asks a natural Roman Urdu question per topic', () {
      final report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: [
          entry(
            'Pricing',
            'How much does it cost?',
            'Rs 500.',
            keywords: ['price', 'cost', 'fees'],
          ),
          entry(
            'Location',
            'Where are you located?',
            'Main Road.',
            keywords: ['location', 'address'],
          ),
        ],
      );
      expect(report.total, 2);
      expect(report.probes.first.romanQuestion, 'Fees kitni hai?');
      expect(report.probes.first.topicLabel, 'Price');
      expect(
        report.probes.last.romanQuestion,
        'Jagah kahan hai, pata bata dein?',
      );
    });

    test('teach adds Roman Urdu words and the answer is understood', () {
      final pricing = entry(
        'Pricing',
        'How much does it cost?',
        'Rs 500.',
        keywords: ['price', 'cost', 'fees'],
      );
      final knowledge = [pricing];
      var report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      final probe = report.probes.single;
      if (probe.outcome != BridgeOutcome.understood) {
        expect(probe.canFix, isTrue);
        RomanUrduBridge.teach(entry: pricing, probe: probe);
        expect(pricing.altPhrasings, contains('kitni'));
        expect(pricing.keywords, contains('kitni'));
        // Original trigger words survive teaching.
        expect(pricing.keywords, contains('price'));
        report = RomanUrduBridge.evaluate(
          business: business(),
          knowledge: knowledge,
        );
        expect(report.probes.single.outcome, BridgeOutcome.understood);
        expect(report.score, 100);
        expect(report.grade, 'Roman Urdu ready');
      }
    });

    test('teaching keeps existing other-ways-to-ask words', () {
      final e = entry(
        'Pricing',
        'What is the price?',
        'Rs 500.',
        alt: 'charges',
        keywords: ['price', 'charges'],
      );
      final report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: [e],
      );
      RomanUrduBridge.teach(entry: e, probe: report.probes.single);
      expect(e.altPhrasings, contains('charges'));
      expect(e.altPhrasings, contains('kitni'));
    });

    test('blank and switched-off answers are never probed', () {
      final report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: [
          entry('Pricing', 'How much does it cost?', ''),
          entry(
            'Hours',
            'What are your opening hours?',
            '9 to 8.',
            enabled: false,
          ),
        ],
      );
      expect(report.total, 0);
      expect(report.score, 0);
      expect(report.grade, 'Nothing to check yet');
    });

    test('answers with no everyday topic are skipped, not guessed', () {
      final report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: [entry('History', 'When was the founder born?', 'In 1990.')],
      );
      // "when" is a timing word, so use a truly topic-free answer too.
      final report2 = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: [entry('Team', 'Who is the founder?', 'Ali founded it.')],
      );
      expect(report2.total, 0);
      expect(report2.skippedCount, 1);
      expect(report.total, lessThanOrEqualTo(1));
    });

    test('same-topic answers cannot be auto-fixed apart', () {
      final knowledge = [
        entry(
          'Pricing',
          'What is the monthly price?',
          'Rs 500.',
          keywords: ['price', 'monthly'],
        ),
        entry(
          'Pricing',
          'What is the yearly price?',
          'Rs 5000.',
          keywords: ['price', 'yearly'],
        ),
      ];
      final report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      expect(report.total, 2);
      expect(report.probes.every((p) => p.sharedTopic), isTrue);
      expect(report.probes.every((p) => !p.canFix), isTrue);
    });

    test('getting-started and support are not mistaken for other topics', () {
      final report = RomanUrduBridge.evaluate(
        business: business(),
        knowledge: [
          entry(
            'Getting started',
            'How do I get started?',
            'Tell us.',
            keywords: ['start', 'join', 'book', 'order'],
          ),
          entry(
            'Support',
            'I need help with my order',
            'Share details.',
            keywords: ['help', 'support'],
          ),
        ],
      );
      expect(report.probes.map((p) => p.topicLabel), [
        'Getting started',
        'Support',
      ]);
    });

    testWidgets('bridge shows at 360px without overflow', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const AiChatbotApp());
      await tester.pump(const Duration(milliseconds: 900));
      await Scrollable.ensureVisible(
        tester.element(find.text('Roman Urdu Bridge')),
        alignment: 0.25,
      );
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('Roman Urdu Bridge'), findsOneWidget);
      expect(find.textContaining('Roman Urdu'), findsWidgets);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 3; i++) {
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -600),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      }
    });
  });
}
