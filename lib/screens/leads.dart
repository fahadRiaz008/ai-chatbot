import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brain/chat_brain.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Sections inside the Customers tab. The bottom pill nav stays at
/// six items; leads and the website widget live here instead.
enum CustomersSection { chats, leads, widget }

extension CustomersSectionLabel on CustomersSection {
  String get label => switch (this) {
        CustomersSection.chats => 'Chats',
        CustomersSection.leads => 'Leads',
        CustomersSection.widget => 'Website widget',
      };

  IconData get icon => switch (this) {
        CustomersSection.chats => Icons.forum_rounded,
        CustomersSection.leads => Icons.person_add_alt_1_rounded,
        CustomersSection.widget => Icons.widgets_rounded,
      };
}

Color leadStatusColor(LeadStatus status) => switch (status) {
      LeadStatus.newLead => AppColors.amber,
      LeadStatus.contacted => AppColors.cyan,
      LeadStatus.qualified => AppColors.emerald,
      LeadStatus.closed => AppColors.slate,
    };

/// Animated follow-up pipeline: New → Contacted → Qualified →
/// Closed, with a glowing progress line that fills as leads move.
class LeadPipeline extends StatelessWidget {
  const LeadPipeline({super.key, required this.stats});

  final LeadStats stats;

  double get _progress {
    if (stats.total == 0) return 0;
    final weighted = stats.contacted + stats.qualified * 2 + stats.closed * 3;
    return (weighted / (stats.total * 3)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            Positioned(
              left: 18,
              right: 18,
              top: 13,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.bgDeep,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              top: 13,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _progress),
                duration: const Duration(milliseconds: 950),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value,
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.amber, AppColors.emerald],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.amber.withValues(alpha: 0.55),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final status in LeadStatus.values)
                  Expanded(child: _stage(status)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Pill(
              label:
                  '${stats.conversionPercent.round()}% reach Qualified or Closed',
              color: AppColors.emerald,
              icon: Icons.trending_up_rounded,
            ),
            Pill(
              label: '${stats.respondedPercent.round()}% replied to',
              color: AppColors.cyan,
              icon: Icons.reply_rounded,
            ),
            if (stats.newCount > 0)
              Pill(
                label: '${stats.newCount} waiting for a reply',
                color: AppColors.amber,
                icon: Icons.schedule_rounded,
              ),
          ],
        ),
      ],
    );
  }

  Widget _stage(LeadStatus status) {
    final count = stats.countFor(status);
    final color = leadStatusColor(status);
    final active = count > 0;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: active
                ? LinearGradient(
                    colors: [Color.lerp(color, Colors.white, 0.18)!, color],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: active ? null : AppColors.cardSoft,
            border: Border.all(
              color: active ? Colors.white : AppColors.stroke,
              width: 2,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.50),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              '$count',
              style: TextStyle(
                color: active ? Colors.white : AppColors.faint,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          status.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? AppColors.text : AppColors.faint,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Lead capture inbox: stats, pipeline, search + status filter,
/// add / advance / delete leads.
class LeadsSection extends StatefulWidget {
  const LeadsSection({super.key, required this.store});

  final ChatbotStore store;

  @override
  State<LeadsSection> createState() => _LeadsSectionState();
}

class _LeadsSectionState extends State<LeadsSection> {
  String _query = '';
  LeadStatus? _status;

  ChatbotStore get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final stats = store.leadStatsFor(business.id);
    final visible = store.searchLeads(
      business.id,
      query: _query,
      status: _status,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 760 ? 4 : 2;
            final itemWidth =
                (constraints.maxWidth - (columns - 1) * 12) / columns;
            final cards = [
              StatCard(
                icon: Icons.person_add_alt_1_rounded,
                label: 'Total leads',
                value: stats.total.toDouble(),
                format: (v) => v.round().toString(),
                color: AppColors.emerald,
                caption: 'captured by the widget',
              ),
              StatCard(
                icon: Icons.schedule_rounded,
                label: 'New waiting',
                value: stats.newCount.toDouble(),
                format: (v) => v.round().toString(),
                color: AppColors.amber,
                caption: 'reply to these first',
              ),
              StatCard(
                icon: Icons.verified_rounded,
                label: 'Qualified',
                value: stats.qualified.toDouble(),
                format: (v) => v.round().toString(),
                color: AppColors.cyan,
                caption: 'serious customers',
              ),
              StatCard(
                icon: Icons.trending_up_rounded,
                label: 'Conversion',
                value: stats.conversionPercent,
                format: (v) => '${v.round()}%',
                color: AppColors.rust,
                caption: 'qualified or closed',
              ),
            ];
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final card in cards)
                  SizedBox(width: itemWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        ScrollReveal(
          child: SectionCard(
            title: 'Follow-up pipeline',
            subtitle: 'Move every lead from New to Closed',
            trailing: const LiveDot(size: 9),
            child: LeadPipeline(stats: stats),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Search name, phone, topic…',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 10),
            GradientButton(
              label: 'Add lead',
              icon: Icons.add_rounded,
              onPressed: () => _showAddLead(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('All (${stats.total})'),
              selected: _status == null,
              selectedColor: AppColors.emerald,
              labelStyle: TextStyle(
                color: _status == null ? Colors.white : AppColors.text,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => setState(() => _status = null),
            ),
            for (final status in LeadStatus.values)
              ChoiceChip(
                label: Text('${status.label} (${stats.countFor(status)})'),
                selected: _status == status,
                selectedColor: leadStatusColor(status),
                labelStyle: TextStyle(
                  color: _status == status ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _status = status),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          SectionCard(
            title: 'No leads here',
            child: EmptyState(
              icon: Icons.person_search_rounded,
              title: stats.total == 0
                  ? 'No leads captured yet'
                  : 'Nothing matches that search',
              message: stats.total == 0
                  ? 'Visitors who leave their number in the website widget will land here.'
                  : 'Try a different name, phone number or status.',
            ),
          )
        else
          for (var i = 0; i < visible.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FadeSlideIn(
                delay: Duration(milliseconds: (i % 6) * 70),
                child: _leadCard(context, visible[i]),
              ),
            ),
      ],
    );
  }

  Widget _leadCard(BuildContext context, Lead lead) {
    final color = leadStatusColor(lead.status);
    return HoverLift(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.stroke),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color.lerp(color, Colors.white, 0.22)!, color],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.38),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  lead.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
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
                        child: Text(
                          lead.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppColors.heading(size: 15.5),
                        ),
                      ),
                      Text(
                        timeLabel(lead.createdAt),
                        style: const TextStyle(
                          color: AppColors.faint,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        lead.isEmail
                            ? Icons.mail_outline_rounded
                            : Icons.phone_iphone_rounded,
                        size: 14,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          lead.contact,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (lead.note.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      lead.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                        label: lead.interest,
                        color: categoryColor(lead.interest),
                        icon: Icons.local_offer_rounded,
                      ),
                      Pill(
                        label: lead.source,
                        color: AppColors.amber,
                        icon: Icons.public_rounded,
                      ),
                      Pill(
                        label: lead.status.label,
                        color: color,
                        icon: lead.status == LeadStatus.closed
                            ? Icons.check_circle_rounded
                            : Icons.timeline_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              children: [
                PopupMenuButton<String>(
                  tooltip: 'Lead actions',
                  color: AppColors.cardSoft,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.muted,
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      _confirmDelete(context, lead);
                    } else {
                      store.setLeadStatus(
                        lead.id,
                        LeadStatus.values.firstWhere((s) => s.name == value),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    for (final status in LeadStatus.values)
                      PopupMenuItem(
                        value: status.name,
                        child: Row(
                          children: [
                            Icon(
                              lead.status == status
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 17,
                              color: leadStatusColor(status),
                            ),
                            const SizedBox(width: 9),
                            Text('Mark ${status.label}'),
                          ],
                        ),
                      ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: AppColors.rust,
                          ),
                          SizedBox(width: 9),
                          Text('Delete lead'),
                        ],
                      ),
                    ),
                  ],
                ),
                if (lead.status.next != null)
                  IconButton(
                    tooltip: 'Move to ${lead.status.next!.label}',
                    onPressed: () => store.advanceLead(lead.id),
                    icon: Icon(
                      Icons.arrow_circle_right_rounded,
                      color: leadStatusColor(lead.status.next!),
                      size: 27,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Lead lead) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this lead?'),
        content: Text(
          '${lead.name} (${lead.contact}) will be removed from your leads.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.rust),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      store.deleteLead(lead.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${lead.name} deleted from leads.')),
      );
    }
  }

  void _showAddLead(BuildContext context) {
    final name = TextEditingController();
    final contact = TextEditingController();
    final interest = TextEditingController();
    final note = TextEditingController();
    String? error;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Add a lead'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Customer name *',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contact,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone or email *',
                      hintText: '0300-1234567',
                      prefixIcon: Icon(Icons.phone_iphone_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: interest,
                    decoration: const InputDecoration(
                      labelText: 'Interested in',
                      hintText: 'Fees, appointment, table booking…',
                      prefixIcon: Icon(Icons.local_offer_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: note,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Note',
                      prefixIcon: Icon(Icons.sticky_note_2_outlined),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.rust,
                          size: 17,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            error!,
                            style: const TextStyle(
                              color: AppColors.rust,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () {
                final problem = ChatbotStore.leadValidationError(
                  name: name.text,
                  contact: contact.text,
                );
                if (problem != null) {
                  setDialogState(() => error = problem);
                  return;
                }
                final lead = store.addLead(
                  businessId: store.activeBusinessId,
                  name: name.text,
                  contact: contact.text,
                  interest: interest.text,
                  note: note.text,
                  source: 'Added by owner',
                );
                Navigator.pop(dialogContext);
                if (lead != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${lead.name} added to your leads.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Save lead'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Website widget studio: live embeddable-widget preview on a mock
/// website, settings that drive it, and the copyable embed snippet.
class WidgetSection extends StatefulWidget {
  const WidgetSection({super.key, required this.store});

  final ChatbotStore store;

  @override
  State<WidgetSection> createState() => _WidgetSectionState();
}

class _WidgetSectionState extends State<WidgetSection> {
  static const _brain = ChatBrain();

  late final TextEditingController _labelController;
  late final TextEditingController _welcomeController;
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _callbackName = TextEditingController();
  final TextEditingController _callbackContact = TextEditingController();
  final ScrollController _chatScroll = ScrollController();

  final List<ChatMessage> _messages = [];
  bool _open = false;
  bool _typing = false;
  bool _showCallback = false;
  bool _copied = false;
  String? _callbackError;
  String? _lastIntent;
  Timer? _typingTimer;

  ChatbotStore get store => widget.store;
  Business get business => store.activeBusiness;
  WidgetSettings get settings => store.widgetSettingsFor(business.id);

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: settings.launcherLabel);
    _welcomeController = TextEditingController(text: settings.welcomeText);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _labelController.dispose();
    _welcomeController.dispose();
    _inputController.dispose();
    _callbackName.dispose();
    _callbackContact.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  void _scrollChatToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScroll.hasClients) return;
      _chatScroll.animateTo(
        _chatScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _send(String raw) {
    final text = raw.trim();
    if (text.isEmpty || _typing) return;
    _inputController.clear();
    setState(() {
      _messages.add(
        ChatMessage(sender: Sender.user, text: text, at: DateTime.now()),
      );
      _typing = true;
    });
    _scrollChatToEnd();
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final reply = _brain.respond(
        text,
        business: business,
        knowledge: store.knowledgeFor(business.id),
      );
      reply.matchedEntry?.timesUsed++;
      setState(() {
        _typing = false;
        _lastIntent = reply.answered ? reply.intent : _lastIntent;
        _messages.add(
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
      });
      _scrollChatToEnd();
    });
  }

  void _submitCallback() {
    final problem = ChatbotStore.leadValidationError(
      name: _callbackName.text,
      contact: _callbackContact.text,
    );
    if (problem != null) {
      setState(() => _callbackError = problem);
      return;
    }
    final lead = store.addLead(
      businessId: business.id,
      name: _callbackName.text,
      contact: _callbackContact.text,
      interest: _lastIntent ?? 'Callback request',
      note: 'Asked for a callback from the website widget.',
      source: 'Website widget',
    );
    if (lead == null) return;
    setState(() {
      _showCallback = false;
      _callbackError = null;
      _messages.add(
        ChatMessage(
          sender: Sender.bot,
          text:
              'Thank you, ${lead.name}! Your number is saved — ${business.name} will call you back shortly.',
          at: DateTime.now(),
          intent: 'Lead captured',
          confidence: 1,
        ),
      );
    });
    _callbackName.clear();
    _callbackContact.clear();
    _scrollChatToEnd();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lead saved: ${lead.name} is now in Customers → Leads.'),
      ),
    );
  }

  Future<void> _copySnippet() async {
    await Clipboard.setData(
      ClipboardData(text: store.embedSnippetFor(business)),
    );
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Embed code copied — paste it before </body>.'),
      ),
    );
    Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final preview = ScrollReveal(child: _previewCard());
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScrollReveal(child: _settingsCard()),
        const SizedBox(height: 16),
        ScrollReveal(child: _snippetCard()),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: preview),
              const SizedBox(width: 18),
              Expanded(flex: 5, child: controls),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [preview, const SizedBox(height: 16), controls],
        );
      },
    );
  }

  Widget _previewCard() {
    return SectionCard(
      title: 'Live website preview',
      subtitle:
          'This is how ${business.botName} will look on ${business.name}\'s website. Tap the launcher and chat.',
      trailing: Pill(
        label: settings.enabled ? 'Widget live' : 'Widget off',
        color: settings.enabled ? AppColors.mint : AppColors.slate,
        icon:
            settings.enabled ? Icons.public_rounded : Icons.public_off_rounded,
      ),
      child: _mockWebsite(),
    );
  }

  Widget _mockWebsite() {
    final accent = Color(settings.accentColorValue);
    final slug = business.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '')
        .trim();
    return LayoutBuilder(
      builder: (context, constraints) {
        final panelWidth = math.min(332.0, constraints.maxWidth - 24);
        return Container(
          height: 548,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFDF8), AppColors.ivory, AppColors.bgDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.stroke),
            boxShadow: AppColors.softShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                // Fake browser chrome + page content.
                Positioned.fill(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.cardSoft,
                          border: Border(
                            bottom: BorderSide(color: AppColors.stroke),
                          ),
                        ),
                        child: Row(
                          children: [
                            for (final dot in const [
                              AppColors.rust,
                              AppColors.amberLight,
                              AppColors.mint,
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dot.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: AppColors.stroke),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.lock_rounded,
                                      size: 12,
                                      color: AppColors.mint,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'www.$slug.com',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                BusinessBotMark(type: business.type, size: 40),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    business.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppColors.heading(size: 17),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              business.tagline,
                              style: AppColors.display(size: 23),
                            ),
                            const SizedBox(height: 10),
                            for (final widthFactor in const [0.92, 0.78, 0.55])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: widthFactor,
                                  child: Container(
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: AppColors.stroke.withValues(
                                        alpha: 0.75,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 9,
                              runSpacing: 9,
                              children: [
                                for (final question
                                    in business.suggestedQuestions.take(3))
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.card,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.stroke,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          businessIcon(business.type),
                                          size: 15,
                                          color: accent,
                                        ),
                                        const SizedBox(width: 7),
                                        Flexible(
                                          child: Text(
                                            question,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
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
                if (!settings.enabled)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 18,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.ink.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.public_off_rounded,
                            color: AppColors.amberLight,
                            size: 19,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Widget is switched off — visitors will not see the launcher.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Chat panel morphs open from the launcher corner.
                if (settings.enabled)
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    alignment: settings.position == WidgetPosition.right
                        ? Alignment.bottomRight
                        : Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                      child: AnimatedScale(
                        scale: _open ? 1 : 0.72,
                        alignment: settings.position == WidgetPosition.right
                            ? Alignment.bottomRight
                            : Alignment.bottomLeft,
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        child: AnimatedOpacity(
                          opacity: _open ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          child: IgnorePointer(
                            ignoring: !_open,
                            child: SizedBox(
                              width: panelWidth,
                              height: 424,
                              child: _chatPanel(accent),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                // Breathing launcher with pulse ring.
                if (settings.enabled)
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    alignment: settings.position == WidgetPosition.right
                        ? Alignment.bottomRight
                        : Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _launcher(accent),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _launcher(Color accent) {
    final label = settings.launcherLabel.trim();
    return _Breathing(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: _PulseRing(color: accent)),
          PressScale(
            scale: 0.93,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: _open || label.isEmpty ? 15 : 18,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color.lerp(accent, Colors.white, 0.16)!,
                      accent,
                      Color.lerp(accent, AppColors.emeraldDeep, 0.30)!,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.50),
                      blurRadius: 22,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        _open ? Icons.close_rounded : Icons.chat_bubble_rounded,
                        key: ValueKey(_open),
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    if (!_open && label.isNotEmpty) ...[
                      const SizedBox(width: 9),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (!_open)
            const Positioned(right: -2, top: -2, child: LiveDot(size: 12)),
        ],
      ),
    );
  }

  Widget _chatPanel(Color accent) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.stroke),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDeep.withValues(alpha: 0.30),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.lerp(accent, Colors.white, 0.10)!,
                    accent,
                    Color.lerp(accent, AppColors.emeraldDeep, 0.35)!,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  const BotMark(size: 40),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          business.botName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        Row(
                          children: [
                            const LiveDot(size: 7),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Online · replies instantly',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close chat',
                    onPressed: () => setState(() => _open = false),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _chatScroll,
                padding: const EdgeInsets.fromLTRB(13, 13, 13, 6),
                children: [
                  _bubble(
                    ChatMessage(
                      sender: Sender.bot,
                      text: settings.welcomeText,
                      at: DateTime.now(),
                    ),
                    accent,
                  ),
                  for (final message in _messages) _bubble(message, accent),
                  if (_typing)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.stroke),
                        ),
                        child: const TypingWave(),
                      ),
                    ),
                ],
              ),
            ),
            if (_showCallback)
              _callbackForm(accent)
            else ...[
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final question in business.suggestedQuestions.take(3))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(question),
                          avatar: Icon(
                            Icons.bolt_rounded,
                            size: 15,
                            color: accent,
                          ),
                          side: BorderSide(
                            color: accent.withValues(alpha: 0.40),
                          ),
                          backgroundColor: accent.withValues(alpha: 0.08),
                          labelStyle: TextStyle(
                            color: accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          onPressed: () => _send(question),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      _showCallback = true;
                      _callbackError = null;
                    }),
                    icon: const Icon(Icons.phone_callback_rounded, size: 17),
                    label: const Text('Request a callback'),
                    style: TextButton.styleFrom(foregroundColor: accent),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: 'Ask ${business.botName}…',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    PressScale(
                      scale: 0.9,
                      child: InkWell(
                        onTap: () => _send(_inputController.text),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color.lerp(accent, Colors.white, 0.14)!,
                                accent,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.45),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_upward_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage message, Color accent) {
    final fromBot = message.sender == Sender.bot;
    return MessageMorph(
      fromBot: fromBot,
      child: Align(
        alignment: fromBot ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          constraints: const BoxConstraints(maxWidth: 252),
          decoration: BoxDecoration(
            gradient: fromBot
                ? null
                : LinearGradient(
                    colors: [Color.lerp(accent, Colors.white, 0.12)!, accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            color: fromBot ? AppColors.cardSoft : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(fromBot ? 5 : 16),
              bottomRight: Radius.circular(fromBot ? 16 : 5),
            ),
            border: fromBot ? Border.all(color: AppColors.stroke) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: TextStyle(
                  color: fromBot ? AppColors.text : Colors.white,
                  fontSize: 13,
                  height: 1.42,
                ),
              ),
              if (fromBot && message.intent != null) ...[
                const SizedBox(height: 6),
                Pill(
                  label: message.intent!,
                  color: message.answered
                      ? categoryColor(message.intent!)
                      : AppColors.rose,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _callbackForm(Color accent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: const BoxDecoration(
        color: AppColors.emeraldSoft,
        border: Border(top: BorderSide(color: AppColors.stroke)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.phone_callback_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Leave your number, we call you back',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppColors.heading(size: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _callbackName,
                  decoration: const InputDecoration(
                    hintText: 'Your name',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: TextField(
                  controller: _callbackContact,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: '0300-1234567',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (_callbackError != null) ...[
            const SizedBox(height: 8),
            Text(
              _callbackError!,
              style: const TextStyle(
                color: AppColors.rust,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () => setState(() => _showCallback = false),
                  child: const Text('Back to chat'),
                ),
                FilledButton.icon(
                  onPressed: _submitCallback,
                  icon: const Icon(Icons.call_rounded, size: 16),
                  label: const Text('Call me back'),
                  style: FilledButton.styleFrom(backgroundColor: accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsCard() {
    return SectionCard(
      title: 'Widget settings',
      subtitle: 'Every change shows in the preview instantly',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Widget live on website',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Visitors see the chat launcher',
                      style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Switch(
                value: settings.enabled,
                onChanged: (value) {
                  settings.enabled = value;
                  if (!value) _open = false;
                  store.updateWidgetSettings(business.id);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Launcher position',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final position in WidgetPosition.values)
                ChoiceChip(
                  avatar: Icon(
                    position == WidgetPosition.left
                        ? Icons.south_west_rounded
                        : Icons.south_east_rounded,
                    size: 16,
                    color: settings.position == position
                        ? Colors.white
                        : AppColors.muted,
                  ),
                  label: Text(position.label),
                  selected: settings.position == position,
                  selectedColor: AppColors.emerald,
                  labelStyle: TextStyle(
                    color: settings.position == position
                        ? Colors.white
                        : AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) {
                    settings.position = position;
                    store.updateWidgetSettings(business.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _labelController,
            maxLength: 24,
            onChanged: (value) {
              settings.launcherLabel = value;
              store.updateWidgetSettings(business.id);
            },
            decoration: const InputDecoration(
              labelText: 'Launcher label',
              hintText: 'Chat with us',
              helperText:
                  'Text on the floating button. Leave empty for icon only.',
              helperStyle: TextStyle(color: AppColors.faint),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _welcomeController,
            maxLines: 3,
            onChanged: (value) {
              settings.welcomeText = value;
              store.updateWidgetSettings(business.id);
            },
            decoration: const InputDecoration(
              labelText: 'Welcome message',
              helperText: 'First message visitors see when the chat opens',
              helperStyle: TextStyle(color: AppColors.faint),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Accent colour',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final value in const [
                0xFF0B5D4E,
                0xFF073F35,
                0xFFC98A1B,
                0xFFB45309,
                0xFF0E6E63,
                0xFF14532D,
                0xFF14201C,
              ])
                PressScale(
                  scale: 0.9,
                  child: InkWell(
                    onTap: () {
                      settings.accentColorValue = value;
                      store.updateWidgetSettings(business.id);
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Color(value),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: settings.accentColorValue == value
                              ? AppColors.ink
                              : Colors.white,
                          width: settings.accentColorValue == value ? 3.5 : 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Color(value).withValues(alpha: 0.42),
                            blurRadius: 11,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: settings.accentColorValue == value
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 19,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _snippetCard() {
    return SectionCard(
      title: 'Add it to your website',
      subtitle:
          'Tailor it here in BotStudio — My Shop + My Answers travel inside this code',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (number, text) in const [
            (
              '1',
              'Make it yours in My Shop (name, bot, colour, greeting) and write your answers in My Answers.',
            ),
            (
              '2',
              'Copy the embed code below — your customization and answers are packed inside it.',
            ),
            (
              '3',
              'Paste it on ANY website you own: custom HTML / Flutter web — just before </body>; WordPress — theme footer or a Custom HTML block; Shopify — theme.liquid before </body>.',
            ),
            (
              '4',
              'Save / publish, refresh your site, and check the mascot bubble bottom-right. Changed an answer later? Copy the fresh code and paste it over the old one.',
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 23,
                    height: 23,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AppColors.amberLight, AppColors.amber],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        number,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.emeraldDeep,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.emeraldDeep.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: SelectableText(
              store.embedSnippetFor(business),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11.5,
                height: 1.6,
                color: Color(0xFFD8F3E6),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: GradientButton(
              label: _copied ? 'Copied!' : 'Copy embed code',
              icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
              onPressed: _copySnippet,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Live widget: paste this code on any website you own — WordPress, Shopify, custom HTML, Flutter web — and the mascot bubble appears bottom-right, answering with your own My Answers. A portfolio is only one example. Callback leads save in the visitor browser for now.',
            style: TextStyle(
              color: AppColors.faint,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gentle breathing scale for the widget launcher.
class _Breathing extends StatefulWidget {
  const _Breathing({required this.child});
  final Widget child;

  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Transform.scale(scale: 1 + 0.035 * t, child: child);
      },
      child: widget.child,
    );
  }
}

/// Expanding soft ring behind the launcher — a calm "I am here"
/// pulse, never a shimmer.
class _PulseRing extends StatefulWidget {
  const _PulseRing({required this.color});
  final Color color;

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        return Transform.scale(
          scale: 1 + 0.30 * t,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: widget.color.withValues(alpha: 0.45 * (1 - t)),
                width: 2.2,
              ),
            ),
          ),
        );
      },
    );
  }
}
