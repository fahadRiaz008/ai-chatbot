import 'package:flutter/material.dart';

import '../brain/chat_brain.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigate,
  });

  final ChatbotStore store;

  /// 1 = Live Chat, 2 = Knowledge, 4 = Analytics (shell indices).
  final void Function(int index) onNavigate;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final analytics = store.analyticsFor(business.id);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        _hero(context, business),
        const SizedBox(height: 16),
        _bigTiles(context, business, analytics),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900
              ? 4
              : constraints.maxWidth >= 560
                  ? 4
                  : 2;
          final itemWidth =
              (constraints.maxWidth - (columns - 1) * 12) / columns;
          final cards = [
            StatCard(
              icon: Icons.forum_rounded,
              label: 'Conversations',
              value: analytics.totalConversations.toDouble(),
              format: (v) => v.round().toString(),
              color: AppColors.cyan,
              caption: 'across all channels',
            ),
            StatCard(
              icon: Icons.check_circle_rounded,
              label: 'Answered by bot',
              value: analytics.answeredPercent,
              format: (v) => '${v.round()}%',
              color: AppColors.mint,
              caption: 'without human help',
            ),
            StatCard(
              icon: Icons.psychology_rounded,
              label: 'Avg. confidence',
              value: analytics.averageConfidence * 100,
              format: (v) => '${v.round()}%',
              color: AppColors.violetSoft,
              caption: 'intent match score',
            ),
            StatCard(
              icon: Icons.menu_book_rounded,
              label: 'Knowledge entries',
              value: analytics.knowledgeCount.toDouble(),
              format: (v) => v.round().toString(),
              color: AppColors.amber,
              caption: 'facts the bot knows',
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
            title: 'Choose your business',
            subtitle: 'Pick a ready bot, then make it your own in My Shop.',
            child: LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 760 ? 3 : 1;
              final itemWidth =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final b in store.businesses)
                    SizedBox(
                      width: itemWidth,
                      child: _businessCard(context, b),
                    ),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, constraints) {
          final sideBySide = constraints.maxWidth >= 820;
          final topics = ScrollReveal(
            child: SectionCard(
              title: 'Top topics',
              subtitle: 'What customers ask ${business.botName} most',
              trailing: TextButton(
                onPressed: () => onNavigate(4),
                child: const Text('This Week'),
              ),
              child: analytics.topTopics.isEmpty
                  ? const EmptyState(
                      icon: Icons.insights_rounded,
                      title: 'No topics yet',
                      message: 'Chat with the bot and topics will appear here.',
                    )
                  : Column(
                      children: [
                        for (final topic in analytics.topTopics.take(5)) ...[
                          Row(
                            children: [
                              SizedBox(
                                width: 110,
                                child: Text(topic.key,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ),
                              Expanded(
                                child: AnimatedGradientBar(
                                  value: topic.value /
                                      analytics.topTopics.first.value,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text('${topic.value}',
                                  style: const TextStyle(
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
            ),
          );
          final unanswered = ScrollReveal(
            child: SectionCard(
              title: 'Needs teaching',
              subtitle: 'Questions the bot could not answer yet',
              trailing: analytics.unansweredQuestions.isEmpty
                  ? null
                  : Pill(
                      label: '${analytics.unansweredQuestions.length} waiting',
                      color: AppColors.rose,
                      icon: Icons.school_rounded,
                    ),
              child: analytics.unansweredQuestions.isEmpty
                  ? const EmptyState(
                      icon: Icons.celebration_rounded,
                      title: 'All caught up',
                      message: 'Every customer question has an answer.',
                    )
                  : Column(
                      children: [
                        for (final question
                            in analytics.unansweredQuestions.take(4))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () => onNavigate(4),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: AppColors.bgDeep,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.stroke),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.help_outline_rounded,
                                        color: AppColors.amber, size: 19),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(question,
                                          style:
                                              const TextStyle(fontSize: 13.5)),
                                    ),
                                    const Icon(Icons.arrow_forward_rounded,
                                        color: AppColors.faint, size: 17),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          );
          if (!sideBySide) {
            return Column(
                children: [topics, const SizedBox(height: 20), unanswered]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: topics),
              const SizedBox(width: 20),
              Expanded(child: unanswered),
            ],
          );
        }),
      ],
    );
  }

  Widget _bigTiles(BuildContext context, Business business, dynamic analytics) {
    final items = <(IconData, String, String, Color, int)>[
      (
        Icons.chat_bubble_rounded,
        'My Answers',
        '${analytics.knowledgeCount} saved replies',
        AppColors.mango,
        2
      ),
      (
        Icons.play_circle_fill_rounded,
        'Try My Bot',
        'Test your replies',
        AppColors.skyDeep,
        1
      ),
      (
        Icons.people_rounded,
        'Customers',
        '${analytics.totalConversations} chats',
        AppColors.leaf,
        3
      ),
      (
        Icons.calendar_month_rounded,
        'This Week',
        '${analytics.answeredPercent.round()}% answered',
        AppColors.tomato,
        4
      ),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 760 ? 4 : 2;
      final w = (c.maxWidth - (cols - 1) * 12) / cols;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final (icon, label, sub, color, index) in items)
          SizedBox(
              width: w,
              child: ScrollReveal(
                  child: InkWell(
                onTap: () => onNavigate(index),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 118),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                            color: color.withValues(alpha: 0.18),
                            blurRadius: 18,
                            offset: const Offset(0, 8))
                      ]),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(16)),
                            child: Icon(icon, color: color, size: 28)),
                        const SizedBox(height: 10),
                        Text(label,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        Text(sub,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                      ]),
                ),
              ))),
      ]);
    });
  }

  Widget _hero(BuildContext context, Business business) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    return FadeSlideIn(
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.skyDeep.withValues(alpha: 0.18),
              blurRadius: 34,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Opacity(
                  opacity: 0.85,
                  child: CounterScene(height: isWide ? 230 : 300),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isWide ? 28 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const Pill(
                        label: 'Bot Live',
                        color: AppColors.leaf,
                        icon: Icons.circle,
                      ),
                      Pill(
                        label: AiApiConfig.modeLabel,
                        color: AppColors.cyan,
                        icon: Icons.smart_toy_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Assalam o alaikum, ${business.ownerName}!\n${business.name} ka bot live hai',
                    style: TextStyle(
                      fontSize: isWide ? 32 : 25,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      business.tagline,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 14.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      GradientButton(
                        label: 'Try My Bot',
                        icon: Icons.chat_bubble_rounded,
                        onPressed: () => onNavigate(1),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => onNavigate(2),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: const Text('My Answers'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ink,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.stroke),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _businessCard(BuildContext context, Business business) {
    final selected = business.id == store.activeBusinessId;
    final count = store.knowledgeFor(business.id).length;
    return InkWell(
      onTap: () => store.selectBusiness(business.id),
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.cardSoft : AppColors.bgDeep,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.cyan : AppColors.stroke,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.cyan.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: selected ? AppColors.accentGradient : null,
                    color: selected ? null : AppColors.cardSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(businessIcon(business.type),
                      color: Colors.white, size: 22),
                ),
                const Spacer(),
                if (selected)
                  const Pill(
                      label: 'Live',
                      color: AppColors.mint,
                      icon: Icons.bolt_rounded),
              ],
            ),
            const SizedBox(height: 13),
            Text(business.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 15.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(
              '${business.type.label} · Bot "${business.botName}" · $count answers',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}
