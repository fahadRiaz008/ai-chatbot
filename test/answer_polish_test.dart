import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/answer_polish.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

KnowledgeEntry entry(
  String question,
  String answer, {
  bool enabled = true,
  String buttonUrl = '',
}) => KnowledgeEntry(
  id: 'kb-$question',
  businessId: 'mine',
  category: 'General',
  question: question,
  answer: answer,
  keywords: const [],
  enabled: enabled,
  buttonUrl: buttonUrl,
);

void main() {
  group('answer polish studio', () {
    test('tidies spacing, punctuation and repeated words safely', () {
      expect(
        AnswerPolish.polishAnswer(
          'yes  we deliver the the same day inside the city !!',
        ),
        'Yes we deliver the same day inside the city!',
      );
      expect(
        AnswerPolish.polishAnswer('Prices start from Rs 2,500'),
        'Prices start from Rs 2,500.',
      );
    });

    test('adds a missing question mark and capital', () {
      expect(
        AnswerPolish.polishQuestion('how much does it cost'),
        'How much does it cost?',
      );
      expect(AnswerPolish.polishQuestion('Do you deliver?'), 'Do you deliver?');
    });

    test('softens ALL-CAPS shouting to sentence case', () {
      expect(
        AnswerPolish.polishAnswer(
          'WE DELIVER SAME DAY. LEAVE YOUR NUMBER ON WHATSAPP.',
        ),
        'We deliver same day. Leave your number on WhatsApp.',
      );
    });

    test('does not mangle decimals or normal capitals', () {
      const answer = 'The course is 2.5 hours. Leave your number to book.';
      expect(AnswerPolish.polishAnswer(answer), answer);
    });

    test('flags short, long and no-next-step answers as advice', () {
      final report = AnswerPolish.check([
        entry('Do you deliver?', 'Yes.'),
        entry(
          'What are your hours?',
          'We are open Monday to Saturday, 9 AM to 6 PM every week.',
        ),
        entry('Tell me everything?', 'Word ' * 100),
      ]);
      final messages = report.items
          .expand((i) => i.issues)
          .map((i) => i.message)
          .join();
      expect(messages, contains('Very short'));
      expect(messages, contains('No next step'));
      expect(messages, contains('Long wall'));
      expect(report.adviceCount, 3);
    });

    test('a button counts as the next step', () {
      final report = AnswerPolish.check([
        entry(
          'What are your hours?',
          'We are open Monday to Saturday, 9 AM to 6 PM every week.',
          buttonUrl: 'https://example.com/hours',
        ),
      ]);
      expect(report.items.single.isClean, isTrue);
      expect(report.score, 100);
    });

    test('flags duplicate answers, blanks and switched-off entries', () {
      final report = AnswerPolish.check([
        entry('Do you deliver?', 'Leave your number and we will confirm.'),
        entry('Can I order?', 'Leave your number and we will confirm.'),
        entry('Any offers?', ''),
        entry(
          'Old offer?',
          'Leave your number for the old deal.',
          enabled: false,
        ),
      ]);
      final messages = report.items
          .expand((i) => i.issues)
          .map((i) => i.message)
          .join();
      expect(messages, contains('Same answer'));
      expect(messages, contains('No answer yet'));
      expect(messages, contains('Switched off'));
    });

    test('clean answers score 100 and messy ones lower', () {
      final clean = AnswerPolish.check([
        entry(
          'Do you deliver?',
          'Yes, same day inside the city. Leave your number to order.',
        ),
      ]);
      expect(clean.score, 100);
      expect(clean.grade, 'Visitor-ready');

      final messy = AnswerPolish.check([
        entry('do you deliver', 'yes we deliver same day !!'),
      ]);
      expect(messy.fixableCount, 1);
      expect(messy.score, lessThan(100));
      expect(messy.items.single.polishedQuestion, 'Do you deliver?');
      expect(messy.items.single.polishedAnswer, 'Yes we deliver same day!');
    });

    test('empty list scores zero without crashing', () {
      final report = AnswerPolish.check(const []);
      expect(report.total, 0);
      expect(report.score, 0);
    });
  });

  testWidgets('polish studio shows and applies at 360px', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));

    await Scrollable.ensureVisible(
      tester.element(find.text('Answer Polish Studio')),
      alignment: 0.3,
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Answer Polish Studio'), findsOneWidget);
    expect(find.textContaining('visitor-ready'), findsWidgets);
    expect(tester.takeException(), isNull);

    // The seed bot has one safe tidy ready (a question missing its
    // "?"); press the button directly, as in the importer test.
    final polishButton = find.textContaining(RegExp(r'^Polish \d'));
    if (polishButton.evaluate().isNotEmpty) {
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: polishButton.first,
          matching: find.byType(FilledButton),
        ),
      );
      button.onPressed!();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.textContaining('polished'), findsWidgets);
      expect(tester.takeException(), isNull);
    }

    for (var i = 0; i < 4; i++) {
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
  });
}
