import '../data/models.dart';
import 'answer_polish.dart';
import 'chat_brain.dart';

/// Smart Quick Questions: the tappable chips visitors see first.
///
/// A quick question is only useful when tapping it leads somewhere:
/// the bot must already know the answer, the chip must be short
/// enough to tap on a phone, and four chips should cover four
/// different visitor needs — not the same topic twice. This checker
/// tests the owner's current chips against the real [ChatBrain],
/// scores them, and recommends the best four from the answers the
/// owner has already taught the bot, ranked the way visitors ask:
/// what you offer, price, contact, hours, location, getting started.
///
/// Fully local and deterministic — no paid API, no network.
class QuickQuestionItem {
  const QuickQuestionItem({
    required this.question,
    required this.answerable,
    required this.issues,
  });

  final String question;

  /// True when the real bot answers this chip today.
  final bool answerable;
  final List<String> issues;

  bool get isHealthy => answerable && issues.isEmpty;
}

/// One recommended chip, with the plain-English reason it earned
/// its place, so the owner can trust the pick.
class QuickQuestionPick {
  const QuickQuestionPick({
    required this.question,
    required this.reason,
    required this.category,
  });

  final String question;
  final String reason;
  final String category;
}

class QuickQuestionReport {
  const QuickQuestionReport({
    required this.items,
    required this.recommended,
    required this.score,
  });

  final List<QuickQuestionItem> items;
  final List<QuickQuestionPick> recommended;
  final int score;

  int get total => items.length;
  int get answerableCount => items.where((i) => i.answerable).length;
  int get healthyCount => items.where((i) => i.isHealthy).length;

  String get grade => switch (score) {
    >= 90 => 'Tap-ready',
    >= 70 => 'Nearly there',
    >= 45 => 'Needs a swap',
    _ => 'Visitors get stuck',
  };

  /// True when the current chips already are the recommended four
  /// (same questions, same order) — nothing to apply.
  bool get alreadyBest {
    if (recommended.isEmpty || items.length != recommended.length) {
      return false;
    }
    for (var i = 0; i < items.length; i++) {
      if (_key(items[i].question) != _key(recommended[i].question)) {
        return false;
      }
    }
    return true;
  }

  static String _key(String q) => ChatBrain.normalize(q);
}

abstract final class SmartQuickQuestions {
  /// Chips shown to visitors; more than this crowds a phone screen.
  static const maxChips = 4;

  /// Longer than this and a chip wraps into a paragraph.
  static const maxChipLength = 48;

  static QuickQuestionReport evaluate({
    required Business business,
    required List<KnowledgeEntry> knowledge,
  }) {
    const brain = ChatBrain();
    final current = business.suggestedQuestions
        .map((q) => q.trim())
        .where((q) => q.isNotEmpty)
        .toList();

    final seen = <String>{};
    final items = <QuickQuestionItem>[];
    for (final question in current) {
      final issues = <String>[];
      final key = ChatBrain.normalize(question);
      if (!seen.add(key)) {
        issues.add('Same chip twice — visitors see a repeat.');
      }
      if (question.length > maxChipLength) {
        issues.add(
          'Long for a tap chip — shorten it so it fits one line on a phone.',
        );
      }
      if (question.length < 8) {
        issues.add('Very short — visitors may not know what it means.');
      }
      final reply = brain.respond(
        question,
        business: business,
        knowledge: knowledge,
      );
      if (!reply.answered) {
        issues.add(
          'The bot cannot answer this yet — teach it in step 3 or swap the chip.',
        );
      }
      items.add(
        QuickQuestionItem(
          question: question,
          answerable: reply.answered,
          issues: issues,
        ),
      );
    }

    return QuickQuestionReport(
      items: items,
      recommended: _recommend(business, knowledge),
      score: _score(items),
    );
  }

  /// 0–100: having chips at all (30), chips that lead to a real
  /// answer (50), and chips that are clean to tap (20).
  static int _score(List<QuickQuestionItem> items) {
    if (items.isEmpty) return 0;
    final countPoints = switch (items.length) {
      >= 4 => 30.0,
      3 => 26.0,
      2 => 18.0,
      _ => 10.0,
    };
    final answerable =
        items.where((i) => i.answerable).length / items.length * 50;
    final clean =
        items.where((i) => i.issues.isEmpty).length / items.length * 20;
    return (countPoints + answerable + clean).round().clamp(0, 100);
  }

  /// Topic priority the way visitors actually ask, matched against
  /// the entry's category, question and keywords.
  static const _topics = <(List<String>, int, String)>[
    (
      ['services', 'products', 'about', 'provide', 'courses'],
      60,
      'Visitors first ask what you offer',
    ),
    (
      ['price', 'pricing', 'cost', 'fee', 'fees', 'charges', 'quote'],
      58,
      'Price is the question visitors ask most',
    ),
    (
      ['contact', 'phone', 'whatsapp', 'email', 'call', 'number'],
      54,
      'One tap to reach you',
    ),
    (
      ['hours', 'timings', 'open', 'time', 'when'],
      50,
      'Visitors check timings before visiting',
    ),
    (
      ['location', 'address', 'where', 'directions'],
      46,
      'Visitors want to find you fast',
    ),
    (
      ['start', 'started', 'getting', 'join', 'apply', 'book', 'order'],
      44,
      'Shows visitors the first step',
    ),
    (
      ['offer', 'discount', 'deal', 'sale', 'promotion'],
      38,
      'Deals pull visitors in',
    ),
    (
      ['help', 'support', 'problem', 'delivery', 'deliver'],
      34,
      'Help is one tap away',
    ),
  ];

  static List<QuickQuestionPick> _recommend(
    Business business,
    List<KnowledgeEntry> knowledge,
  ) {
    const brain = ChatBrain();
    final scored = <(KnowledgeEntry, int, String)>[];
    for (final entry in knowledge) {
      if (!entry.enabled ||
          entry.question.trim().isEmpty ||
          entry.answer.trim().isEmpty) {
        continue;
      }
      final question = AnswerPolish.polishQuestion(entry.question);
      if (question.length > 56) continue;
      // A recommended chip must work the moment it is tapped.
      final reply = brain.respond(
        question,
        business: business,
        knowledge: knowledge,
      );
      if (!reply.answered) continue;

      final haystack = ChatBrain.normalize(
        '${entry.category} ${entry.question} ${entry.keywords.join(' ')}',
      );
      var points = 10;
      var reason = 'A question your bot already answers well';
      for (final (words, weight, why) in _topics) {
        if (words.any((w) => ' $haystack '.contains(' $w '))) {
          if (weight > points) {
            points = weight;
            reason = why;
          }
        }
      }
      // Answers visitors already use, and answers with a button,
      // have proved themselves — nudge them up, never past a topic.
      points += entry.timesUsed.clamp(0, 8);
      if (entry.buttonUrl.trim().isNotEmpty) points += 4;
      if (question.length <= maxChipLength) points += 3;
      scored.add((entry, points, reason));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));

    // Four different visitor needs: one chip per category first,
    // then fill any empty slot with the next best answer.
    final picks = <QuickQuestionPick>[];
    final usedCategories = <String>{};
    final usedQuestions = <String>{};
    void take((KnowledgeEntry, int, String) candidate) {
      final question = AnswerPolish.polishQuestion(candidate.$1.question);
      if (!usedQuestions.add(ChatBrain.normalize(question))) return;
      usedCategories.add(ChatBrain.normalize(candidate.$1.category));
      picks.add(
        QuickQuestionPick(
          question: question,
          reason: candidate.$3,
          category: candidate.$1.category,
        ),
      );
    }

    for (final candidate in scored) {
      if (picks.length >= maxChips) break;
      if (usedCategories.contains(ChatBrain.normalize(candidate.$1.category))) {
        continue;
      }
      take(candidate);
    }
    for (final candidate in scored) {
      if (picks.length >= maxChips) break;
      take(candidate);
    }
    return picks;
  }
}
