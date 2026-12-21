import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';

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

  String activeBusinessId = 'school';
  int _seq = 1000;
  String _nextId(String prefix) => '$prefix-${_seq++}';

  Business get activeBusiness =>
      businesses.firstWhere((b) => b.id == activeBusinessId);

  List<KnowledgeEntry> knowledgeFor(String businessId) =>
      knowledge.where((e) => e.businessId == businessId).toList();

  List<Conversation> conversationsFor(String businessId) =>
      conversations.where((c) => c.businessId == businessId).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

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
          ..colorValue = _premiumColor(m['colorValue'] ?? b.colorValue)
          ..type = BusinessType.values
              .firstWhere((t) => t.name == m['type'], orElse: () => b.type);
      }
      final savedKb = data['knowledge'] as List?;
      if (savedKb != null && savedKb.isNotEmpty) {
        knowledge
          ..clear()
          ..addAll(savedKb.map((item) {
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
            );
          }));
      }
      activeBusinessId = data['active'] ?? activeBusinessId;
      if (!businesses.any((b) => b.id == activeBusinessId)) {
        activeBusinessId = businesses.first.id;
      }
      AppColors.primary = Color(activeBusiness.colorValue);
      notifyListeners();
    } catch (_) {/* demo seed stays */}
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
                  'colorValue': b.colorValue,
                  'type': b.type.name,
                }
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
                }
            ],
          }));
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
    final business =
        businesses.firstWhere((b) => b.id == conversation.businessId);
    conversation.messages.add(ChatMessage(
      sender: Sender.user,
      text: text.trim(),
      at: DateTime.now(),
    ));
    final lastMatched = _lastMatchedEntry(conversation);
    final reply = _brain.respond(
      text,
      business: business,
      knowledge: knowledgeFor(business.id),
      lastMatched: lastMatched,
    );
    reply.matchedEntry?.timesUsed++;
    conversation.messages.add(ChatMessage(
      sender: Sender.bot,
      text: reply.text,
      at: DateTime.now(),
      intent: reply.intent,
      confidence: reply.confidence,
      answered: reply.answered,
      quickReplies: reply.quickReplies,
    ));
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
    businesses.addAll([
      Business(
        id: 'school',
        type: BusinessType.school,
        name: 'Bright Future School',
        tagline: 'Admissions, fees and campus life — answered instantly.',
        botName: 'Nova',
        colorValue: 0xFF0B5D4E,
        greeting: 'Assalam-o-Alaikum! I am Nova, the Bright Future School '
            'assistant. Ask me about admissions, fees, timings or transport.',
        suggestedQuestions: const [
          'How can I apply for admission?',
          'What is the monthly fee?',
          'What are school timings?',
          'Is transport available?',
        ],
      ),
      Business(
        id: 'clinic',
        type: BusinessType.clinic,
        name: 'CarePoint Clinic',
        tagline: 'Appointments, doctors and services — answered instantly.',
        botName: 'Cura',
        colorValue: 0xFF0E6E63,
        greeting:
            'Assalam o alaikum! I am Cura from CarePoint Clinic. I can help you '
            'book an appointment, check doctor timings or lab services.',
        suggestedQuestions: const [
          'How do I book an appointment?',
          'What are clinic timings?',
          'Do you offer lab tests?',
          'What is the consultation fee?',
        ],
      ),
      Business(
        id: 'restaurant',
        type: BusinessType.restaurant,
        name: 'Zaiqa House Restaurant',
        tagline: 'Menu, reservations and delivery — answered instantly.',
        botName: 'Zaiqa',
        colorValue: 0xFFB45309,
        greeting:
            'Assalam o alaikum! Welcome to Zaiqa House! I am Zaiqa, your host. Ask me '
            'about our menu, table booking or home delivery.',
        suggestedQuestions: const [
          'Can I book a table for tonight?',
          'What is on the menu?',
          'Do you deliver at home?',
          'Any offers today?',
        ],
      ),
      Business(
        id: 'shop',
        type: BusinessType.shop,
        name: 'City Mobile Shop',
        tagline: 'Prices, stock and orders — answered instantly.',
        botName: 'Shop Dost',
        colorValue: 0xFF14532D,
        greeting: 'Assalam o alaikum! I am Shop Dost from City Mobile '
            'Shop. Ask me about prices, stock or home delivery.',
        suggestedQuestions: const [
          'What is the price of Samsung A15?',
          'Is it in stock?',
          'Do you deliver at home?',
          'Any discount today?',
        ],
      ),
    ]);

    void kb(String business, String category, String question, String answer,
        List<String> keywords, int used) {
      knowledge.add(KnowledgeEntry(
        id: _nextId('kb'),
        businessId: business,
        category: category,
        question: question,
        answer: answer,
        keywords: keywords,
        timesUsed: used,
      ));
    }

    // School
    kb(
        'school',
        'Admissions',
        'How can I apply for admission?',
        'Admissions for the new session are open for Play Group to '
            'Grade 10. Visit the school office with the child\'s B-Form, '
            'previous result card and two photographs, or apply online '
            'and we will call you for a short assessment.',
        ['admission', 'admissions', 'apply', 'enroll', 'join', 'new session'],
        42);
    kb(
        'school',
        'Fees',
        'What is the monthly fee?',
        'Monthly tuition ranges from Rs 6,500 (Play Group) to '
            'Rs 14,000 (Grade 10). A 10% sibling discount and merit '
            'scholarships for 85%+ marks are available.',
        ['fee', 'fees', 'monthly', 'tuition', 'charges'],
        58);
    kb(
        'school',
        'Fees',
        'Is there a sibling discount or scholarship?',
        'Yes — siblings get 10% off tuition, and students scoring 85% '
            'or above receive a merit scholarship of up to 50%.',
        ['discount', 'sibling', 'scholarship', 'concession'],
        17);
    kb(
        'school',
        'Timings',
        'What are school timings?',
        'School runs Monday to Friday, 7:45 AM to 2:15 PM '
            '(Friday till 12:30 PM). The office stays open till 4 PM.',
        ['timings', 'time', 'hours', 'open', 'school hours'],
        35);
    kb(
        'school',
        'Transport',
        'Is transport available?',
        'Yes, our buses cover all major routes in the city. Transport '
            'charges start at Rs 3,000/month depending on distance.',
        ['transport', 'bus', 'van', 'pick', 'drop'],
        21);
    kb(
        'school',
        'Academics',
        'Which board and curriculum do you follow?',
        'We follow the BISE board curriculum with concept-based '
            'teaching, weekly tests and a dedicated computer + science '
            'lab from Grade 6 onwards.',
        ['board', 'curriculum', 'syllabus', 'studies', 'subjects'],
        12);
    kb(
        'school',
        'Contact',
        'Where is the school located?',
        'Bright Future School, Main Boulevard, near City Park. '
            'Call us at 0300-1234567 for directions.',
        ['location', 'address', 'located', 'where'],
        9);
    kb(
        'school',
        'Contact',
        'How can I contact the school office?',
        'You can call the office at 0300-1234567 (8 AM–4 PM) or '
            'WhatsApp the same number any time.',
        ['contact', 'phone', 'number', 'call', 'whatsapp'],
        14);
    kb(
        'school',
        'Admissions',
        'What documents are needed for admission?',
        'Please bring: child\'s B-Form copy, father\'s CNIC copy, '
            'previous school result card, leaving certificate and two '
            'passport-size photographs.',
        ['documents', 'papers', 'b-form', 'cnic', 'required'],
        19);

    // Clinic
    kb(
        'clinic',
        'Appointments',
        'How do I book an appointment?',
        'You can book right here: share your name, phone number and '
            'preferred doctor/time, or call 0321-7654321. Walk-ins are '
            'also welcome.',
        ['appointment', 'book', 'booking', 'visit'],
        47);
    kb(
        'clinic',
        'Timings',
        'What are clinic timings?',
        'CarePoint Clinic is open Monday to Saturday, 9 AM to 10 PM. '
            'Sunday: 10 AM to 2 PM for follow-ups only.',
        ['timings', 'time', 'hours', 'open'],
        31);
    kb(
        'clinic',
        'Fees',
        'What is the consultation fee?',
        'General consultation is Rs 1,500. Specialist consultation '
            '(cardiology, dermatology, paediatrics) is Rs 2,500.',
        ['fee', 'fees', 'consultation', 'charges', 'price'],
        39);
    kb(
        'clinic',
        'Doctors',
        'Which doctors are available today?',
        'Today: Dr. Ahmed (General Physician, 9 AM–2 PM), '
            'Dr. Sara (Paediatrics, 4–8 PM) and Dr. Bilal '
            '(Dermatology, 6–10 PM).',
        ['doctor', 'doctors', 'available', 'specialist'],
        26);
    kb(
        'clinic',
        'Services',
        'Do you offer lab tests?',
        'Yes, our in-house lab offers CBC, sugar, cholesterol, '
            'thyroid and 40+ other tests. Reports are ready the same '
            'evening and shared on WhatsApp.',
        ['lab', 'test', 'tests', 'blood', 'report'],
        23);
    kb(
        'clinic',
        'Services',
        'Do you have a pharmacy?',
        'Yes, a 24/7 pharmacy is available inside the clinic with '
            'home delivery within the city for regular patients.',
        ['pharmacy', 'medicine', 'medicines'],
        11);
    kb(
        'clinic',
        'Contact',
        'Where is the clinic located?',
        'CarePoint Clinic, Hospital Road, opposite City Hospital. '
            'Free parking is available at the back entrance.',
        ['location', 'address', 'located', 'where'],
        8);
    kb(
        'clinic',
        'Appointments',
        'Can I reschedule my appointment?',
        'Of course — reply here with your name and new preferred time, '
            'at least 2 hours before your slot, and we will move it.',
        ['reschedule', 'change', 'cancel', 'appointment'],
        13);

    // Restaurant
    kb(
        'restaurant',
        'Reservations',
        'Can I book a table for tonight?',
        'Absolutely! Tell me how many guests and what time, and I will '
            'reserve your table. For groups of 10+, please call '
            '0333-9876543.',
        ['book', 'table', 'reservation', 'reserve', 'booking'],
        44);
    kb(
        'restaurant',
        'Menu',
        'What is on the menu?',
        'Our favourites: Chicken Karahi (Rs 1,850), Mutton Biryani '
            '(Rs 950), BBQ Platter (Rs 2,400) and fresh Naan/Roti. '
            'Full menu is pinned on our page.',
        ['menu', 'food', 'dishes', 'items', 'eat'],
        52);
    kb(
        'restaurant',
        'Delivery',
        'Do you deliver at home?',
        'Yes, home delivery within 8 km in 35–45 minutes. Delivery is '
            'free on orders above Rs 1,500.',
        ['delivery', 'deliver', 'home', 'order'],
        38);
    kb(
        'restaurant',
        'Offers',
        'Any offers today?',
        'Today: Buy 1 Get 1 Free on all Biryanis (dine-in), and 20% '
            'off the BBQ Platter for family orders.',
        ['offer', 'offers', 'discount', 'deal', 'today'],
        29);
    kb(
        'restaurant',
        'Timings',
        'What are your opening hours?',
        'We are open daily 12 PM to 12 AM. Kitchen last order is '
            '11:30 PM.',
        ['timings', 'time', 'hours', 'open', 'close'],
        18);
    kb(
        'restaurant',
        'Menu',
        'Do you have vegetarian options?',
        'Yes — Daal Mash, Mix Sabzi, Palak Paneer and Vegetable '
            'Biryani are available daily.',
        ['vegetarian', 'veg', 'sabzi', 'daal'],
        10);
    kb(
        'restaurant',
        'Contact',
        'Where are you located?',
        'Zaiqa House, Food Street, Main Bazaar. Valet parking is '
            'available in the evening.',
        ['location', 'address', 'located', 'where'],
        7);
    kb(
        'restaurant',
        'Reservations',
        'Do you host birthday parties?',
        'Yes! Our family hall seats 60 guests with custom menus and '
            'decoration. Share your date and guest count for a quote.',
        ['birthday', 'party', 'hall', 'event', 'booking'],
        15);

    kb(
        'shop',
        'Prices',
        'What is the price of Samsung A15?',
        'Samsung A15 is Rs 42,999 with one year warranty.',
        ['price', 'samsung', 'a15', 'cost'],
        18);
    kb(
        'shop',
        'Stock',
        'Is it in stock?',
        'Yes, it is in stock. You can visit the shop or order for home delivery.',
        ['stock', 'available'],
        12);
    kb(
        'shop',
        'Delivery',
        'Do you deliver at home?',
        'Yes, same-day delivery in the city. Delivery charges are Rs 300.',
        ['deliver', 'delivery', 'home'],
        9);
    kb(
        'shop',
        'Offers',
        'Any discount today?',
        'Today there is Rs 1,000 off on selected phones. Visit the shop for details.',
        ['discount', 'offer', 'sale'],
        7);
    kb(
        'shop',
        'Timings',
        'What are shop timings?',
        'Shop is open 10 AM to 10 PM, Monday to Saturday.',
        ['timing', 'open', 'hours'],
        10);
    kb(
        'shop',
        'Warranty',
        'Is there warranty?',
        'Yes, one year official warranty on new phones.',
        ['warranty', 'guarantee'],
        8);
    kb(
        'shop',
        'Payment',
        'Can I pay in installments?',
        'Yes, easy installments are available on selected phones. Visit the shop with your CNIC.',
        ['installment', 'qist', 'pay'],
        6);
    kb(
        'shop',
        'Repair',
        'Do you repair phones?',
        'Yes, screen and battery repair is available. Most repairs are done the same day.',
        ['repair', 'screen', 'battery'],
        5);
    _seedConversations();
  }

  void _seedConversations() {
    final now = DateTime.now();
    void conv(String businessId, String name, int hoursAgo, String channel,
        List<(String, String, String, double, bool)> turns) {
      final started = now.subtract(Duration(hours: hoursAgo));
      final messages = <ChatMessage>[];
      var minute = 0;
      for (final (user, bot, intent, confidence, answered) in turns) {
        messages.add(ChatMessage(
          sender: Sender.user,
          text: user,
          at: started.add(Duration(minutes: minute++)),
        ));
        messages.add(ChatMessage(
          sender: Sender.bot,
          text: bot,
          at: started.add(Duration(minutes: minute++)),
          intent: intent,
          confidence: confidence,
          answered: answered,
        ));
      }
      conversations.add(Conversation(
        id: _nextId('conv'),
        businessId: businessId,
        customerName: name,
        startedAt: started,
        channel: channel,
        messages: messages,
      ));
    }

    conv('school', 'Ayesha Khan', 2, 'Website widget', [
      (
        'Assalam-o-Alaikum, admission open hain?',
        'Admissions for the new session are open for Play Group to Grade 10.',
        'Admissions',
        0.91,
        true
      ),
      (
        'Monthly fee kitni hai?',
        'Monthly tuition ranges from Rs 6,500 to Rs 14,000.',
        'Fees',
        0.88,
        true
      ),
      (
        'Do you have a swimming pool?',
        "I'm sorry, I don't have an answer for that yet.",
        'Unanswered',
        0.12,
        false
      ),
    ]);
    conv('school', 'Muhammad Ali', 5, 'WhatsApp', [
      (
        'School timings please',
        'Monday to Friday, 7:45 AM to 2:15 PM.',
        'Timings',
        0.93,
        true
      ),
      (
        'Bus route for Gulberg?',
        'Our buses cover all major routes in the city.',
        'Transport',
        0.81,
        true
      ),
    ]);
    conv('school', 'Fatima Noor', 26, 'Website widget', [
      (
        'Sibling discount milta hai?',
        'Yes — siblings get 10% off tuition.',
        'Fees',
        0.86,
        true
      ),
      (
        'What documents are needed?',
        'B-Form copy, CNIC copy, result card and two photographs.',
        'Admissions',
        0.84,
        true
      ),
    ]);
    conv('clinic', 'Hassan Raza', 3, 'Website widget', [
      (
        'I want to book an appointment with Dr Sara',
        'Share your name, phone and preferred time and I will book it.',
        'Appointments',
        0.9,
        true
      ),
      (
        'Consultation fee?',
        'Specialist consultation is Rs 2,500.',
        'Fees',
        0.87,
        true
      ),
    ]);
    conv('clinic', 'Maryam Aslam', 9, 'WhatsApp', [
      (
        'Lab test reports kab milti hain?',
        'Reports are ready the same evening and shared on WhatsApp.',
        'Services',
        0.82,
        true
      ),
      (
        'Do you accept Sehat Card?',
        "I'm sorry, I don't have an answer for that yet.",
        'Unanswered',
        0.15,
        false
      ),
    ]);
    conv('restaurant', 'Usman Tariq', 1, 'Website widget', [
      (
        'Table for 6 tonight at 8?',
        'Done — table for 6 reserved for 8 PM tonight.',
        'Reservations',
        0.92,
        true
      ),
      (
        'Any offers?',
        'Buy 1 Get 1 Free on all Biryanis today.',
        'Offers',
        0.89,
        true
      ),
    ]);
    conv('restaurant', 'Zainab Iqbal', 7, 'Instagram DM', [
      (
        'Home delivery available hai?',
        'Yes, within 8 km in 35–45 minutes.',
        'Delivery',
        0.9,
        true
      ),
      (
        'Gluten free options hain?',
        "I'm sorry, I don't have an answer for that yet.",
        'Unanswered',
        0.1,
        false
      ),
    ]);
  }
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
