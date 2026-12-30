import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/chat_brain.dart';
import 'package:ai_chatbot/brain/confusion_guard.dart';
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

/// Built the way the studio builds entries: keywords come from the
/// question plus the "other ways to ask" words.
KnowledgeEntry entry(
  String category,
  String question,
  String answer, {
  String alt = '',
  bool enabled = true,
}) =>
    KnowledgeEntry(
      id: 'kb-$question',
      businessId: 'mine',
      category: category,
      question: question,
      answer: answer,
      keywords: ChatBrain.tokenize('$question $alt'),
      altPhrasings: alt,
      enabled: enabled,
    );

List<KnowledgeEntry> healthyKnowledge() => [
      entry('About', 'What do you offer?', 'Quality products and services.'),
      entry(
          'Pricing', 'How much does it cost?', 'Prices depend on your choice.'),
      entry('Contact', 'How can I contact you?', 'Leave your number here.'),
      entry(
          'Hours', 'What are your opening hours?', 'Mon to Sat, 9 AM to 8 PM.'),
    ];

void main() {
  group('confusion guard', () {
    test('healthy answers land home and score 100', () {
      final report = ConfusionGuard.evaluate(
        business: business(),
        knowledge: healthyKnowledge(),
      );
      expect(report.total, 4);
      expect(report.homeCount, 4);
      expect(report.stolenCount, 0);
      expect(report.lostCount, 0);
      expect(report.score, 100);
      expect(report.grade, 'No mix-ups');
      expect(report.problemAnswers, isEmpty);
    });

    test('names a stolen question, the winner and shared words', () {
      final knowledge = [
        entry(
          'Delivery',
          'Do you offer home delivery?',
          'Yes, we deliver to your home.',
        ),
        entry(
          'Charges',
          'What are delivery charges?',
          'Delivery charges are Rs 300.',
          alt: 'delivery, delivery charges, delivery fee, delivery price',
        ),
      ];
      final report = ConfusionGuard.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      expect(report.stolenCount, greaterThan(0));
      final problem = report.problemAnswers.first;
      expect(problem.question, 'Do you offer home delivery?');
      expect(problem.outcome, ProbeOutcome.stolen);
      expect(problem.winnerQuestion, 'What are delivery charges?');
      expect(problem.sharedWords, contains('delivery'));
      expect(problem.distinguishingWords, containsAll(['home', 'offer']));
      expect(problem.canStrengthen, isTrue);
      expect(report.score, lessThan(100));
    });

    test('adding distinguishing words wins the question back', () {
      final knowledge = [
        entry(
          'Delivery',
          'Do you offer home delivery?',
          'Yes, we deliver to your home.',
        ),
        entry(
          'Charges',
          'What are delivery charges?',
          'Delivery charges are Rs 300.',
          alt: 'delivery, delivery charges, delivery fee, delivery price',
        ),
      ];
      final before = ConfusionGuard.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      final problem = before.problemAnswers.first;

      // Exactly what the one-tap fix in the studio does.
      ConfusionGuard.strengthen(
        entry: knowledge.first,
        winner: knowledge.last,
        probe: problem,
      );
      // The winner keeps its own question; only its extra words
      // lose the shared trigger word.
      expect(knowledge.last.altPhrasings, isNot(contains('delivery')));

      final after = ConfusionGuard.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      final homeDelivery = after.probes.where(
        (p) => p.probe == 'Do you offer home delivery?',
      );
      expect(homeDelivery.single.outcome, ProbeOutcome.home);
      expect(after.score, greaterThan(before.score));
    });

    test('alt phrases are probed too and weak ones are lost', () {
      final knowledge = [
        entry(
          'Admissions',
          'How do I apply for admission?',
          'Fill the admission form on our website.',
          alt: 'what is it',
        ),
      ];
      final report = ConfusionGuard.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      expect(report.total, 2);
      expect(report.homeCount, 1);
      expect(report.lostCount, 1);
      final problem = report.problemAnswers.single;
      expect(problem.outcome, ProbeOutcome.lost);
      expect(problem.distinguishingWords, isNotEmpty);
    });

    test('blank and switched-off answers are never probed', () {
      final knowledge = healthyKnowledge()
        ..add(entry('Secret', 'Any secret discount?', ''))
        ..add(
          entry(
            'Offers',
            'Are there any offers?',
            'Yes, today only.',
            enabled: false,
          ),
        );
      final report = ConfusionGuard.evaluate(
        business: business(),
        knowledge: knowledge,
      );
      expect(report.total, 4);
      expect(report.score, 100);
    });

    test('empty knowledge scores 0 and does not crash', () {
      final report = ConfusionGuard.evaluate(
        business: business(),
        knowledge: const [],
      );
      expect(report.total, 0);
      expect(report.score, 0);
      expect(report.problemAnswers, isEmpty);
    });
  });

  testWidgets('confusion guard shows at 360px without overflow', (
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
      tester.element(find.text('Confusion Guard')),
      alignment: 0.25,
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Confusion Guard'), findsOneWidget);
    expect(find.textContaining('land on the right answer'), findsWidgets);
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
}
