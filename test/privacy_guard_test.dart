import 'package:ai_chatbot/app.dart';
import 'package:ai_chatbot/brain/chat_brain.dart';
import 'package:ai_chatbot/brain/privacy_guard.dart';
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
  contactEmail: 'hello@example.com',
  phone: '0300 1234567',
  ownerWhatsapp: '923001234567',
);

KnowledgeEntry entry(String question, String answer, {bool enabled = true}) =>
    KnowledgeEntry(
      id: 'kb-$question',
      businessId: 'mine',
      category: 'General',
      question: question,
      answer: answer,
      keywords: ChatBrain.tokenize(question),
      enabled: enabled,
    );

void main() {
  group('privacy shield', () {
    test('clean bot is safe and public contact details are not flagged', () {
      final report = PrivacyGuard.evaluate(
        business: business(),
        knowledge: [
          entry(
            'How much does it cost?',
            'Consultation is Rs 2,000. Call us to book.',
          ),
          entry(
            'How do I reset my password?',
            'Use the password reset link on the login page.',
          ),
        ],
      );
      expect(report.findings, isEmpty);
      expect(report.score, 100);
      expect(report.grade, 'Safe to publish');
    });

    test('finds CNIC, IBAN, card and password, masked', () {
      final report = PrivacyGuard.evaluate(
        business: business(),
        knowledge: [
          entry(
            'How do I pay?',
            'Send to IBAN PK36SCBL0000001123456702 or card '
                '4242 4242 4242 4242.',
          ),
          entry('What documents?', 'Bring CNIC 35202-1234567-1 with you.'),
          entry('Wi-Fi?', 'The wifi password is sunnyday42 for guests.'),
        ],
      );
      expect(report.criticalCount, 4);
      expect(report.grade, 'Do not publish yet');
      for (final f in report.findings) {
        expect(f.masked, contains('••••'));
        expect(f.masked.length, lessThan(f.match.length));
      }
    });

    test('internal note sentence and long account number warn', () {
      final b = business()
        ..importantInfo =
            'Open Mon-Sat. Internal only: never discount below cost. '
            'Account 12345678901234 for transfers.';
      final report = PrivacyGuard.evaluate(business: b, knowledge: []);
      expect(report.warningCount, 2);
      expect(report.criticalCount, 0);
      expect(report.grade, 'Check before publishing');
    });

    test('switched-off answers are not scanned', () {
      final report = PrivacyGuard.evaluate(
        business: business(),
        knowledge: [entry('Old?', 'CNIC 35202-1234567-1', enabled: false)],
      );
      expect(report.findings, isEmpty);
    });

    test('hide replaces the secret and re-check comes back clean', () {
      final b = business();
      final qa = [
        entry('Wi-Fi?', 'The wifi password is sunnyday42 for guests.'),
      ];
      final report = PrivacyGuard.evaluate(business: b, knowledge: qa);
      expect(report.findings, hasLength(1));
      final changed = PrivacyGuard.hide(
        business: b,
        knowledge: qa,
        finding: report.findings.first,
      );
      expect(changed, isTrue);
      expect(qa.first.answer, contains(PrivacyGuard.hiddenMark));
      expect(qa.first.answer, isNot(contains('sunnyday42')));
      expect(
        PrivacyGuard.evaluate(business: b, knowledge: qa).findings,
        isEmpty,
      );
    });

    test('hide removes a whole internal-note sentence only', () {
      final b = business()
        ..about =
            'We build apps. Staff only: margins are thin. '
            'We reply fast.';
      final report = PrivacyGuard.evaluate(business: b, knowledge: []);
      expect(report.findings, hasLength(1));
      PrivacyGuard.hide(
        business: b,
        knowledge: [],
        finding: report.findings.first,
      );
      expect(b.about, 'We build apps. We reply fast.');
    });
  });

  testWidgets('privacy shield renders and hides at 360px', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AiChatbotApp());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
      find.text('Privacy Shield'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Privacy Shield'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
