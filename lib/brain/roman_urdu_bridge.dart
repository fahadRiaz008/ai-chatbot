import '../data/models.dart';
import 'chat_brain.dart';

/// Roman Urdu Bridge: many visitors ask in Roman Urdu ("Fees kitni
/// hai?") even when the owner taught every answer in English. This
/// asks the real bot one natural Roman Urdu question per taught
/// answer — matched to the answer's everyday topic (price, timing,
/// location, contact…) — and checks the reply lands on that answer.
/// Answers the bot cannot reach in Roman Urdu can be taught the
/// everyday Roman Urdu words in one tap; the bridge then re-checks.
///
/// Pure logic over the real [ChatBrain]; evaluating never mutates
/// owner data. Only [teach] changes an entry, and only its
/// "other ways to ask" words.
enum BridgeOutcome { understood, wrongAnswer, noAnswer }

class BridgeProbe {
  const BridgeProbe({
    required this.entryId,
    required this.question,
    required this.topicLabel,
    required this.romanQuestion,
    required this.outcome,
    required this.fixWords,
    required this.canFix,
    required this.sharedTopic,
    this.winnerQuestion,
  });

  final String entryId;

  /// The owner's taught (English) question.
  final String question;
  final String topicLabel;

  /// The Roman Urdu question a visitor would really type.
  final String romanQuestion;
  final BridgeOutcome outcome;

  /// Everyday Roman Urdu words that would teach the bot this topic.
  final List<String> fixWords;

  /// False when the words are already taught, or when another answer
  /// shares the same topic (one Roman Urdu question cannot tell two
  /// same-topic answers apart — those need distinct questions).
  final bool canFix;
  final bool sharedTopic;

  /// When [outcome] is wrongAnswer, the question whose answer won.
  final String? winnerQuestion;
}

class BridgeReport {
  const BridgeReport({required this.probes, required this.skippedCount});

  final List<BridgeProbe> probes;

  /// Taught answers with no everyday topic word to build a Roman
  /// Urdu question from — honestly not checked, never guessed.
  final int skippedCount;

  int get total => probes.length;
  int get understoodCount =>
      probes.where((p) => p.outcome == BridgeOutcome.understood).length;
  int get wrongCount =>
      probes.where((p) => p.outcome == BridgeOutcome.wrongAnswer).length;
  int get lostCount =>
      probes.where((p) => p.outcome == BridgeOutcome.noAnswer).length;

  List<BridgeProbe> get problems => [
        for (final p in probes)
          if (p.outcome != BridgeOutcome.understood) p,
      ];

  int get score => total == 0 ? 0 : (understoodCount * 100 / total).round();

  String get grade => total == 0
      ? 'Nothing to check yet'
      : score >= 80
          ? 'Roman Urdu ready'
          : score >= 55
              ? 'Mostly understood'
              : 'Needs teaching';
}

class _Topic {
  const _Topic(this.label, this.triggers, this.romanQuestion, this.fixWords);
  final String label;
  final Set<String> triggers;
  final String romanQuestion;
  final List<String> fixWords;
}

abstract final class RomanUrduBridge {
  /// Ordered most-specific first, so e.g. a "getting started" answer
  /// that mentions joining is not mistaken for admissions, and an
  /// order-support answer is not mistaken for ordering.
  static const _topics = <_Topic>[
    _Topic(
      'Price',
      {
        'fee',
        'fees',
        'price',
        'prices',
        'cost',
        'charges',
        'rate',
        'rates',
        'quote',
        'billing',
      },
      'Fees kitni hai?',
      ['kitni', 'qeemat'],
    ),
    _Topic(
      'Discount',
      {
        'discount',
        'discounts',
        'deal',
        'riayat',
        'concession',
        'scholarship',
        'sale',
      },
      'Koi riayat milegi?',
      ['riayat', 'milegi'],
    ),
    _Topic(
      'Delivery',
      {'delivery', 'deliver', 'shipping'},
      'Ghar par bhijwa sakte hain?',
      ['bhijwa', 'ghar'],
    ),
    _Topic(
      'Getting started',
      {'start', 'started', 'begin', 'getting'},
      'Shuru kaise karun?',
      ['shuru', 'karun'],
    ),
    _Topic(
      'Support',
      {'help', 'support', 'problem', 'issue', 'complaint', 'madad'},
      'Madad chahiye, ek masla hai',
      ['madad', 'masla'],
    ),
    _Topic(
      'Admission',
      {
        'admission',
        'admissions',
        'enroll',
        'enrollment',
        'join',
        'apply',
        'register',
        'registration',
      },
      'Dakhla kaise milega?',
      ['dakhla', 'milega'],
    ),
    _Topic(
      'Appointment',
      {'appointment', 'book', 'booking', 'reserve', 'reservation', 'visit'},
      'Mulaqat ke liye booking kaise hogi?',
      ['mulaqat', 'hogi'],
    ),
    _Topic(
      'Location',
      {'location', 'address', 'located', 'directions', 'where'},
      'Jagah kahan hai, pata bata dein?',
      ['jagah', 'kahan', 'pata'],
    ),
    _Topic(
      'Contact',
      {'contact', 'phone', 'number', 'email', 'call', 'whatsapp', 'rabta'},
      'Rabta kaise karun, number mil sakta hai?',
      ['rabta', 'karun'],
    ),
    _Topic(
      'Timing',
      {
        'hours',
        'hour',
        'timing',
        'timings',
        'open',
        'opening',
        'close',
        'closing',
        'when',
      },
      'Timing kya hai, kab khulta hai?',
      ['kab', 'khulta', 'waqt'],
    ),
    _Topic(
      'Menu',
      {'menu', 'food', 'dishes', 'dish', 'khana'},
      'Khane mein kya kya hai?',
      ['khane', 'khana'],
    ),
    _Topic(
      'Courses',
      {'course', 'courses', 'class', 'classes', 'subject', 'subjects'},
      'Kaun si classes parhate hain?',
      ['parhate', 'sikhate'],
    ),
    _Topic(
      'Services',
      {'service', 'services', 'provide', 'products', 'khadmat'},
      'Aap kya khadmat dete hain?',
      ['khadmat', 'dete'],
    ),
    _Topic(
      'Ordering',
      {'order', 'orders', 'buy', 'purchase', 'checkout'},
      'Order kaise mangwana hai?',
      ['mangwana', 'kharidna'],
    ),
    _Topic(
      'Availability',
      {'available', 'availability', 'stock'},
      'Stock mein hai ya khatam ho gaya?',
      ['khatam'],
    ),
  ];

  static BridgeReport evaluate({
    required Business business,
    required List<KnowledgeEntry> knowledge,
  }) {
    const brain = ChatBrain();
    final taught = knowledge
        .where((e) => e.enabled && e.answer.trim().isNotEmpty)
        .toList();

    final matched = <KnowledgeEntry, _Topic>{};
    var skipped = 0;
    for (final entry in taught) {
      final topic = _topicFor(entry);
      if (topic == null) {
        skipped++;
      } else {
        matched[entry] = topic;
      }
    }
    final topicCounts = <String, int>{};
    for (final topic in matched.values) {
      topicCounts[topic.label] = (topicCounts[topic.label] ?? 0) + 1;
    }

    final probes = <BridgeProbe>[];
    for (final entry in matched.keys) {
      final topic = matched[entry]!;
      final reply = brain.respond(
        topic.romanQuestion,
        business: business,
        knowledge: knowledge,
      );
      final BridgeOutcome outcome;
      String? winner;
      if (!reply.answered) {
        outcome = BridgeOutcome.noAnswer;
      } else if (reply.matchedEntry == null ||
          reply.matchedEntry!.id == entry.id) {
        // A reply composed from the owner's own info (e.g. contact
        // details) still answers the visitor — that counts.
        outcome = BridgeOutcome.understood;
      } else {
        outcome = BridgeOutcome.wrongAnswer;
        winner = reply.matchedEntry!.question;
      }
      final already = ChatBrain.tokenize(entry.altPhrasings).toSet();
      final shared = (topicCounts[topic.label] ?? 0) > 1;
      probes.add(
        BridgeProbe(
          entryId: entry.id,
          question: entry.question,
          topicLabel: topic.label,
          romanQuestion: topic.romanQuestion,
          outcome: outcome,
          fixWords: topic.fixWords,
          canFix: !shared && topic.fixWords.any((w) => !already.contains(w)),
          sharedTopic: shared,
          winnerQuestion: winner,
        ),
      );
    }
    return BridgeReport(probes: probes, skippedCount: skipped);
  }

  /// Teach the bot the everyday Roman Urdu words for this answer:
  /// they join its "other ways to ask" (existing words kept) and its
  /// trigger keywords, so the same Roman Urdu question reaches it.
  static void teach({
    required KnowledgeEntry entry,
    required BridgeProbe probe,
  }) {
    final already = ChatBrain.tokenize(entry.altPhrasings).toSet();
    final fresh = [
      for (final w in probe.fixWords)
        if (!already.contains(w)) w,
    ];
    if (fresh.isEmpty) return;
    final existing = entry.altPhrasings.trim();
    entry.altPhrasings =
        existing.isEmpty ? fresh.join(', ') : '$existing, ${fresh.join(', ')}';
    entry.keywords = {
      ...entry.keywords,
      ...ChatBrain.tokenize('${entry.question} ${entry.altPhrasings}'),
    }.toList();
  }

  static _Topic? _topicFor(KnowledgeEntry entry) {
    final words = <String>{
      ...ChatBrain.normalize(entry.category).split(' '),
      ...ChatBrain.normalize(entry.question).split(' '),
      for (final k in entry.keywords) ...ChatBrain.normalize(k).split(' '),
    }..remove('');
    for (final topic in _topics) {
      if (words.intersection(topic.triggers).isNotEmpty) return topic;
    }
    return null;
  }
}
