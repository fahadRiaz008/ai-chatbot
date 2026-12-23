import 'package:ai_chatbot/brain/chat_brain.dart';
import 'package:ai_chatbot/brain/readiness.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

Business business({
  String name = 'My Website',
  String about = '',
  String whatsapp = '',
  String email = '',
  String phone = '',
  String fallback = '',
  List<String> quick = const [],
}) =>
    Business(
      id: 'mine',
      type: BusinessType.other,
      name: name,
      tagline: '',
      greeting: '',
      botName: 'Nova',
      suggestedQuestions: quick,
      ownerWhatsapp: whatsapp,
      about: about,
      contactEmail: email,
      phone: phone,
      fallback: fallback,
    );

WidgetSettings settings({String welcome = ''}) =>
    WidgetSettings(welcomeText: welcome, accentColorValue: 0xFF0B5D4E);

KnowledgeEntry entry(
  String id,
  String question,
  String answer, {
  bool enabled = true,
  String alt = '',
  String buttonLabel = '',
  String buttonUrl = '',
  List<String> keywords = const [],
}) =>
    KnowledgeEntry(
      id: id,
      businessId: 'mine',
      category: 'General',
      question: question,
      answer: answer,
      keywords: keywords,
      enabled: enabled,
      altPhrasings: alt,
      buttonLabel: buttonLabel,
      buttonUrl: buttonUrl,
    );

const longAnswer =
    'This is a complete, helpful answer with enough detail for a visitor.';

/// A bot that does everything the coach asks for.
({Business business, List<KnowledgeEntry> knowledge, WidgetSettings settings})
    completeBot() {
  final knowledge = [
    entry(
      'kb-1',
      'What do you offer?',
      'We offer friendly, reliable help for every visitor who reaches '
          'this website, with clear next steps.',
      alt: 'services, products, what do you do',
      keywords: ['offer', 'services', 'products'],
      buttonLabel: 'See everything',
      buttonUrl: 'https://example.com/services',
    ),
    entry(
      'kb-2',
      'How much does it cost?',
      'Prices depend on what you choose, and we always send an exact '
          'quote first with no hidden charges.',
      alt: 'price, charges, rate, fees',
      keywords: ['cost', 'price', 'charges'],
    ),
    entry(
      'kb-3',
      'How can I contact you?',
      'Message us here any time, or leave your name and number and '
          'we will call you back the same day.',
      alt: 'phone, email, call, reach you',
      keywords: ['contact', 'phone', 'email'],
    ),
  ];
  return (
    business: business(
      name: 'Bright Studio',
      about: 'A small studio helping local brands look their best online.',
      whatsapp: '0319 4432153',
      email: 'hello@example.com',
      fallback: 'Sorry, I do not have that answer yet. Leave your number and '
          'we will get back to you.',
      quick: const ['What do you offer?', 'How much does it cost?'],
    ),
    knowledge: knowledge,
    settings: settings(
      welcome: 'Hello! I am Nova from Bright Studio. Ask me anything.',
    ),
  );
}

void main() {
  group('publish readiness coach', () {
    test('near-empty bot scores low with the expected failed checks', () {
      final report = ReadinessCoach.evaluate(
        business: business(),
        knowledge: const [],
        settings: settings(),
      );
      expect(report.score, lessThan(30));
      expect(report.grade, 'Needs work');
      for (final id in [
        'website-name',
        'about',
        'welcome',
        'answer-count',
        'answer-quality',
        'blank-or-disabled',
        'alt-phrasings',
        'quick-questions',
        'whatsapp',
        'contact',
        'fallback',
      ]) {
        expect(report.checkById(id).passed, isFalse, reason: id);
      }
      expect(report.suggestions, isNotEmpty);
      expect(report.suggestions.length, lessThanOrEqualTo(4));
    });

    test('a complete bot reaches 100 and is ready to publish', () {
      final bot = completeBot();
      final report = ReadinessCoach.evaluate(
        business: bot.business,
        knowledge: bot.knowledge,
        settings: bot.settings,
      );
      expect(report.score, 100);
      expect(report.grade, 'Ready to publish');
      expect(report.issues, isEmpty);
      expect(report.passedCount, report.checks.length);
      // Weights are designed to sum to exactly 100.
      expect(
        report.checks.fold<int>(0, (sum, c) => sum + c.weight),
        100,
      );
    });

    test('duplicate questions are flagged after normalising', () {
      final bot = completeBot();
      final report = ReadinessCoach.evaluate(
        business: bot.business,
        knowledge: [
          ...bot.knowledge,
          entry('kb-4', 'how much does it cost', longAnswer,
              alt: 'price', keywords: ['cost']),
        ],
        settings: bot.settings,
      );
      final check = report.checkById('duplicates');
      expect(check.passed, isFalse);
      expect(check.detail, contains('more than once'));
      expect(report.score, lessThan(100));
    });

    test('very short answers are flagged, blank and disabled too', () {
      final bot = completeBot();
      final report = ReadinessCoach.evaluate(
        business: bot.business,
        knowledge: [
          entry('kb-1', 'What do you offer?', 'Good stuff.',
              alt: 'services', keywords: ['offer']),
          entry('kb-2', 'How much does it cost?', '',
              alt: 'price', keywords: ['cost']),
          entry('kb-3', 'How can I contact you?', longAnswer,
              enabled: false, alt: 'phone', keywords: ['contact']),
        ],
        settings: bot.settings,
      );
      final quality = report.checkById('answer-quality');
      expect(quality.passed, isFalse);
      expect(quality.detail, contains('very short'));
      expect(report.checkById('blank-or-disabled').passed, isFalse);
      expect(report.checkById('answer-count').passed, isFalse);
    });

    test('invalid WhatsApp and broken button links are flagged', () {
      final bot = completeBot();
      bot.business.ownerWhatsapp = '123';
      final report = ReadinessCoach.evaluate(
        business: bot.business,
        knowledge: [
          entry('kb-1', 'What do you offer?', longAnswer,
              alt: 'services',
              keywords: ['offer'],
              buttonLabel: 'See prices',
              buttonUrl: 'prices-page'),
          entry('kb-2', 'How much does it cost?', longAnswer,
              alt: 'price', keywords: ['cost'], buttonLabel: 'Quote'),
          bot.knowledge.last,
        ],
        settings: bot.settings,
      );
      final whatsapp = report.checkById('whatsapp');
      expect(whatsapp.passed, isFalse);
      expect(whatsapp.detail, contains('does not look like'));
      final buttons = report.checkById('buttons');
      expect(buttons.passed, isFalse);
      expect(buttons.detail, contains('https://'));
    });

    test('an unanswerable quick question is flagged by name', () {
      final bot = completeBot();
      bot.business.suggestedQuestions = const [
        'What do you offer?',
        'Do you have a swimming pool?',
      ];
      final report = ReadinessCoach.evaluate(
        business: bot.business,
        knowledge: bot.knowledge,
        settings: bot.settings,
      );
      final check = report.checkById('quick-questions');
      expect(check.passed, isFalse);
      expect(check.detail, contains('swimming pool'));
      // Partial credit: one of two quick questions works.
      expect(check.earned, check.weight / 2);
    });

    test('overly long welcome message is flagged', () {
      final bot = completeBot();
      final report = ReadinessCoach.evaluate(
        business: bot.business,
        knowledge: bot.knowledge,
        settings: settings(welcome: 'Welcome! ' * 40),
      );
      expect(report.checkById('welcome').passed, isFalse);
      expect(report.checkById('welcome').detail, contains('trim'));
    });
  });

  group('suggested next questions', () {
    test('excludes questions already covered by existing answers', () {
      final bot = completeBot();
      final suggestions = ReadinessCoach.suggestedQuestions(bot.knowledge);
      expect(suggestions, isNot(contains('What do you offer?')));
      expect(suggestions, isNot(contains('How much does it cost?')));
      expect(suggestions, isNot(contains('How can I contact you?')));
      expect(suggestions.length, 4);
    });

    test('a newly added blank suggestion disappears from the list', () {
      final bot = completeBot();
      final before = ReadinessCoach.suggestedQuestions(bot.knowledge);
      final added = before.first;
      // This mirrors the UI tap: addKnowledge with an empty answer.
      final knowledge = [
        ...bot.knowledge,
        entry('kb-new', added, '', keywords: ChatBrain.tokenize(added)),
      ];
      final after = ReadinessCoach.suggestedQuestions(knowledge);
      expect(after, isNot(contains(added)));
    });

    test('word-overlap coverage counts, e.g. opening hours', () {
      final suggestions = ReadinessCoach.suggestedQuestions([
        entry('kb-1', 'What are your hours?', longAnswer),
        entry('kb-2', 'Where are you?', longAnswer),
      ]);
      expect(suggestions, isNot(contains('What are your opening hours?')));
      expect(suggestions, isNot(contains('Where are you located?')));
    });
  });
}
