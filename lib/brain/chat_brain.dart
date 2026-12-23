import '../data/models.dart';

/// Optional remote-AI hook, OFF by default.
///
/// The demo brain below runs fully locally — no paid API, no secrets.
/// To plug a real model in later, build with:
///   flutter run -d chrome \
///     --dart-define=AI_API_KEY=... \
///     --dart-define=AI_API_ENDPOINT=https://... \
///     --dart-define=AI_MODEL=...
/// and implement [RemoteAiResponder] with your provider's HTTP call.
/// The key is read only from the build environment, never hard-coded.
abstract final class AiApiConfig {
  /// Optional server endpoint that holds the real LLM key server-side.
  /// No API key ever ships in the client. Empty = grounded local brain.
  static const endpoint = String.fromEnvironment('AI_API_ENDPOINT');
  static bool get isConfigured => endpoint.isNotEmpty;
  static String get modeLabel => isConfigured
      ? 'Grounded AI (server endpoint)'
      : 'Grounded smart brain (owner info only)';

  /// Instruction sent to a future LLM endpoint: answer ONLY from the
  /// owner's information, otherwise hand off to WhatsApp.
  static String groundedPrompt(Business b, List<KnowledgeEntry> kb) =>
      'You are ${b.botName}, assistant for ${b.name}. Answer ONLY from '
      'this owner information. If the answer is not in it, say you do '
      'not know and offer WhatsApp contact. Never invent prices, '
      'timings or services.\nAbout: ${b.about}\nInfo: '
      '${b.importantInfo}\nQ&A:\n' +
      kb.where((e) => e.enabled).map((e) => 'Q: ${e.question}\nA: ${e.answer}').join('\n');
}

/// Anything that can turn a user message into a bot reply.
abstract interface class ChatResponder {
  BrainReply respond(
    String input, {
    required Business business,
    required List<KnowledgeEntry> knowledge,
    KnowledgeEntry? lastMatched,
  });
}

/// Structured stub for a real LLM provider. Intentionally not wired to
/// any paid service: until an endpoint + key are supplied via
/// --dart-define and an HTTP implementation is added, [ChatBrain]
/// answers locally and this class is never called.
class RemoteAiResponder implements ChatResponder {
  const RemoteAiResponder();

  @override
  BrainReply respond(
    String input, {
    required Business business,
    required List<KnowledgeEntry> knowledge,
    KnowledgeEntry? lastMatched,
  }) {
    throw StateError(
      'Remote AI is not configured. Build with '
      '--dart-define=AI_API_KEY and --dart-define=AI_API_ENDPOINT, '
      'then implement the provider call here.',
    );
  }
}

class BrainReply {
  const BrainReply({
    required this.text,
    required this.intent,
    required this.confidence,
    required this.answered,
    this.matchedEntry,
    this.quickReplies = const [],
  });

  final String text;
  final String intent;

  /// 0..1 — how sure the brain is about the match.
  final double confidence;
  final bool answered;
  final KnowledgeEntry? matchedEntry;
  final List<String> quickReplies;
}

/// Smart local rule-based brain: intent detection + keyword scoring
/// over the business knowledge base, synonym expansion, phrase bonus,
/// conversation-context follow-ups and a graceful unanswered fallback
/// that feeds the Analytics "teach the bot" list.
class ChatBrain implements ChatResponder {
  const ChatBrain();

  /// Below this confidence the bot admits it does not know.
  static const answerThreshold = 0.38;

  static const _stopwords = {
    'the',
    'a',
    'an',
    'is',
    'are',
    'was',
    'were',
    'do',
    'does',
    'did',
    'can',
    'could',
    'you',
    'your',
    'yours',
    'me',
    'my',
    'i',
    'we',
    'please',
    'tell',
    'about',
    'what',
    'which',
    'how',
    'when',
    'where',
    'who',
    'whom',
    'there',
    'this',
    'that',
    'it',
    'its',
    'for',
    'to',
    'of',
    'in',
    'on',
    'at',
    'and',
    'or',
    'with',
    'from',
    'have',
    'has',
    'any',
    'get',
    'give',
    'want',
    'need',
    'know',
    'sir',
    'madam',
    'kya',
    'kaise',
    'kesy',
    'mujhe',
    'mujhy',
    'aap',
    'ap',
    'ka',
    'ki',
    'ke',
    'ko',
    'se',
    'mein',
    'main',
    'aur',
    'bhi',
    'ye',
    'wo',
    'hain',
    'ho',
    'kar',
    'karo',
    'batao',
    'bata',
  };

  /// Everyday words customers use (English + Roman Urdu), grouped by
  /// topic: any word in a group matches every other word in it, so
  /// "fees kitni hai", "qeemat" and "how much does it cost" all reach
  /// the same answer, and "projects dikhao" / "skills kya hain" /
  /// "hire kaise karun" work on a portfolio bot too.
  static const _topicGroups = <List<String>>[
    [
      'fee',
      'fees',
      'price',
      'prices',
      'cost',
      'charges',
      'charge',
      'rate',
      'rates',
      'qeemat',
      'kimat',
      'paisa',
      'paise',
      'rupees',
      'rs',
      'kitna',
      'kitni',
      'kitne',
      'payment',
      'pay',
      'billing',
      'bill'
    ],
    [
      'timing',
      'timings',
      'time',
      'hours',
      'hour',
      'open',
      'opening',
      'close',
      'closing',
      'waqt',
      'khulta',
      'khulna',
      'band',
      'kab'
    ],
    [
      'admission',
      'admissions',
      'enroll',
      'enrollment',
      'join',
      'dakhla',
      'dakhila',
      'apply',
      'application',
      'register',
      'registration'
    ],
    [
      'appointment',
      'book',
      'booking',
      'reserve',
      'reservation',
      'visit',
      'mulaqat',
      'milna'
    ],
    ['menu', 'food', 'dishes', 'dish', 'items', 'khana', 'khaana'],
    ['delivery', 'deliver', 'home', 'ghar', 'bhijwao', 'bhejo'],
    ['location', 'address', 'located', 'pata', 'kahan', 'jagah', 'where'],
    [
      'phone',
      'contact',
      'number',
      'call',
      'whatsapp',
      'rabta',
      'mobile',
      'email',
      'mail'
    ],
    [
      'discount',
      'offer',
      'offers',
      'deal',
      'riayat',
      'concession',
      'scholarship',
      'wazifa'
    ],
    ['transport', 'bus', 'van', 'pick', 'drop'],
    [
      'project',
      'projects',
      'work',
      'built',
      'build',
      'demo',
      'portfolio',
      'kaam',
      'banaya',
      'banaye',
      'dikhao',
      'apps',
      'app',
      'website',
      'sites'
    ],
    [
      'skill',
      'skills',
      'tech',
      'stack',
      'technology',
      'technologies',
      'expertise',
      'expert',
      'hunar',
      'maharat',
      'flutter',
      'firebase',
      'supabase',
      'dart',
      'language',
      'languages'
    ],
    [
      'hire',
      'hiring',
      'job',
      'jobs',
      'intern',
      'internship',
      'role',
      'roles',
      'vacancy',
      'opportunity',
      'nokri',
      'naukri',
      'mulazmat',
      'kaam',
      'chahiye'
    ],
    ['resume', 'cv', 'download', 'dekho'],
    [
      'chatbot',
      'bot',
      'chat',
      'lagana',
      'lagao',
      'install',
      'connect',
      'widget'
    ],
    [
      'education',
      'qualification',
      'qualifications',
      'qualified',
      'degree',
      'university',
      'study',
      'studies',
      'cgpa',
      'taleem',
      'parhai',
      'bs'
    ],
    [
      'experience',
      'company',
      'companies',
      'tajurba',
      'worked',
      'training',
      'internship'
    ],
    ['github', 'code', 'repo', 'repository'],
    ['service', 'services', 'offer', 'provide', 'khadmat', 'karte', 'karta'],
    ['doctor', 'clinic', 'patient', 'ilaaj', 'treatment'],
    [
      'course',
      'courses',
      'class',
      'classes',
      'subject',
      'subjects',
      'parhate',
      'sikhate'
    ],
    ['order', 'orders', 'buy', 'purchase', 'kharidna', 'mangwana'],
    ['available', 'availability', 'stock', 'hai', 'milega', 'milta'],
  ];

  static final _synonyms = <String, List<String>>{
    for (final group in _topicGroups)
      for (final word in group)
        word: [
          ...?_synonymsSeed[word],
          for (final other in group)
            if (other != word) other,
        ],
  };

  static const _synonymsSeed = <String, List<String>>{};

  static const _followUpMarkers = {
    'and',
    'also',
    'what about',
    'how about',
    'more',
    'else',
    'then',
    'it',
    'that',
    'this',
    'them',
    'those',
    'same',
  };

  static String normalize(String input) => input
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static List<String> tokenize(String input) => normalize(input)
      .split(' ')
      .where((t) => t.isNotEmpty && !_stopwords.contains(t))
      .toList();

  /// Tokens plus their synonyms, de-duplicated.
  static Set<String> expand(Iterable<String> tokens) {
    final out = <String>{};
    for (final t in tokens) {
      out.add(t);
      out.addAll(_synonyms[t] ?? const []);
      // Light stemming: fees->fee, timings->timing, classes->class.
      if (t.length > 3 && t.endsWith('s')) {
        out.add(t.substring(0, t.length - 1));
      }
    }
    return out;
  }

  @override
  BrainReply respond(
    String input, {
    required Business business,
    required List<KnowledgeEntry> knowledge,
    KnowledgeEntry? lastMatched,
  }) {
    final raw = normalize(input);
    final tokens = tokenize(input);
    final expanded = expand(tokens);

    // Built-in conversational intents.
    if (_matchesAny(raw, const [
      'hi',
      'hello',
      'hey',
      'assalam',
      'salaam',
      'salam',
      'good morning',
      'good afternoon',
      'good evening',
      'aoa',
      'assalamualaikum',
      'walaikum',
    ])) {
      return BrainReply(
        text: 'Wa alaikum assalam! ${business.greeting}',
        intent: 'Greeting',
        confidence: 0.97,
        answered: true,
        quickReplies: business.suggestedQuestions.take(3).toList(),
      );
    }
    if (_matchesAny(raw, const [
      'thank',
      'thanks',
      'shukriya',
      'great',
      'bohat shukriya',
      'jazakallah',
      'acha',
      'theek hai',
      'ok',
      'okay'
    ])) {
      return BrainReply(
        text: "You're welcome! Is there anything else about "
            '${business.name} I can help you with?',
        intent: 'Thanks',
        confidence: 0.95,
        answered: true,
        quickReplies: business.suggestedQuestions.take(3).toList(),
      );
    }
    if (_matchesAny(raw, const ['bye', 'goodbye', 'allah hafiz', 'see you'])) {
      return BrainReply(
        text: 'Goodbye, and thank you for chatting with '
            '${business.name}. We hope to see you soon!',
        intent: 'Goodbye',
        confidence: 0.95,
        answered: true,
      );
    }
    if (_matchesAny(raw, const ['human', 'agent', 'real person', 'staff'])) {
      return const BrainReply(
        text: 'Of course — a member of our team can help you directly. '
            'Please share your name and phone number here, or call us '
            'during opening hours and mention this chat.',
        intent: 'Human handoff',
        confidence: 0.9,
        answered: true,
      );
    }

    final isFollowUp = lastMatched != null &&
        (_followUpMarkers.any(raw.contains) || tokens.length <= 3);

    KnowledgeEntry? best;
    var bestScore = 0.0;
    for (final entry in knowledge.where((e) => e.enabled)) {
      var score = 0.0;
      final keywords = [
        ...entry.keywords,
        ...tokenize(entry.altPhrasings),
      ].map(normalize).toList();
      for (final keyword in keywords) {
        if (keyword.contains(' ')) {
          if (raw.contains(keyword)) score += 3.5; // exact phrase
        } else if (tokens.contains(keyword)) {
          score += 2.2; // exact keyword the customer typed
        } else if (expanded.contains(keyword)) {
          score += 1.4; // synonym / stem match
        }
      }
      // Overlap with the entry's own question wording.
      final questionTokens = tokenize(entry.question).toSet();
      score += tokens.where(questionTokens.contains).length * 0.7;
      // Category word typed directly, e.g. "fees".
      if (expanded.contains(normalize(entry.category))) score += 1.2;
      // Context: a short follow-up stays on the previous topic.
      if (isFollowUp && entry.category == lastMatched.category) {
        score += 1.6;
        if (entry.id == lastMatched.id) score += 0.8;
      }
      // "How much is it?" style follow-up leans to pricing topics.
      if (isFollowUp &&
          (raw.contains('how much') || raw.contains('price')) &&
          _isPricing(entry.category)) {
        score += 3.4;
      }
      if (score > bestScore) {
        bestScore = score;
        best = entry;
      }
    }

    final confidence = bestScore <= 0 ? 0.0 : bestScore / (bestScore + 3.2);
    if (best == null || confidence < answerThreshold) {
      // Grounded compose: answer from the owner's own info sentences
      // (about / important info / location) — never outside it.
      final composed = _composeFromInfo(tokens, expanded, business);
      if (composed != null) return composed;
      final fb = StringBuffer(business.fallback);
      if (business.contactEmail.isNotEmpty &&
          !business.fallback.contains(business.contactEmail)) {
        fb.write('\n• Email: ${business.contactEmail}');
      }
      final wa = business.phone.isNotEmpty
          ? business.phone
          : business.ownerWhatsapp;
      if (wa.isNotEmpty && !business.fallback.contains(wa)) {
        fb.write('\n• WhatsApp: $wa');
      }
      return BrainReply(
        text: fb.toString(),
        intent: 'Unanswered',
        confidence: confidence,
        answered: false,
        quickReplies: business.suggestedQuestions.take(3).toList(),
      );
    }

    return BrainReply(
      text: best.answer,
      intent: best.category,
      confidence: confidence.clamp(0.0, 0.99),
      answered: true,
      matchedEntry: best,
      quickReplies: _relatedQuestions(best, knowledge),
    );
  }

  BrainReply? _composeFromInfo(
      List<String> tokens, Set<String> expanded, Business b) {
    if (tokens.isEmpty) return null;
    // Contact compose from owner fields.
    if (expanded.intersection(
        {'contact','phone','whatsapp','email','rabta','number','call'}).isNotEmpty &&
        (b.contactEmail.isNotEmpty || b.ownerWhatsapp.isNotEmpty || b.phone.isNotEmpty)) {
      final parts = [
        if (b.contactEmail.isNotEmpty) 'Email: ${b.contactEmail}',
        if (b.phone.isNotEmpty) 'Phone: ${b.phone}',
        if (b.ownerWhatsapp.isNotEmpty) 'WhatsApp: ${b.ownerWhatsapp}',
      ];
      return BrainReply(text: 'You can reach ${b.name} here:\n${parts.join('\n')}',
          intent: 'Contact', confidence: 0.9, answered: true,
          quickReplies: b.suggestedQuestions.take(3).toList());
    }
    final sentences = [b.about, b.importantInfo, b.locationHours]
        .join(' ')
        .split(RegExp(r'(?<=[.!?])\s+|\n+'))
        .map((e) => e.trim())
        .where((e) => e.length > 12)
        .toList();
    String? bestS; var bestHit = 0;
    for (final sent in sentences) {
      final words = expand(tokenize(sent));
      final hit = tokens.where(words.contains).length;
      if (hit > bestHit) { bestHit = hit; bestS = sent; }
    }
    if (bestS != null && bestHit >= 2) {
      return BrainReply(text: bestS, intent: 'From owner info',
          confidence: 0.72, answered: true,
          quickReplies: b.suggestedQuestions.take(3).toList());
    }
    return null;
  }

  bool _matchesAny(String raw, List<String> phrases) {
    final padded = ' $raw ';
    return phrases.any((p) => padded.contains(' $p ') || raw.startsWith(p));
  }

  bool _isPricing(String category) {
    final c = category.toLowerCase();
    return c.contains('fee') ||
        c.contains('pric') ||
        c.contains('charge') ||
        c.contains('billing');
  }

  List<String> _relatedQuestions(
    KnowledgeEntry matched,
    List<KnowledgeEntry> knowledge,
  ) {
    final related = knowledge
        .where((e) =>
            e.enabled && e.id != matched.id && e.category == matched.category)
        .map((e) => e.question)
        .take(2)
        .toList();
    if (related.length < 3) {
      related.addAll(knowledge
          .where((e) => e.enabled && e.id != matched.id)
          .map((e) => e.question)
          .where((q) => !related.contains(q))
          .take(3 - related.length));
    }
    return related.take(3).toList();
  }
}
