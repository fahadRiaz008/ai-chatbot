import 'package:ai_chatbot/brain/chat_brain.dart';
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
      final reply = ask('school', 'What is the monthly fee?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Fees');
      expect(reply.confidence, greaterThan(0.6));
      expect(reply.text, contains('Rs'));
    });

    test('synonyms: "cost" and "join" reach fees/admissions', () {
      expect(ask('school', 'How much does it cost?').intent, 'Fees');
      expect(ask('school', 'I want to join this school').intent, 'Admissions');
    });

    test('matches appointment booking for clinic', () {
      final reply = ask('clinic', 'I want to book an appointment');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Appointments');
    });

    test('matches table reservation for restaurant', () {
      final reply = ask('restaurant', 'Can I reserve a table tonight?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Reservations');
    });

    test('greeting, thanks and human handoff intents', () {
      expect(ask('school', 'Hello').intent, 'Greeting');
      expect(ask('school', 'Thank you so much').intent, 'Thanks');
      expect(
          ask('clinic', 'I want to talk to a human').intent, 'Human handoff');
    });

    test('quick replies are suggested after an answer', () {
      final reply = ask('restaurant', 'What is on the menu?');
      expect(reply.quickReplies, isNotEmpty);
      expect(reply.quickReplies.length, lessThanOrEqualTo(3));
    });
  });

  group('unanswered detection', () {
    test('unknown topic falls back and is marked unanswered', () {
      final reply = ask('school', 'Do you have a swimming pool?');
      expect(reply.answered, isFalse);
      expect(reply.intent, 'Unanswered');
      expect(reply.confidence, lessThan(ChatBrain.answerThreshold));
      expect(reply.quickReplies, isNotEmpty);
    });

    test('gibberish is unanswered, not a random match', () {
      final reply = ask('clinic', 'zxqw vbnm asdf');
      expect(reply.answered, isFalse);
    });

    test('paused knowledge entry is never used', () {
      final fee = store
          .knowledgeFor('school')
          .firstWhere((e) => e.question.contains('monthly fee'));
      store.toggleKnowledge(fee.id, false);
      final reply = ask('school', 'What is the monthly fee?');
      expect(reply.matchedEntry?.id, isNot(fee.id));
    });
  });

  group('context follow-ups', () {
    test('short follow-up stays on the previous topic', () {
      final first = ask('school', 'Tell me about admissions');
      expect(first.intent, 'Admissions');
      final followUp = ask(
        'school',
        'And what documents?',
        lastMatched: first.matchedEntry,
      );
      expect(followUp.answered, isTrue);
      expect(followUp.intent, 'Admissions');
      expect(followUp.text, contains('B-Form'));
    });

    test('"how much is it?" follow-up leans to pricing', () {
      final first = ask('clinic', 'How do I book an appointment?');
      final followUp = ask(
        'clinic',
        'And how much is it?',
        lastMatched: first.matchedEntry,
      );
      expect(followUp.answered, isTrue);
      expect(followUp.intent, 'Fees');
    });
  });

  group('knowledge CRUD + teach flow', () {
    test('add, edit, toggle and delete knowledge', () {
      final before = store.knowledgeFor('school').length;
      final entry = store.addKnowledge(
        businessId: 'school',
        category: 'Facilities',
        question: 'Do you have a swimming pool?',
        answer: 'Yes, our heated pool is open for Grades 3-10.',
        keywords: ['swimming', 'pool'],
      );
      expect(store.knowledgeFor('school').length, before + 1);

      entry.answer = 'Yes, the pool opens every summer term.';
      store.updateKnowledge(entry);
      expect(ask('school', 'swimming pool hai?').text, contains('summer term'));

      store.toggleKnowledge(entry.id, false);
      expect(entry.enabled, isFalse);

      store.deleteKnowledge(entry.id);
      expect(store.knowledgeFor('school').length, before);
    });

    test('teaching an unanswered question clears it from analytics', () {
      final before = store.analyticsFor('school');
      expect(
          before.unansweredQuestions, contains('Do you have a swimming pool?'));

      store.teachFromUnanswered(
        businessId: 'school',
        question: 'Do you have a swimming pool?',
        category: 'Facilities',
        answer: 'Yes, our heated pool is open for Grades 3-10.',
      );

      final after = store.analyticsFor('school');
      expect(after.unansweredQuestions,
          isNot(contains('Do you have a swimming pool?')));
      expect(after.answeredPercent, greaterThan(before.answeredPercent));
      // And the bot can now answer it live.
      final reply = ask('school', 'Do you have a swimming pool?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Facilities');
    });
  });

  group('live chat + analytics', () {
    test('sendMessage records turns and bumps usage', () {
      final conversation = store.startConversation('restaurant');
      final reply = store.sendMessage(conversation, 'Any offers today?');
      expect(reply.answered, isTrue);
      expect(reply.intent, 'Offers');
      expect(conversation.userTurns, 1);
      expect(conversation.messages.last.intent, 'Offers');
      expect(reply.matchedEntry!.timesUsed, greaterThan(29));
    });

    test('analytics computes answered rate and top topics', () {
      final analytics = store.analyticsFor('school');
      expect(analytics.totalConversations, greaterThanOrEqualTo(3));
      expect(analytics.answeredPercent, inInclusiveRange(50, 100));
      expect(analytics.averageConfidence, greaterThan(0.5));
      expect(analytics.topTopics, isNotEmpty);
      expect(analytics.knowledgeCount, store.knowledgeFor('school').length);
    });

    test('each business has its own knowledge and suggestions', () {
      for (final business in store.businesses.where((b) => !b.isMine)) {
        expect(store.knowledgeFor(business.id).length, greaterThanOrEqualTo(8));
        expect(business.suggestedQuestions, isNotEmpty);
        expect(business.greeting, contains(business.botName));
      }
    });
  });

  group('remote AI hook', () {
    test('is off by default (no key baked in)', () {
      expect(AiApiConfig.isConfigured, isFalse);
      expect(AiApiConfig.modeLabel, contains('Local'));
    });
  });
}
