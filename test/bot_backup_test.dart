import 'dart:convert';

import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/bot_backup.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:ai_chatbot/data/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Business sampleBusiness() => Business(
      id: 'mine',
      type: BusinessType.other,
      customTypeName: 'Salon',
      name: 'Glow Studio',
      tagline: 'Hair and skin care',
      greeting: 'Hello from Glow Studio!',
      botName: 'Glow',
      suggestedQuestions: const ['What are your prices?', 'Where are you?'],
      ownerWhatsapp: '923194432153',
      contactEmail: 'hello@glow.example',
      about: 'A friendly salon.',
      platform: 'WordPress',
    );

List<KnowledgeEntry> sampleKnowledge() => [
      KnowledgeEntry(
        id: 'kb-1',
        businessId: 'mine',
        category: 'Prices',
        question: 'What are your prices?',
        answer: 'Haircut is Rs 1,500.',
        keywords: const ['price', 'charges'],
        altPhrasings: 'Fees kitni hai?',
      ),
      KnowledgeEntry(
        id: 'kb-2',
        businessId: 'mine',
        category: 'Visit',
        question: 'Where are you?',
        answer: 'Main Road, Hafizabad.',
        keywords: const ['location'],
      ),
      KnowledgeEntry(
        id: 'kb-3',
        businessId: 'mine',
        category: 'Visit',
        question: 'What are your timings?',
        answer: '9am to 9pm, every day.',
        keywords: const ['timings', 'hours'],
      ),
    ];

WidgetSettings sampleSettings() => WidgetSettings(
      welcomeText: 'Ask Glow anything',
      accentColorValue: 0xFF0B5D4E,
      launcherLabel: 'Chat with Glow',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BotBackup', () {
    test('round-trips a bot with counts and safety code', () {
      final text = BotBackup.create(
        business: sampleBusiness(),
        knowledge: sampleKnowledge(),
        settings: sampleSettings(),
        now: DateTime(2026, 12, 26),
      );
      final preview = BotBackup.inspect(text);
      expect(preview.websiteName, 'Glow Studio');
      expect(preview.botName, 'Glow');
      expect(preview.questionCount, 3);
      expect(preview.answeredCount, 3);
      expect(preview.quickQuestionCount, 2);
      expect(preview.hasWhatsapp, isTrue);
      expect(preview.hasEmail, isTrue);
      expect(preview.checksumOk, isTrue);
      expect(preview.warnings, isEmpty);
      expect(preview.exportedAt, DateTime(2026, 12, 26));
      // Visitor data never travels in a backup.
      expect(text.toLowerCase(), isNot(contains('lead')));
    });

    test('rejects empty, non-JSON and foreign text in plain English', () {
      expect(
        () => BotBackup.inspect('  '),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Paste'),
          ),
        ),
      );
      expect(
        () => BotBackup.inspect('hello there'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('does not look'),
          ),
        ),
      );
      expect(
        () => BotBackup.inspect('{"format":"something-else"}'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('not a BotStudio'),
          ),
        ),
      );
    });

    test('rejects a damaged or edited backup', () {
      final text = BotBackup.create(
        business: sampleBusiness(),
        knowledge: sampleKnowledge(),
        settings: sampleSettings(),
      );
      final edited = text.replaceFirst('Glow Studio', 'Hacked Studio');
      expect(
        () => BotBackup.inspect(edited),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('damaged'),
          ),
        ),
      );
    });

    test('warns about few answers, duplicates and missing contact', () {
      final business = sampleBusiness()
        ..ownerWhatsapp = ''
        ..contactEmail = '';
      final knowledge = [
        sampleKnowledge().first,
        sampleKnowledge().first.copy(),
        KnowledgeEntry(
          id: 'kb-9',
          businessId: 'mine',
          category: 'General',
          question: 'Unanswered?',
          answer: '',
          keywords: const [],
        ),
      ];
      final preview = BotBackup.inspect(
        BotBackup.create(
          business: business,
          knowledge: knowledge,
          settings: sampleSettings(),
        ),
      );
      expect(preview.warnings.join(' '), contains('at least 3'));
      expect(preview.warnings.join(' '), contains('duplicate'));
      expect(preview.warnings.join(' '), contains('no answer yet'));
      expect(preview.warnings.join(' '), contains('No WhatsApp'));
    });

    test('rejects a backup from a newer version', () {
      final decoded = jsonDecode(
        BotBackup.create(
          business: sampleBusiness(),
          knowledge: sampleKnowledge(),
          settings: sampleSettings(),
        ),
      ) as Map<String, dynamic>;
      decoded['version'] = 99;
      expect(
        () => BotBackup.inspect(jsonEncode(decoded)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('newer version'),
          ),
        ),
      );
    });
  });

  group('ChatbotStore backup restore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('restore replaces details and Q&A but keeps leads', () async {
      final store = ChatbotStore();
      await Future<void>.delayed(Duration.zero);
      final leadsBefore = store.leadsFor(store.activeBusinessId).length;

      final preview = store.inspectBackup(
        BotBackup.create(
          business: sampleBusiness(),
          knowledge: sampleKnowledge(),
          settings: sampleSettings(),
        ),
      );
      store.restoreBackup(preview);

      expect(store.activeBusiness.name, 'Glow Studio');
      expect(store.activeBusiness.botName, 'Glow');
      expect(store.activeBusiness.platform, 'WordPress');
      final restored = store.knowledgeFor(store.activeBusinessId);
      expect(restored, hasLength(3));
      expect(restored.first.answer, 'Haircut is Rs 1,500.');
      expect(restored.first.altPhrasings, 'Fees kitni hai?');
      // Fresh ids: restored entries never collide with seed ids.
      expect(restored.map((e) => e.id).toSet(), hasLength(3));
      expect(
        store.widgetSettingsFor(store.activeBusinessId).launcherLabel,
        'Chat with Glow',
      );
      expect(store.leadsFor(store.activeBusinessId), hasLength(leadsBefore));

      // Exporting again produces a backup that checks clean.
      final again = store.inspectBackup(store.exportBackup());
      expect(again.checksumOk, isTrue);
      expect(again.websiteName, 'Glow Studio');
    });
  });

  testWidgets('Backup Vault at 360px: check, preview and restore', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));
    for (var i = 0; i < 18; i++) {
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -700),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Bot Backup Vault'), findsOneWidget);
    expect(find.text('Copy my backup'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final pasteBox = find.widgetWithText(
      TextField,
      'Paste your BotStudio backup here…',
    );
    await Scrollable.ensureVisible(tester.element(pasteBox), alignment: 0.4);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(pasteBox, '{"format":"nope"}');
    await Scrollable.ensureVisible(tester.element(find.text('Check backup')),
        alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Check backup'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('not a BotStudio backup'), findsOneWidget);

    final good = BotBackup.create(
      business: sampleBusiness(),
      knowledge: sampleKnowledge(),
      settings: sampleSettings(),
    );
    await tester.enterText(pasteBox, good);
    await Scrollable.ensureVisible(tester.element(find.text('Check backup')),
        alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Check backup'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Glow for Glow Studio'), findsOneWidget);
    expect(find.text('Safety code OK'), findsOneWidget);
    expect(find.text('Restore this backup'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await Scrollable.ensureVisible(
      tester.element(find.text('Restore this backup')),
      alignment: 0.5,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Restore this backup'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Restore this backup?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('Backup restored'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
