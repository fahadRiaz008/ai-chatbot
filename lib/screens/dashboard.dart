import 'dart:async';

import 'package:flutter/material.dart';

import '../brain/chat_brain.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'leads.dart';
import 'setup.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigate,
    required this.onOpenCustomers,
  });

  final ChatbotStore store;

  /// 1 = Live Chat, 2 = Knowledge, 4 = Analytics (shell indices).
  final void Function(int index) onNavigate;

  /// Opens Customers on a specific section (Leads / Website widget).
  final void Function(CustomersSection section) onOpenCustomers;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final analytics = store.analyticsFor(business.id);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        _greeting(context, business),
        const SizedBox(height: 18),
        FadeSlideIn(child: _setupCard(context)),
        const SizedBox(height: 16),
        // Hero first (Fahad, 2026-12-22): "I'm awake" card above stats.
        FadeSlideIn(
          delay: const Duration(milliseconds: 90),
          child: _hero(context, business),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 180),
          child: _statRow(analytics),
        ),
        const SizedBox(height: 16),
        ScrollReveal(child: _widgetLeadsCard(context, business)),
        const SizedBox(height: 20),
        ScrollReveal(child: _LiveActivity(business: business)),
        const SizedBox(height: 22),
        ScrollReveal(child: Text('Quick actions', style: AppColors.heading())),
        const SizedBox(height: 12),
        _bigTiles(context, business, analytics),
        const SizedBox(height: 20),
        ScrollReveal(
          child: SectionCard(
            title: 'Examples / templates (optional)',
            subtitle:
                'Ready-made examples dekh lo — asal bot tumhara apna hai, upar Setup se banao.',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 980
                    ? 3
                    : (constraints.maxWidth >= 560 ? 2 : 1);
                final itemWidth =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final b in store.businesses.where((b) => !b.isMine))
                      SizedBox(
                        width: itemWidth,
                        child: _businessCard(context, b),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >= 820;
            final topics = ScrollReveal(
              child: SectionCard(
                title: 'Top topics',
                subtitle: 'What customers ask ${business.botName} most',
                trailing: TextButton(
                  onPressed: () => onNavigate(4),
                  child: const Text('Reports'),
                ),
                child: analytics.topTopics.isEmpty
                    ? const EmptyState(
                        icon: Icons.insights_rounded,
                        title: 'No topics yet',
                        message:
                            'Chat with the bot and topics will appear here.',
                      )
                    : Column(
                        children: [
                          for (final topic in analytics.topTopics.take(5)) ...[
                            Row(
                              children: [
                                SizedBox(
                                  width: 110,
                                  child: Text(
                                    topic.key,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: AnimatedGradientBar(
                                    value: topic.value /
                                        analytics.topTopics.first.value,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${topic.value}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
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
                        label:
                            '${analytics.unansweredQuestions.length} waiting',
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
                                      const Icon(
                                        Icons.help_outline_rounded,
                                        color: AppColors.amber,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          question,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        color: AppColors.faint,
                                        size: 17,
                                      ),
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
                children: [topics, const SizedBox(height: 20), unanswered],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: topics),
                const SizedBox(width: 20),
                Expanded(child: unanswered),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Entry point to the website widget + lead capture studio
  /// (Customers → Leads / Website widget), with live lead numbers.
  Widget _widgetLeadsCard(BuildContext context, Business business) {
    final stats = store.leadStatsFor(business.id);
    final settings = store.widgetSettingsFor(business.id);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF6E0), Color(0xFFF7F3EA), AppColors.emeraldSoft],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.amberLight.withValues(alpha: 0.65)),
        boxShadow: AppColors.softShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sideBySide = constraints.maxWidth >= 640;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      gradient: AppColors.accentGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.emerald.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.widgets_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Put ${business.botName} on your website',
                      style: AppColors.heading(size: 17),
                    ),
                  ),
                  Pill(
                    label: settings.enabled ? 'Widget live' : 'Widget off',
                    color: settings.enabled ? AppColors.mint : AppColors.slate,
                    icon: Icons.public_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Visitors chat with ${business.botName}, leave their number, and land in your leads — even while you sleep.',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  Pill(
                    label: '${stats.newCount} new leads waiting',
                    color: AppColors.amber,
                    icon: Icons.schedule_rounded,
                  ),
                  Pill(
                    label: '${stats.total} captured',
                    color: AppColors.emerald,
                    icon: Icons.person_add_alt_1_rounded,
                  ),
                  Pill(
                    label: '${stats.conversionPercent.round()}% conversion',
                    color: AppColors.cyan,
                    icon: Icons.trending_up_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  GradientButton(
                    label: 'Set up widget',
                    icon: Icons.widgets_rounded,
                    onPressed: () => onOpenCustomers(CustomersSection.widget),
                  ),
                  PressScale(
                    child: OutlinedButton.icon(
                      onPressed: () => onOpenCustomers(CustomersSection.leads),
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 18,
                      ),
                      label: const Text('View leads'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.emerald,
                        side: const BorderSide(color: AppColors.emerald),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
          if (!sideBySide) return copy;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: copy),
              const SizedBox(width: 18),
              // Mini launcher mock, breathing beside the copy.
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Mascot(size: 104),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Color(settings.accentColorValue),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Color(settings.accentColorValue)
                              .withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.chat_bubble_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 7),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            settings.launcherLabel.trim().isEmpty
                                ? 'Chat with us'
                                : settings.launcherLabel.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        const LiveDot(size: 8),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bigTiles(BuildContext context, Business business, dynamic analytics) {
    final items = <(IconData, String, String, Color, int)>[
      (
        Icons.chat_bubble_rounded,
        'My Answers',
        '${analytics.knowledgeCount} saved replies',
        AppColors.emerald,
        2,
      ),
      (
        Icons.play_circle_fill_rounded,
        'Try My Bot',
        'Test your replies',
        AppColors.amber,
        1,
      ),
      (
        Icons.people_rounded,
        'Customers',
        '${analytics.totalConversations} chats',
        const Color(0xFF0E6E63),
        3,
      ),
      (
        Icons.bar_chart_rounded,
        'Reports',
        '${analytics.answeredPercent.round()}% answered',
        AppColors.rust,
        4,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 760 ? 4 : 2;
        final w = (c.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var ti = 0; ti < items.length; ti++)
              Builder(
                builder: (context) {
                  final (icon, label, sub, color, index) = items[ti];
                  return SizedBox(
                    width: w,
                    child: ScrollReveal(
                      delay: Duration(milliseconds: ti * 80),
                      child: PressScale(
                        scale: 0.97,
                        child: InkWell(
                          onTap: () => onNavigate(index),
                          borderRadius: BorderRadius.circular(22),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 122),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.stroke),
                              boxShadow: AppColors.softShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(icon, color: color, size: 28),
                                ),
                                const SizedBox(height: 10),
                                Text(label, style: AppColors.heading(size: 16)),
                                Text(
                                  sub,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _setupCard(BuildContext context) {
    final mine = store.businesses.firstWhere((b) => b.id == 'mine');
    final answers = store.knowledgeFor('mine').length;
    final done = [
      mine.name != 'My Business',
      mine.ownerWhatsapp.isNotEmpty,
      answers > 0,
    ].where((e) => e).length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12805F), Color(0xFF0B5D4E), Color(0xFF06362D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDeep.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          MascotVariantMark(variantId: mine.mascotVariant, size: 72),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Apna chatbot banao',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ek generic bot — type, naam, mascot, apnay sawal-jawab, phir apni website par lagao. Setup $done/3 tayyar hai.',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13.5,
                      height: 1.45),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SetupScreen(store: store)),
            ),
            icon: const Icon(Icons.rocket_launch_rounded),
            label: const Text('Setup shuru karo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.amber,
              foregroundColor: AppColors.emeraldDeep,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              textStyle:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _greeting(BuildContext context, Business business) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Assalam o alaikum,',
            style: AppColors.display(size: isWide ? 34 : 28),
          ),
          Text(
            business.ownerName,
            style: AppColors.display(
              size: isWide ? 34 : 28,
              color: AppColors.emerald,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Here's how ${business.botName} handled ${business.name} today.",
            style: const TextStyle(color: AppColors.muted, fontSize: 14.5),
          ),
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 3,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.amber, AppColors.amberLight],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }

  /// Stat pair: Chats Answered % (with sparkline) + real New Leads
  /// captured by the website widget.
  Widget _statRow(dynamic analytics) {
    final answered = (analytics.answeredPercent as double).round();
    final leadStats = store.leadStatsFor(store.activeBusinessId);
    final newestLeads = store
        .leadsFor(store.activeBusinessId)
        .where((l) => l.status == LeadStatus.newLead)
        .take(3)
        .toList();
    Widget card({
      required String label,
      required double value,
      required String Function(double) format,
      required int delayMs,
      required String caption,
      required Widget footer,
    }) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.stroke),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedCount(
              value: value,
              format: format,
              delay: Duration(milliseconds: delayMs),
              style: AppColors.display(size: 34),
            ),
            const SizedBox(height: 4),
            Text(
              caption,
              style: const TextStyle(color: AppColors.faint, fontSize: 12),
            ),
            const SizedBox(height: 10),
            footer,
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final sideBySide = c.maxWidth >= 520;
        final cards = [
          card(
            label: 'Chats answered',
            value: answered.toDouble(),
            format: (v) => '${v.round()}%',
            delayMs: 150,
            caption:
                '${analytics.totalBotTurns} bot replies · without human help',
            footer: SizedBox(
              height: 34,
              width: double.infinity,
              child: CustomPaint(painter: _SparkPainter(answered / 100)),
            ),
          ),
          card(
            label: 'New leads',
            value: leadStats.newCount.toDouble(),
            format: (v) => '${v.round()}',
            delayMs: 280,
            caption:
                'waiting for a reply · ${leadStats.total} captured by your widget',
            footer: Row(
              children: [
                for (final lead in newestLeads)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.emeraldSoft,
                      child: Text(
                        lead.initials,
                        style: const TextStyle(
                          color: AppColors.emerald,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    newestLeads.isEmpty
                        ? 'No one waiting — all caught up'
                        : newestLeads.first.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ];
        if (!sideBySide) {
          return Column(
            children: [cards[0], const SizedBox(height: 12), cards[1]],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        );
      },
    );
  }

  /// Emerald glass hero: "Your AI is live".
  Widget _hero(BuildContext context, Business business) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    return FadeSlideIn(
      delay: const Duration(milliseconds: 60),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: 0.35),
              blurRadius: 34,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              const Positioned.fill(
                child: AuroraBackground(dark: true, child: SizedBox.expand()),
              ),
              const Positioned.fill(child: FloatingBubbles(count: 8)),
              Positioned(
                right: isWide ? 26 : 2,
                top: isWide ? 18 : 34,
                child: Mascot(size: isWide ? 168 : 118),
              ),
              Padding(
                padding: EdgeInsets.all(isWide ? 28 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const LiveDot(size: 9),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${business.name} · ${business.botName} live',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'I\'m awake — your AI is live',
                      style: AppColors.display(
                        size: isWide ? 34 : 29,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isWide ? 430 : 235),
                      child: Text(
                        'Main jaag raha hun — answering your customers 24/7, even while you sleep. ${business.tagline}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        PressScale(
                          child: FilledButton.icon(
                            onPressed: () => onNavigate(1),
                            icon: const Icon(
                              Icons.chat_bubble_rounded,
                              size: 18,
                            ),
                            label: const Text('Try My Bot'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.amber,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        PressScale(
                          child: OutlinedButton.icon(
                            onPressed: () => onNavigate(4),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text('View activity'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AiApiConfig.modeLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _businessCard(BuildContext context, Business business) {
    final selected = business.id == store.activeBusinessId;
    final count = store.knowledgeFor(business.id).length;
    final stats = store.analyticsFor(business.id);
    final accent = businessAccent(business.type);
    Widget chip(IconData icon, String label) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: accent),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
    return HoverLift(
      child: PressScale(
        scale: 0.98,
        child: InkWell(
          onTap: () => store.selectBusiness(business.id),
          borderRadius: BorderRadius.circular(22),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? accent : AppColors.stroke,
                width: selected ? 2.2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: selected ? 0.35 : 0.14),
                  blurRadius: selected ? 26 : 16,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Gradient header band with soft pattern + mascot.
                  Container(
                    height: 92,
                    decoration: BoxDecoration(
                      gradient: businessGradient(business.type),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -26,
                          top: -34,
                          child: _bandCircle(96, 0.16),
                        ),
                        Positioned(
                          right: 58,
                          bottom: -42,
                          child: _bandCircle(76, 0.12),
                        ),
                        Positioned(
                          left: 92,
                          top: -20,
                          child: _bandCircle(44, 0.14),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BusinessBotMark(type: business.type, size: 64),
                              const Spacer(),
                              if (selected)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.18,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const LiveDot(size: 8),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Live',
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    business.type.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                business.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppColors.heading(size: 16.5),
                              ),
                            ),
                            AnimatedScale(
                              scale: selected ? 1 : 0,
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutBack,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  gradient: businessGradient(business.type),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${business.type.label} · Bot "${business.botName}" is awake',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          business.tagline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            chip(Icons.menu_book_rounded, '$count answers'),
                            chip(
                              Icons.chat_bubble_rounded,
                              '${stats.totalConversations} chats',
                            ),
                            chip(
                              Icons.bolt_rounded,
                              '${stats.answeredPercent.round()}% answered',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              selected
                                  ? 'Selected — bot is live'
                                  : 'Open this bot',
                              style: TextStyle(
                                color: selected ? accent : AppColors.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            AnimatedSlide(
                              offset:
                                  selected ? Offset.zero : const Offset(0, 0),
                              duration: const Duration(milliseconds: 250),
                              child: Icon(
                                selected
                                    ? Icons.favorite_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 16,
                                color: accent,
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
          ),
        ),
      ),
    );
  }

  Widget _bandCircle(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
          border:
              Border.all(color: Colors.white.withValues(alpha: alpha + 0.08)),
        ),
      );
}

/// Live activity feed: new customer moments appear one by one,
/// so the dashboard feels like the bot is working right now.
class _LiveActivity extends StatefulWidget {
  const _LiveActivity({required this.business});
  final Business business;
  @override
  State<_LiveActivity> createState() => _LiveActivityState();
}

class _LiveActivityState extends State<_LiveActivity> {
  static const _pool = <(IconData, Color, String, String, String)>[
    (
      Icons.chat_bubble_rounded,
      AppColors.mint,
      'Fatima K.',
      'asked about fees',
      'Replied',
    ),
    (
      Icons.camera_alt_rounded,
      AppColors.rust,
      'Ahmed R.',
      'asked for timings on Instagram',
      'Replied',
    ),
    (
      Icons.language_rounded,
      AppColors.amber,
      'Website visitor',
      'is asking about admission',
      'Typing…',
    ),
    (
      Icons.chat_bubble_rounded,
      AppColors.mint,
      'Ayesha S.',
      'asked for location',
      'Replied',
    ),
    (
      Icons.phone_iphone_rounded,
      Color(0xFF0E6E63),
      'Bilal M.',
      'asked about transport',
      'Replied',
    ),
    (
      Icons.language_rounded,
      AppColors.amber,
      'Website visitor',
      'asked for a price list',
      'Replied',
    ),
  ];
  final List<int> _shown = [2, 0, 1];
  int _next = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() {
        _shown.insert(0, _next % _pool.length);
        _next++;
        if (_shown.length > 4) _shown.removeLast();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Live activity',
      subtitle: '${widget.business.botName} is answering right now',
      trailing: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveDot(size: 9),
          SizedBox(width: 6),
          Text(
            'Live now',
            style: TextStyle(
              color: AppColors.mint,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < _shown.length; i++)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 550),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -0.35),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: anim,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: child,
                ),
              ),
              child: _row(_shown[i], i),
            ),
        ],
      ),
    );
  }

  Widget _row(int poolIndex, int position) {
    final (icon, color, name, action, status) = _pool[poolIndex];
    final typing = status.startsWith('Typing');
    return Padding(
      key: ValueKey('live-$poolIndex-$position-${identityHashCode(_shown)}'),
      padding: EdgeInsets.only(bottom: position == _shown.length - 1 ? 0 : 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: position == 0 ? AppColors.emeraldSoft : AppColors.bgDeep,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: position == 0
                ? AppColors.emerald.withValues(alpha: 0.30)
                : AppColors.stroke,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    action,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            if (typing) ...[const TypingWave(), const SizedBox(width: 8)],
            Pill(
              label: status,
              color: typing ? AppColors.amber : AppColors.mint,
              icon: typing ? null : Icons.check_rounded,
            ),
            const SizedBox(width: 8),
            Text(
              position == 0 ? 'now' : '${position * 2}m',
              style: const TextStyle(color: AppColors.faint, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiny emerald sparkline under "Chats answered".
class _SparkPainter extends CustomPainter {
  _SparkPainter(this.level);
  final double level;
  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[];
    const shape = [0.35, 0.45, 0.38, 0.55, 0.5, 0.68, 0.62, 0.85, 1.0];
    for (var i = 0; i < shape.length; i++) {
      final x = size.width * i / (shape.length - 1);
      final y = size.height * (1 - shape[i] * (0.35 + 0.65 * level));
      pts.add(Offset(x, y));
    }
    final fill = Path()..moveTo(pts.first.dx, size.height);
    for (final p in pts) {
      fill.lineTo(p.dx, p.dy);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()..color = AppColors.emerald.withValues(alpha: 0.12),
    );
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.emerald,
    );
    canvas.drawCircle(pts.last, 3.5, Paint()..color = AppColors.amber);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.level != level;
}
