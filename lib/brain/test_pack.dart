import '../data/models.dart';
import 'chat_brain.dart';

/// Visitor Test Pack: a fixed set of realistic visitor questions run
/// through the real [ChatBrain] against the owner's current answers,
/// so the owner can see — before publishing — exactly what a visitor
/// would get, including a Roman Urdu question and one deliberately
/// off-topic question the bot should hand off gracefully instead of
/// inventing an answer. Fully local and deterministic: no paid API,
/// no network, and no side effects (the pack runs on copies, so
/// `timesUsed` and friends are never touched).
enum TestCaseStatus {
  /// The bot gave a real answer from the owner's information.
  answered,

  /// The bot could not answer, but that is the right behaviour here
  /// (the off-topic probe) and the fallback hands the visitor to the
  /// owner instead of leaving a dead end.
  handledFallback,

  /// A real visitor question the bot cannot answer yet — the owner
  /// should teach it in step 3.
  needsAnswer,
}

class TestCaseResult {
  const TestCaseResult({
    required this.question,
    required this.reply,
    required this.intent,
    required this.confidence,
    required this.status,
    this.tip,
    this.isProbe = false,
    this.isQuickQuestion = false,
  });

  final String question;

  /// What the visitor would actually see.
  final String reply;
  final String intent;

  /// 0..1, straight from the brain.
  final double confidence;
  final TestCaseStatus status;

  /// Plain-English next step, present only for
  /// [TestCaseStatus.needsAnswer].
  final String? tip;

  /// True for the deliberately off-topic probe question.
  final bool isProbe;

  /// True when this came from the owner's own quick questions.
  final bool isQuickQuestion;
}

class VisitorTestReport {
  const VisitorTestReport({required this.cases});

  final List<TestCaseResult> cases;

  int get total => cases.length;
  int get answeredCount =>
      cases.where((c) => c.status == TestCaseStatus.answered).length;
  int get handledCount =>
      cases.where((c) => c.status == TestCaseStatus.handledFallback).length;
  int get needsAnswerCount =>
      cases.where((c) => c.status == TestCaseStatus.needsAnswer).length;

  /// Percent of visitor questions that end well: a real answer, or a
  /// graceful hand-off for the off-topic probe. A bot that answers
  /// everything it should (and hands off the probe) scores 100.
  int get scorePercent =>
      total == 0 ? 0 : ((answeredCount + handledCount) * 100 / total).round();

  String get grade => scorePercent >= 90
      ? 'Visitor-ready'
      : scorePercent >= 70
          ? 'Almost there'
          : scorePercent >= 40
              ? 'Getting stronger'
              : 'Needs teaching';

  TestCaseResult caseFor(String question) =>
      cases.firstWhere((c) => c.question == question);
}

abstract final class VisitorTestPack {
  /// The most questions one run will ask (fixed pack + quick ones).
  static const maxCases = 14;

  /// One pack question: what a visitor types, and the plain-English
  /// tip shown if the bot cannot answer it yet.
  static const _pack = <({String question, String tip, bool probe})>[
    (
      question: 'Assalamualaikum',
      tip: 'Your greeting should always work — check the bot name and '
          'welcome message in steps 1 and 4.',
      probe: false,
    ),
    (
      question: 'What do you offer?',
      tip: 'Add an answer in step 3 that says what you offer, in your '
          'own words.',
      probe: false,
    ),
    (
      question: 'How much does it cost?',
      tip: 'Add an answer in step 3 about your prices or fees — even '
          '"message us for an exact quote" helps.',
      probe: false,
    ),
    (
      question: 'Fees kitni hai?',
      tip: 'Visitors also ask in Roman Urdu. Add "fees, qeemat, price" '
          'as other phrasings on your price answer in step 3.',
      probe: false,
    ),
    (
      question: 'How can I contact you?',
      tip: 'Add your contact email, phone or WhatsApp in step 2, or a '
          'contact answer in step 3.',
      probe: false,
    ),
    (
      question: 'Where are you located?',
      tip: 'Add your location in step 2, or a location answer in step 3.',
      probe: false,
    ),
    (
      question: 'What are your opening hours?',
      tip: 'Add your opening hours in step 2, or a timings answer in '
          'step 3.',
      probe: false,
    ),
    (
      question: 'How do I get started?',
      tip: 'Add an answer in step 3 explaining the first step a visitor '
          'should take.',
      probe: false,
    ),
    (
      question: 'Can I talk to a human?',
      tip: 'Make sure your fallback message (end of step 3) tells '
          'visitors how to reach a real person.',
      probe: false,
    ),
    (
      question: 'Do you sell aeroplane tickets?',
      tip: 'This one is off-topic on purpose. Write a fallback message '
          'at the end of step 3 and add your email or WhatsApp in step 2 '
          'so the bot can hand visitors to you instead of guessing.',
      probe: true,
    ),
  ];

  /// The fixed pack questions, in order (the last one is the probe).
  static List<String> get packQuestions =>
      _pack.map((c) => c.question).toList(growable: false);

  static VisitorTestReport run({
    required Business business,
    required List<KnowledgeEntry> knowledge,
    ChatBrain brain = const ChatBrain(),
  }) {
    // Run on copies: a test must never change the owner's data.
    final safeKnowledge = knowledge.map((e) => e.copy()).toList();
    final cases = <TestCaseResult>[];
    final seen = <String>{};

    void addCase(String question, String tip,
        {bool probe = false, bool quick = false}) {
      final key = ChatBrain.normalize(question);
      if (key.isEmpty || !seen.add(key) || cases.length >= maxCases) return;
      final reply = brain.respond(
        question,
        business: business,
        knowledge: safeKnowledge,
      );
      cases.add(_classify(
        question: question,
        tip: tip,
        reply: reply,
        business: business,
        probe: probe,
        quick: quick,
      ));
    }

    for (final item in _pack) {
      addCase(item.question, item.tip, probe: item.probe);
    }
    // The owner's own quick questions join the pack (de-duplicated
    // against it), because a tappable question must always work.
    for (final question in business.suggestedQuestions) {
      addCase(
        question.trim(),
        'This is one of your quick questions, so it must always work — '
        'add its answer in step 3, or change the quick question in '
        'step 4.',
        quick: true,
      );
    }
    return VisitorTestReport(cases: List.unmodifiable(cases));
  }

  static TestCaseResult _classify({
    required String question,
    required String tip,
    required BrainReply reply,
    required Business business,
    required bool probe,
    required bool quick,
  }) {
    final hasReplyText = reply.text.trim().isNotEmpty;
    final TestCaseStatus status;
    String? shownTip;
    if (reply.answered && hasReplyText) {
      status = TestCaseStatus.answered;
    } else if (probe && _fallbackHandsOff(business)) {
      // Off-topic and the bot hands the visitor to the owner instead
      // of inventing an answer: exactly right.
      status = TestCaseStatus.handledFallback;
    } else {
      status = TestCaseStatus.needsAnswer;
      shownTip = reply.answered && !hasReplyText
          ? 'The bot found this question but its answer is still blank — '
              'write the answer in step 3.'
          : tip;
    }
    return TestCaseResult(
      question: question,
      reply: reply.text,
      intent: reply.intent,
      confidence: reply.confidence,
      status: status,
      tip: shownTip,
      isProbe: probe,
      isQuickQuestion: quick,
    );
  }

  /// A fallback only "handles" a visitor when it says something and
  /// gives them a way to reach the owner.
  static bool _fallbackHandsOff(Business b) =>
      b.fallback.trim().length >= 10 &&
      (b.contactEmail.trim().isNotEmpty ||
          b.phone.trim().isNotEmpty ||
          b.ownerWhatsapp.trim().isNotEmpty);
}
