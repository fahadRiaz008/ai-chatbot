import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key, required this.store});

  final ChatbotStore store;

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _query = '';
  String _category = 'All';

  ChatbotStore get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final business = store.activeBusiness;
    final all = store.knowledgeFor(business.id);
    final categories = [
      'All',
      ...{for (final e in all) e.category}
    ];
    if (!categories.contains(_category)) _category = 'All';
    final entries = all.where((e) {
      final matchesCategory = _category == 'All' || e.category == _category;
      final q = _query.toLowerCase();
      final matchesQuery = q.isEmpty ||
          e.question.toLowerCase().contains(q) ||
          e.answer.toLowerCase().contains(q) ||
          e.keywords.any((k) => k.contains(q));
      return matchesCategory && matchesQuery;
    }).toList();
    final isWide = MediaQuery.sizeOf(context).width >= 1024;

    return ListView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 20, isWide ? 28 : 16, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Knowledge Base',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                    'Everything ${business.botName} knows about '
                    '${business.name}. Edit a fact and the bot uses it instantly.',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GradientButton(
              label: isWide ? 'Add knowledge' : 'Add',
              icon: Icons.add_rounded,
              onPressed: () => showKnowledgeDialog(context, store: store),
            ),
          ],
        ),
        const SizedBox(height: 18),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: 'Search questions, answers or keywords…',
            prefixIcon: Icon(Icons.search_rounded, color: AppColors.faint),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    selectedColor: AppColors.violet,
                    labelStyle: TextStyle(
                      color:
                          _category == category ? Colors.white : AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _category = category),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (entries.isEmpty)
          const SectionCard(
            title: 'Nothing found',
            child: EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'No knowledge matches',
              message: 'Try another search, or add a new entry for the bot.',
            ),
          )
        else
          LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100
                ? 3
                : constraints.maxWidth >= 700
                    ? 2
                    : 1;
            final itemWidth =
                (constraints.maxWidth - (columns - 1) * 14) / columns;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final entry in entries)
                  SizedBox(width: itemWidth, child: _entryCard(entry)),
              ],
            );
          }),
      ],
    );
  }

  Widget _entryCard(KnowledgeEntry entry) {
    final color = categoryColor(entry.category);
    return HoverLift(
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BrassJack(size: 26),
                const SizedBox(width: 9),
                Pill(label: entry.category, color: color),
                const Spacer(),
                if (!entry.enabled)
                  const Pill(label: 'Paused', color: AppColors.rose),
                PopupMenuButton<String>(
                  color: AppColors.cardSoft,
                  icon: const Icon(Icons.more_horiz_rounded,
                      color: AppColors.muted),
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        showKnowledgeDialog(context,
                            store: store, existing: entry);
                      case 'toggle':
                        store.toggleKnowledge(entry.id, !entry.enabled);
                      case 'delete':
                        _confirmDelete(entry);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(
                      value: 'toggle',
                      child:
                          Text(entry.enabled ? 'Pause bot answer' : 'Resume'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(entry.question,
                style: const TextStyle(
                    fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.3)),
            const SizedBox(height: 7),
            Text(entry.answer,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.muted, fontSize: 13.5, height: 1.5)),
            const SizedBox(height: 13),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final keyword in entry.keywords.take(6))
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.bgDeep,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.stroke),
                    ),
                    child: Text(keyword,
                        style: const TextStyle(
                            color: AppColors.faint, fontSize: 11)),
                  ),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                const Icon(Icons.bolt_rounded,
                    size: 15, color: AppColors.amber),
                const SizedBox(width: 4),
                Text('Used ${entry.timesUsed} times',
                    style: const TextStyle(
                        color: AppColors.faint,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                Switch(
                  value: entry.enabled,
                  activeThumbColor: AppColors.cyan,
                  onChanged: (value) => store.toggleKnowledge(entry.id, value),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(KnowledgeEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this knowledge?'),
        content: Text('The bot will stop answering "${entry.question}". '
            'This cannot be undone in demo mode.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) store.deleteKnowledge(entry.id);
  }
}

/// Add / edit / teach dialog. When [teachQuestion] is set, the dialog
/// starts from an unanswered customer question.
Future<void> showKnowledgeDialog(
  BuildContext context, {
  required ChatbotStore store,
  KnowledgeEntry? existing,
  String? teachQuestion,
}) async {
  final business = store.activeBusiness;
  final formKey = GlobalKey<FormState>();
  final question =
      TextEditingController(text: existing?.question ?? teachQuestion ?? '');
  final answer = TextEditingController(text: existing?.answer ?? '');
  final category = TextEditingController(text: existing?.category ?? '');
  final keywords =
      TextEditingController(text: existing?.keywords.join(', ') ?? '');

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(existing != null
          ? 'Edit knowledge'
          : teachQuestion != null
              ? 'Teach the bot'
              : 'Add knowledge'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teachQuestion != null
                      ? 'A customer asked this and ${business.botName} '
                          'could not answer. Write the answer once — '
                          'the bot will use it forever.'
                      : 'Teach ${business.botName} one fact about '
                          '${business.name}.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: category,
                  decoration: const InputDecoration(
                    labelText: 'Topic / category',
                    hintText: 'e.g. Fees, Admissions, Timings',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Topic is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: question,
                  decoration: const InputDecoration(
                    labelText: 'Customer question',
                    hintText: 'e.g. What is the monthly fee?',
                  ),
                  validator: (v) => (v == null || v.trim().length < 4)
                      ? 'Write the question customers ask'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: answer,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Bot answer',
                    hintText: 'The exact reply the bot should give…',
                  ),
                  validator: (v) => (v == null || v.trim().length < 8)
                      ? 'Answer should be a helpful sentence'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: keywords,
                  decoration: const InputDecoration(
                    labelText: 'Keywords (comma separated)',
                    hintText: 'fee, fees, monthly, charges',
                    helperText:
                        'Words customers might type. Leave empty to auto-pick from the question.',
                    helperStyle: TextStyle(color: AppColors.faint),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        GradientButton(
          label: teachQuestion != null ? 'Teach bot' : 'Save knowledge',
          icon: Icons.school_rounded,
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(context, true);
            }
          },
        ),
      ],
    ),
  );

  if (saved != true) return;
  final keywordList = keywords.text
      .split(',')
      .map((k) => k.trim())
      .where((k) => k.isNotEmpty)
      .toList();
  if (existing != null) {
    existing
      ..category = category.text.trim()
      ..question = question.text.trim()
      ..answer = answer.text.trim()
      ..keywords = keywordList.isEmpty
          ? existing.keywords
          : keywordList.map((k) => k.toLowerCase()).toList();
    store.updateKnowledge(existing);
  } else if (teachQuestion != null) {
    store.teachFromUnanswered(
      businessId: business.id,
      question: teachQuestion,
      category: category.text.trim(),
      answer: answer.text.trim(),
    );
  } else {
    store.addKnowledge(
      businessId: business.id,
      category: category.text,
      question: question.text,
      answer: answer.text,
      keywords: keywordList,
    );
  }
}
