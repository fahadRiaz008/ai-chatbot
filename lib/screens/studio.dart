import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brain/answer_polish.dart';
import '../brain/bot_backup.dart';
import '../brain/chat_brain.dart';
import '../brain/confusion_guard.dart';
import '../brain/link_doctor.dart';
import '../brain/privacy_guard.dart';
import '../brain/qa_import.dart';
import '../brain/quick_questions.dart';
import '../brain/readiness.dart';
import '../brain/roman_urdu_bridge.dart';
import '../brain/test_pack.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// One guided, autosaving form that builds a chatbot for ANY website —
/// a business, a personal site, a portfolio, anything. No templates,
/// no categories: the owner simply fills the form top to bottom.
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key, required this.store});
  final ChatbotStore store;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final _scroll = ScrollController();
  final _qaKey = GlobalKey();
  final _sectionKeys = List.generate(6, (_) => GlobalKey());
  final Map<String, TextEditingController> _c = {};

  Business get b => widget.store.activeBusiness;
  WidgetSettings get s => widget.store.widgetSettingsFor(b.id);
  List<KnowledgeEntry> get qa => widget.store.knowledgeFor(b.id);

  TextEditingController _ctl(String key, String initial) {
    final ctl = _c.putIfAbsent(key, () => TextEditingController(text: initial));
    // Saved data restores asynchronously after first build; keep the
    // field showing the real saved value, not the seed default.
    if (ctl.text != initial && !_dirty.contains(key)) {
      ctl.text = initial;
    }
    return ctl;
  }

  final Set<String> _dirty = {};
  final Set<String> _collapsedQa = {};

  /// Visitor Test Pack result; null until the owner runs it once.
  VisitorTestReport? _testReport;
  int _testRunCount = 0;
  final Set<String> _testAddedKeys = {};

  /// Bulk Q&A Importer paste box + last checked preview.
  final _importCtl = TextEditingController();
  QaImportPreview? _importPreview;
  int _importCheckCount = 0;

  /// Backup Vault paste box + last checked backup.
  final _backupCtl = TextEditingController();
  BackupPreview? _backupPreview;
  String? _backupError;

  /// A step counts as done when its essentials are filled, so the
  /// owner can see at a glance what is left — no hunting.
  bool _stepDone(int n) => switch (n) {
    1 =>
      b.name.trim().isNotEmpty &&
          b.name != 'My Website' &&
          b.about.trim().isNotEmpty &&
          b.botName.trim().isNotEmpty,
    2 =>
      b.importantInfo.trim().isNotEmpty &&
          (b.contactEmail.trim().isNotEmpty ||
              b.ownerWhatsapp.trim().isNotEmpty),
    3 => qa.where((e) => e.answer.trim().isNotEmpty).length >= 3,
    4 => b.mascotVariant.isNotEmpty,
    5 =>
      qa.where((e) => e.answer.trim().isNotEmpty).length >= 3 &&
          b.fallback.trim().isNotEmpty,
    _ => b.platform.isNotEmpty,
  };

  int get _firstTodo {
    for (var n = 1; n <= 6; n++) {
      if (!_stepDone(n)) return n;
    }
    return 6;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _importCtl.dispose();
    _backupCtl.dispose();
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    widget.store.updateBusiness(b);
    widget.store.updateWidgetSettings(b.id);
  }

  int get _progress {
    var done = 0;
    const total = 8;
    if (b.name.trim().isNotEmpty && b.name != 'My Website') done++;
    if (b.botName.trim().isNotEmpty) done++;
    if (b.about.trim().isNotEmpty) done++;
    if (b.contactEmail.trim().isNotEmpty || b.ownerWhatsapp.trim().isNotEmpty) {
      done++;
    }
    if (qa.where((e) => e.answer.trim().isNotEmpty).length >= 3) done++;
    if (b.fallback.trim().isNotEmpty) done++;
    if (b.mascotVariant.isNotEmpty) done++;
    if (b.platform.isNotEmpty) done++;
    return (done * 100 / total).round();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final form = SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(18, 96, 18, 90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _hero(wide),
          const SizedBox(height: 16),
          _section(1, 'Basics', 'Name your website and your bot.', _basics()),
          _section(
            2,
            'Your Website',
            'The important information visitors ask about.',
            _website(),
          ),
          _section(
            3,
            'Questions & Answers',
            'Add at least 3. The bot answers in your own words.',
            _qaSection(),
            key: _qaKey,
          ),
          _section(
            4,
            'Appearance',
            'Pick a mascot, colour and position.',
            _appearance(),
          ),
          _section(
            5,
            'Test Your Bot',
            'Chat like a visitor. Fix any answer you do not like.',
            _testSection(wide),
          ),
          _section(
            6,
            'Publish / Connect',
            'Add the bot to your website in a few minutes.',
            _publish(),
          ),
        ],
      ),
    );
    if (!wide) {
      return Stack(
        children: [
          form,
          Positioned(
            right: 16,
            bottom: 18,
            child: FilledButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(14),
                  child: _PreviewPanel(store: widget.store, onFixAnswer: _goQa),
                ),
              ),
              icon: MascotVariantMark(variantId: b.mascotVariant, size: 26),
              label: const Text('Live preview'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emeraldDeep,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shadowColor: AppColors.emeraldDeep,
                elevation: 8,
              ),
            ),
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: form),
        SizedBox(
          width: 380,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 96, 18, 18),
            child: _PreviewPanel(store: widget.store, onFixAnswer: _goQa),
          ),
        ),
      ],
    );
  }

  void _goQa() {
    final ctx = _qaKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _hero(bool wide) => Container(
    padding: EdgeInsets.all(wide ? 22 : 16),
    decoration: BoxDecoration(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(24),
      boxShadow: AppColors.softShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            MascotVariantMark(variantId: b.mascotVariant, size: 62),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                'Build your website chatbot',
                style: AppColors.display(size: 24, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'One simple form. Fill it in, test your bot, then add it to any website — business, personal or portfolio.',
          style: TextStyle(color: Color(0xFFD8EDE3), height: 1.4),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _progress / 100,
                  minHeight: 8,
                  backgroundColor: Colors.white24,
                  color: AppColors.amberLight,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$_progress% ready',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < _stepNames.length; i++)
              Material(
                color: const Color(0xFF0A4A3E),
                borderRadius: BorderRadius.circular(99),
                child: InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => _goSection(i + 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: AppColors.amberLight.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _stepDone(i + 1)
                              ? Icons.check_circle_rounded
                              : i == 5
                              ? Icons.rocket_launch_rounded
                              : Icons.circle_outlined,
                          size: 14,
                          color: _stepDone(i + 1)
                              ? const Color(0xFF4ADE80)
                              : AppColors.amberLight,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${i + 1} ${_stepNames[i]}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _goSection(_firstTodo),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: Text(
            _progress >= 100
                ? 'All done — go to Publish'
                : 'Continue: ${_stepNames[_firstTodo - 1]}',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.amberLight,
            foregroundColor: AppColors.emeraldDeep,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(
              Icons.cloud_done_rounded,
              size: 15,
              color: AppColors.amberLight,
            ),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                'Saved automatically as you type',
                style: TextStyle(color: Color(0xFFD8EDE3), fontSize: 12.5),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  static const _stepNames = [
    'Basics',
    'Your Website',
    'Q&A',
    'Appearance',
    'Test',
    'Publish',
  ];

  void _goSection(int n) {
    final ctx = _sectionKeys[n - 1].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        alignment: 0.12,
      );
    }
  }

  Widget _section(
    int n,
    String title,
    String subtitle,
    Widget child, {
    Key? key,
  }) => Padding(
    key: _sectionKeys[n - 1],
    padding: const EdgeInsets.only(bottom: 16),
    child: ScrollReveal(
      child: SectionCard(
        title: 'Step $n of 6 · $title',
        subtitle: subtitle,
        trailing: Pill(
          label: _stepDone(n) ? 'Done' : 'To do',
          color: _stepDone(n) ? AppColors.mint : AppColors.amber,
          icon: _stepDone(n)
              ? Icons.check_circle_rounded
              : Icons.pending_outlined,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            child,
            if (n < 6) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (n > 1)
                    TextButton.icon(
                      onPressed: () => _goSection(n - 1),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Back'),
                    )
                  else
                    const SizedBox.shrink(),
                  Flexible(
                    child: FilledButton.icon(
                      onPressed: () => _goSection(n + 1),
                      icon: const Icon(Icons.arrow_downward_rounded, size: 17),
                      label: Text(
                        'Next: ${_stepNames[n]}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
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
  );

  /// Optional fields stay collapsed so each step feels short.
  Widget _optional(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.cardSoft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.stroke),
    ),
    child: ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      leading: const Icon(
        Icons.tune_rounded,
        color: AppColors.emerald,
        size: 19,
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      subtitle: const Text(
        'Optional — skip if you like',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      children: children,
    ),
  );

  Widget _field(
    String key,
    String label,
    String initial,
    void Function(String) onChanged, {
    String? hint,
    String? helper,
    String? Function(String)? check,
    int lines = 1,
    TextInputType? keyboard,
  }) {
    final value = _ctl(key, initial).text;
    final note = check?.call(value);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
          ),
          if (helper != null) ...[
            const SizedBox(height: 2),
            Text(
              helper,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 7),
          TextField(
            controller: _ctl(key, initial),
            maxLines: lines,
            keyboardType: keyboard,
            textInputAction: lines > 1
                ? TextInputAction.newline
                : TextInputAction.next,
            autofillHints: keyboard == TextInputType.emailAddress
                ? const [AutofillHints.email]
                : keyboard == TextInputType.phone
                ? const [AutofillHints.telephoneNumber]
                : keyboard == TextInputType.url
                ? const [AutofillHints.url]
                : null,
            style: const TextStyle(fontSize: 16),
            onChanged: (v) {
              _dirty.add(key);
              onChanged(v);
              _save();
              setState(() {});
            },
            decoration: InputDecoration(
              hintText: hint,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
              suffixIcon: value.trim().isEmpty
                  ? null
                  : const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.mint,
                      size: 19,
                    ),
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                const Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 15,
                  color: AppColors.amber,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    note,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String? _emailCheck(String v) =>
      v.trim().isEmpty || (v.contains('@') && v.contains('.'))
      ? null
      : 'This email looks incomplete — visitors will use it to reach you.';

  String? _urlCheck(String v) => v.trim().isEmpty || v.trim().contains('.')
      ? null
      : 'Add the full address, like https://your-website.com';

  String? _phoneCheck(String v) =>
      v.trim().isEmpty || v.replaceAll(RegExp(r'[^0-9]'), '').length >= 10
      ? null
      : 'Enter the full number with country or area code.';

  Widget _basics() => Column(
    children: [
      _field(
        'name',
        'Website name',
        b.name,
        (v) => b.name = v,
        helper: 'The name visitors see in the chat header.',
        hint: 'e.g. Bright Smile Dental, or Fahad Riaz Portfolio',
      ),
      _field(
        'about',
        'What is this website about?',
        b.about,
        (v) => b.about = v,
        helper: 'One or two simple lines. The bot uses this to introduce you.',
        hint: 'e.g. We build mobile apps and websites for small businesses.',
        lines: 2,
      ),
      _field(
        'bot',
        'Bot name',
        b.botName,
        (v) => b.botName = v,
        helper: 'Give your bot a friendly name. Nova is a good default.',
        hint: 'e.g. Nova',
      ),
      _field(
        'welcome',
        'Welcome message',
        s.welcomeText,
        (v) {
          s.welcomeText = v;
          b.greeting = v;
        },
        helper: 'The first message every visitor reads.',
        hint: 'Hello! How can I help you today?',
        lines: 2,
      ),
      _optional('More details', [
        _field(
          'url',
          'Website address',
          b.websiteUrl,
          (v) => b.websiteUrl = v,
          helper: 'Where this bot will live.',
          hint: 'https://your-website.com',
          keyboard: TextInputType.url,
          check: _urlCheck,
        ),
        _field(
          'owner',
          'Your name',
          b.ownerName,
          (v) => b.ownerName = v,
          hint: 'e.g. Fahad Riaz',
        ),
      ]),
    ],
  );

  Widget _website() => Column(
    children: [
      _field(
        'info',
        'Important information',
        b.importantInfo,
        (v) => b.importantInfo = v,
        helper: 'Prices, services or offers visitors must know. Short lines work best.',
        hint: 'e.g. Consultation Rs 2,000 · Open Mon-Sat',
        lines: 3,
      ),
      _field(
        'email',
        'Contact email',
        b.contactEmail,
        (v) => b.contactEmail = v,
        helper: 'Shown when a visitor wants to reach you directly.',
        hint: 'e.g. hello@your-website.com',
        keyboard: TextInputType.emailAddress,
        check: _emailCheck,
      ),
      _field(
        'whatsapp',
        'WhatsApp number',
        b.ownerWhatsapp,
        (v) => b.ownerWhatsapp = v,
        helper: 'Visitor leads open in your WhatsApp with one tap. This is the fastest way to get customers.',
        hint: 'e.g. 0319 4432153',
        keyboard: TextInputType.phone,
        check: _phoneCheck,
      ),
      _optional('More contact details', [
        _field(
          'phone',
          'Phone number',
          b.phone,
          (v) => b.phone = v,
          keyboard: TextInputType.phone,
          check: _phoneCheck,
        ),
        _field(
          'loc',
          'Location & opening hours',
          b.locationHours,
          (v) => b.locationHours = v,
          hint: 'e.g. Main Road, Lahore · Mon-Sat 9 AM - 8 PM',
          lines: 2,
        ),
        _field(
          'links',
          'Useful links',
          b.links,
          (v) => b.links = v,
          helper: 'One link per line, like: Prices https://...',
          hint: 'Prices https://your-website.com/prices',
          lines: 2,
        ),
      ]),
    ],
  );

  static const _suggestions = [
    'What do you offer?',
    'How much does it cost?',
    'How can I contact you?',
    'Where are you located?',
    'What are your opening hours?',
    'How do I get started?',
    'Do you deliver?',
    'Can I book an appointment?',
  ];

  Widget _qaSection() {
    final answered = qa.where((e) => e.answer.trim().isNotEmpty).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Pill(
              label: '$answered of 3 answers ready',
              color: answered >= 3 ? AppColors.mint : AppColors.amber,
              icon: answered >= 3
                  ? Icons.check_circle_rounded
                  : Icons.info_rounded,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Tap a suggestion to add the question, then write '
          'your answer:',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final q in _suggestions)
              Builder(
                builder: (context) {
                  final added = qa.any(
                    (e) => e.question.trim().toLowerCase() == q.toLowerCase(),
                  );
                  return ActionChip(
                    label: Text(added ? '$q ✓' : q),
                    avatar: Icon(
                      added ? Icons.check_rounded : Icons.add_rounded,
                      size: 16,
                    ),
                    onPressed: added
                        ? null
                        : () {
                            widget.store.addKnowledge(
                              businessId: b.id,
                              category: 'General',
                              question: q,
                              answer: '',
                              keywords: ChatBrain.tokenize(q),
                            );
                            setState(() {});
                          },
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        _bulkImporter(),
        const SizedBox(height: 14),
        _answerPolish(),
        const SizedBox(height: 14),
        for (final e in qa) _qaCard(e),
        OutlinedButton.icon(
          onPressed: () {
            widget.store.addKnowledge(
              businessId: b.id,
              category: 'General',
              question: '',
              answer: '',
              keywords: const [],
            );
            setState(() {});
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add a question'),
        ),
        const SizedBox(height: 16),
        _field(
          'fallback',
          'If the bot does not know the answer, say:',
          b.fallback,
          (v) => b.fallback = v,
          helper: 'A friendly message is ready by default. Edit it only if you like.',
          lines: 2,
        ),
      ],
    );
  }

  /// Bulk Q&A Importer: paste many questions and answers at once,
  /// see a checked preview (ready / already known / incomplete),
  /// then add every ready answer in one tap. Nothing is saved
  /// until the owner taps Add.
  Widget _bulkImporter() {
    final preview = _importPreview;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.amber.withValues(alpha: 0.55)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.amberLight.withValues(alpha: 0.25),
                    border: Border.all(color: AppColors.amber),
                  ),
                  child: const Icon(
                    Icons.playlist_add_rounded,
                    color: AppColors.amber,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bulk Q&A Importer',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Already have your questions written somewhere? '
                        'Paste them all here and add every answer in '
                        'one tap. Questions your bot already knows are '
                        'skipped for you.',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const LiveDot(),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _importCtl,
              minLines: 4,
              maxLines: 8,
              style: const TextStyle(fontSize: 13.5, height: 1.4),
              decoration: const InputDecoration(
                hintText:
                    'Q: How much does it cost?\n'
                    'A: Prices start from Rs 2,500.\n\n'
                    'Do you deliver? | Yes, same day in the city.',
                alignLabelWithHint: true,
              ),
              onChanged: (_) {
                if (_importPreview != null) {
                  setState(() => _importPreview = null);
                }
              },
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _checkImport,
                  icon: const Icon(Icons.fact_check_rounded, size: 18),
                  label: const Text('Check my paste'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    _importCtl.text =
                        'Q: How much does it cost?\n'
                        'A: Prices start from Rs 2,500. Leave your '
                        'number for an exact quote.\n\n'
                        'Do you deliver? | Yes, same day inside '
                        'the city.\n\n'
                        'What are your opening hours?\n'
                        'We are open Monday to Saturday, '
                        '9 AM to 6 PM.';
                    setState(() => _importPreview = null);
                  },
                  icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                  label: const Text('Use an example'),
                ),
                if (preview != null && preview.readyCount > 0)
                  FilledButton.icon(
                    onPressed: () => _addImported(preview),
                    icon: const Icon(Icons.library_add_check_rounded, size: 18),
                    label: Text(
                      preview.readyCount == 1
                          ? 'Add 1 answer'
                          : 'Add ${preview.readyCount} answers',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amberLight,
                      foregroundColor: AppColors.emeraldDeep,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                    ),
                  ),
              ],
            ),
            if (preview != null) ...[
              const SizedBox(height: 14),
              if (preview.total == 0)
                const Text(
                  'Nothing found yet. Paste at least one question '
                  'with its answer, like the example above.',
                  style: TextStyle(
                    color: AppColors.rust,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                )
              else ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill(
                      label: '${preview.readyCount} ready to add',
                      color: AppColors.mint,
                      icon: Icons.check_circle_rounded,
                    ),
                    if (preview.duplicateCount > 0)
                      Pill(
                        label: '${preview.duplicateCount} already known',
                        color: AppColors.amber,
                        icon: Icons.copy_rounded,
                      ),
                    if (preview.incompleteCount > 0)
                      Pill(
                        label: '${preview.incompleteCount} incomplete',
                        color: AppColors.rust,
                        icon: Icons.pending_outlined,
                      ),
                  ],
                ),
                if (preview.truncated) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'That paste is very long, so only the first 50 '
                    'pairs were checked. Add these, then paste the rest.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 11),
                for (var i = 0; i < preview.items.length; i++)
                  ScrollReveal(
                    key: ValueKey('qa-import-$_importCheckCount-$i'),
                    delay: Duration(milliseconds: 45 * i),
                    rise: 18,
                    child: _importRow(preview.items[i]),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _checkImport() {
    setState(() {
      _importPreview = QaImporter.preview(raw: _importCtl.text, existing: qa);
      _importCheckCount++;
    });
  }

  void _addImported(QaImportPreview preview) {
    final ready = preview.readyItems;
    for (final item in ready) {
      widget.store.addKnowledge(
        businessId: b.id,
        category: 'General',
        question: item.question,
        answer: item.answer,
        keywords: ChatBrain.tokenize(item.question),
      );
    }
    setState(() {
      _importPreview = null;
      _importCtl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ready.length == 1
              ? '1 answer added below. Test your bot in step 5.'
              : '${ready.length} answers added below. Test your bot in step 5.',
        ),
      ),
    );
  }

  Widget _importRow(QaImportItem item) {
    final (color, icon, label) = switch (item.status) {
      QaImportStatus.ready => (
        AppColors.mint,
        Icons.check_circle_rounded,
        'Ready',
      ),
      QaImportStatus.duplicate => (
        AppColors.amber,
        Icons.copy_rounded,
        'Already known',
      ),
      QaImportStatus.incomplete => (
        AppColors.rust,
        Icons.pending_outlined,
        'Incomplete',
      ),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.question.isEmpty ? '(No question)' : item.question,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Pill(label: label, color: color),
                  ],
                ),
                if (item.answer.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.answer,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
                if (item.note != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.note!,
                    style: TextStyle(
                      color: item.isReady ? AppColors.muted : color,
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Answer Polish Studio: checks the owner's own words before
  /// visitors see them. Safe tidies (spacing, punctuation, capitals,
  /// repeated words, ALL-CAPS) are previewed first and applied only
  /// on tap; short/long/no-next-step problems stay as plain advice.
  Widget _answerPolish() {
    final report = AnswerPolish.check(qa);
    final needsWork = report.items.where((i) => !i.isClean).toList();
    final gradeColor = report.score >= 80
        ? AppColors.mint
        : report.score >= 50
        ? AppColors.amber
        : AppColors.rust;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(
                  value: report.score / 100,
                  label: 'Answer polish',
                  size: 86,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Answer Polish Studio',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          LiveDot(),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 24),
                      ),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        report.total == 0
                            ? 'Add an answer below and this studio will check how it sounds to visitors.'
                            : '${report.cleanCount} of ${report.total} answers are visitor-ready. '
                                  'Safe tidies are previewed first — your meaning is never changed.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Pill(
                  label: '${report.cleanCount} visitor-ready',
                  color: AppColors.mint,
                  icon: Icons.check_circle_rounded,
                ),
                if (report.fixableCount > 0)
                  Pill(
                    label:
                        '${report.fixableCount} safe '
                        '${report.fixableCount == 1 ? 'tidy' : 'tidies'} ready',
                    color: AppColors.amber,
                    icon: Icons.auto_fix_high_rounded,
                  ),
                if (report.adviceCount > 0)
                  Pill(
                    label: '${report.adviceCount} need your words',
                    color: AppColors.rust,
                    icon: Icons.tips_and_updates_rounded,
                  ),
              ],
            ),
            if (report.fixableCount > 0) ...[
              const SizedBox(height: 11),
              FilledButton.icon(
                onPressed: () => _applyPolish(report.items),
                icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                label: Text(
                  report.fixableCount == 1
                      ? 'Polish 1 answer'
                      : 'Polish ${report.fixableCount} answers',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                ),
              ),
            ],
            if (needsWork.isNotEmpty) ...[
              const SizedBox(height: 13),
              for (var i = 0; i < needsWork.length; i++)
                ScrollReveal(
                  key: ValueKey('polish-${needsWork[i].entryId}'),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _polishRow(needsWork[i]),
                ),
            ] else if (report.total > 0) ...[
              const SizedBox(height: 11),
              const Text(
                'Every answer sounds friendly and clear. Nice work!',
                style: TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _polishRow(PolishItem item) {
    final color = item.hasSafeFix ? AppColors.amber : AppColors.rust;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                item.hasSafeFix
                    ? Icons.auto_fix_high_rounded
                    : Icons.tips_and_updates_rounded,
                color: color,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  item.question.trim().isEmpty
                      ? '(No question yet)'
                      : item.question.trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (item.hasSafeFix)
                TextButton(
                  onPressed: () => _applyPolish([item]),
                  child: const Text('Apply tidy'),
                ),
            ],
          ),
          for (final issue in item.issues)
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 2),
              child: Text(
                issue.message,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
          if (item.hasSafeFix) ...[
            const SizedBox(height: 7),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Preview after polish',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                      color: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (item.polishedQuestion != item.question)
                    Text(
                      item.polishedQuestion,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  if (item.polishedAnswer.isNotEmpty)
                    Text(
                      item.polishedAnswer,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _applyPolish(List<PolishItem> items) {
    var applied = 0;
    for (final item in items.where((i) => i.hasSafeFix)) {
      final entry = qa.where((e) => e.id == item.entryId).firstOrNull;
      if (entry == null) continue;
      entry.question = item.polishedQuestion;
      entry.answer = item.polishedAnswer;
      entry.keywords = ChatBrain.tokenize(
        '${entry.question} ${entry.altPhrasings}',
      );
      widget.store.updateKnowledge(entry);
      // Refresh the visible fields to the polished words.
      _dirty.remove('q-${entry.id}');
      _dirty.remove('a-${entry.id}');
      _c['q-${entry.id}']?.text = entry.question;
      _c['a-${entry.id}']?.text = entry.answer;
      applied++;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          applied == 1
              ? '1 answer polished. Test your bot in step 5.'
              : '$applied answers polished. Test your bot in step 5.',
        ),
      ),
    );
  }

  Widget _qaCard(KnowledgeEntry e) {
    final collapsed = _collapsedQa.contains(e.id);
    final answered = e.answer.trim().isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.help_outline_rounded,
                color: AppColors.emerald,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  collapsed && e.question.trim().isNotEmpty
                      ? e.question.trim()
                      : 'Question',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Tooltip(
                message: answered ? 'Answered' : 'Needs answer',
                child: Icon(
                  answered
                      ? Icons.check_circle_rounded
                      : Icons.pending_outlined,
                  size: 19,
                  color: answered ? AppColors.mint : AppColors.amber,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: collapsed ? 'Expand' : 'Collapse',
                icon: AnimatedRotation(
                  turns: collapsed ? -0.25 : 0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: const Icon(Icons.expand_more_rounded),
                ),
                onPressed: () => setState(() {
                  collapsed
                      ? _collapsedQa.remove(e.id)
                      : _collapsedQa.add(e.id);
                }),
              ),
              Transform.scale(
                scale: 0.82,
                child: Switch(
                  value: e.enabled,
                  onChanged: (v) {
                    widget.store.toggleKnowledge(e.id, v);
                    setState(() {});
                  },
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Delete',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.rust,
                ),
                onPressed: () {
                  widget.store.deleteKnowledge(e.id);
                  setState(() {});
                },
              ),
            ],
          ),
          if (collapsed && e.answer.trim().isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                e.answer.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ),
          if (!collapsed) ...[
            _field('q-${e.id}', 'Visitor question', e.question, (v) {
              e.question = v;
              e.keywords = ChatBrain.tokenize('$v ${e.altPhrasings}');
              widget.store.updateKnowledge(e);
            }, hint: 'e.g. How much does it cost?'),
            _field(
              'a-${e.id}',
              'Bot answer',
              e.answer,
              (v) {
                e.answer = v;
                widget.store.updateKnowledge(e);
              },
              hint: 'Write the exact reply your visitors should see.',
              helper: 'This is what the bot replies — write it right here.',
              lines: 3,
            ),
            _optional('More ways to ask + button', [
              _field(
                'alt-${e.id}',
                'Other ways visitors may ask',
                e.altPhrasings,
                (v) {
                  e.altPhrasings = v;
                  e.keywords = ChatBrain.tokenize('${e.question} $v');
                  widget.store.updateKnowledge(e);
                },
                helper: 'Extra words that should match this answer.',
                hint: 'e.g. price, charges, rate',
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      'btn-${e.id}',
                      'Button label (optional)',
                      e.buttonLabel,
                      (v) {
                        e.buttonLabel = v;
                        widget.store.updateKnowledge(e);
                      },
                      hint: 'e.g. See prices',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      'url-${e.id}',
                      'Button link (optional)',
                      e.buttonUrl,
                      (v) {
                        e.buttonUrl = v;
                        widget.store.updateKnowledge(e);
                      },
                      hint: 'https://…',
                      keyboard: TextInputType.url,
                    ),
                  ),
                ],
              ),
            ]),
          ],
        ],
      ),
    );
  }

  static const _colors = [
    0xFF0B5D4E,
    0xFF0E7C86,
    0xFFB45309,
    0xFFC2410C,
    0xFF7C5CBF,
    0xFF1F2937,
    0xFFBE185D,
    0xFF1D4ED8,
  ];

  Widget _appearance() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Choose your mascot',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 3),
      const Text(
        'Six assistant characters. The one you pick is exactly what visitors see on your website.',
        style: TextStyle(color: AppColors.muted, fontSize: 12.5),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final v in MascotVariants.all)
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                b.mascotVariant = v.id;
                _save();
                setState(() {});
              },
              child: Container(
                width: 104,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: MascotVariants.normalize(b.mascotVariant) == v.id
                        ? AppColors.amber
                        : AppColors.stroke,
                    width: MascotVariants.normalize(b.mascotVariant) == v.id
                        ? 2.4
                        : 1,
                  ),
                ),
                child: Column(
                  children: [
                    MascotVariantMark(variantId: v.id, size: 64),
                    const SizedBox(height: 7),
                    Text(
                      v.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (MascotVariants.normalize(b.mascotVariant) == v.id)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.amber,
                        size: 17,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
      const Text('Bot colour', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Wrap(
        spacing: 10,
        children: [
          for (final c in _colors)
            InkWell(
              onTap: () {
                b.colorValue = c;
                s.accentColorValue = c;
                _save();
                setState(() {});
              },
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: s.accentColorValue == c
                        ? AppColors.amber
                        : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: s.accentColorValue == c
                    ? const Icon(Icons.check_rounded, color: Colors.white)
                    : null,
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Bubble position',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      SegmentedButton<WidgetPosition>(
        segments: const [
          ButtonSegment(value: WidgetPosition.left, label: Text('Left')),
          ButtonSegment(value: WidgetPosition.right, label: Text('Right')),
        ],
        selected: {s.position},
        onSelectionChanged: (v) {
          s.position = v.first;
          _save();
          setState(() {});
        },
      ),
      const SizedBox(height: 16),
      _smartQuickQuestions(),
      const SizedBox(height: 14),
      _optional('Quick questions & bubble label', [
        _field(
          'quick',
          'Quick questions (one per line, up to 4)',
          b.suggestedQuestions.join('\n'),
          (v) => b.suggestedQuestions = v
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .take(4)
              .toList(),
          lines: 4,
        ),
        _field(
          'label',
          'Bubble label',
          s.launcherLabel,
          (v) => s.launcherLabel = v,
          helper: 'Text shown when a visitor hovers the mascot.',
          hint: 'e.g. Chat with us',
        ),
      ]),
    ],
  );

  /// Smart Quick Questions: the tappable chips visitors see first,
  /// tested against the real bot, with the best four recommended
  /// from answers the owner already taught it.
  Widget _smartQuickQuestions() {
    final report = SmartQuickQuestions.evaluate(business: b, knowledge: qa);
    final gradeColor = report.score >= 80
        ? AppColors.mint
        : report.score >= 50
        ? AppColors.amber
        : AppColors.rust;
    final currentKeys = {
      for (final item in report.items) ChatBrain.normalize(item.question),
    };
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(
                  value: report.score / 100,
                  label: 'Quick questions',
                  size: 86,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Smart Quick Questions',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          LiveDot(),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 24),
                      ),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        report.total == 0
                            ? 'Visitors tap these chips instead of typing. '
                                  'Pick the best four below in one tap.'
                            : '${report.answerableCount} of ${report.total} chips '
                                  'lead to a real answer. Every chip is tested '
                                  'against your bot, exactly as a visitor taps it.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (report.items.isNotEmpty) ...[
              const SizedBox(height: 13),
              const Text(
                'What visitors see now',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (var i = 0; i < report.items.length; i++)
                    ScrollReveal(
                      key: ValueKey('chip-${report.items[i].question}'),
                      delay: Duration(milliseconds: 55 * i),
                      rise: 14,
                      child: _quickChip(report.items[i]),
                    ),
                ],
              ),
              for (final item in report.items.where((i) => i.issues.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.tips_and_updates_rounded,
                        color: AppColors.rust,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '"${item.question}" — ${item.issues.first}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 14),
            const Text(
              'Best four for your bot',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 3),
            const Text(
              'Chosen from answers you already taught it, in the order '
              'visitors ask. Nothing here needs a new answer.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 9),
            if (report.recommended.isEmpty)
              const Text(
                'Teach your bot at least one answer in step 3 and the '
                'best chips will appear here.',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5),
              )
            else
              for (var i = 0; i < report.recommended.length; i++)
                ScrollReveal(
                  key: ValueKey('pick-${report.recommended[i].question}'),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _quickPickRow(
                    i + 1,
                    report.recommended[i],
                    alreadyOn: currentKeys.contains(
                      ChatBrain.normalize(report.recommended[i].question),
                    ),
                    report: report,
                  ),
                ),
            if (report.recommended.isNotEmpty && !report.alreadyBest) ...[
              const SizedBox(height: 11),
              FilledButton.icon(
                onPressed: () => _useBestQuickQuestions(report),
                icon: const Icon(Icons.touch_app_rounded, size: 18),
                label: Text(
                  'Use best ${report.recommended.length} quick questions',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                ),
              ),
            ] else if (report.alreadyBest) ...[
              const SizedBox(height: 11),
              const Text(
                'Your chips are already the best four. Visitors can tap '
                'their way to an answer.',
                style: TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _quickChip(QuickQuestionItem item) {
    final color = item.isHealthy ? AppColors.mint : AppColors.rust;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            item.isHealthy
                ? Icons.check_circle_rounded
                : Icons.warning_amber_rounded,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              item.question,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickPickRow(
    int rank,
    QuickQuestionPick pick, {
    required bool alreadyOn,
    required QuickQuestionReport report,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.amber, width: 2),
              color: AppColors.amber.withValues(alpha: 0.12),
            ),
            child: Text(
              '$rank',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppColors.amber,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pick.question,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pick.reason,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          if (alreadyOn)
            const Pill(
              label: 'On now',
              color: AppColors.mint,
              icon: Icons.check_rounded,
            )
          else
            TextButton(
              onPressed: () => _addQuickQuestion(pick.question, report),
              child: Text(
                report.total < SmartQuickQuestions.maxChips ? 'Add' : 'Swap in',
              ),
            ),
        ],
      ),
    );
  }

  void _setQuickQuestions(List<String> questions, String message) {
    b.suggestedQuestions = questions.take(4).toList();
    _dirty.remove('quick');
    _c['quick']?.text = b.suggestedQuestions.join('\n');
    _save();
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _useBestQuickQuestions(QuickQuestionReport report) {
    _setQuickQuestions([
      for (final pick in report.recommended) pick.question,
    ], 'Best quick questions are on. Test them in step 5.');
  }

  void _addQuickQuestion(String question, QuickQuestionReport report) {
    final next = [for (final item in report.items) item.question];
    if (next.length < SmartQuickQuestions.maxChips) {
      next.add(question);
      _setQuickQuestions(next, 'Quick question added. Test it in step 5.');
      return;
    }
    // Full: swap out the weakest chip — one the bot cannot answer
    // first, otherwise the last chip.
    var weakest = next.length - 1;
    for (var i = 0; i < report.items.length; i++) {
      if (!report.items[i].answerable) {
        weakest = i;
        break;
      }
    }
    final removed = next[weakest];
    next[weakest] = question;
    _setQuickQuestions(
      next,
      'Swapped in — "$removed" is off. Test your chips in step 5.',
    );
  }

  Widget _testSection(bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _readinessCoach(),
        const SizedBox(height: 14),
        _visitorTestPack(),
        const SizedBox(height: 14),
        _confusionGuard(),
        const SizedBox(height: 14),
        _romanUrduBridge(),
        const SizedBox(height: 14),
        _privacyShield(),
        const SizedBox(height: 14),
        _linkDoctor(),
        const SizedBox(height: 14),
        Text(
          wide
              ? 'Use the live preview on the right. If an answer is wrong, tap "Fix this answer" and edit it in step 3.'
              : 'Tap Preview at the top to chat with your bot. If an answer is wrong, use "Fix this answer" and edit it in step 3.',
        ),
        if (!wide) ...[
          const SizedBox(height: 12),
          _PreviewPanel(store: widget.store, onFixAnswer: _goQa),
        ],
      ],
    );
  }

  /// Publish Readiness Coach: a scored audit of the whole form, with
  /// one plain-English fix per failed check and tappable suggestions
  /// for questions visitors commonly ask.
  Widget _readinessCoach() {
    final report = ReadinessCoach.evaluate(
      business: b,
      knowledge: qa,
      settings: s,
    );
    final gradeColor = report.score >= 80
        ? AppColors.mint
        : report.score >= 50
        ? AppColors.amber
        : AppColors.rust;
    return ScrollReveal(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(
                  value: report.score / 100,
                  label: 'Publish readiness',
                  size: 96,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Publish Readiness Coach',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 26),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${report.passedCount} of ${report.checks.length} checks passed. '
                        '${report.issues.isEmpty ? 'Your bot is ready for visitors.' : 'Fix the amber items below, then publish with confidence.'}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < report.checks.length; i++)
              ScrollReveal(
                delay: Duration(milliseconds: 40 * i),
                rise: 18,
                child: _readinessRow(report.checks[i]),
              ),
            if (report.suggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Visitors often ask — tap to add:',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final q in report.suggestions)
                    ActionChip(
                      label: Text(q),
                      avatar: const Icon(Icons.add_rounded, size: 16),
                      onPressed: () {
                        widget.store.addKnowledge(
                          businessId: b.id,
                          category: 'General',
                          question: q,
                          answer: '',
                          keywords: ChatBrain.tokenize(q),
                        );
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Question added — write its answer in step 3.',
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _readinessRow(ReadinessCheck check) {
    final color = check.passed ? AppColors.mint : AppColors.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: check.passed
            ? AppColors.emeraldSoft.withValues(alpha: 0.55)
            : AppColors.amberLight.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: check.passed
              ? AppColors.stroke
              : AppColors.amber.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            check.passed
                ? Icons.check_circle_rounded
                : Icons.tips_and_updates_rounded,
            color: check.passed ? color : AppColors.rust,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  check.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  check.detail,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${check.earned.round()}/${check.weight}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Visitor Test Pack: runs realistic visitor questions (plus the
  /// owner's quick questions and one off-topic probe) through the
  /// real bot, so gaps show up here — not on the live website.
  Widget _visitorTestPack() {
    final report = _testReport;
    return ScrollReveal(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (report == null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MascotVariantMark(variantId: b.mascotVariant, size: 54),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Visitor Test Pack',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Let your bot face real visitor questions — '
                          'prices, contact, timings, one in Roman Urdu, '
                          'and one off-topic question it should hand '
                          'over to you. See every reply before your '
                          'visitors do.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _runTestPack,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Run test pack'),
              ),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RingGauge(
                    value: report.scorePercent / 100,
                    label: 'Visitor score',
                    size: 88,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Visitor Test Pack',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedCount(
                          value: report.scorePercent.toDouble(),
                          format: (v) => '${v.round()} / 100',
                          style: AppColors.display(size: 26),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          report.grade,
                          style: TextStyle(
                            color: report.scorePercent >= 90
                                ? AppColors.mint
                                : report.scorePercent >= 70
                                ? AppColors.amber
                                : AppColors.rust,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Pill(
                              label: '${report.answeredCount} answered',
                              color: AppColors.mint,
                              icon: Icons.check_circle_rounded,
                            ),
                            if (report.handledCount > 0)
                              Pill(
                                label: '${report.handledCount} handed to you',
                                color: AppColors.amber,
                                icon: Icons.handshake_rounded,
                              ),
                            if (report.needsAnswerCount > 0)
                              Pill(
                                label:
                                    '${report.needsAnswerCount} need an answer',
                                color: AppColors.rust,
                                icon: Icons.school_rounded,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < report.cases.length; i++)
                ScrollReveal(
                  key: ValueKey('test-pack-$_testRunCount-$i'),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _testCaseRow(report.cases[i]),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _runTestPack,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Run again'),
                  ),
                  if (report.needsAnswerCount > 0)
                    OutlinedButton.icon(
                      onPressed: _goQa,
                      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                      label: const Text('Go to Q&A (step 3)'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _runTestPack() {
    setState(() {
      _testReport = VisitorTestPack.run(business: b, knowledge: qa);
      _testRunCount++;
    });
  }

  Widget _testCaseRow(TestCaseResult result) {
    final (color, icon, statusLabel) = switch (result.status) {
      TestCaseStatus.answered => (
        AppColors.mint,
        Icons.check_circle_rounded,
        'Answered',
      ),
      TestCaseStatus.handledFallback => (
        AppColors.amber,
        Icons.handshake_rounded,
        'Handed to you',
      ),
      TestCaseStatus.needsAnswer => (
        AppColors.rust,
        Icons.school_rounded,
        'Needs an answer',
      ),
    };
    final key = ChatBrain.normalize(result.question);
    final alreadyInQa =
        _testAddedKeys.contains(key) ||
        qa.any((e) => ChatBrain.normalize(e.question) == key);
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      result.question,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Pill(label: statusLabel, color: color),
                    Pill(
                      label: '${(result.confidence * 100).round()}% sure',
                      color: AppColors.slate,
                    ),
                    if (result.isQuickQuestion)
                      const Pill(
                        label: 'Your quick question',
                        color: AppColors.cyan,
                      ),
                    if (result.isProbe)
                      const Pill(
                        label: 'Off-topic test',
                        color: AppColors.amber,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  result.reply.trim().isEmpty
                      ? '(The bot would send an empty reply.)'
                      : result.reply,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                if (result.tip != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    result.tip!,
                    style: const TextStyle(
                      color: AppColors.rust,
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (result.status == TestCaseStatus.needsAnswer &&
                    !result.isProbe) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: alreadyInQa
                            ? null
                            : () {
                                widget.store.addKnowledge(
                                  businessId: b.id,
                                  category: 'General',
                                  question: result.question,
                                  answer: '',
                                  keywords: ChatBrain.tokenize(result.question),
                                );
                                setState(() => _testAddedKeys.add(key));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Question added — write its answer in step 3, then run the test pack again.',
                                    ),
                                  ),
                                );
                              },
                        icon: Icon(
                          alreadyInQa ? Icons.check_rounded : Icons.add_rounded,
                          size: 16,
                        ),
                        label: Text(
                          alreadyInQa
                              ? 'Already in step 3'
                              : 'Add this question',
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _goQa,
                        child: const Text('Go to Q&A'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _platforms = [
    'Custom HTML',
    'WordPress',
    'Shopify',
    'Wix',
    'React',
    'Next.js',
    'Flutter Web',
    'Other',
  ];

  List<String> _guide(String platform) => switch (platform) {
    'WordPress' => const [
      'Open your WordPress dashboard and go to Appearance → Theme File Editor, or install a free "header and footer scripts" plugin.',
      'Open the footer scripts box (or footer.php).',
      'Paste the copied code just before the closing </body> tag.',
      'Save, then open your website and refresh — the mascot bubble appears in the corner.',
    ],
    'Shopify' => const [
      'Open Shopify admin → Online Store → Themes.',
      'Click the three dots on your theme → Edit code.',
      'Open theme.liquid and paste the copied code just before </body>.',
      'Save, open your store and refresh to see the bubble.',
    ],
    'Wix' => const [
      'Open your Wix dashboard → Settings → Custom code.',
      'Click "Add custom code" and paste the copied code.',
      'Choose "Body — end", apply it to all pages, and publish.',
      'Open your website and refresh to see the bubble.',
    ],
    'React' => const [
      'Open public/index.html in your project.',
      'Paste the copied code just before </body>.',
      'Build and deploy your site as usual.',
      'Open the live site and refresh to see the bubble.',
    ],
    'Next.js' => const [
      'Open app/layout.tsx (or pages/_document.tsx).',
      'Add the copied script inside the body, after your page content. Keep the data attributes exactly as copied.',
      'Deploy your site as usual.',
      'Open the live site and refresh to see the bubble.',
    ],
    'Flutter Web' => const [
      'Open web/index.html in your Flutter project.',
      'Paste the copied code just before </body>.',
      'Commit and push, or rebuild and redeploy the web build.',
      'Open the live site and hard-refresh (Ctrl+Shift+R) to see the bubble.',
    ],
    'Other' => const [
      'Find where your website builder lets you add custom HTML or scripts — usually in site settings, a footer, or a "custom code" section.',
      'Paste the copied code in the footer / before </body> area and apply it to all pages.',
      'Save and publish your website.',
      'Open the live site and refresh to see the bubble. If there is no custom-code option, send the code to whoever manages your website.',
    ],
    _ => const [
      'Open the HTML file of your website (usually index.html).',
      'Paste the copied code just before the closing </body> tag.',
      'Save the file and upload / publish your website.',
      'Open the live site and refresh — the mascot bubble appears in the corner.',
    ],
  };

  /// Confusion Guard: asks the real bot every taught question (and
  /// each "other ways to ask" phrase) and checks the reply lands on
  /// the right answer. Answers that steal each other's questions are
  /// named with the shared words behind the mix-up, and the words
  /// that tell them apart can be added in one tap.
  Widget _confusionGuard() {
    final report = ConfusionGuard.evaluate(business: b, knowledge: qa);
    final problems = report.problemAnswers;
    final gradeColor = report.score >= 80
        ? AppColors.mint
        : report.score >= 55
        ? AppColors.amber
        : AppColors.rust;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(
                  value: report.score / 100,
                  label: 'No mix-ups',
                  size: 86,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Confusion Guard',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          LiveDot(),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 24),
                      ),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        report.total == 0
                            ? 'Teach the bot some answers in step 3 and this guard will check they do not steal each other\'s questions.'
                            : '${report.homeCount} of ${report.total} questions land on the right answer. '
                                  'Every question you taught was asked to the real bot.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Pill(
                  label: '${report.homeCount} land right',
                  color: AppColors.mint,
                  icon: Icons.check_circle_rounded,
                ),
                if (report.stolenCount > 0)
                  Pill(
                    label: '${report.stolenCount} stolen by another answer',
                    color: AppColors.rust,
                    icon: Icons.swap_horiz_rounded,
                  ),
                if (report.lostCount > 0)
                  Pill(
                    label: '${report.lostCount} get no answer',
                    color: AppColors.amber,
                    icon: Icons.help_outline_rounded,
                  ),
              ],
            ),
            if (problems.isNotEmpty) ...[
              const SizedBox(height: 13),
              for (var i = 0; i < problems.length; i++)
                ScrollReveal(
                  key: ValueKey('confusion-${problems[i].entryId}'),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _confusionRow(problems[i]),
                ),
            ] else if (report.total > 0) ...[
              const SizedBox(height: 11),
              const Text(
                'No mix-ups — every question reaches its own answer.',
                style: TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _confusionRow(ConfusionProbe probe) {
    final stolen = probe.outcome == ProbeOutcome.stolen;
    final color = stolen ? AppColors.rust : AppColors.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                stolen ? Icons.swap_horiz_rounded : Icons.help_outline_rounded,
                color: color,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  probe.question,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              stolen
                  ? 'Visitors asking this get the answer for '
                        '"${probe.winnerQuestion}" instead.'
                        '${probe.sharedWords.isEmpty ? '' : ' Shared words: ${probe.sharedWords.join(', ')}.'}'
                  : 'Visitors asking this get no answer yet — '
                        'its trigger words are too weak.',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
          if (probe.canStrengthen) ...[
            const SizedBox(height: 7),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => _strengthenAnswer(probe),
                    icon: const Icon(Icons.shield_rounded, size: 16),
                    label: Text(
                      'Add distinguishing words: '
                      '${probe.distinguishingWords.join(', ')}',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (stolen)
            const Padding(
              padding: EdgeInsets.only(left: 28, top: 5),
              child: Text(
                'These two answers use almost the same words — '
                'rename one question in step 3 so visitors '
                '(and the bot) can tell them apart.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _strengthenAnswer(ConfusionProbe probe) {
    final entry = qa.where((e) => e.id == probe.entryId).firstOrNull;
    if (entry == null) return;
    final winner = qa.where((e) => e.id == probe.winnerId).firstOrNull;
    ConfusionGuard.strengthen(entry: entry, winner: winner, probe: probe);
    widget.store.updateKnowledge(entry);
    if (winner != null) widget.store.updateKnowledge(winner);
    for (final e in [entry, if (winner != null) winner]) {
      _dirty.remove('alt-${e.id}');
      _c['alt-${e.id}']?.text = e.altPhrasings;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Distinguishing words added, shared words trimmed from '
          'the other answer. Confusion Guard re-checked.',
        ),
      ),
    );
  }

  /// Roman Urdu Bridge: visitors often ask in Roman Urdu even when
  /// every answer was taught in English. One natural Roman Urdu
  /// question per answer is asked to the real bot; answers it cannot
  /// reach can be taught the everyday Roman Urdu words in one tap.
  Widget _romanUrduBridge() {
    final report = RomanUrduBridge.evaluate(business: b, knowledge: qa);
    final problems = report.problems;
    final gradeColor = report.score >= 80
        ? AppColors.mint
        : report.score >= 55
        ? AppColors.amber
        : AppColors.rust;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(
                  value: report.score / 100,
                  label: 'Roman Urdu',
                  size: 86,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Roman Urdu Bridge',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          LiveDot(),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 24),
                      ),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        report.total == 0
                            ? 'Teach the bot some answers in step 3 and this bridge will ask them in Roman Urdu, the way many visitors really type.'
                            : '${report.understoodCount} of ${report.total} answers are understood when a visitor asks in Roman Urdu. '
                                  'Every answer was asked to the real bot.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            // The bridge itself: English on one side, Roman Urdu on
            // the other, typing dots travelling across.
            const Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Pill(
                  label: 'English',
                  color: AppColors.emerald,
                  icon: Icons.menu_book_rounded,
                ),
                TypingWave(),
                Pill(
                  label: 'Roman Urdu',
                  color: AppColors.amber,
                  icon: Icons.translate_rounded,
                ),
              ],
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Pill(
                  label: '${report.understoodCount} understood',
                  color: AppColors.mint,
                  icon: Icons.check_circle_rounded,
                ),
                if (report.wrongCount > 0)
                  Pill(
                    label: '${report.wrongCount} reach the wrong answer',
                    color: AppColors.rust,
                    icon: Icons.swap_horiz_rounded,
                  ),
                if (report.lostCount > 0)
                  Pill(
                    label: '${report.lostCount} get no answer',
                    color: AppColors.amber,
                    icon: Icons.help_outline_rounded,
                  ),
                if (report.skippedCount > 0)
                  Pill(
                    label: '${report.skippedCount} not checked',
                    color: AppColors.muted,
                    icon: Icons.info_outline_rounded,
                  ),
              ],
            ),
            if (problems.isNotEmpty) ...[
              const SizedBox(height: 13),
              for (var i = 0; i < problems.length; i++)
                ScrollReveal(
                  key: ValueKey('bridge-${problems[i].entryId}'),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _bridgeRow(problems[i]),
                ),
            ] else if (report.total > 0) ...[
              const SizedBox(height: 11),
              const Text(
                'Bridge complete — Roman Urdu questions reach the right answers.',
                style: TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bridgeRow(BridgeProbe probe) {
    final wrong = probe.outcome == BridgeOutcome.wrongAnswer;
    final color = wrong ? AppColors.rust : AppColors.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.translate_rounded, color: color, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '"${probe.romanQuestion}"',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              wrong
                  ? 'A visitor asking about ${probe.topicLabel.toLowerCase()} '
                        'gets the answer for "${probe.winnerQuestion}" instead of '
                        '"${probe.question}".'
                  : 'A visitor asking about ${probe.topicLabel.toLowerCase()} '
                        'gets no answer yet — "${probe.question}" needs its '
                        'Roman Urdu words.',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
          if (probe.canFix) ...[
            const SizedBox(height: 7),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: FilledButton.icon(
                onPressed: () => _teachRomanUrdu(probe),
                icon: const Icon(Icons.translate_rounded, size: 16),
                label: Text(
                  'Teach Roman Urdu words: ${probe.fixWords.join(', ')}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                ),
              ),
            ),
          ] else if (probe.sharedTopic)
            const Padding(
              padding: EdgeInsets.only(left: 28, top: 5),
              child: Text(
                'Two answers share this topic, so one Roman Urdu question '
                'cannot tell them apart — make their questions distinct '
                'in step 3 first.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _teachRomanUrdu(BridgeProbe probe) {
    final entry = qa.where((e) => e.id == probe.entryId).firstOrNull;
    if (entry == null) return;
    RomanUrduBridge.teach(entry: entry, probe: probe);
    widget.store.updateKnowledge(entry);
    _dirty.remove('alt-${entry.id}');
    _c['alt-${entry.id}']?.text = entry.altPhrasings;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Roman Urdu words taught. The bridge re-checked your bot.',
        ),
      ),
    );
  }

  /// Privacy Shield: everything taught to the bot travels inside
  /// the copied embed code, so a CNIC, IBAN, card number, password
  /// or internal note pasted into an answer would be readable by
  /// every visitor. The shield scans exactly what gets published,
  /// shows each risky item masked, and hides it in one tap.
  Widget _privacyShield() {
    final report = PrivacyGuard.evaluate(business: b, knowledge: qa);
    final gradeColor = report.findings.isEmpty
        ? AppColors.mint
        : report.criticalCount > 0
        ? AppColors.rust
        : AppColors.amber;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: gradeColor.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(
                  value: report.score / 100,
                  label: 'Privacy',
                  size: 86,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Privacy Shield',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          LiveDot(),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 24),
                      ),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Your answers travel inside the embed code, so '
                        'anything private in them can be read by visitors. '
                        'Scanned ${report.scannedCount} published text '
                        'pieces — contact email, phone and WhatsApp are '
                        'meant to be public and are never flagged.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (report.findings.isEmpty)
                  const Pill(
                    label: 'Nothing private found',
                    color: AppColors.mint,
                    icon: Icons.shield_rounded,
                  ),
                if (report.criticalCount > 0)
                  Pill(
                    label: '${report.criticalCount} must hide',
                    color: AppColors.rust,
                    icon: Icons.lock_rounded,
                  ),
                if (report.warningCount > 0)
                  Pill(
                    label: '${report.warningCount} check first',
                    color: AppColors.amber,
                    icon: Icons.visibility_rounded,
                  ),
              ],
            ),
            if (report.findings.isNotEmpty) ...[
              const SizedBox(height: 13),
              for (var i = 0; i < report.findings.length; i++)
                ScrollReveal(
                  key: ValueKey(
                    'privacy-${report.findings[i].kind}-${report.findings[i].masked}-$i',
                  ),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _privacyRow(report.findings[i]),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _privacyRow(PrivacyFinding finding) {
    final critical = finding.severity == PrivacySeverity.critical;
    final color = critical ? AppColors.rust : AppColors.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                critical ? Icons.lock_rounded : Icons.visibility_off_rounded,
                color: color,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '${finding.kind.label}  ${finding.masked}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              'Found in ${finding.sourceLabel}. ${finding.kind.advice}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: FilledButton.icon(
              onPressed: () => _hidePrivate(finding),
              icon: const Icon(Icons.shield_rounded, size: 16),
              label: const Text('Hide this from visitors'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _hidePrivate(PrivacyFinding finding) {
    final changed = PrivacyGuard.hide(
      business: b,
      knowledge: qa,
      finding: finding,
    );
    if (!changed) return;
    if (finding.entryId != null) {
      final entry = qa.where((e) => e.id == finding.entryId).firstOrNull;
      if (entry != null) {
        widget.store.updateKnowledge(entry);
        _dirty.remove('a-${entry.id}');
        _c['a-${entry.id}']?.text = entry.answer;
        _dirty.remove('q-${entry.id}');
        _c['q-${entry.id}']?.text = entry.question;
      }
    } else {
      _save();
      const keys = {
        'about': 'about',
        'greeting': 'welcome',
        'importantInfo': 'info',
        'locationHours': 'loc',
        'links': 'links',
        'fallback': 'fallback',
      };
      final values = {
        'about': b.about,
        'greeting': b.greeting,
        'importantInfo': b.importantInfo,
        'locationHours': b.locationHours,
        'links': b.links,
        'fallback': b.fallback,
      };
      final key = keys[finding.field];
      if (key != null) {
        _dirty.remove(key);
        _c[key]?.text = values[finding.field] ?? '';
        if (finding.field == 'greeting') s.welcomeText = b.greeting;
      }
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Hidden from visitors. Privacy Shield re-checked your bot — '
          'copy the embed code again before publishing.',
        ),
      ),
    );
  }

  /// Link Doctor: visitors tap the links inside answers, buttons
  /// and contact details, and one mistyped or placeholder link
  /// quietly loses them. It checks exactly what gets published,
  /// names each problem in plain English, and fixes the certain
  /// ones (missing https://, spaces, mistyped start) in one tap.
  Widget _linkDoctor() {
    final report = LinkDoctor.evaluate(business: b, knowledge: qa);
    final gradeColor = report.checkedCount == 0
        ? AppColors.muted
        : report.findings.isEmpty
        ? AppColors.mint
        : report.brokenCount > 0
        ? AppColors.rust
        : AppColors.amber;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: gradeColor.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RingGauge(value: report.score / 100, label: 'Links', size: 86),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Link Doctor',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          LiveDot(),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AnimatedCount(
                        value: report.score.toDouble(),
                        format: (v) => '${v.round()} / 100',
                        style: AppColors.display(size: 24),
                      ),
                      Text(
                        report.grade,
                        style: TextStyle(
                          color: gradeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        report.checkedCount == 0
                            ? 'Add your website address, contact email, '
                                  'WhatsApp or a button link and Link '
                                  'Doctor will check every tap a '
                                  'visitor can make.'
                            : 'Checked ${report.checkedCount} links and '
                                  'contact details visitors can tap — '
                                  'your website address, useful links, '
                                  'email, WhatsApp, answers and their '
                                  'buttons.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (report.checkedCount > 0 && report.findings.isEmpty)
                  const Pill(
                    label: 'All links look ready',
                    color: AppColors.mint,
                    icon: Icons.link_rounded,
                  ),
                if (report.brokenCount > 0)
                  Pill(
                    label: '${report.brokenCount} broken',
                    color: AppColors.rust,
                    icon: Icons.link_off_rounded,
                  ),
                if (report.warningCount > 0)
                  Pill(
                    label: '${report.warningCount} check first',
                    color: AppColors.amber,
                    icon: Icons.visibility_rounded,
                  ),
                if (report.fixableCount > 0)
                  Pill(
                    label: '${report.fixableCount} fixable in one tap',
                    color: AppColors.emerald,
                    icon: Icons.healing_rounded,
                  ),
              ],
            ),
            if (report.findings.isNotEmpty) ...[
              const SizedBox(height: 13),
              for (var i = 0; i < report.findings.length; i++)
                ScrollReveal(
                  key: ValueKey(
                    'link-${report.findings[i].field}-'
                    '${report.findings[i].found}-$i',
                  ),
                  delay: Duration(milliseconds: 45 * i),
                  rise: 18,
                  child: _linkRow(report.findings[i]),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _linkRow(LinkFinding finding) {
    final broken = finding.severity == LinkSeverity.broken;
    final color = broken ? AppColors.rust : AppColors.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                broken ? Icons.link_off_rounded : Icons.link_rounded,
                color: color,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '${finding.kind.label}: ${finding.found}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              'Found in ${finding.sourceLabel}. ${finding.kind.advice}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
          if (finding.fixable) ...[
            const SizedBox(height: 7),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Will become: ${finding.fixed}',
                    style: const TextStyle(
                      color: AppColors.emerald,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 7),
                  FilledButton.icon(
                    onPressed: () => _fixLink(finding),
                    icon: const Icon(Icons.healing_rounded, size: 16),
                    label: const Text('Fix this link'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _fixLink(LinkFinding finding) {
    final changed = LinkDoctor.fix(
      business: b,
      knowledge: qa,
      finding: finding,
    );
    if (!changed) return;
    if (finding.entryId != null) {
      final entry = qa.where((e) => e.id == finding.entryId).firstOrNull;
      if (entry != null) {
        widget.store.updateKnowledge(entry);
        _dirty.remove('a-${entry.id}');
        _c['a-${entry.id}']?.text = entry.answer;
        _dirty.remove('url-${entry.id}');
        _c['url-${entry.id}']?.text = entry.buttonUrl;
      }
    } else {
      _save();
      final values = {
        'websiteUrl': ('url', b.websiteUrl),
        'links': ('links', b.links),
        'contactEmail': ('email', b.contactEmail),
      };
      final target = values[finding.field];
      if (target != null) {
        _dirty.remove(target.$1);
        _c[target.$1]?.text = target.$2;
      }
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Link fixed. Link Doctor re-checked your bot — copy the '
          'embed code again before publishing.',
        ),
      ),
    );
  }

  Widget _publish() {
    final snippet = widget.store.embedSnippetFor(b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Where is your website built?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _platforms)
              ChoiceChip(
                label: Text(p),
                selected: b.platform == p,
                onSelected: (_) {
                  b.platform = p;
                  _save();
                  setState(() {});
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Add it to your ${b.platform} website:',
          style: AppColors.heading(size: 15),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _guide(b.platform).length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: AppColors.emerald,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_guide(b.platform)[i])),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.emeraldDeep,
            borderRadius: BorderRadius.circular(14),
          ),
          child: SelectableText(
            snippet,
            style: const TextStyle(
              color: Color(0xFFD8EDE3),
              fontSize: 11.5,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 12),
        GradientButton(
          label: 'Copy embed code',
          icon: Icons.copy_rounded,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: snippet));
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Code copied. Paste it into your website, then publish.',
                  ),
                ),
              );
            }
          },
        ),
        const SizedBox(height: 10),
        const Text(
          'Changed an answer later? Edit it above, copy the new code, and paste it over the old code on your website.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        _backupVault(),
      ],
    );
  }

  /// Bot Backup Vault: copy a portable, safety-coded copy of this
  /// bot, or paste one back and restore it after seeing a preview.
  Widget _backupVault() {
    final answered = qa.where((e) => e.answer.trim().isNotEmpty).length;
    final preview = _backupPreview;
    return ScrollReveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.amberLight.withValues(alpha: 0.45),
          ),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.amberLight.withValues(alpha: 0.18),
                    border: Border.all(color: AppColors.amberLight),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: AppColors.amberLight,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bot Backup Vault',
                        style: AppColors.display(size: 20, color: Colors.white),
                      ),
                      const Text(
                        'Keep a safe copy of your bot. Restore it on any device.',
                        style: TextStyle(
                          color: Color(0xFFD8EDE3),
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const LiveDot(),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _vaultStat(
                  Icons.question_answer_rounded,
                  answered,
                  'answers saved',
                ),
                _vaultStat(
                  Icons.bolt_rounded,
                  b.suggestedQuestions.length,
                  'quick questions',
                ),
                _vaultStat(
                  Icons.palette_rounded,
                  1,
                  MascotVariants.byId(b.mascotVariant).label,
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Copy the backup and keep it in a note or email it to yourself. It holds your website details, every answer and the widget look — never your leads.',
              style: TextStyle(
                color: Color(0xFFD8EDE3),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            GradientButton(
              label: 'Copy my backup',
              icon: Icons.content_copy_rounded,
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: widget.store.exportBackup()),
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Backup copied. Keep it somewhere safe, like a note or an email to yourself.',
                      ),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Restore a backup',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Paste a backup below and check it first. Nothing changes until you tap Restore.',
              style: TextStyle(
                color: Color(0xFFD8EDE3),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _backupCtl,
              minLines: 3,
              maxLines: 5,
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration(
                hintText: 'Paste your BotStudio backup here…',
                filled: true,
                fillColor: AppColors.ivory,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) {
                if (_backupPreview != null || _backupError != null) {
                  setState(() {
                    _backupPreview = null;
                    _backupError = null;
                  });
                }
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: _checkBackup,
                  icon: const Icon(Icons.fact_check_rounded, size: 18),
                  label: const Text('Check backup'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.amberLight),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                  ),
                ),
                if (preview != null)
                  FilledButton.icon(
                    onPressed: () => _confirmRestore(preview),
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Restore this backup'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amberLight,
                      foregroundColor: AppColors.emeraldDeep,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                    ),
                  ),
              ],
            ),
            if (_backupError != null) ...[
              const SizedBox(height: 12),
              FadeSlideIn(
                key: ValueKey(_backupError),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1E8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.rust),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.rust,
                        size: 19,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _backupError!,
                          style: const TextStyle(
                            color: AppColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (preview != null) ...[
              const SizedBox(height: 12),
              FadeSlideIn(
                key: ValueKey(preview.summary),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.ivory,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MascotVariantMark(
                            variantId: preview.mascotVariant,
                            size: 38,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  preview.summary,
                                  style: AppColors.heading(size: 15),
                                ),
                                Text(
                                  preview.exportedAt == null
                                      ? 'Backup date not recorded'
                                      : 'Saved on ${preview.exportedAt!.day}/${preview.exportedAt!.month}/${preview.exportedAt!.year}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          if (preview.checksumOk)
                            const Pill(
                              label: 'Safety code OK',
                              color: AppColors.mint,
                              icon: Icons.verified_rounded,
                            ),
                          Pill(
                            label:
                                '${preview.answeredCount}/${preview.questionCount} answered',
                            color: AppColors.emerald,
                            icon: Icons.question_answer_rounded,
                          ),
                          Pill(
                            label:
                                '${preview.quickQuestionCount} quick questions',
                            color: AppColors.emerald,
                            icon: Icons.bolt_rounded,
                          ),
                          Pill(
                            label: preview.platform,
                            color: AppColors.emerald,
                            icon: Icons.language_rounded,
                          ),
                          Pill(
                            label: preview.hasWhatsapp
                                ? 'WhatsApp included'
                                : 'No WhatsApp',
                            color: preview.hasWhatsapp
                                ? AppColors.mint
                                : AppColors.amber,
                            icon: Icons.chat_rounded,
                          ),
                          Pill(
                            label: preview.hasEmail
                                ? 'Email included'
                                : 'No email',
                            color: preview.hasEmail
                                ? AppColors.mint
                                : AppColors.amber,
                            icon: Icons.mail_rounded,
                          ),
                        ],
                      ),
                      for (final warning in preview.warnings) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.amber,
                              size: 17,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                warning,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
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
            ],
          ],
        ),
      ),
    );
  }

  Widget _vaultStat(IconData icon, int value, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: AppColors.amberLight.withValues(alpha: 0.4)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.amberLight),
        const SizedBox(width: 7),
        AnimatedCount(
          value: value.toDouble(),
          format: (v) => '${v.round()}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFFD8EDE3), fontSize: 12.5),
          ),
        ),
      ],
    ),
  );

  void _checkBackup() {
    try {
      final preview = widget.store.inspectBackup(_backupCtl.text);
      setState(() {
        _backupPreview = preview;
        _backupError = null;
      });
    } on FormatException catch (e) {
      setState(() {
        _backupPreview = null;
        _backupError = e.message;
      });
    }
  }

  Future<void> _confirmRestore(BackupPreview preview) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: Text(
          '${preview.summary} will replace your current website details, answers and widget look. Your leads stay as they are.\n\nTip: copy your current backup first if you may want it back.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    widget.store.restoreBackup(preview);
    setState(() {
      // Fresh controllers so every field shows the restored values.
      _c.clear();
      _dirty.clear();
      _collapsedQa.clear();
      _testReport = null;
      _testAddedKeys.clear();
      _backupPreview = null;
      _backupError = null;
      _backupCtl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Backup restored: ${preview.summary}. Copy the new embed code to update your website.',
        ),
      ),
    );
  }
}

/// Live visitor preview: exactly what the website bubble feels like.
class _PreviewPanel extends StatefulWidget {
  const _PreviewPanel({required this.store, required this.onFixAnswer});
  final ChatbotStore store;
  final VoidCallback onFixAnswer;

  @override
  State<_PreviewPanel> createState() => _PreviewPanelState();
}

class _PreviewPanelState extends State<_PreviewPanel> {
  final List<(bool, String)> _msgs = [];
  final _input = TextEditingController();
  bool _lastUnanswered = false;

  Business get b => widget.store.activeBusiness;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _ask(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    final reply = const ChatBrain().respond(
      q,
      business: b,
      knowledge: widget.store.knowledgeFor(b.id),
    );
    setState(() {
      _msgs.add((true, q));
      _msgs.add((false, reply.text));
      _lastUnanswered = !reply.answered;
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild on every store change: typing or selecting any field
    // updates this preview instantly, with no save or refresh.
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => _panel(),
    );
  }

  Widget _panel() {
    final s = widget.store.widgetSettingsFor(b.id);
    final accent = Color(s.accentColorValue);
    return Container(
      constraints: const BoxConstraints(maxHeight: 720),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(accent, const Color(0xFF052E27), 0.35)!,
            const Color(0xFF052E27),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                MascotVariantMark(variantId: b.mascotVariant, size: 46),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${b.botName} · ${b.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Online · replies instantly',
                        style: TextStyle(
                          color: Color(0xFFBFE3D2),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Flexible(
                  child: Pill(
                    label: 'Live preview',
                    color: AppColors.amberLight,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              children: [
                _bubble(
                  false,
                  s.welcomeText
                      .replaceAll('My Business', b.name)
                      .replaceAll('My Website', b.name),
                ),
                for (final (mine, text) in _msgs) _bubble(mine, text),
                if (_lastUnanswered)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton.icon(
                      onPressed: widget.onFixAnswer,
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Fix this answer'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.amberLight,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final q in b.suggestedQuestions.take(4))
                  ActionChip(label: Text(q), onPressed: () => _ask(q)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    onSubmitted: _ask,
                    decoration: const InputDecoration(
                      hintText: 'Type your question…',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _ask(_input.text),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amberLight,
                    foregroundColor: AppColors.emeraldDeep,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(14),
                  ),
                  child: const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Row(
              children: [
                if (s.position == WidgetPosition.left) ...[
                  MascotVariantMark(variantId: b.mascotVariant, size: 30),
                  const SizedBox(width: 7),
                ],
                const Spacer(),
                Flexible(
                  child: Text(
                    s.position == WidgetPosition.left
                        ? 'Bubble: bottom left'
                        : 'Bubble: bottom right',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFBFE3D2),
                      fontSize: 11.5,
                    ),
                  ),
                ),
                if (s.position == WidgetPosition.right) ...[
                  const SizedBox(width: 7),
                  const SizedBox(width: 7),
                  MascotVariantMark(variantId: b.mascotVariant, size: 30),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(bool mine, String text) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      constraints: const BoxConstraints(maxWidth: 300),
      decoration: BoxDecoration(
        color: mine ? AppColors.amberLight : const Color(0xFF12594A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: mine ? AppColors.emeraldDeep : Colors.white,
          fontWeight: mine ? FontWeight.w600 : FontWeight.w400,
          height: 1.35,
        ),
      ),
    ),
  );
}
