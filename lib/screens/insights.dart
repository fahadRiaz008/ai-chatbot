import 'package:flutter/material.dart';

import '../brain/chat_brain.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'knowledge.dart';

/// Conversation history for the active business.
class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key, required this.store});

  final ChatbotStore store;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final conversations = store.conversationsFor(business.id);
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        const Text('Conversations',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(
          'Every chat ${business.botName} has handled for ${business.name}.',
          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 18),
        if (conversations.isEmpty)
          const SectionCard(
            title: 'No conversations yet',
            child: EmptyState(
              icon: Icons.forum_rounded,
              title: 'Quiet so far',
              message: 'Open Live Chat and be the first customer.',
            ),
          )
        else
          for (final conversation in conversations)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HoverLift(
                child: InkWell(
                  onTap: () => _showTranscript(context, conversation),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.stroke),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 23,
                          backgroundColor: AppColors.cardSoft,
                          child: Text(
                            conversation.customerName.characters.first,
                            style: const TextStyle(
                                color: AppColors.cyan,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(conversation.customerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15)),
                                  ),
                                  Text(timeLabel(conversation.startedAt),
                                      style: const TextStyle(
                                          color: AppColors.faint,
                                          fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(conversation.preview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 13)),
                              const SizedBox(height: 9),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Pill(
                                      label: conversation.channel,
                                      color: AppColors.violetSoft,
                                      icon: Icons.public_rounded),
                                  Pill(
                                      label:
                                          '${conversation.userTurns} questions',
                                      color: AppColors.cyan,
                                      icon: Icons.chat_bubble_outline_rounded),
                                  Pill(
                                    label: conversation.answeredTurns ==
                                            conversation.botTurns
                                        ? 'Fully answered'
                                        : '${conversation.botTurns - conversation.answeredTurns} unanswered',
                                    color: conversation.answeredTurns ==
                                            conversation.botTurns
                                        ? AppColors.mint
                                        : AppColors.rose,
                                    icon: conversation.answeredTurns ==
                                            conversation.botTurns
                                        ? Icons.check_circle_rounded
                                        : Icons.help_outline_rounded,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  void _showTranscript(BuildContext context, Conversation conversation) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(conversation.customerName),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${conversation.channel} · ${timeLabel(conversation.startedAt)}',
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                for (final message in conversation.messages)
                  Align(
                    alignment: message.sender == Sender.bot
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 400),
                      decoration: BoxDecoration(
                        gradient: message.sender == Sender.user
                            ? AppColors.accentGradient
                            : null,
                        color: message.sender == Sender.bot
                            ? AppColors.cardSoft
                            : null,
                        borderRadius: BorderRadius.circular(15),
                        border: message.sender == Sender.bot
                            ? Border.all(color: AppColors.stroke)
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(message.text,
                              style: TextStyle(
                                color: message.sender == Sender.user
                                    ? Colors.white
                                    : AppColors.text,
                                fontSize: 13.5,
                                height: 1.4,
                              )),
                          if (message.sender == Sender.bot &&
                              message.intent != null) ...[
                            const SizedBox(height: 6),
                            Pill(
                              label:
                                  '${message.intent} · ${((message.confidence ?? 0) * 100).round()}%',
                              color: message.answered
                                  ? categoryColor(message.intent!)
                                  : AppColors.rose,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

/// Analytics: answered rate, confidence, top topics, teach-the-bot list.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.store});

  final ChatbotStore store;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final analytics = store.analyticsFor(business.id);
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        const Text('Analytics',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(
          'How well ${business.botName} is serving ${business.name} customers.',
          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth >= 560 ? 4 : 2;
          final itemWidth =
              (constraints.maxWidth - (columns - 1) * 12) / columns;
          final cards = [
            StatCard(
              icon: Icons.forum_rounded,
              label: 'Conversations',
              value: analytics.totalConversations.toDouble(),
              format: (v) => v.round().toString(),
              color: AppColors.cyan,
            ),
            StatCard(
              icon: Icons.reply_rounded,
              label: 'Bot replies',
              value: analytics.totalBotTurns.toDouble(),
              format: (v) => v.round().toString(),
              color: AppColors.violetSoft,
            ),
            StatCard(
              icon: Icons.check_circle_rounded,
              label: 'Answered rate',
              value: analytics.answeredPercent,
              format: (v) => '${v.round()}%',
              color: AppColors.mint,
            ),
            StatCard(
              icon: Icons.speed_rounded,
              label: 'Avg. confidence',
              value: analytics.averageConfidence * 100,
              format: (v) => '${v.round()}%',
              color: AppColors.amber,
            ),
          ];
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final card in cards) SizedBox(width: itemWidth, child: card),
            ],
          );
        }),
        const SizedBox(height: 20),
        ScrollReveal(
          child: SectionCard(
            title: 'Answer quality',
            subtitle: 'Share of customer questions answered without a human',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AnimatedCount(
                      value: analytics.answeredPercent,
                      format: (v) => '${v.round()}%',
                      style: const TextStyle(
                          fontSize: 34, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        analytics.answeredPercent >= 85
                            ? 'Excellent — the bot handles almost everything.'
                            : analytics.answeredPercent >= 65
                                ? 'Good — teach the waiting questions below to push higher.'
                                : 'Needs teaching — add knowledge for the questions below.',
                        style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.5,
                            height: 1.4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 18,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    NeedleGauge(
                        value: analytics.answeredPercent / 100,
                        label: 'Answered'),
                    NeedleGauge(
                        value: analytics.averageConfidence,
                        label: 'Confidence'),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SignalLamp(
                            size: 20,
                            alarm: analytics.unansweredQuestions.isNotEmpty),
                        const SizedBox(height: 8),
                        Text(
                            analytics.unansweredQuestions.isEmpty
                                ? 'All lines clear'
                                : '${analytics.unansweredQuestions.length} waiting',
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 11.5)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AnimatedGradientBar(
                    value: analytics.answeredPercent / 100, height: 14),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, constraints) {
          final sideBySide = constraints.maxWidth >= 820;
          final topics = ScrollReveal(
            child: SectionCard(
              title: 'Top topics',
              subtitle: 'Most-asked intents',
              child: analytics.topTopics.isEmpty
                  ? const EmptyState(
                      icon: Icons.insights_rounded,
                      title: 'No topics yet',
                      message: 'Topics appear after customers chat.',
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < analytics.topTopics.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 13),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor:
                                      categoryColor(analytics.topTopics[i].key)
                                          .withValues(alpha: 0.18),
                                  child: Text('${i + 1}',
                                      style: TextStyle(
                                          color: categoryColor(
                                              analytics.topTopics[i].key),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12)),
                                ),
                                const SizedBox(width: 11),
                                SizedBox(
                                  width: 104,
                                  child: Text(analytics.topTopics[i].key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5)),
                                ),
                                Expanded(
                                  child: AnimatedGradientBar(
                                    value: analytics.topTopics[i].value /
                                        analytics.topTopics.first.value,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text('${analytics.topTopics[i].value}',
                                    style: const TextStyle(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          );
          final teach = ScrollReveal(
            child: SectionCard(
              title: 'Teach the bot',
              subtitle: 'Unanswered questions become knowledge in one tap',
              trailing: analytics.unansweredQuestions.isEmpty
                  ? null
                  : Pill(
                      label: '${analytics.unansweredQuestions.length}',
                      color: AppColors.rose,
                      icon: Icons.help_outline_rounded,
                    ),
              child: analytics.unansweredQuestions.isEmpty
                  ? const EmptyState(
                      icon: Icons.celebration_rounded,
                      title: 'Nothing waiting',
                      message:
                          'The bot answered every question. New gaps will land here.',
                    )
                  : Column(
                      children: [
                        for (final question in analytics.unansweredQuestions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 11),
                            child: PunchedTicket(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.help_outline_rounded,
                                          color: AppColors.amber, size: 19),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(question,
                                            style: const TextStyle(
                                                color: AppColors.bakelite,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 11),
                                  GradientButton(
                                    label: 'Teach answer',
                                    icon: Icons.school_rounded,
                                    onPressed: () => showKnowledgeDialog(
                                      context,
                                      store: store,
                                      teachQuestion: question,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          );
          if (!sideBySide) {
            return Column(
                children: [topics, const SizedBox(height: 20), teach]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: topics),
              const SizedBox(width: 20),
              Expanded(child: teach),
            ],
          );
        }),
      ],
    );
  }
}

/// Business profile + AI engine settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});

  final ChatbotStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _name;
  late TextEditingController _botName;
  late TextEditingController _tagline;
  late TextEditingController _greeting;
  String? _loadedBusinessId;

  ChatbotStore get store => widget.store;

  void _loadIfNeeded() {
    final business = store.activeBusiness;
    if (_loadedBusinessId == business.id) return;
    _loadedBusinessId = business.id;
    _name = TextEditingController(text: business.name);
    _botName = TextEditingController(text: business.botName);
    _tagline = TextEditingController(text: business.tagline);
    _greeting = TextEditingController(text: business.greeting);
  }

  @override
  Widget build(BuildContext context) {
    _loadIfNeeded();
    final business = store.activeBusiness;
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        const Text('Bot Settings',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        const Text(
          'Business profile, greeting and the AI engine behind the bot.',
          style: TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 18),
        ScrollReveal(
          child: SectionCard(
            title: 'Business profile',
            subtitle: 'Shown to customers in the chat widget',
            child: Column(
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final b in store.businesses)
                      ChoiceChip(
                        avatar: Icon(businessIcon(b.type),
                            size: 17,
                            color: b.id == business.id
                                ? Colors.white
                                : AppColors.muted),
                        label: Text(b.type.label),
                        selected: b.id == business.id,
                        selectedColor: AppColors.violet,
                        labelStyle: TextStyle(
                          color: b.id == business.id
                              ? Colors.white
                              : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => store.selectBusiness(b.id),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                LayoutBuilder(builder: (context, constraints) {
                  final sideBySide = constraints.maxWidth >= 640;
                  final fields = [
                    TextField(
                      controller: _name,
                      decoration:
                          const InputDecoration(labelText: 'Business name'),
                    ),
                    TextField(
                      controller: _botName,
                      decoration: const InputDecoration(labelText: 'Bot name'),
                    ),
                  ];
                  if (!sideBySide) {
                    return Column(children: [
                      fields[0],
                      const SizedBox(height: 12),
                      fields[1],
                    ]);
                  }
                  return Row(children: [
                    Expanded(child: fields[0]),
                    const SizedBox(width: 14),
                    Expanded(child: fields[1]),
                  ]);
                }),
                const SizedBox(height: 12),
                TextField(
                  controller: _tagline,
                  decoration: const InputDecoration(labelText: 'Tagline'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _greeting,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Greeting message',
                    helperText: 'First message every customer sees',
                    helperStyle: TextStyle(color: AppColors.faint),
                  ),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GradientButton(
                    label: 'Save profile',
                    icon: Icons.save_rounded,
                    onPressed: () {
                      business
                        ..name = _name.text.trim().isEmpty
                            ? business.name
                            : _name.text.trim()
                        ..botName = _botName.text.trim().isEmpty
                            ? business.botName
                            : _botName.text.trim()
                        ..tagline = _tagline.text.trim()
                        ..greeting = _greeting.text.trim();
                      store.updateBusiness(business);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Bot profile saved. '
                              'Open Live Chat to see it.'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        ScrollReveal(
          child: SectionCard(
            title: 'AI engine',
            subtitle: 'How answers are generated',
            trailing: Pill(
              label: AiApiConfig.isConfigured ? 'Remote API' : 'Demo brain',
              color: AiApiConfig.isConfigured ? AppColors.mint : AppColors.cyan,
              icon: Icons.memory_rounded,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Right now the bot runs a smart local brain: intent '
                  'detection, keyword + synonym scoring over your '
                  'knowledge base, conversation-context follow-ups and '
                  'confidence scores. No paid API, no secrets, works '
                  'fully offline in demo mode.',
                  style: TextStyle(
                      color: AppColors.muted, fontSize: 13.5, height: 1.55),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.bgDeep,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: const SelectableText(
                    'Optional real-AI hook (off by default):\n'
                    'flutter run -d chrome \\\n'
                    '  --dart-define=AI_API_KEY=your-key \\\n'
                    '  --dart-define=AI_API_ENDPOINT=https://… \\\n'
                    '  --dart-define=AI_MODEL=your-model',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      height: 1.6,
                      color: AppColors.cyan,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Data layer: demo seed data in-app today; '
                  'supabase/schema.sql in the repo creates chatbot_* '
                  'tables with row-level security, ready to connect.',
                  style: TextStyle(
                      color: AppColors.muted, fontSize: 13.5, height: 1.55),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
