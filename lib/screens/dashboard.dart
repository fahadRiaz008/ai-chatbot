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
            subtitle:
                'One studio, three ready-made bots. Pick one and test it live.',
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
                child: const Text('Analytics'),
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

  Widget _hero(BuildContext context, Business business) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    return FadeSlideIn(
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.violet.withValues(alpha: 0.45),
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
                  child: SwitchboardBoard(height: isWide ? 230 : 300),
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
                        label: 'Switchboard Exchange',
                        color: Colors.white,
                        icon: Icons.cable_rounded,
                      ),
                      Pill(
                        label: AiApiConfig.modeLabel,
                        color: AppColors.cyan,
                        icon: Icons.memory_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${business.botName} is answering for\n${business.name}',
                    style: TextStyle(
                      fontSize: isWide ? 32 : 25,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      business.tagline,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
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
                        label: 'Test live chat',
                        icon: Icons.chat_bubble_rounded,
                        onPressed: () => onNavigate(1),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => onNavigate(2),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: const Text('Teach the bot'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.5)),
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
                SignalLamp(alarm: !selected, size: 11),
                const SizedBox(width: 8),
                BrassJack(size: 30, live: selected),
                const SizedBox(width: 8),
                if (selected)
                  const Pill(
                      label: 'Line live',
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
              '${business.type.label} · Bot "${business.botName}" · '
              '$count knowledge entries',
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
