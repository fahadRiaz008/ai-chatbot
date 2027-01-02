import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/chat_brain.dart';
import 'package:ai_chatbot/brain/link_doctor.dart';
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
  websiteUrl: 'https://mysite.pk',
  contactEmail: 'hello@mysite.pk',
  phone: '0300 1234567',
  ownerWhatsapp: '0319 4432153',
);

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
  keywords: ChatBrain.tokenize(question),
  enabled: enabled,
  buttonLabel: buttonUrl.isEmpty ? '' : 'Open',
  buttonUrl: buttonUrl,
);

void main() {
  group('link doctor', () {
    test('clean links and contacts are ready, email domain ignored', () {
      final report = LinkDoctor.evaluate(
        business: business(),
        knowledge: [
          entry(
            'Prices?',
            'See https://mysite.pk/prices or email hello@mysite.pk.',
            buttonUrl: 'https://mysite.pk/prices',
          ),
        ],
      );
      expect(report.findings, isEmpty);
      expect(report.score, 100);
      expect(report.grade, 'Every link looks ready');
      expect(report.checkedCount, greaterThanOrEqualTo(6));
    });

    test('missing https, http and spaces are one-tap fixable', () {
      final b = business()..websiteUrl = 'www.mysite.pk';
      final qa = [
        entry(
          'Prices?',
          'Old page http://mysite.pk/prices has details.',
          buttonUrl: 'https://mysite .pk/prices',
        ),
      ];
      final report = LinkDoctor.evaluate(business: b, knowledge: qa);
      expect(report.brokenCount, 2);
      expect(report.warningCount, 1);
      expect(report.fixableCount, 3);
      for (final finding in List.of(report.findings)) {
        expect(
          LinkDoctor.fix(business: b, knowledge: qa, finding: finding),
          isTrue,
        );
      }
      expect(b.websiteUrl, 'https://www.mysite.pk');
      expect(qa.first.answer, contains('https://mysite.pk/prices'));
      expect(qa.first.buttonUrl, 'https://mysite.pk/prices');
      expect(LinkDoctor.evaluate(business: b, knowledge: qa).findings, isEmpty);
    });

    test('placeholders and wrong numbers are named, never guessed', () {
      final b = business()
        ..websiteUrl = 'https://your-website.com'
        ..contactEmail = 'hello@example.com'
        ..ownerWhatsapp = '12345';
      final report = LinkDoctor.evaluate(business: b, knowledge: []);
      expect(report.brokenCount, 3);
      expect(report.fixableCount, 0);
      expect(report.grade, 'Fix before publishing');
    });

    test('mistyped scheme and bare domain in answer are fixed', () {
      final qa = [
        entry('Apply?', 'Apply at htp://mysite.pk/apply or mysite.pk/help.'),
      ];
      final report = LinkDoctor.evaluate(business: business(), knowledge: qa);
      expect(report.findings, hasLength(2));
      for (final finding in List.of(report.findings)) {
        LinkDoctor.fix(business: business(), knowledge: qa, finding: finding);
      }
      expect(qa.first.answer, contains('https://mysite.pk/apply'));
      expect(qa.first.answer, contains('https://mysite.pk/help'));
    });

    test('spaced email is fixable, incomplete email is not', () {
      final b = business()..contactEmail = 'hello @mysite.pk';
      var report = LinkDoctor.evaluate(business: b, knowledge: []);
      expect(report.findings.single.fixed, 'hello@mysite.pk');
      LinkDoctor.fix(
        business: b,
        knowledge: [],
        finding: report.findings.single,
      );
      expect(b.contactEmail, 'hello@mysite.pk');

      b.contactEmail = 'hello@mysite';
      report = LinkDoctor.evaluate(business: b, knowledge: []);
      expect(report.findings.single.kind, LinkIssueKind.invalidEmail);
      expect(report.findings.single.fixable, isFalse);
    });

    test('switched-off answers are not scanned', () {
      final report = LinkDoctor.evaluate(
        business: business(),
        knowledge: [entry('Old?', 'Go to www.example.com', enabled: false)],
      );
      expect(report.findings, isEmpty);
    });

    test('no links yet is honest, not a perfect score claim', () {
      final b = Business(
        id: 'mine',
        type: BusinessType.other,
        name: 'My Website',
        tagline: '',
        greeting: 'Hello!',
        botName: 'Nova',
        suggestedQuestions: const [],
      );
      final report = LinkDoctor.evaluate(business: b, knowledge: []);
      expect(report.checkedCount, 0);
      expect(report.grade, 'No links to check yet');
    });
  });

  testWidgets('link doctor renders at 360px', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
      find.text('Link Doctor'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Link Doctor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
