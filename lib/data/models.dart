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
