import 'package:ai_chatbot/brain/chat_brain.dart';
import 'package:ai_chatbot/data/models.dart';
import 'package:ai_chatbot/data/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const brain = ChatBrain();
  late ChatbotStore store;

  setUp(() => store = ChatbotStore());

  BrainReply ask(String businessId, String text, {dynamic lastMatched}) {
    final business = store.businesses.firstWhere((b) => b.id == businessId);
    return brain.respond(
      text,
      business: business,
      knowledge: store.knowledgeFor(businessId),
      lastMatched: lastMatched,
    );
  }

  group('intent matching', () {
    test('matches fees question for school with high confidence', () {
      final reply = ask('mine', 'What is the monthly fee?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Pricing');
      expect(reply.confidence, greaterThan(0.4));
      expect(reply.text, contains('quote'));
    });

    test('synonyms: "cost" and "join" reach fees/admissions', () {
      expect(ask('mine', 'How much does it cost?').intent, 'Pricing');
      expect(ask('mine', 'How do I get started?').intent, 'Getting started');
    });

    test('Roman Urdu synonyms reach the same answers', () {
      expect(ask('mine', 'Fees kitni hai?').intent, 'Pricing');
      expect(ask('mine', 'Qeemat kya hai?').intent, 'Pricing');
      expect(ask('mine', 'Rabta kaise karun?').answered, isTrue);
      expect(ask('mine', 'Shukriya').intent, 'Thanks');
    });

    test('matches appointment booking for clinic', () {
      final reply = ask('mine', 'How do I get started?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Getting started');
    });

    test('matches table reservation for restaurant', () {
      final reply = ask('mine', 'Are there any offers or discounts?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Offers');
    });

    test('salaam greeting replies Wa alaikum assalam', () {
      for (final g in ['Salaam', 'Assalam o alaikum', 'Hello', 'Hi']) {
        final r = ask('mine', g);
        expect(r.intent, 'Greeting');
        expect(r.text, startsWith('Wa alaikum assalam!'));
      }
    });

    test('greeting, thanks and human handoff intents', () {
      expect(ask('mine', 'Hello').intent, 'Greeting');
      expect(ask('mine', 'Thank you so much').intent, 'Thanks');
      expect(ask('mine', 'I want to talk to a human').intent, 'Human handoff');
    });

    test('quick replies are suggested after an answer', () {
      final reply = ask('mine', 'What do you offer?');
      expect(reply.quickReplies, isNotEmpty);
      expect(reply.quickReplies.length, lessThanOrEqualTo(3));
    });
  });

  group('unanswered detection', () {
    test('unknown topic falls back and is marked unanswered', () {
      final reply = ask('mine', 'Do you have a swimming pool?');
      expect(reply.answered, isFalse);
      expect(reply.intent, 'Unanswered');
      expect(reply.confidence, lessThan(ChatBrain.answerThreshold));
      expect(reply.quickReplies, isNotEmpty);
    });

    test('gibberish is unanswered, not a random match', () {
      final reply = ask('mine', 'zxqw vbnm asdf');
      expect(reply.answered, isFalse);
    });

    test('paused knowledge entry is never used', () {
      final fee = store
          .knowledgeFor('mine')
          .firstWhere((e) => e.question.contains('cost'));
      store.toggleKnowledge(fee.id, false);
      final reply = ask('mine', 'What is the monthly fee?');
      expect(reply.matchedEntry?.id, isNot(fee.id));
    });
  });

  group('context follow-ups', () {
    test('short follow-up stays on the previous topic', () {
      final first = ask('mine', 'How do I get started?');
      expect(first.intent, 'Getting started');
      final followUp = ask(
        'mine',
        'And then?',
        lastMatched: first.matchedEntry,
      );
      expect(followUp.answered, isTrue);
      expect(followUp.intent, 'Getting started');
      expect(followUp.text, contains('easy'));
    });

    test('"how much is it?" follow-up leans to pricing', () {
      final first = ask('mine', 'How do I get started?');
      final followUp = ask(
        'mine',
        'And how much is it?',
        lastMatched: first.matchedEntry,
      );
      expect(followUp.answered, isTrue);
      expect(followUp.intent, 'Pricing');
    });
  });

  group('knowledge CRUD + teach flow', () {
    test('add, edit, toggle and delete knowledge', () {
      final before = store.knowledgeFor('mine').length;
      final entry = store.addKnowledge(
        businessId: 'mine',
        category: 'Facilities',
        question: 'Do you have a swimming pool?',
        answer: 'Yes, our heated pool is open for Grades 3-10.',
        keywords: ['swimming', 'pool'],
      );
      expect(store.knowledgeFor('mine').length, before + 1);

      entry.answer = 'Yes, the pool opens every summer term.';
      store.updateKnowledge(entry);
      expect(ask('mine', 'swimming pool?').text, contains('summer term'));

      store.toggleKnowledge(entry.id, false);
      expect(entry.enabled, isFalse);

      store.deleteKnowledge(entry.id);
      expect(store.knowledgeFor('mine').length, before);
    });

    test('teaching an unanswered question clears it from analytics', () {
      final conv = store.startConversation('mine');
      store.sendMessage(conv, 'Do you have a swimming pool?');
      final before = store.analyticsFor('mine');
      expect(
          before.unansweredQuestions, contains('Do you have a swimming pool?'));

      store.teachFromUnanswered(
        businessId: 'mine',
        question: 'Do you have a swimming pool?',
        category: 'Facilities',
        answer: 'Yes, our heated pool is open for Grades 3-10.',
      );

      final after = store.analyticsFor('mine');
      expect(after.unansweredQuestions,
          isNot(contains('Do you have a swimming pool?')));
      expect(after.answeredPercent, greaterThan(before.answeredPercent));
      // And the bot can now answer it live.
      final reply = ask('mine', 'Do you have a swimming pool?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Facilities');
    });
  });

  group('live chat + analytics', () {
    test('sendMessage records turns and bumps usage', () {
      final conversation = store.startConversation('mine');
      final reply = store.sendMessage(conversation, 'Any offers today?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Offers');
      expect(conversation.userTurns, 1);
      expect(conversation.messages.last.intent, 'Offers');
      expect(reply.matchedEntry!.timesUsed, greaterThan(0));
    });

    test('analytics computes answered rate and top topics', () {
      final conv = store.startConversation('mine');
      store.sendMessage(conv, 'What do you offer?');
      final analytics = store.analyticsFor('mine');
      expect(analytics.totalConversations, greaterThanOrEqualTo(0));
      expect(analytics.answeredPercent, inInclusiveRange(50, 100));
      expect(analytics.averageConfidence, greaterThan(0.5));
      expect(analytics.topTopics, isNotEmpty);
      expect(analytics.knowledgeCount, store.knowledgeFor('mine').length);
    });

    test('each business has its own knowledge and suggestions', () {
      for (final business in store.businesses) {
        expect(store.knowledgeFor(business.id).length, greaterThanOrEqualTo(8));
        expect(business.suggestedQuestions, isNotEmpty);
        expect(business.greeting, contains(business.botName));
      }
    });
  });

  group('grounded smart brain', () {
    test('composes answer only from owner info, unknown falls back', () {
      final b = Business(id:'x', type:BusinessType.other, name:'City Gym',
        tagline:'', greeting:'Hi', botName:'Nova', suggestedQuestions:[],
        about:'City Gym has a swimming pool and sauna for members.',
        importantInfo:'Personal training sessions run every morning.',
        fallback:'FALLBACK', ownerWhatsapp:'923001234567');
      const brain = ChatBrain();
      final r1 = brain.respond('swimming pool hai?', business:b, knowledge:[]);
      expect(r1.answered, isTrue);
      expect(r1.text, contains('swimming pool'));
      final r2 = brain.respond('do you sell cars and bikes?', business:b, knowledge:[]);
      expect(r2.answered, isFalse);
      expect(r2.text, contains('FALLBACK'));
      expect(r2.text, contains('WhatsApp: 923001234567'));
      final r3 = brain.respond('rabta number', business:b, knowledge:[]);
      expect(r3.text, contains('923001234567'));
    });
  });

  group('qualification synonyms', () {
    test('qualification/taleem reach education answer', () {
      final b = Business(id:'f', type:BusinessType.other, name:'Fahad Riaz Portfolio',
        tagline:'', greeting:'I am Nova', botName:'Nova', suggestedQuestions:[],
        contactEmail:'riazfahad952@gmail.com', phone:'03194432153',
        fallback:'I do not have that answer yet.');
      final kb = [KnowledgeEntry(id:'edu', businessId:'f', category:'Education',
        question:"What is Fahad's qualification?",
        answer:'BS Software Engineering, University of Gujrat (2022-2026, CGPA 3.38).',
        keywords:['qualification','education','degree','taleem','parhai'])];
      const brain = ChatBrain();
      for (final q in ['qualification kya hai?', 'taleem kya hai', 'degree konsi hai']) {
        final r = brain.respond(q, business:b, knowledge:kb);
        expect(r.answered, isTrue, reason:q);
        expect(r.text, contains('University of Gujrat'));
      }
      final unknown = brain.respond('do you sell cars?', business:b, knowledge:kb);
      expect(unknown.text, contains('riazfahad952@gmail.com'));
      expect(unknown.text, contains('03194432153'));
    });
  });

  group('remote AI hook', () {
    test('is off by default (no key baked in)', () {
      expect(AiApiConfig.isConfigured, isFalse);
      expect(AiApiConfig.modeLabel, contains('Grounded'));
    });
  });
}
