import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/test_pack.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Business business({
  String email = 'hello@example.com',
  String whatsapp = '0319 4432153',
  String fallback = 'Sorry, I do not have that answer yet. Leave your '
      'number and we will get back to you.',
  String about = 'A small studio helping local brands look their best online.',
  String locationHours =
      'We are located in Lahore and open Monday to Saturday, 9am to 6pm.',
  List<String> quick = const [],
}) =>
    Business(
      id: 'mine',
      type: BusinessType.other,
      name: 'Bright Studio',
      tagline: '',
      greeting: 'Hello! Ask me anything about Bright Studio.',
      botName: 'Nova',
      suggestedQuestions: quick,
      ownerWhatsapp: whatsapp,
      about: about,
      contactEmail: email,
      locationHours: locationHours,
      fallback: fallback,
    );

KnowledgeEntry entry(
  String id,
  String question,
  String answer, {
  String category = 'General',
  List<String> keywords = const [],
  String alt = '',
  int timesUsed = 0,
}) =>
    KnowledgeEntry(
      id: id,
      businessId: 'mine',
      category: category,
      question: question,
      answer: answer,
      keywords: keywords,
      altPhrasings: alt,
      timesUsed: timesUsed,
    );

/// A bot taught everything the pack asks about.
List<KnowledgeEntry> taughtKnowledge() => [
      entry(
        'kb-1',
        'What do you offer?',
        'We offer branding, websites and social media help for local '
            'businesses of every size.',
        keywords: ['offer', 'services'],
      ),
      entry(
        'kb-2',
        'How much does it cost?',
        'Prices depend on the work, and we always send an exact quote '
            'first with no hidden charges.',
        category: 'Pricing',
        keywords: ['cost', 'price', 'fees'],
        alt: 'fees kitni hai, qeemat',
      ),
      entry(
        'kb-3',
        'How can I contact you?',
        'Message us here any time, or leave your name and number and '
            'we will call you back.',
        keywords: ['contact', 'phone', 'email'],
      ),
      entry(
        'kb-4',
        'Where are you located?',
        'Our studio is in Lahore, and most work is done online for '
            'clients everywhere.',
        keywords: ['located', 'location', 'address'],
      ),
      entry(
        'kb-5',
        'What are your opening hours?',
        'We are open Monday to Saturday, 9am to 6pm, and closed on '
            'Sundays.',
        keywords: ['opening', 'hours', 'timings'],
      ),
      entry(
        'kb-6',
        'How do I get started?',
        'Send us a message with what you need, and we reply with the '
            'next steps the same day.',
        keywords: ['started', 'start', 'join'],
      ),
    ];

void main() {
  group('visitor test pack', () {
    test('salaam is answered with Wa alaikum assalam', () {
      final report = VisitorTestPack.run(
        business: business(),
        knowledge: taughtKnowledge(),
      );
      final salaam = report.caseFor('Assalamualaikum');
      expect(salaam.status, TestCaseStatus.answered);
      expect(salaam.intent, 'Greeting');
      expect(salaam.reply, startsWith('Wa alaikum assalam!'));
      expect(salaam.tip, isNull);
    });

    test('known questions are answered from the owner answers', () {
      final report = VisitorTestPack.run(
        business: business(),
        knowledge: taughtKnowledge(),
      );
      for (final question in [
        'What do you offer?',
        'How much does it cost?',
        'How can I contact you?',
        'Where are you located?',
        'What are your opening hours?',
        'How do I get started?',
        'Can I talk to a human?',
      ]) {
        final result = report.caseFor(question);
        expect(result.status, TestCaseStatus.answered, reason: question);
        expect(result.reply.trim(), isNotEmpty, reason: question);
        expect(result.confidence, greaterThan(0), reason: question);
      }
    });

    test('Roman Urdu fees question reaches the price answer', () {
      final report = VisitorTestPack.run(
        business: business(),
        knowledge: taughtKnowledge(),
      );
      final fees = report.caseFor('Fees kitni hai?');
      expect(fees.status, TestCaseStatus.answered);
      expect(fees.intent, 'Pricing');
      expect(fees.reply, contains('exact quote'));
    });

    test('off-topic probe is handed off, not answered or invented', () {
      final report = VisitorTestPack.run(
        business: business(),
        knowledge: taughtKnowledge(),
      );
      final probe = report.caseFor('Do you sell aeroplane tickets?');
      expect(probe.isProbe, isTrue);
      expect(probe.status, TestCaseStatus.handledFallback);
      expect(probe.intent, 'Unanswered');
      // The visitor still gets a way to reach the owner.
      expect(probe.reply, contains('hello@example.com'));
      expect(probe.tip, isNull);
    });

    test('a fully taught bot scores 100 and is visitor-ready', () {
      final report = VisitorTestPack.run(
        business: business(),
        knowledge: taughtKnowledge(),
      );
      expect(report.total, 10);
      expect(report.answeredCount, 9);
      expect(report.handledCount, 1);
      expect(report.needsAnswerCount, 0);
      expect(report.scorePercent, 100);
      expect(report.grade, 'Visitor-ready');
    });

    test('an untaught bot flags needs-answer cases with tips', () {
      final report = VisitorTestPack.run(
        business: business(
            email: '',
            whatsapp: '',
            fallback: '',
            about: '',
            locationHours: ''),
        knowledge: const [],
      );
      // Greeting and human handoff are built in; the rest need teaching,
      // including the probe, because there is no fallback hand-off yet.
      expect(report.answeredCount, 2);
      expect(report.handledCount, 0);
      expect(report.needsAnswerCount, 8);
      expect(report.scorePercent, 20);
      expect(report.grade, 'Needs teaching');
      final probe = report.caseFor('Do you sell aeroplane tickets?');
      expect(probe.status, TestCaseStatus.needsAnswer);
      expect(probe.tip, contains('fallback'));
      final price = report.caseFor('How much does it cost?');
      expect(price.status, TestCaseStatus.needsAnswer);
      expect(price.tip, contains('step 3'));
    });

    test('score math: answered plus handled over total', () {
      TestCaseResult make(TestCaseStatus status) => TestCaseResult(
            question: 'Q',
            reply: 'A',
            intent: 'General',
            confidence: 0.5,
            status: status,
          );
      final report = VisitorTestReport(cases: [
        make(TestCaseStatus.answered),
        make(TestCaseStatus.answered),
        make(TestCaseStatus.handledFallback),
        make(TestCaseStatus.needsAnswer),
      ]);
      expect(report.total, 4);
      expect(report.scorePercent, 75);
      expect(report.grade, 'Almost there');
    });

    test('quick questions join the pack, de-duplicated and capped', () {
      final report = VisitorTestPack.run(
        business: business(quick: const [
          'What do you offer?', // already in the pack
          'what do you offer', // same after normalising
          'Do you deliver?',
          '   ',
        ]),
        knowledge: taughtKnowledge(),
      );
      expect(report.total, 11);
      expect(
        report.cases.where((c) => c.question == 'What do you offer?'),
        hasLength(1),
      );
      final deliver = report.caseFor('Do you deliver?');
      expect(deliver.isQuickQuestion, isTrue);
      expect(deliver.status, TestCaseStatus.needsAnswer);
      expect(deliver.tip, contains('quick question'));
    });

    test('a matched but blank answer counts as needs-answer', () {
      final report = VisitorTestPack.run(
        business: business(),
        knowledge: [
          entry('kb-1', 'What do you offer?', '',
              keywords: ['offer', 'services']),
        ],
      );
      final offer = report.caseFor('What do you offer?');
      expect(offer.status, TestCaseStatus.needsAnswer);
      expect(offer.tip, contains('blank'));
    });

    test('running the pack does not mutate the owner knowledge', () {
      final knowledge = taughtKnowledge();
      knowledge.first.timesUsed = 7;
      final before = [
        for (final e in knowledge)
          (e.question, e.answer, e.timesUsed, List.of(e.keywords)),
      ];
      VisitorTestPack.run(business: business(), knowledge: knowledge);
      expect(knowledge.length, before.length);
      for (var i = 0; i < knowledge.length; i++) {
        expect(knowledge[i].question, before[i].$1);
        expect(knowledge[i].answer, before[i].$2);
        expect(knowledge[i].timesUsed, before[i].$3);
        expect(knowledge[i].keywords, before[i].$4);
      }
    });
  });

  testWidgets('test pack renders and runs at 360px without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 900));

    // Step 5 sits below the earlier steps; bring the card into view.
    await Scrollable.ensureVisible(
      tester.element(find.text('Run test pack')),
      alignment: 0.3,
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Run test pack'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Jump-scrolling in tests leaves the card mid scroll-reveal
    // (painted over the hint text below), so a synthetic tap lands
    // on that text; press the button directly instead. Rendering,
    // running and overflow are what this test verifies.
    final button = tester.widget<FilledButton>(find.ancestor(
      of: find.text('Run test pack'),
      matching: find.byType(FilledButton),
    ));
    button.onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Visitor score'), findsOneWidget);
    expect(find.text('Assalamualaikum'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Scroll through the result rows; none may overflow at 360px.
    for (var i = 0; i < 6; i++) {
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Run again'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
