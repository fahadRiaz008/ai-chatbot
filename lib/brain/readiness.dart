import '../data/models.dart';
import '../data/store.dart';
import 'chat_brain.dart';

/// Publish Readiness Coach: a deterministic, local-only audit of how
/// ready a bot is to go live on a website. No paid API, no network —
/// the same form always produces the same score, so the owner can
/// fix one hint at a time and watch the ring climb.
///
/// Weights add up to exactly 100, and a truly complete bot (every
/// check green, alt phrasings on every answer) reaches 100.
class ReadinessCheck {
  const ReadinessCheck({
    required this.id,
    required this.label,
    required this.detail,
    required this.passed,
    required this.weight,
    required this.earned,
  });

  /// Stable id, e.g. `whatsapp` — handy for tests and deep links.
  final String id;
  final String label;

  /// What is wrong (or right) and the next fix, in plain English.
  final String detail;
  final bool passed;

  /// Maximum points this check can contribute.
  final int weight;

  /// Points actually earned (0..[weight]); some checks give partial
  /// credit, e.g. alt-phrasings coverage or answer count.
  final double earned;
}

class ReadinessReport {
  const ReadinessReport({
    required this.score,
    required this.grade,
    required this.checks,
    required this.suggestions,
  });

  /// 0–100.
  final int score;

  /// 'Needs work' (<50), 'Getting ready' (50–79) or
  /// 'Ready to publish' (80+).
  final String grade;
  final List<ReadinessCheck> checks;

  /// Common visitor questions not covered yet (up to 4). Tapping one
  /// in the UI adds it as a blank answer to fill in.
  final List<String> suggestions;

  int get passedCount => checks.where((c) => c.passed).length;
  List<ReadinessCheck> get issues =>
      checks.where((c) => !c.passed).toList(growable: false);

  ReadinessCheck checkById(String id) => checks.firstWhere((c) => c.id == id);
}

abstract final class ReadinessCoach {
  /// Answers shorter than this read as one-liners to visitors.
  static const minAnswerLength = 40;

  /// Welcome messages longer than this bury the first question.
  static const maxWelcomeLength = 180;

  /// Common questions visitors ask almost any website. Suggestions
  /// are drawn from here, minus anything already covered.
  static const commonQuestions = <String>[
    'What do you offer?',
    'How much does it cost?',
    'How can I contact you?',
    'Where are you located?',
    'What are your opening hours?',
    'How do I get started?',
    'Do you deliver?',
    'Can I book an appointment?',
    'What payment methods do you accept?',
    'How can I track my order?',
    'Do you offer a refund or return?',
    'Can I speak to a person?',
  ];

  static ReadinessReport evaluate({
    required Business business,
    required List<KnowledgeEntry> knowledge,
    required WidgetSettings settings,
  }) {
    final enabled = knowledge.where((e) => e.enabled).toList();
    final answered = enabled.where((e) => e.answer.trim().isNotEmpty).toList();
    final checks = <ReadinessCheck>[
      _nameCheck(business),
      _aboutCheck(business),
      _welcomeCheck(settings),
      _answerCountCheck(answered.length),
      _answerQualityCheck(answered),
      _duplicateCheck(knowledge),
      _blankOrDisabledCheck(knowledge),
      _altPhrasingsCheck(enabled),
      _quickQuestionsCheck(business, knowledge),
      _whatsappCheck(business),
      _contactCheck(business),
      _fallbackCheck(business),
      _buttonCheck(knowledge),
    ];
    final score = checks
        .fold<double>(0, (sum, c) => sum + c.earned)
        .round()
        .clamp(0, 100);
    return ReadinessReport(
      score: score,
      grade: score >= 80
          ? 'Ready to publish'
          : score >= 50
              ? 'Getting ready'
              : 'Needs work',
      checks: checks,
      suggestions: suggestedQuestions(knowledge),
    );
  }

  /// Up to [limit] common questions the bot has no answer for yet.
  /// A question counts as covered when an existing entry (even a
  /// blank or disabled one — the owner already added it) matches it
  /// exactly after normalising, or shares most of its meaningful
  /// words with the entry's question or alt phrasings.
  static List<String> suggestedQuestions(
    List<KnowledgeEntry> knowledge, {
    int limit = 4,
  }) {
    bool covered(String candidate) {
      final candidateTokens = ChatBrain.tokenize(candidate).toSet();
      for (final entry in knowledge) {
        final existing = ChatBrain.normalize(entry.question);
        final wanted = ChatBrain.normalize(candidate);
        if (existing == wanted) return true;
        // "Where are you" already covers "Where are you located?".
        if (existing.length >= 8 &&
            (wanted.contains(existing) || existing.contains(wanted))) {
          return true;
        }
        for (final text in [entry.question, entry.altPhrasings]) {
          final tokens = ChatBrain.tokenize(text).toSet();
          if (tokens.isEmpty || candidateTokens.isEmpty) continue;
          final shared = candidateTokens.intersection(tokens).length;
          final smaller = candidateTokens.length < tokens.length
              ? candidateTokens.length
              : tokens.length;
          if (shared / smaller >= 0.6) return true;
        }
      }
      return false;
    }

    return commonQuestions
        .where((q) => !covered(q))
        .take(limit)
        .toList(growable: false);
  }

  // ---- Individual checks (weights sum to 100) ------------------------

  static ReadinessCheck _nameCheck(Business b) {
    final name = b.name.trim();
    final passed =
        name.length >= 2 && ChatBrain.normalize(name) != 'my website';
    return ReadinessCheck(
      id: 'website-name',
      label: 'Website name is yours',
      detail: passed
          ? 'Visitors will see "$name" in the chat header.'
          : 'Replace the default "My Website" with your real website name in step 1.',
      passed: passed,
      weight: 8,
      earned: passed ? 8 : 0,
    );
  }

  static ReadinessCheck _aboutCheck(Business b) {
    final passed = b.about.trim().length >= 15;
    return ReadinessCheck(
      id: 'about',
      label: 'About your website is written',
      detail: passed
          ? 'The bot can introduce your website in your own words.'
          : 'Add one or two lines about what this website is for, in step 1.',
      passed: passed,
      weight: 7,
      earned: passed ? 7 : 0,
    );
  }

  static ReadinessCheck _welcomeCheck(WidgetSettings s) {
    final length = s.welcomeText.trim().length;
    final passed = length >= 10 && length <= maxWelcomeLength;
    return ReadinessCheck(
      id: 'welcome',
      label: 'Welcome message is friendly and short',
      detail: length < 10
          ? 'Write a welcome message so visitors know they can ask anything.'
          : length > maxWelcomeLength
              ? 'Your welcome message is $length characters — trim it under $maxWelcomeLength so the first question stays visible.'
              : 'A warm, short greeting opens the chat.',
      passed: passed,
      weight: 7,
      earned: passed ? 7 : 0,
    );
  }

  static ReadinessCheck _answerCountCheck(int answeredCount) {
    final passed = answeredCount >= 3;
    return ReadinessCheck(
      id: 'answer-count',
      label: 'At least 3 answers are live',
      detail: passed
          ? '$answeredCount answers are switched on and ready.'
          : 'Only $answeredCount of 3 answers are written and switched on — add more in step 3.',
      passed: passed,
      weight: 14,
      earned: 14 * (answeredCount.clamp(0, 3) / 3),
    );
  }

  static ReadinessCheck _answerQualityCheck(List<KnowledgeEntry> answered) {
    final short = answered
        .where((e) => e.answer.trim().length < minAnswerLength)
        .toList();
    final passed = answered.isNotEmpty && short.isEmpty;
    return ReadinessCheck(
      id: 'answer-quality',
      label: 'Answers say enough',
      detail: answered.isEmpty
          ? 'Write your first answers in step 3 — a helpful answer is at least $minAnswerLength characters.'
          : short.isEmpty
              ? 'Every live answer gives visitors real detail.'
              : '${short.length} answer${short.length == 1 ? ' is' : 's are'} very short (under $minAnswerLength characters), e.g. "${_shorten(short.first.question)}" — add a little detail.',
      passed: passed,
      weight: 9,
      earned: answered.isEmpty
          ? 0
          : 9 * (answered.length - short.length) / answered.length,
    );
  }

  static ReadinessCheck _duplicateCheck(List<KnowledgeEntry> knowledge) {
    final seen = <String, KnowledgeEntry>{};
    final duplicates = <String>[];
    for (final entry in knowledge) {
      final key = ChatBrain.normalize(entry.question);
      if (key.isEmpty) continue;
      if (seen.containsKey(key)) {
        if (!duplicates.contains(entry.question.trim())) {
          duplicates.add(entry.question.trim());
        }
      } else {
        seen[key] = entry;
      }
    }
    final passed = knowledge.isNotEmpty && duplicates.isEmpty;
    return ReadinessCheck(
      id: 'duplicates',
      label: 'No duplicate questions',
      detail: knowledge.isEmpty
          ? 'Add your questions in step 3 — each one should cover a different topic.'
          : duplicates.isEmpty
              ? 'Every question covers its own topic.'
              : 'Asked more than once: ${duplicates.map((q) => '"${_shorten(q)}"').join(', ')} — merge them into one answer.',
      passed: passed,
      weight: 7,
      earned: passed ? 7 : 0,
    );
  }

  static ReadinessCheck _blankOrDisabledCheck(List<KnowledgeEntry> knowledge) {
    final blank = knowledge
        .where((e) => e.question.trim().isEmpty || e.answer.trim().isEmpty)
        .length;
    final disabled = knowledge.where((e) => !e.enabled).length;
    final passed = knowledge.isNotEmpty && blank == 0 && disabled == 0;
    final problems = <String>[
      if (blank > 0)
        '$blank ${blank == 1 ? 'entry has' : 'entries have'} a blank question or answer',
      if (disabled > 0)
        '$disabled ${disabled == 1 ? 'answer is' : 'answers are'} switched off',
    ];
    return ReadinessCheck(
      id: 'blank-or-disabled',
      label: 'Nothing blank or switched off',
      detail: knowledge.isEmpty
          ? 'Add your first question and answer in step 3.'
          : passed
              ? 'Every entry is complete and switched on.'
              : '${problems.join(' and ')} — finish or remove them in step 3 so visitors never hit a dead end.',
      passed: passed,
      weight: 8,
      earned: passed ? 8 : 0,
    );
  }

  static ReadinessCheck _altPhrasingsCheck(List<KnowledgeEntry> enabled) {
    final withAlt =
        enabled.where((e) => e.altPhrasings.trim().isNotEmpty).length;
    final share = enabled.isEmpty ? 0.0 : withAlt / enabled.length;
    final passed = enabled.isNotEmpty && share >= 0.5;
    return ReadinessCheck(
      id: 'alt-phrasings',
      label: 'Other ways of asking are covered',
      detail: enabled.isEmpty
          ? 'Add answers first, then note other words visitors may use, e.g. "price, charges, rate".'
          : share >= 1
              ? 'Every answer lists other ways visitors may ask.'
              : '$withAlt of ${enabled.length} answers list other phrasings — add words like "price, charges" so the bot understands more visitors.',
      passed: passed,
      weight: 6,
      earned: 6 * share,
    );
  }

  static ReadinessCheck _quickQuestionsCheck(
    Business business,
    List<KnowledgeEntry> knowledge,
  ) {
    final quick = business.suggestedQuestions
        .map((q) => q.trim())
        .where((q) => q.isNotEmpty)
        .take(4)
        .toList();
    const brain = ChatBrain();
    final unanswerable = quick
        .where((q) => !brain
            .respond(q, business: business, knowledge: knowledge)
            .answered)
        .toList();
    final passed = quick.isNotEmpty && unanswerable.isEmpty;
    return ReadinessCheck(
      id: 'quick-questions',
      label: 'Quick questions all get answers',
      detail: quick.isEmpty
          ? 'Add quick questions in step 4 so visitors can tap instead of type.'
          : unanswerable.isEmpty
              ? 'Every quick question leads to a real answer.'
              : 'The bot cannot answer ${unanswerable.map((q) => '"${_shorten(q)}"').join(', ')} yet — teach it in step 3 or change the quick question.',
      passed: passed,
      weight: 10,
      earned: quick.isEmpty
          ? 0
          : 10 * (quick.length - unanswerable.length) / quick.length,
    );
  }

  static ReadinessCheck _whatsappCheck(Business b) {
    final raw = b.ownerWhatsapp.trim();
    final passed = ChatbotStore.normalizeWhatsapp(raw).isNotEmpty;
    return ReadinessCheck(
      id: 'whatsapp',
      label: 'WhatsApp leads can reach you',
      detail: passed
          ? 'Visitor leads will open in your WhatsApp, message prefilled.'
          : raw.isEmpty
              ? 'Add your WhatsApp number in step 2 so visitor leads come straight to you.'
              : '"$raw" does not look like a full mobile number — use the full number, e.g. 0319 4432153.',
      passed: passed,
      weight: 8,
      earned: passed ? 8 : 0,
    );
  }

  static ReadinessCheck _contactCheck(Business b) {
    final email = b.contactEmail.trim();
    final phoneDigits = b.phone.replaceAll(RegExp(r'\D'), '');
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(email);
    final phoneOk = phoneDigits.length >= 10 && phoneDigits.length <= 15;
    final passed = emailOk || phoneOk;
    return ReadinessCheck(
      id: 'contact',
      label: 'Visitors can contact you directly',
      detail: passed
          ? 'A contact ${emailOk ? 'email' : 'phone number'} is on file for visitors who need a person.'
          : email.isNotEmpty
              ? 'That contact email looks incomplete — check it in step 2, or add a phone number.'
              : 'Add a contact email or phone number in step 2.',
      passed: passed,
      weight: 6,
      earned: passed ? 6 : 0,
    );
  }

  static ReadinessCheck _fallbackCheck(Business b) {
    final passed = b.fallback.trim().length >= 10;
    return ReadinessCheck(
      id: 'fallback',
      label: 'Fallback message is ready',
      detail: passed
          ? 'When the bot does not know, it still helps the visitor reach you.'
          : 'Write what the bot should say when it does not know an answer, at the end of step 3.',
      passed: passed,
      weight: 5,
      earned: passed ? 5 : 0,
    );
  }

  static ReadinessCheck _buttonCheck(List<KnowledgeEntry> knowledge) {
    final problems = <String>[];
    for (final entry in knowledge) {
      final label = entry.buttonLabel.trim();
      final url = entry.buttonUrl.trim();
      if (label.isEmpty && url.isEmpty) continue;
      if (label.isEmpty || url.isEmpty) {
        problems.add(
            '"${_shorten(entry.question)}" has a button ${label.isEmpty ? 'link without a label' : 'label without a link'}');
      } else if (!_isWebUrl(url)) {
        problems.add(
            '"${_shorten(entry.question)}" button link "$url" is not a full web address');
      }
    }
    final passed = problems.isEmpty;
    final hasButtons = knowledge.any((e) =>
        e.buttonLabel.trim().isNotEmpty || e.buttonUrl.trim().isNotEmpty);
    return ReadinessCheck(
      id: 'buttons',
      label: 'Answer buttons link somewhere real',
      detail: !passed
          ? '${problems.first} — use a full address like https://your-website.com/prices.'
          : hasButtons
              ? 'Every button has a label and a working-looking link.'
              : 'No buttons yet — optional, but a button under an answer can send visitors to the right page.',
      passed: passed,
      weight: 5,
      earned: passed ? 5 : 0,
    );
  }

  static bool _isWebUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    return uri.host == 'localhost' || uri.host.contains('.');
  }

  static String _shorten(String text) {
    final trimmed = text.trim();
    return trimmed.length <= 42 ? trimmed : '${trimmed.substring(0, 42)}…';
  }
}
