import 'dart:convert';

import 'package:ai_chatbot/data/models.dart';
import 'package:ai_chatbot/data/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ChatbotStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = ChatbotStore();
    // Let the async restore settle before each test mutates state.
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });

  group('lead validation', () {
    test('accepts Pakistani and international phone formats', () {
      expect(ChatbotStore.isValidContact('0300-1234567'), isTrue);
      expect(ChatbotStore.isValidContact('03001234567'), isTrue);
      expect(ChatbotStore.isValidContact('+92 300 1234567'), isTrue);
      expect(ChatbotStore.isValidContact('(0300) 1234567'), isTrue);
    });

    test('accepts a real-looking email, rejects broken ones', () {
      expect(ChatbotStore.isValidContact('ayesha.khan@example.com'), isTrue);
      expect(ChatbotStore.isValidContact('ayesha@example'), isFalse);
      expect(ChatbotStore.isValidContact('ayesha@.com'), isFalse);
      expect(ChatbotStore.isValidContact('@example.com'), isFalse);
    });

    test('rejects short numbers, letters and empty contact', () {
      expect(ChatbotStore.isValidContact('12345'), isFalse);
      expect(ChatbotStore.isValidContact('call me maybe'), isFalse);
      expect(ChatbotStore.isValidContact(''), isFalse);
      expect(ChatbotStore.isValidContact('   '), isFalse);
    });

    test('validation error names the first problem', () {
      expect(
        ChatbotStore.leadValidationError(name: 'A', contact: '0300-1234567'),
        contains('name'),
      );
      expect(
        ChatbotStore.leadValidationError(name: 'Ayesha', contact: ''),
        contains('phone number or email'),
      );
      expect(
        ChatbotStore.leadValidationError(name: 'Ayesha', contact: '123'),
        contains('valid phone'),
      );
      expect(
        ChatbotStore.leadValidationError(name: 'Ayesha', contact: 'ayesha@bad'),
        contains('email'),
      );
      expect(
        ChatbotStore.leadValidationError(
          name: 'Ayesha Khan',
          contact: '0300-1234567',
        ),
        isNull,
      );
    });
  });

  group('lead capture and pipeline', () {
    test('one generic bot with widget settings, no templates', () {
      expect(store.businesses.length, 1);
      final business = store.activeBusiness;
      final settings = store.widgetSettingsFor(business.id);
      expect(settings.launcherLabel, isNotEmpty);
      expect(settings.welcomeText, contains(business.botName));
    });

    test('addLead stores a valid lead and rejects an invalid one', () {
      final before = store.leadsFor('mine').length;
      final lead = store.addLead(
        businessId: 'mine',
        name: '  Test Visitor  ',
        contact: '0300-9998888',
        interest: 'Admissions',
      );
      expect(lead, isNotNull);
      expect(lead!.name, 'Test Visitor');
      expect(lead.status, LeadStatus.newLead);
      expect(lead.source, 'Website widget');
      expect(store.leadsFor('mine').length, before + 1);
      // Newest lead sorts first.
      expect(store.leadsFor('mine').first.id, lead.id);

      final rejected = store.addLead(
        businessId: 'mine',
        name: 'Bad Contact',
        contact: '123',
      );
      expect(rejected, isNull);
      expect(store.leadsFor('mine').length, before + 1);
    });

    test('blank interest falls back to General enquiry', () {
      final lead = store.addLead(
        businessId: 'mine',
        name: 'Walk In',
        contact: 'walkin@example.com',
      );
      expect(lead!.interest, 'General enquiry');
      expect(lead.isEmail, isTrue);
      expect(lead.initials, 'WI');
    });

    test('advanceLead walks the pipeline and stops at Closed', () {
      final lead = store.addLead(
        businessId: 'mine',
        name: 'Pipeline Tester',
        contact: '0321-0001112',
      )!;
      store.advanceLead(lead.id);
      expect(lead.status, LeadStatus.contacted);
      store.advanceLead(lead.id);
      expect(lead.status, LeadStatus.qualified);
      store.advanceLead(lead.id);
      expect(lead.status, LeadStatus.closed);
      store.advanceLead(lead.id);
      expect(lead.status, LeadStatus.closed);
    });

    test('setLeadStatus and deleteLead update the store', () {
      final lead = store.addLead(
        businessId: 'mine',
        name: 'Delete Tester',
        contact: '0321-5559999',
      )!;
      store.setLeadStatus(lead.id, LeadStatus.qualified);
      expect(lead.status, LeadStatus.qualified);
      final count = store.leadsFor('mine').length;
      store.deleteLead(lead.id);
      expect(store.leadsFor('mine').length, count - 1);
      expect(store.leads.any((l) => l.id == lead.id), isFalse);
    });
  });

  group('lead stats and search', () {
    test('stats and search react to leads', () {
      store.addLead(
          businessId: 'mine',
          name: 'Ayesha Khan',
          contact: '0300-5551234',
          interest: 'Fees',
          note: 'Gulberg');
      final hira = store.addLead(
          businessId: 'mine',
          name: 'Hira Shahid',
          contact: '0321-5551234',
          interest: 'Fees')!;
      store.setLeadStatus(hira.id, LeadStatus.contacted);
      final stats = store.leadStatsFor('mine');
      expect(stats.total, 2);
      expect(stats.newCount, 1);
      expect(store.searchLeads('mine', query: 'ayesha').single.name,
          'Ayesha Khan');
      expect(store.searchLeads('mine', query: 'fees').length, 2);
      expect(store.searchLeads('mine', query: 'gulberg').single.name,
          'Ayesha Khan');
      expect(store.searchLeads('mine', query: 'no such person'), isEmpty);
      final newLeads =
          store.searchLeads('mine', status: LeadStatus.newLead);
      expect(newLeads.single.name, 'Ayesha Khan');
    });
  });

  group('embed snippet', () {
    test('snippet carries business, bot, colour and position', () {
      final school = store.activeBusiness;
      final snippet = store.embedSnippetFor(school);
      expect(snippet, contains('data-business="My Website"'));
      expect(snippet, contains('data-bot="Nova"'));
      expect(snippet, contains('data-profile="other"'));
      expect(snippet, contains('data-color="#0B5D4E"'));
      expect(snippet, contains('data-position="right"'));
      expect(snippet, contains('data-label="Chat with us"'));
      expect(snippet, contains('https://fahad-ai-chatbot.web.app/widget.js'));
      expect(snippet, isNot(contains('YOUR-DOMAIN')));
    });

    test('snippet packs My Shop + My Answers into data-config', () {
      final school = store.activeBusiness;
      final snippet = store.embedSnippetFor(school);
      final match =
          RegExp(r'data-config="([A-Za-z0-9_-]+)"').firstMatch(snippet);
      expect(match, isNotNull);
      var encoded = match!.group(1)!;
      while (encoded.length % 4 != 0) {
        encoded += '=';
      }
      final config = jsonDecode(
        utf8.decode(base64Url.decode(encoded)),
      ) as Map<String, dynamic>;
      expect(config['business'], 'My Website');
      expect(config['bot'], 'Nova');
      expect(config['profile'], 'other');
      final answers = config['answers'] as List;
      expect(answers, isNotEmpty);
      expect(
        answers.any((a) => (a as Map)['a'].toString().contains('quote')),
        isTrue,
      );
    });

    test('owner WhatsApp normalizes and travels in snippet + config', () {
      expect(ChatbotStore.normalizeWhatsapp('0319-4432153'), '923194432153');
      expect(ChatbotStore.normalizeWhatsapp('+92 319 4432153'), '923194432153');
      expect(ChatbotStore.normalizeWhatsapp('923194432153'), '923194432153');
      expect(ChatbotStore.normalizeWhatsapp('123'), '');
      final school = store.businesses.firstWhere((b) => b.id == 'mine')
        ..ownerWhatsapp = '0319-4432153';
      final snippet = store.embedSnippetFor(school);
      expect(snippet, contains('data-whatsapp="923194432153"'));
      final match =
          RegExp(r'data-config="([A-Za-z0-9_-]+)"').firstMatch(snippet);
      var encoded = match!.group(1)!;
      while (encoded.length % 4 != 0) {
        encoded += '=';
      }
      final config = jsonDecode(
        utf8.decode(base64Url.decode(encoded)),
      ) as Map<String, dynamic>;
      expect(config['whatsapp'], '923194432153');
    });

    test('snippet follows settings changes and escapes quotes', () {
      final school = store.activeBusiness;
      final settings = store.widgetSettingsFor('mine')
        ..position = WidgetPosition.left
        ..launcherLabel = 'Say "hello"'
        ..accentColorValue = 0xFFC98A1B;
      store.updateWidgetSettings('mine');
      final snippet = store.embedSnippetFor(school);
      expect(snippet, contains('data-position="left"'));
      expect(snippet, contains('data-label="Say &quot;hello&quot;"'));
      expect(snippet, contains('data-color="#C98A1B"'));
      expect(settings.accentHex, '#C98A1B');
    });
  });

  group('persistence', () {
    test('old saves without leads/widget keys keep the seed data', () async {
      SharedPreferences.setMockInitialValues({
        'mera_counter_v1': jsonEncode({
          'active': 'mine',
          'businesses': [],
          'knowledge': [],
        }),
      });
      final restored = ChatbotStore();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restored.activeBusinessId, 'mine');
      expect(restored.leadsFor('mine').length, 0);
      expect(
        restored.widgetSettingsFor('mine').launcherLabel,
        'Chat with us',
      );
    });

    test('saved leads and widget settings replace the seed', () async {
      SharedPreferences.setMockInitialValues({
        'mera_counter_v1': jsonEncode({
          'active': 'mine',
          'businesses': [],
          'knowledge': [],
          'leads': [
            {
              'id': 'lead-4242',
              'businessId': 'mine',
              'name': 'Saved Person',
              'contact': '0300-4242424',
              'interest': 'Fees',
              'note': 'From last session',
              'source': 'Website widget',
              'status': 'qualified',
              'createdAt': '2026-12-20T10:00:00.000',
            },
          ],
          'widget': {
            'mine': {
              'position': 'left',
              'launcherLabel': 'Ask Nova',
              'welcomeText': 'Welcome back!',
              'accentColorValue': 0xFFC98A1B,
              'enabled': false,
            },
          },
        }),
      });
      final restored = ChatbotStore();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restored.leadsFor('mine').single.name, 'Saved Person');
      expect(restored.leadsFor('mine').single.status, LeadStatus.qualified);
      final settings = restored.widgetSettingsFor('mine');
      expect(settings.position, WidgetPosition.left);
      expect(settings.launcherLabel, 'Ask Nova');
      expect(settings.enabled, isFalse);
      // New ids never collide with restored ones.
      final fresh = restored.addLead(
        businessId: 'mine',
        name: 'Another Person',
        contact: '0300-3434343',
      );
      expect(fresh!.id, isNot('lead-4242'));
    });

    test('a saved empty leads list stays empty', () async {
      SharedPreferences.setMockInitialValues({
        'mera_counter_v1': jsonEncode({
          'active': 'mine',
          'businesses': [],
          'knowledge': [],
          'leads': [],
        }),
      });
      final restored = ChatbotStore();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restored.leads, isEmpty);
      expect(restored.leadStatsFor('mine').total, 0);
      expect(restored.leadStatsFor('mine').conversionPercent, 0);
    });
  });
}
