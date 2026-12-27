import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/qa_import.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

KnowledgeEntry entry(String question, String answer) => KnowledgeEntry(
      id: 'kb-$question',
      businessId: 'mine',
      category: 'General',
      question: question,
      answer: answer,
      keywords: const [],
    );

void main() {
  group('bulk Q&A importer', () {
    test('parses Q:/A: pairs', () {
      final preview = QaImporter.preview(
        raw: 'Q: How much does it cost?\n'
            'A: Prices start from Rs 2,500.\n\n'
            'Question: Do you deliver?\n'
            'Answer: Yes, same day inside the city.',
        existing: const [],
      );
      expect(preview.total, 2);
      expect(preview.readyCount, 2);
      expect(preview.items.first.question, 'How much does it cost?');
      expect(preview.items.first.answer, 'Prices start from Rs 2,500.');
      expect(preview.items.last.answer, 'Yes, same day inside the city.');
    });

    test('parses pipe and arrow lines', () {
      final preview = QaImporter.preview(
        raw: 'Do you deliver? | Yes, same day in the city.\n'
            'What are your hours? => Mon-Sat, 9 AM to 6 PM.',
        existing: const [],
      );
      expect(preview.readyCount, 2);
      expect(preview.items.first.answer, 'Yes, same day in the city.');
      expect(preview.items.last.answer, 'Mon-Sat, 9 AM to 6 PM.');
    });

    test('parses question blocks with the answer on the next lines', () {
      final preview = QaImporter.preview(
        raw: 'Where are you located?\n'
            'Main Road, Lahore,\n'
            'near the clock tower.\n\n'
            'How do I get started?\n'
            'Send us a message and we reply the same day.',
        existing: const [],
      );
      expect(preview.readyCount, 2);
      expect(
        preview.items.first.answer,
        'Main Road, Lahore, near the clock tower.',
      );
    });

    test('a new question after an answer starts a new pair', () {
      final preview = QaImporter.preview(
        raw: 'Do you deliver?\n'
            'Yes, same day.\n'
            'Can I pay by card?\n'
            'Yes, card and cash both work.',
        existing: const [],
      );
      expect(preview.readyCount, 2);
      expect(preview.items.last.question, 'Can I pay by card?');
    });

    test('numbered pairs are understood', () {
      final preview = QaImporter.preview(
        raw: '1. Q: Do you deliver?\n'
            'A: Yes, same day.\n'
            '2. Q: Can I pay by card?\n'
            'A: Yes, card and cash both work.',
        existing: const [],
      );
      expect(preview.readyCount, 2);
    });

    test('questions the bot already knows are skipped', () {
      final preview = QaImporter.preview(
        raw: 'Q: How much does it cost?\n'
            'A: A different price answer.\n\n'
            'Q: Do you deliver?\n'
            'A: Yes, same day.',
        existing: [entry('how much does it cost', 'Prices start at Rs 2,500.')],
      );
      expect(preview.readyCount, 1);
      expect(preview.duplicateCount, 1);
      expect(preview.items.first.note, 'Your bot already knows this question.');
      expect(preview.readyItems.single.question, 'Do you deliver?');
    });

    test('repeats inside the paste are skipped', () {
      final preview = QaImporter.preview(
        raw: 'Do you deliver? | Yes, same day.\n'
            'Do you deliver? | Yes, within the city.',
        existing: const [],
      );
      expect(preview.readyCount, 1);
      expect(preview.duplicateCount, 1);
      expect(
        preview.items.last.note,
        'This question appears twice in your paste.',
      );
    });

    test('a question without an answer is incomplete, not added', () {
      final preview = QaImporter.preview(
        raw: 'Q: Do you offer a warranty?',
        existing: const [],
      );
      expect(preview.readyCount, 0);
      expect(preview.incompleteCount, 1);
      expect(preview.items.single.note, contains('No answer yet'));
    });

    test('empty paste finds nothing', () {
      final preview = QaImporter.preview(raw: '  \n\n ', existing: const []);
      expect(preview.total, 0);
      expect(preview.readyCount, 0);
    });

    test('a huge paste is capped at 50 pairs', () {
      final raw = [
        for (var i = 1; i <= 60; i++)
          'Question number $i? | Answer number $i is ready.',
      ].join('\n');
      final preview = QaImporter.preview(raw: raw, existing: const []);
      expect(preview.total, QaImporter.maxPairs);
      expect(preview.truncated, isTrue);
    });

    test('short answers are ready but get a friendly note', () {
      final preview = QaImporter.preview(
        raw: 'Do you deliver? | Yes.',
        existing: const [],
      );
      expect(preview.readyCount, 1);
      expect(preview.items.single.note, contains('Short answer'));
    });
  });

  testWidgets('importer checks a paste and adds answers at 360px',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));

    // Step 3 sits below the earlier steps; bring the card into view.
    await Scrollable.ensureVisible(
      tester.element(find.text('Bulk Q&A Importer')),
      alignment: 0.3,
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Bulk Q&A Importer'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Jump-scrolling in tests leaves the card mid scroll-reveal, so
    // a synthetic tap can land on the text below; press the buttons
    // directly instead (same approach as the Visitor Test Pack test).
    void press<T extends ButtonStyleButton>(String label) {
      final button = tester.widget<T>(find.ancestor(
        of: find.text(label),
        matching: find.byType(T),
      ));
      button.onPressed!();
    }

    press<OutlinedButton>('Use an example');
    await tester.pump();
    press<FilledButton>('Check my paste');
    await tester.pump(const Duration(milliseconds: 700));

    // The example holds 3 pairs: the seed bot already knows the
    // price and hours questions, so only delivery is ready to add.
    expect(find.text('1 ready to add'), findsOneWidget);
    expect(find.text('2 already known'), findsOneWidget);
    expect(find.text('Add 1 answer'), findsOneWidget);
    expect(tester.takeException(), isNull);

    press<FilledButton>('Add 1 answer');
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('1 answer added below'), findsOneWidget);

    // Scroll through the imported card area; nothing may overflow.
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
