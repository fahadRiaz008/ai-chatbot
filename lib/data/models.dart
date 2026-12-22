/// Core domain models for the AI Chatbot studio.
library;

enum BusinessType { school, clinic, restaurant, shop }

extension BusinessTypeLabel on BusinessType {
  String get label => switch (this) {
        BusinessType.school => 'School',
        BusinessType.clinic => 'Clinic',
        BusinessType.restaurant => 'Restaurant',
        BusinessType.shop => 'Shop',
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
    this.colorValue = 0xFF0B5D4E,
  });

  final String id;
  BusinessType type;
  String name;
  String tagline;
  String greeting;
  String botName;
  final List<String> suggestedQuestions;
  String ownerName;
  int colorValue;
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
  });

  final String id;
  final String businessId;
  String category;
  String question;
  String answer;
  List<String> keywords;
  bool enabled;
  int timesUsed;

  KnowledgeEntry copy() => KnowledgeEntry(
        id: id,
        businessId: businessId,
        category: category,
        question: question,
        answer: answer,
        keywords: List.of(keywords),
        enabled: enabled,
        timesUsed: timesUsed,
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
