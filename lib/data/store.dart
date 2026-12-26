import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';

import '../brain/bot_backup.dart';
import '../brain/chat_brain.dart';
import 'models.dart';

/// In-memory demo store. Runs fully offline with realistic seed data;
/// supabase/schema.sql mirrors this shape (chatbot_* tables) for when
/// a real Supabase project is connected.
class ChatbotStore extends ChangeNotifier {
  ChatbotStore({ChatBrain brain = const ChatBrain()}) : _brain = brain {
    _seed();
    _restore();
  }

  final ChatBrain _brain;

  final List<Business> businesses = [];
  final List<KnowledgeEntry> knowledge = [];
  final List<Conversation> conversations = [];
  final List<Lead> leads = [];

  /// Website-widget settings per business id.
  final Map<String, WidgetSettings> widgetSettings = {};

  String activeBusinessId = 'mine';
  int _seq = 1000;
  String _nextId(String prefix) => '$prefix-${_seq++}';

  Business get activeBusiness =>
      businesses.firstWhere((b) => b.id == activeBusinessId);

  List<KnowledgeEntry> knowledgeFor(String businessId) =>
      knowledge.where((e) => e.businessId == businessId).toList();

  List<Conversation> conversationsFor(String businessId) =>
      conversations.where((c) => c.businessId == businessId).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  List<Lead> leadsFor(String businessId) =>
      leads.where((l) => l.businessId == businessId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  WidgetSettings widgetSettingsFor(
    String businessId,
  ) =>
      widgetSettings.putIfAbsent(businessId, () {
        final business = businesses.firstWhere((b) => b.id == businessId);
        return WidgetSettings(
          welcomeText:
              'Hello! I am ${business.botName} from ${business.name}. Ask me anything, or leave your number and we will get back to you.',
          accentColorValue: business.colorValue,
        );
      });

  void selectBusiness(String id) {
    if (activeBusinessId == id) return;
    activeBusinessId = id;
    AppColors.primary = Color(activeBusiness.colorValue);
    _save();
    notifyListeners();
  }

  void updateBusiness(Business business) {
    AppColors.primary = Color(business.colorValue);
    _save();
    notifyListeners();
  }

  /// Owner customization + answers persist on this device/browser,
  /// so a buyer can make the bot their own and it stays saved.
  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('mera_counter_v1');
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final item in (data['businesses'] as List? ?? [])) {
        final m = item as Map<String, dynamic>;
        final matches = businesses.where((b) => b.id == m['id']);
        if (matches.isEmpty) continue;
        final b = matches.first;
        b
          ..name = m['name'] ?? b.name
          ..botName = m['botName'] ?? b.botName
          ..tagline = m['tagline'] ?? b.tagline
          ..greeting = m['greeting'] ?? b.greeting
          ..ownerName = m['ownerName'] ?? b.ownerName
          ..ownerWhatsapp = m['ownerWhatsapp'] ?? b.ownerWhatsapp
          ..customTypeName = m['customTypeName'] ?? b.customTypeName
          ..mascotVariant = m['mascotVariant'] ?? b.mascotVariant
          ..colorValue = _premiumColor(m['colorValue'] ?? b.colorValue)
          ..websiteUrl = m['websiteUrl'] ?? b.websiteUrl
          ..about = m['about'] ?? b.about
          ..importantInfo = m['importantInfo'] ?? b.importantInfo
          ..contactEmail = m['contactEmail'] ?? b.contactEmail
          ..phone = m['phone'] ?? b.phone
          ..locationHours = m['locationHours'] ?? b.locationHours
          ..links = m['links'] ?? b.links
          ..fallback = m['fallback'] ?? b.fallback
          ..platform = m['platform'] ?? b.platform
          ..suggestedQuestions =
              List<String>.from(m['suggestedQuestions'] ?? b.suggestedQuestions)
          ..type = BusinessType.values.firstWhere(
            (t) => t.name == m['type'],
            orElse: () => b.type,
          );
      }
      final savedKb = data['knowledge'] as List?;
      if (savedKb != null && savedKb.isNotEmpty) {
        knowledge
          ..clear()
          ..addAll(
            savedKb.map((item) {
              final m = item as Map<String, dynamic>;
              return KnowledgeEntry(
                id: m['id'],
                businessId: m['businessId'],
                category: m['category'],
                question: m['question'],
                answer: m['answer'],
                keywords: List<String>.from(m['keywords'] ?? []),
                enabled: m['enabled'] ?? true,
                timesUsed: m['timesUsed'] ?? 0,
                altPhrasings: m['altPhrasings'] ?? '',
                buttonLabel: m['buttonLabel'] ?? '',
                buttonUrl: m['buttonUrl'] ?? '',
              );
            }),
          );
      }
      // Leads + widget settings (added later; older saves simply do
      // not have these keys and keep the seed data). A saved empty
      // leads list is respected — the owner deleted them all.
      final savedLeads = data['leads'] as List?;
      if (savedLeads != null) {
        leads
          ..clear()
          ..addAll(
            savedLeads.map((item) {
              final m = item as Map<String, dynamic>;
              return Lead(
                id: m['id'],
                businessId: m['businessId'],
                name: m['name'] ?? '',
                contact: m['contact'] ?? '',
                interest: m['interest'] ?? 'General enquiry',
                note: m['note'] ?? '',
                source: m['source'] ?? 'Website widget',
                status: LeadStatus.values.firstWhere(
                  (s) => s.name == m['status'],
                  orElse: () => LeadStatus.newLead,
                ),
                createdAt:
                    DateTime.tryParse(m['createdAt'] ?? '') ?? DateTime.now(),
              );
            }),
          );
      }
      final savedWidget = data['widget'] as Map<String, dynamic>?;
      if (savedWidget != null) {
        for (final entry in savedWidget.entries) {
          if (!businesses.any((b) => b.id == entry.key)) continue;
          final m = entry.value as Map<String, dynamic>;
          final settings = widgetSettingsFor(entry.key);
          settings
            ..position = WidgetPosition.values.firstWhere(
              (p) => p.name == m['position'],
              orElse: () => settings.position,
            )
            ..launcherLabel = m['launcherLabel'] ?? settings.launcherLabel
            ..welcomeText = m['welcomeText'] ?? settings.welcomeText
            ..accentColorValue =
                m['accentColorValue'] ?? settings.accentColorValue
            ..enabled = m['enabled'] ?? settings.enabled;
        }
      }
      for (final b in businesses) {
        b.greeting = b.greeting
            .replaceAll('My Business', b.name)
            .replaceAll('My Website', b.name);
        final w = widgetSettings[b.id];
        if (w != null) {
          w.welcomeText = w.welcomeText
              .replaceAll('My Business', b.name)
              .replaceAll('My Website', b.name);
        }
      }
      _bumpSeqPastRestoredIds();
      activeBusinessId = data['active'] ?? activeBusinessId;
      if (!businesses.any((b) => b.id == activeBusinessId)) {
        activeBusinessId = businesses.first.id;
      }
      AppColors.primary = Color(activeBusiness.colorValue);
      notifyListeners();
    } catch (_) {
      /* demo seed stays */
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'mera_counter_v1',
        jsonEncode({
          'active': activeBusinessId,
          'businesses': [
            for (final b in businesses)
              {
                'id': b.id,
                'name': b.name,
                'botName': b.botName,
                'tagline': b.tagline,
                'greeting': b.greeting,
                'ownerName': b.ownerName,
                'ownerWhatsapp': b.ownerWhatsapp,
                'customTypeName': b.customTypeName,
                'mascotVariant': b.mascotVariant,
                'colorValue': b.colorValue,
                'type': b.type.name,
                'websiteUrl': b.websiteUrl,
                'about': b.about,
                'importantInfo': b.importantInfo,
                'contactEmail': b.contactEmail,
                'phone': b.phone,
                'locationHours': b.locationHours,
                'links': b.links,
                'fallback': b.fallback,
                'platform': b.platform,
                'suggestedQuestions': b.suggestedQuestions,
              },
          ],
          'knowledge': [
            for (final e in knowledge)
              {
                'id': e.id,
                'businessId': e.businessId,
                'category': e.category,
                'question': e.question,
                'answer': e.answer,
                'keywords': e.keywords,
                'enabled': e.enabled,
                'timesUsed': e.timesUsed,
                'altPhrasings': e.altPhrasings,
                'buttonLabel': e.buttonLabel,
                'buttonUrl': e.buttonUrl,
              },
          ],
          'leads': [
            for (final l in leads)
              {
                'id': l.id,
                'businessId': l.businessId,
                'name': l.name,
                'contact': l.contact,
                'interest': l.interest,
                'note': l.note,
                'source': l.source,
                'status': l.status.name,
                'createdAt': l.createdAt.toIso8601String(),
              },
          ],
          'widget': {
            for (final entry in widgetSettings.entries)
              entry.key: {
                'position': entry.value.position.name,
                'launcherLabel': entry.value.launcherLabel,
                'welcomeText': entry.value.welcomeText,
                'accentColorValue': entry.value.accentColorValue,
                'enabled': entry.value.enabled,
              },
          },
        }),
      );
    } catch (_) {}
  }

  void _persist() => _save();

  /// Saved colours from the old bright theme map to premium tones,
  /// so a returning owner's bot matches the new design.
  static int _premiumColor(int value) => switch (value) {
        0xFFF59E0B => 0xFF0B5D4E,
        0xFF178A55 => 0xFF0E6E63,
        0xFFE5483B => 0xFFB45309,
        0xFF0284C7 => 0xFF14532D,
        0xFF7C3AED => 0xFF073F35,
        0xFFDB2777 => 0xFFC98A1B,
        _ => value,
      };

  /// Restored ids (kb-1042, lead-1077, …) must never collide with
  /// ids minted this session, so move the sequence past them.
  void _bumpSeqPastRestoredIds() {
    for (final id in [
      for (final e in knowledge) e.id,
      for (final l in leads) l.id,
      for (final c in conversations) c.id,
    ]) {
      final suffix = int.tryParse(id.split('-').last);
      if (suffix != null && suffix >= _seq) _seq = suffix + 1;
    }
  }

  // ---- Leads (website widget capture) --------------------------------

  static final _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  /// A contact is valid when it is a real-looking email, or a phone
  /// number with 10–15 digits (spaces, dashes and a leading + are
  /// ignored, so 0300-1234567 and +92 300 1234567 both pass).
  static bool isValidContact(String contact) {
    final value = contact.trim();
    if (value.isEmpty) return false;
    if (value.contains('@')) return _emailPattern.hasMatch(value);
    final digits = value.replaceAll(RegExp(r'[\s\-()]'), '');
    return RegExp(r'^\+?\d{10,15}$').hasMatch(digits);
  }

  /// First validation problem for a lead form, or null when valid.
  static String? leadValidationError({
    required String name,
    required String contact,
  }) {
    if (name.trim().length < 2) return 'Please enter the customer name.';
    if (contact.trim().isEmpty) {
      return 'Please enter a phone number or email.';
    }
    if (!isValidContact(contact)) {
      return contact.contains('@')
          ? 'That email does not look complete.'
          : 'Enter a valid phone number, e.g. 0300-1234567.';
    }
    return null;
  }

  /// Captures a lead. Returns null (and changes nothing) when the
  /// name/contact fail [leadValidationError].
  Lead? addLead({
    required String businessId,
    required String name,
    required String contact,
    String interest = '',
    String note = '',
    String source = 'Website widget',
  }) {
    if (leadValidationError(name: name, contact: contact) != null) {
      return null;
    }
    final lead = Lead(
      id: _nextId('lead'),
      businessId: businessId,
      name: name.trim(),
      contact: contact.trim(),
      interest: interest.trim().isEmpty ? 'General enquiry' : interest.trim(),
      note: note.trim(),
      source: source,
      createdAt: DateTime.now(),
    );
    leads.add(lead);
    _persist();
    notifyListeners();
    return lead;
  }

  void setLeadStatus(String leadId, LeadStatus status) {
    final matches = leads.where((l) => l.id == leadId);
    if (matches.isEmpty || matches.first.status == status) return;
    matches.first.status = status;
    _persist();
    notifyListeners();
  }

  /// Moves a lead one stage forward in the pipeline.
  void advanceLead(String leadId) {
    final matches = leads.where((l) => l.id == leadId);
    if (matches.isEmpty) return;
    final next = matches.first.status.next;
    if (next != null) setLeadStatus(leadId, next);
  }

  void deleteLead(String leadId) {
    leads.removeWhere((l) => l.id == leadId);
    _persist();
    notifyListeners();
  }

  /// Leads for a business, newest first, optionally filtered by a
  /// search query (name / contact / interest / note) and status.
  List<Lead> searchLeads(
    String businessId, {
    String query = '',
    LeadStatus? status,
  }) {
    final q = query.trim().toLowerCase();
    return leadsFor(businessId).where((lead) {
      if (status != null && lead.status != status) return false;
      if (q.isEmpty) return true;
      return lead.name.toLowerCase().contains(q) ||
          lead.contact.toLowerCase().contains(q) ||
          lead.interest.toLowerCase().contains(q) ||
          lead.note.toLowerCase().contains(q);
    }).toList();
  }

  LeadStats leadStatsFor(String businessId) {
    final mine = leadsFor(businessId);
    int count(LeadStatus s) => mine.where((l) => l.status == s).length;
    return LeadStats(
      total: mine.length,
      newCount: count(LeadStatus.newLead),
      contacted: count(LeadStatus.contacted),
      qualified: count(LeadStatus.qualified),
      closed: count(LeadStatus.closed),
    );
  }

  void updateWidgetSettings(String businessId) {
    // Settings object is mutated by the UI; persist + repaint.
    widgetSettingsFor(businessId);
    _persist();
    notifyListeners();
  }

  /// Backup Vault text for the active bot (details + Q&A + widget
  /// look; leads and conversations stay out of backups).
  String exportBackup() => BotBackup.create(
    business: activeBusiness,
    knowledge: knowledgeFor(activeBusinessId),
    settings: widgetSettingsFor(activeBusinessId),
  );

  /// Validates pasted backup text without changing anything.
  BackupPreview inspectBackup(String text) => BotBackup.inspect(text);

  /// Restores a checked backup over the active bot: website
  /// details, all Q&A (fresh ids, so nothing collides) and the
  /// widget look. Leads and conversations are left untouched.
  void restoreBackup(BackupPreview preview) {
    final b = activeBusiness;
    final m = preview.business;
    String str(String key, String fallback) {
      final v = m[key];
      return v is String ? v : fallback;
    }

    b
      ..name = str('name', b.name)
      ..botName = str('botName', b.botName)
      ..customTypeName = str('customTypeName', b.customTypeName)
      ..tagline = str('tagline', b.tagline)
      ..greeting = str('greeting', b.greeting)
      ..ownerName = str('ownerName', b.ownerName)
      ..ownerWhatsapp = str('ownerWhatsapp', b.ownerWhatsapp)
      ..mascotVariant = MascotVariants.normalize(
        str('mascotVariant', b.mascotVariant),
      )
      ..colorValue = m['colorValue'] is int
          ? _premiumColor(m['colorValue'] as int)
          : b.colorValue
      ..websiteUrl = str('websiteUrl', b.websiteUrl)
      ..about = str('about', b.about)
      ..importantInfo = str('importantInfo', b.importantInfo)
      ..contactEmail = str('contactEmail', b.contactEmail)
      ..phone = str('phone', b.phone)
      ..locationHours = str('locationHours', b.locationHours)
      ..links = str('links', b.links)
      ..fallback = str('fallback', b.fallback)
      ..platform = str('platform', b.platform)
      ..suggestedQuestions = m['suggestedQuestions'] is List
          ? [
              for (final v in m['suggestedQuestions'] as List)
                if (v is String && v.trim().isNotEmpty) v.trim(),
            ]
          : b.suggestedQuestions
      ..type = BusinessType.values.firstWhere(
        (t) => t.name == m['type'],
        orElse: () => b.type,
      );

    knowledge.removeWhere((e) => e.businessId == b.id);
    for (final item in preview.knowledge) {
      String kStr(String key) {
        final v = item[key];
        return v is String ? v : '';
      }

      knowledge.add(
        KnowledgeEntry(
          id: _nextId('kb'),
          businessId: b.id,
          category: kStr('category').isEmpty ? 'General' : kStr('category'),
          question: kStr('question'),
          answer: kStr('answer'),
          keywords: item['keywords'] is List
              ? [
                  for (final v in item['keywords'] as List)
                    if (v is String && v.trim().isNotEmpty) v.trim(),
                ]
              : const [],
          enabled: item['enabled'] is bool ? item['enabled'] as bool : true,
          altPhrasings: kStr('altPhrasings'),
          buttonLabel: kStr('buttonLabel'),
          buttonUrl: kStr('buttonUrl'),
        ),
      );
    }

    final w = preview.widget;
    if (w.isNotEmpty) {
      final settings = widgetSettingsFor(b.id);
      settings
        ..position = WidgetPosition.values.firstWhere(
          (p) => p.name == w['position'],
          orElse: () => settings.position,
        )
        ..launcherLabel = w['launcherLabel'] is String
            ? w['launcherLabel'] as String
            : settings.launcherLabel
        ..welcomeText = w['welcomeText'] is String
            ? w['welcomeText'] as String
            : settings.welcomeText
        ..accentColorValue = w['accentColorValue'] is int
            ? w['accentColorValue'] as int
            : settings.accentColorValue
        ..enabled = w['enabled'] is bool
            ? w['enabled'] as bool
            : settings.enabled;
    }
    AppColors.primary = Color(b.colorValue);
    _persist();
    notifyListeners();
  }

  /// Copy-paste embed code for the owner's website. Tailoring happens
  /// here in BotStudio: the current the form customization (business/bot
  /// name, colour, greeting) and every enabled Questions & Answers entry are
  /// encoded into data-config (base64url JSON), so widget.js answers
  /// with the owner's own words. Edit answers in the app, copy the new
  /// snippet, paste it over the old one. widget.js is hosted live at
  /// https://fahad-ai-chatbot.web.app/widget.js (web/widget.js).
  /// Normalizes a WhatsApp number to international digits for wa.me:
  /// 0319-4432153 / +92 319 4432153 / 923194432153 all become
  /// 923194432153. Returns '' when it cannot be a real number.
  static String normalizeWhatsapp(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('0')) digits = '92${digits.substring(1)}';
    if (digits.length < 10 || digits.length > 15) return '';
    return digits;
  }

  String embedSnippetFor(Business business) {
    final s = widgetSettingsFor(business.id);
    String esc(String value) => value
        .replaceAll('&', '&amp;')
        .replaceAll('"', '&quot;')
        .replaceAll('<', '&lt;');
    final config = <String, Object?>{
      'v': 1,
      'business': business.name,
      'bot': business.botName,
      'profile': business.type.name,
      'owner': business.ownerName,
      'whatsapp': normalizeWhatsapp(business.ownerWhatsapp),
      'mascot': business.mascotVariant,
      'customType': business.customTypeName,
      'tagline': business.tagline,
      'greeting': business.greeting,
      'color': s.accentHex,
      'position': s.position.name,
      'label': s.launcherLabel,
      'welcome': s.welcomeText,
      'chips': business.suggestedQuestions.take(4).toList(),
      'websiteUrl': business.websiteUrl,
      'about': business.about,
      'importantInfo': business.importantInfo,
      'email': business.contactEmail,
      'phone': business.phone,
      'locationHours': business.locationHours,
      'links': business.links,
      'fallback': business.fallback,
      'answers': [
        for (final e in knowledgeFor(business.id).where((e) => e.enabled))
          {
            'q': e.question,
            'a': e.answer,
            'k': e.keywords,
            'c': e.category,
            'alt': e.altPhrasings,
            'btn': e.buttonLabel,
            'url': e.buttonUrl,
          },
      ],
    };
    final encoded =
        base64UrlEncode(utf8.encode(jsonEncode(config))).replaceAll('=', '');
    return '<!-- ${business.botName} chat widget for ${business.name} -->\n'
        '<script async src="https://fahad-ai-chatbot.web.app/widget.js"\n'
        '  data-business="${esc(business.name)}"\n'
        '  data-bot="${esc(business.botName)}"\n'
        '  data-profile="${business.type.name}"\n'
        '  data-color="${s.accentHex}"\n'
        '  data-position="${s.position.name}"\n'
        '  data-label="${esc(s.launcherLabel)}"\n'
        '  data-welcome="${esc(s.welcomeText)}"\n'
        '${normalizeWhatsapp(business.ownerWhatsapp).isEmpty ? '' : '  data-whatsapp="${normalizeWhatsapp(business.ownerWhatsapp)}"\n'}'
        '  data-mascot="${business.mascotVariant}"\n'
        '  data-config="$encoded"></script>';
  }

  // ---- Knowledge base CRUD -------------------------------------------

  KnowledgeEntry addKnowledge({
    required String businessId,
    required String category,
    required String question,
    required String answer,
    required List<String> keywords,
  }) {
    final entry = KnowledgeEntry(
      id: _nextId('kb'),
      businessId: businessId,
      category: category.trim(),
      question: question.trim(),
      answer: answer.trim(),
      keywords: keywords
          .map((k) => k.trim().toLowerCase())
          .where((k) => k.isNotEmpty)
          .toList(),
    );
    knowledge.add(entry);
    _persist();
    notifyListeners();
    return entry;
  }

  void updateKnowledge(KnowledgeEntry entry) {
    _persist();
    notifyListeners();
  }

  void deleteKnowledge(String id) {
    knowledge.removeWhere((e) => e.id == id);
    _persist();
    notifyListeners();
  }

  void toggleKnowledge(String id, bool enabled) {
    knowledge.firstWhere((e) => e.id == id).enabled = enabled;
    _persist();
    notifyListeners();
  }

  /// Turns an unanswered customer question into a taught entry and
  /// clears it from the unanswered list.
  KnowledgeEntry teachFromUnanswered({
    required String businessId,
    required String question,
    required String category,
    required String answer,
  }) {
    final entry = addKnowledge(
      businessId: businessId,
      category: category,
      question: question,
      answer: answer,
      keywords: ChatBrain.tokenize(question),
    );
    for (final conversation in conversationsFor(businessId)) {
      for (var i = 0; i < conversation.messages.length; i++) {
        final message = conversation.messages[i];
        if (message.sender == Sender.user &&
            ChatBrain.normalize(message.text) ==
                ChatBrain.normalize(question) &&
            i + 1 < conversation.messages.length &&
            !conversation.messages[i + 1].answered) {
          final bot = conversation.messages[i + 1];
          conversation.messages[i + 1] = ChatMessage(
            sender: Sender.bot,
            text: answer,
            at: bot.at,
            intent: category,
            confidence: 0.99,
            answered: true,
          );
        }
      }
    }
    notifyListeners();
    return entry;
  }

  // ---- Live chat ------------------------------------------------------

  /// Sends one user message into [conversation] and appends the bot
  /// reply. Returns the reply so the UI can show typing/intent state.
  BrainReply sendMessage(Conversation conversation, String text) {
    final business = businesses.firstWhere(
      (b) => b.id == conversation.businessId,
    );
    conversation.messages.add(
      ChatMessage(sender: Sender.user, text: text.trim(), at: DateTime.now()),
    );
    final lastMatched = _lastMatchedEntry(conversation);
    final reply = _brain.respond(
      text,
      business: business,
      knowledge: knowledgeFor(business.id),
      lastMatched: lastMatched,
    );
    reply.matchedEntry?.timesUsed++;
    conversation.messages.add(
      ChatMessage(
        sender: Sender.bot,
        text: reply.text,
        at: DateTime.now(),
        intent: reply.intent,
        confidence: reply.confidence,
        answered: reply.answered,
        quickReplies: reply.quickReplies,
      ),
    );
    notifyListeners();
    return reply;
  }

  KnowledgeEntry? _lastMatchedEntry(Conversation conversation) {
    for (final message in conversation.messages.reversed) {
      if (message.sender == Sender.bot && message.answered) {
        final matches = knowledgeFor(conversation.businessId)
            .where((e) => e.answer == message.text);
        if (matches.isNotEmpty) return matches.first;
      }
    }
    return null;
  }

  Conversation startConversation(String businessId, {bool notify = true}) {
    final business = businesses.firstWhere((b) => b.id == businessId);
    final conversation = Conversation(
      id: _nextId('conv'),
      businessId: businessId,
      customerName: 'Live preview visitor',
      startedAt: DateTime.now(),
      channel: 'Studio preview',
      messages: [
        ChatMessage(
          sender: Sender.bot,
          text: business.greeting,
          at: DateTime.now(),
          intent: 'Greeting',
          confidence: 0.97,
          quickReplies: business.suggestedQuestions.take(3).toList(),
        ),
      ],
    );
    conversations.add(conversation);
    // Silent when called from initState (during build).
    if (notify) notifyListeners();
    return conversation;
  }

  // ---- Analytics ------------------------------------------------------

  Analytics analyticsFor(String businessId) {
    final convs = conversationsFor(businessId);
    var botTurns = 0, answered = 0;
    var confidenceSum = 0.0, confidenceCount = 0;
    final topicCounts = <String, int>{};
    final unanswered = <String>[];
    for (final conversation in convs) {
      for (var i = 0; i < conversation.messages.length; i++) {
        final message = conversation.messages[i];
        if (message.sender != Sender.bot) continue;
        botTurns++;
        if (message.answered) {
          answered++;
          final intent = message.intent;
          if (intent != null &&
              intent != 'Greeting' &&
              intent != 'Thanks' &&
              intent != 'Goodbye') {
            topicCounts[intent] = (topicCounts[intent] ?? 0) + 1;
          }
        } else if (i > 0) {
          final question = conversation.messages[i - 1].text;
          if (!unanswered.contains(question)) unanswered.add(question);
        }
        if (message.confidence != null) {
          confidenceSum += message.confidence!;
          confidenceCount++;
        }
      }
    }
    final topics = topicCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Analytics(
      totalConversations: convs.length,
      totalBotTurns: botTurns,
      answeredPercent: botTurns == 0 ? 100 : answered * 100 / botTurns,
      averageConfidence:
          confidenceCount == 0 ? 0 : confidenceSum / confidenceCount,
      topTopics: topics,
      unansweredQuestions: unanswered,
      knowledgeCount: knowledgeFor(businessId).length,
    );
  }

  // ---- Seed data ------------------------------------------------------

  void _seed() {
    // One generic chatbot for any website — no templates, no
    // categories. The owner fills the guided form and makes it theirs.
    businesses.add(
      Business(
        id: 'mine',
        type: BusinessType.other,
        name: 'My Website',
        tagline: 'Helpful answers for your visitors, day and night.',
        botName: 'Nova',
        colorValue: 0xFF0B5D4E,
        greeting: 'Hello! I am Nova. Ask me anything about this website.',
        suggestedQuestions: const [
          'What do you offer?',
          'How much does it cost?',
          'How can I contact you?',
          'Request a callback',
        ],
      ),
    );

    void kb(String category, String question, String answer,
        List<String> keywords) {
      knowledge.add(KnowledgeEntry(
        id: _nextId('kb'),
        businessId: 'mine',
        category: category,
        question: question,
        answer: answer,
        keywords: keywords,
      ));
    }

    kb(
        'About',
        'What do you offer?',
        'We help our visitors with quality products and services. Tell me what you are looking for and I will point you in the right direction.',
        ['services', 'products', 'about', 'provide']);
    kb(
        'Pricing',
        'How much does it cost?',
        'Prices depend on what you choose. Share your details and we will send you an exact quote with no hidden charges.',
        ['price', 'cost', 'fee', 'fees', 'monthly', 'charges', 'quote']);
    kb(
        'Contact',
        'How can I contact you?',
        'You can message us here, or leave your name and phone number and we will call you back.',
        ['contact', 'phone', 'number', 'email', 'call']);
    kb(
        'Hours',
        'What are your opening hours?',
        'We are available Monday to Saturday, 9 AM to 8 PM.',
        ['hours', 'timings', 'open', 'time', 'when']);
    kb(
        'Location',
        'Where are you located?',
        'You can find our address and directions on the contact page of this website.',
        ['location', 'address', 'where', 'directions']);
    kb(
        'Getting started',
        'How do I get started?',
        'Getting started is easy: tell us what you need, leave your number, and our team will guide you step by step.',
        [
          'start',
          'started',
          'getting',
          'begin',
          'join',
          'apply',
          'book',
          'order'
        ]);
    kb(
        'Support',
        'I need help with my order',
        'Sorry about that. Please share your name and phone number here and our team will help you right away.',
        ['help', 'support', 'problem', 'issue', 'complaint']);
    kb(
        'Offers',
        'Are there any offers or discounts?',
        'We regularly run special offers for our visitors. Leave your number and we will share the latest deal with you.',
        ['offer', 'discount', 'deal', 'sale', 'promotion']);

    _seedConversations();
    _seedLeads();
  }

  void _seedLeads() {}

  void _seedConversations() {}
}

/// Lead pipeline numbers for one business.
class LeadStats {
  const LeadStats({
    required this.total,
    required this.newCount,
    required this.contacted,
    required this.qualified,
    required this.closed,
  });

  final int total;
  final int newCount;
  final int contacted;
  final int qualified;
  final int closed;

  int countFor(LeadStatus status) => switch (status) {
        LeadStatus.newLead => newCount,
        LeadStatus.contacted => contacted,
        LeadStatus.qualified => qualified,
        LeadStatus.closed => closed,
      };

  /// Share of leads that reached Qualified or Closed (0–100).
  double get conversionPercent =>
      total == 0 ? 0 : (qualified + closed) * 100 / total;

  /// Share of leads the owner has replied to (0–100).
  double get respondedPercent =>
      total == 0 ? 0 : (total - newCount) * 100 / total;
}

class Analytics {
  const Analytics({
    required this.totalConversations,
    required this.totalBotTurns,
    required this.answeredPercent,
    required this.averageConfidence,
    required this.topTopics,
    required this.unansweredQuestions,
    required this.knowledgeCount,
  });

  final int totalConversations;
  final int totalBotTurns;
  final double answeredPercent;
  final double averageConfidence;
  final List<MapEntry<String, int>> topTopics;
  final List<String> unansweredQuestions;
  final int knowledgeCount;
}
