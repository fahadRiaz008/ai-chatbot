/// Core domain models for the AI Chatbot studio.
library;

enum BusinessType { school, clinic, restaurant, shop, other }

extension BusinessTypeLabel on BusinessType {
  String get label => switch (this) {
        BusinessType.school => 'School',
        BusinessType.clinic => 'Clinic',
        BusinessType.restaurant => 'Restaurant',
        BusinessType.shop => 'Shop',
        BusinessType.other => 'Other',
      };
}

class Business {
  Business({
    required this.id,
    required this.type,
    required this.name,
    required this.tagline,
    required this.greeting,
    required this.botName,
    required this.suggestedQuestions,
    this.ownerName = 'Fahad',
    this.ownerWhatsapp = '',
    this.customTypeName = '',
    this.mascotVariant = 'bubble',
    this.colorValue = 0xFF0B5D4E,
    this.websiteUrl = '',
    this.about = '',
    this.importantInfo = '',
    this.contactEmail = '',
    this.phone = '',
    this.locationHours = '',
    this.links = '',
    this.fallback =
        'Sorry, I do not have an answer for that yet. Please leave your name and number and we will get back to you.',
    this.platform = 'Custom HTML',
  });

  final String id;
  BusinessType type;
  String name;
  String tagline;
  String greeting;
  String botName;
  List<String> suggestedQuestions;
  String ownerName;

  /// Owner WhatsApp (international digits) receiving widget leads.
  String ownerWhatsapp;

  /// Free-text type when [type] is [BusinessType.other], e.g. Salon.
  String customTypeName;

  /// The owner's own generic chatbot (main flow); the four seeded
  /// businesses are examples/templates only.
  bool get isMine => id == 'mine';

  /// Chosen mascot variant id (see [MascotVariants]).
  String mascotVariant;

  String get typeLabel =>
      type == BusinessType.other && customTypeName.trim().isNotEmpty
          ? customTypeName.trim()
          : type.label;
  int colorValue;
  String websiteUrl;
  String about;
  String importantInfo;
  String contactEmail;
  String phone;
  String locationHours;
  String links;
  String fallback;
  String platform;
}

/// One teachable fact: a topic/question the bot can answer.
class KnowledgeEntry {
  KnowledgeEntry({
    required this.id,
    required this.businessId,
    required this.category,
    required this.question,
    required this.answer,
    required this.keywords,
    this.enabled = true,
    this.timesUsed = 0,
    this.altPhrasings = '',
    this.buttonLabel = '',
    this.buttonUrl = '',
  });

  final String id;
  final String businessId;
  String category;
  String question;
  String answer;
  List<String> keywords;
  bool enabled;
  int timesUsed;
  String altPhrasings;
  String buttonLabel;
  String buttonUrl;

  KnowledgeEntry copy() => KnowledgeEntry(
        id: id,
        businessId: businessId,
        category: category,
        question: question,
        answer: answer,
        keywords: List.of(keywords),
        enabled: enabled,
        timesUsed: timesUsed,
        altPhrasings: altPhrasings,
        buttonLabel: buttonLabel,
        buttonUrl: buttonUrl,
      );
}

enum Sender { user, bot }

class ChatMessage {
  ChatMessage({
    required this.sender,
    required this.text,
    required this.at,
    this.intent,
    this.confidence,
    this.answered = true,
    this.quickReplies = const [],
  });

  final Sender sender;
  final String text;
  final DateTime at;

  /// Detected intent/topic for bot replies (shown as a chip in preview).
  final String? intent;

  /// 0..1 match confidence for bot replies.
  final double? confidence;

  /// False when the bot fell back (question lands in Analytics).
  final bool answered;
  final List<String> quickReplies;
}

/// Where a captured lead sits in the follow-up pipeline.
enum LeadStatus { newLead, contacted, qualified, closed }

extension LeadStatusLabel on LeadStatus {
  String get label => switch (this) {
        LeadStatus.newLead => 'New',
        LeadStatus.contacted => 'Contacted',
        LeadStatus.qualified => 'Qualified',
        LeadStatus.closed => 'Closed',
      };

  /// Next pipeline stage, or null when already closed.
  LeadStatus? get next => switch (this) {
        LeadStatus.newLead => LeadStatus.contacted,
        LeadStatus.contacted => LeadStatus.qualified,
        LeadStatus.qualified => LeadStatus.closed,
        LeadStatus.closed => null,
      };
}

/// A potential customer captured by the website widget (or added by
/// the owner): name + phone/email, what they are interested in, and
/// where they sit in the follow-up pipeline.
class Lead {
  Lead({
    required this.id,
    required this.businessId,
    required this.name,
    required this.contact,
    required this.interest,
    this.note = '',
    this.source = 'Website widget',
    this.status = LeadStatus.newLead,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  String name;

  /// Phone number or email address (validated on capture).
  String contact;

  /// Topic the visitor asked about, e.g. "Admissions" or "Fees".
  String interest;
  String note;
  final String source;
  LeadStatus status;
  final DateTime createdAt;

  bool get isEmail => contact.contains('@');

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    String firstLetter(String part) =>
        String.fromCharCode(part.runes.first).toUpperCase();
    if (parts.length == 1) return firstLetter(parts.first);
    return firstLetter(parts.first) + firstLetter(parts.last);
  }
}

enum WidgetPosition { left, right }

extension WidgetPositionLabel on WidgetPosition {
  String get label =>
      this == WidgetPosition.left ? 'Bottom left' : 'Bottom right';
}

/// Owner settings for the embeddable website chat widget. These
/// drive the live preview and the generated embed snippet.
class WidgetSettings {
  WidgetSettings({
    this.position = WidgetPosition.right,
    this.launcherLabel = 'Chat with us',
    required this.welcomeText,
    required this.accentColorValue,
    this.enabled = true,
  });

  WidgetPosition position;
  String launcherLabel;
  String welcomeText;
  int accentColorValue;
  bool enabled;

  String get accentHex =>
      '#${(accentColorValue & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

class Conversation {
  Conversation({
    required this.id,
    required this.businessId,
    required this.customerName,
    required this.startedAt,
    required this.messages,
    this.channel = 'Website widget',
  });

  final String id;
  final String businessId;
  final String customerName;
  final DateTime startedAt;
  final List<ChatMessage> messages;
  final String channel;

  int get userTurns => messages.where((m) => m.sender == Sender.user).length;
  int get answeredTurns =>
      messages.where((m) => m.sender == Sender.bot && m.answered).length;
  int get botTurns => messages.where((m) => m.sender == Sender.bot).length;
  String get preview =>
      messages.isEmpty ? '' : messages.last.text.replaceAll('\n', ' ');
}

/// Distinct mascot characters — user picks freely in the form.
/// Each is an original drawn character (not just a colour): the app
/// paints it on canvas and widget.js mirrors it as SVG on websites.
/// Old colour-variant ids still map to a character so saved bots
/// and already-pasted snippets keep working.
class MascotVariant {
  const MascotVariant(this.id, this.label, this.body, this.bg, this.accent);
  final String id;
  final String label;
  final List<int> body;
  final List<int> bg;
  final int accent;
}

abstract final class MascotVariants {
  static const all = <MascotVariant>[
    MascotVariant(
        'bubble',
        'Sweet Bubble',
        [0xFF17B98A, 0xFF0B7A5C, 0xFF075E47],
        [0xFF0A4A3E, 0xFF06332B],
        0xFFF2B134),
    MascotVariant(
        'helmet',
        'Helmet Companion',
        [0xFF2BB3C0, 0xFF0E7C86, 0xFF0A5A66],
        [0xFF083F4A, 0xFF052E38],
        0xFFF2B134),
    MascotVariant('orb', 'Glass Orb', [0xFFF6A57A, 0xFFE9764A, 0xFFC6532E],
        [0xFF4A2412, 0xFF2E150A], 0xFFFFC7D1),
    MascotVariant(
        'botfriend',
        'Bot Friend',
        [0xFFF6C453, 0xFFE39A1C, 0xFFB45309],
        [0xFF4A2E06, 0xFF2E1D04],
        0xFFFFFFFF),
    MascotVariant('comet', 'Star Comet', [0xFFFFFFFF, 0xFFF3EEE2, 0xFFE2DAC8],
        [0xFF1E2422, 0xFF121614], 0xFF17B98A),
    MascotVariant(
        'headphones',
        'Headphones Bubble',
        [0xFF9B7EDE, 0xFF7C5CBF, 0xFF5B4396],
        [0xFF37265E, 0xFF261A45],
        0xFF7CF2D3),
  ];

  static const _legacy = {
    'emerald': 'bubble',
    'teal': 'helmet',
    'coral': 'orb',
    'amber': 'botfriend',
    'mono': 'comet',
    'violet': 'headphones',
  };

  static String normalize(String id) => _legacy[id] ?? id;

  static MascotVariant byId(String id) =>
      all.firstWhere((v) => v.id == normalize(id), orElse: () => all.first);
}
