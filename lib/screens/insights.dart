import 'package:flutter/material.dart';

import '../brain/chat_brain.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'knowledge.dart';
import 'leads.dart';

/// Customers: chat history, captured leads and the website widget
/// studio for the active business.
class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({
    super.key,
    required this.store,
    required this.section,
    required this.onSectionChanged,
  });

  final ChatbotStore store;
  final CustomersSection section;
  final void Function(CustomersSection section) onSectionChanged;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final conversations = store.conversationsFor(business.id);
    final leadStats = store.leadStatsFor(business.id);
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        Text('Customers', style: AppColors.display(size: 28)),
        const SizedBox(height: 3),
        Text(
          switch (section) {
            CustomersSection.chats =>
              'Every chat ${business.botName} has handled for ${business.name}.',
            CustomersSection.leads =>
              'People who left their number for ${business.name} — follow up and close them.',
            CustomersSection.widget =>
              'Put ${business.botName} on your website and capture leads while you sleep.',
          },
          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 16),
        _sectionPicker(leadStats.newCount),
        const SizedBox(height: 18),
        if (section == CustomersSection.leads)
          LeadsSection(
            key: ValueKey('leads-${business.id}'),
            store: store,
          )
        else if (section == CustomersSection.widget)
          WidgetSection(
            key: ValueKey('widget-${business.id}'),
            store: store,
          )
        else ...[
          if (conversations.isEmpty)
            const SectionCard(
              title: 'No customers yet',
              child: EmptyState(
                icon: Icons.forum_rounded,
                title: 'Quiet so far',
                message: 'Try My Bot and be the first customer.',
              ),
            )
          else
            for (var ci = 0; ci < conversations.length; ci++)
              Builder(builder: (context) {
                final conversation = conversations[ci];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: HoverLift(
                    delay: Duration(milliseconds: (ci % 6) * 70),
                    child: InkWell(
                      onTap: () => _showTranscript(context, conversation),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.stroke),
                          boxShadow: AppColors.softShadow,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 23,
                              backgroundColor: AppColors.emeraldSoft,
                              child: Text(
                                conversation.customerName.characters.first,
                                style: const TextStyle(
                                    color: AppColors.emerald,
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
                                            style: AppColors.heading(size: 15)),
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
                                          color: AppColors.muted,
                                          fontSize: 13)),
                                  const SizedBox(height: 9),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      Pill(
                                          label: conversation.channel,
                                          color: AppColors.amber,
                                          icon: Icons.public_rounded),
                                      Pill(
                                          label:
                                              '${conversation.userTurns} questions',
                                          color: AppColors.emerald,
                                          icon: Icons
                                              .chat_bubble_outline_rounded),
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
                );
              }),
        ],
      ],
    );
  }

  /// Animated segmented picker: Chats / Leads / Website widget,
  /// with a live badge on new leads waiting for a reply.
  Widget _sectionPicker(int newLeads) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.stroke),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          for (final item in CustomersSection.values)
            Expanded(
              child: PressScale(
                scale: 0.96,
                child: InkWell(
                  onTap: () => onSectionChanged(item),
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                    decoration: BoxDecoration(
                      gradient:
                          section == item ? AppColors.accentGradient : null,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: section == item
                          ? [
                              BoxShadow(
                                color:
                                    AppColors.emerald.withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 17,
                          color:
                              section == item ? Colors.white : AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            item == CustomersSection.widget
                                ? 'Widget'
                                : item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: section == item
                                  ? Colors.white
                                  : AppColors.muted,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (item == CustomersSection.leads && newLeads > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.amber,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$newLeads',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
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
                        gradient: message.sender == Sender.bot
                            ? AppColors.accentGradient
                            : null,
                        color:
                            message.sender == Sender.user ? Colors.white : null,
                        borderRadius: BorderRadius.circular(15),
                        border: message.sender == Sender.user
                            ? Border.all(color: AppColors.stroke)
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(message.text,
                              style: TextStyle(
                                color: message.sender == Sender.bot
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
        Text('Reports', style: AppColors.display(size: 28)),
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
              color: AppColors.emerald,
            ),
            StatCard(
              icon: Icons.reply_rounded,
              label: 'Bot replies',
              value: analytics.totalBotTurns.toDouble(),
              format: (v) => v.round().toString(),
              color: AppColors.amber,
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
                    RingGauge(
                        value: analytics.answeredPercent / 100,
                        label: 'Answered'),
                    RingGauge(
                        value: analytics.averageConfidence,
                        label: 'Confidence'),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LiveDot(
                            size: 18,
                            alarm: analytics.unansweredQuestions.isNotEmpty),
                        const SizedBox(height: 8),
                        Text(
                            analytics.unansweredQuestions.isEmpty
                                ? 'All caught up'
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
        ScrollReveal(
          child: SectionCard(
            title: 'Website leads',
            subtitle:
                'Callback requests captured by the widget for ${business.name}',
            trailing: Pill(
              label:
                  '${store.leadStatsFor(business.id).conversionPercent.round()}% conversion',
              color: AppColors.emerald,
              icon: Icons.trending_up_rounded,
            ),
            child: LeadPipeline(stats: store.leadStatsFor(business.id)),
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
                            child: TeachCard(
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
                                                color: AppColors.ink,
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
  late TextEditingController _owner;
  late TextEditingController _whatsapp;
  BusinessType? _type;
  int? _color;
  String? _mascot;
  late TextEditingController _customType;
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
    _owner = TextEditingController(text: business.ownerName);
    _whatsapp = TextEditingController(text: business.ownerWhatsapp);
    _type = business.type;
    _color = business.colorValue;
    _mascot = business.mascotVariant;
    _customType = TextEditingController(text: business.customTypeName);
  }

  @override
  Widget build(BuildContext context) {
    _loadIfNeeded();
    final business = store.activeBusiness;
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        Text('My Shop', style: AppColors.display(size: 28)),
        const SizedBox(height: 3),
        const Text(
          'Apna business likho — naam, rang aur jawab sab tumhara. Jo yahan badlo ge, bot mein wahi dikhega aur save bhi rahega.',
          style: TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 18),
        ScrollReveal(
          child: SectionCard(
            title: 'Make it yours',
            subtitle: 'Ye sab customer ko chat mein dikhta hai',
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
                        selectedColor: AppColors.emerald,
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
                      onChanged: (_) => setState(() {}),
                      decoration:
                          const InputDecoration(labelText: 'Business name'),
                    ),
                    TextField(
                      controller: _botName,
                      onChanged: (_) => setState(() {}),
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
                  onChanged: (_) => setState(() {}),
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Greeting message',
                    helperText: 'First message every customer sees',
                    helperStyle: TextStyle(color: AppColors.faint),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                    controller: _owner,
                    decoration: const InputDecoration(
                        labelText: 'Your name (owner)',
                        helperText:
                            'Home screen par Assalam o alaikum ke sath dikhega')),
                const SizedBox(height: 12),
                TextField(
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'Owner WhatsApp number',
                        hintText: '0319-4432153',
                        helperText:
                            'Website widget leads seedha is WhatsApp par ayengi (Send on WhatsApp)',
                        helperStyle: TextStyle(color: AppColors.faint))),
                const SizedBox(height: 14),
                const Text('Business type',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final t in BusinessType.values)
                    ChoiceChip(
                        avatar: Icon(businessIcon(t),
                            size: 17,
                            color: _type == t ? Colors.white : AppColors.muted),
                        label: Text(t.label),
                        selected: _type == t,
                        selectedColor: Color(_color ?? business.colorValue),
                        labelStyle: TextStyle(
                            color: _type == t ? Colors.white : AppColors.text,
                            fontWeight: FontWeight.w700),
                        onSelected: (_) => setState(() => _type = t)),
                ]),
                if (_type == BusinessType.other) ...[
                  const SizedBox(height: 12),
                  TextField(
                      controller: _customType,
                      decoration: const InputDecoration(
                          labelText: 'Apna type likho',
                          hintText: 'Salon, Academy, Property…')),
                ],
                const SizedBox(height: 16),
                const Text('Mascot chuno',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 4),
                const Text('Jo pasand aye wahi website bubble par ayega',
                    style: TextStyle(color: AppColors.muted, fontSize: 13)),
                const SizedBox(height: 10),
                Wrap(spacing: 12, runSpacing: 12, children: [
                  for (final v in MascotVariants.all)
                    InkWell(
                      onTap: () => setState(() => _mascot = v.id),
                      borderRadius: BorderRadius.circular(20),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _mascot == v.id
                              ? AppColors.emeraldSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _mascot == v.id
                                ? AppColors.emerald
                                : AppColors.stroke,
                            width: _mascot == v.id ? 2 : 1,
                          ),
                        ),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          MascotVariantMark(
                              variantId: v.id,
                              size: 58,
                              still: _mascot != v.id),
                          const SizedBox(height: 7),
                          Text(v.label,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                ]),
                const SizedBox(height: 14),
                const Text('Bot colour',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final c in const [
                    0xFF0B5D4E,
                    0xFF073F35,
                    0xFFC98A1B,
                    0xFFB45309,
                    0xFF0E6E63,
                    0xFF14532D,
                    0xFF4A5A55,
                    0xFF14201C
                  ])
                    InkWell(
                        onTap: () => setState(() => _color = c),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                                color: Color(c),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: _color == c
                                        ? AppColors.ink
                                        : Colors.white,
                                    width: _color == c ? 3.5 : 2),
                                boxShadow: [
                                  BoxShadow(
                                      color: Color(c).withValues(alpha: 0.4),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4))
                                ]),
                            child: _color == c
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white)
                                : null)),
                ]),
                const SizedBox(height: 16),
                Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      CircleAvatar(
                          radius: 24,
                          backgroundColor: Color(_color ?? business.colorValue),
                          child: Icon(businessIcon(_type ?? business.type),
                              color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(
                                _name.text.isEmpty ? business.name : _name.text,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16)),
                            Text(
                                '${_botName.text.isEmpty ? business.botName : _botName.text} · Online, replies instantly',
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 12.5)),
                            const SizedBox(height: 6),
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 9),
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(4),
                                        topRight: Radius.circular(16),
                                        bottomLeft: Radius.circular(16),
                                        bottomRight: Radius.circular(16))),
                                child: Text(
                                    _greeting.text.isEmpty
                                        ? business.greeting
                                        : _greeting.text,
                                    style: const TextStyle(fontSize: 13))),
                          ])),
                    ])),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GradientButton(
                    label: 'Save my shop',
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
                        ..greeting = _greeting.text.trim()
                        ..ownerName = _owner.text.trim().isEmpty
                            ? business.ownerName
                            : _owner.text.trim()
                        ..ownerWhatsapp =
                            ChatbotStore.normalizeWhatsapp(_whatsapp.text)
                                    .isEmpty
                                ? _whatsapp.text.trim()
                                : ChatbotStore.normalizeWhatsapp(_whatsapp.text)
                        ..type = _type ?? business.type
                        ..customTypeName = _customType.text.trim()
                        ..mascotVariant = _mascot ?? business.mascotVariant
                        ..colorValue = _color ?? business.colorValue;
                      store.updateBusiness(business);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Save ho gaya! Try My Bot mein dekh lo.'),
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
            title: 'Bot ka dimagh',
            subtitle: 'How answers are generated',
            trailing: Pill(
              label: AiApiConfig.isConfigured ? 'Remote API' : 'Demo brain',
              color:
                  AiApiConfig.isConfigured ? AppColors.mint : AppColors.emerald,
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
                      color: AppColors.emerald,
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
