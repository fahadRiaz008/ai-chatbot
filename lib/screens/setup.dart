import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brain/chat_brain.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Onboarding / setup wizard — ONE generic chatbot, made yours:
/// 1 type (incl. Other + custom name), 2 names/greeting/colour/
/// WhatsApp/mascot, 3 own Q&A (starter suggestions optional),
/// 4 test the bot, 5 connect guide for your own website.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.store});
  final ChatbotStore store;
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int _step = 0;
  late BusinessType _type;
  late final TextEditingController _customType;
  late final TextEditingController _businessName;
  late final TextEditingController _botName;
  late final TextEditingController _owner;
  late final TextEditingController _greeting;
  late final TextEditingController _whatsapp;
  late int _color;
  late String _mascot;
  final _q = TextEditingController();
  final _a = TextEditingController();
  final _testInput = TextEditingController();
  final List<(bool, String)> _testChat = [];

  ChatbotStore get store => widget.store;
  Business get mine => store.businesses.firstWhere((b) => b.id == 'mine');

  static const _stepTitles = [
    'Business type',
    'Naam aur rang',
    'Apnay sawal-jawab',
    'Bot test karo',
    'Website par lagao',
  ];

  static const _starters = <BusinessType, List<(String, String)>>{
    BusinessType.school: [
      ('Fees kitni hai?', 'Monthly fees Rs 3,500 hai.'),
      ('Admission kaise ho?', 'Office visit karke form bhar dein.'),
      ('Timings kya hain?', 'Monday–Saturday, 8:00 AM – 2:30 PM.'),
    ],
    BusinessType.clinic: [
      ('Appointment kaise milegi?', 'Call karke ya yahan number de kar.'),
      ('Doctor timings?', 'Shaam 5 se raat 10 bajay tak.'),
      ('Consultation fee?', 'Consultation fee Rs 1,500 hai.'),
    ],
    BusinessType.restaurant: [
      ('Menu mein kya hai?', 'Karahi, biryani, BBQ aur fast food.'),
      ('Delivery hai?', 'Ji, 45 minute mein home delivery.'),
      (
        'Table book karna hai',
        'Naam aur number dein, table reserve kar denge.'
      ),
    ],
    BusinessType.shop: [
      ('Price kya hai?', 'Product ka naam likhein, price bata dunga.'),
      ('Stock hai?', 'Ji, zyada tar items stock mein hain.'),
      ('Delivery hai?', 'Ji, shehar mein same-day delivery.'),
    ],
    BusinessType.other: [
      ('Price kya hai?', 'Hamari prices kaam ke hisaab se hoti hain.'),
      ('Timings kya hain?', 'Monday–Saturday, 9 AM – 8 PM.'),
      ('Location kahan hai?', 'Hum main road par hain, asaan location.'),
    ],
  };

  @override
  void initState() {
    super.initState();
    final b = mine;
    _type = b.type;
    _customType = TextEditingController(text: b.customTypeName);
    _businessName = TextEditingController(text: b.name);
    _botName = TextEditingController(text: b.botName);
    _owner = TextEditingController(text: b.ownerName);
    _greeting = TextEditingController(text: b.greeting);
    _whatsapp = TextEditingController(text: b.ownerWhatsapp);
    _color = b.colorValue;
    _mascot = b.mascotVariant;
  }

  void _save({bool quiet = false}) {
    final b = mine;
    b
      ..type = _type
      ..customTypeName = _customType.text.trim()
      ..name =
          _businessName.text.trim().isEmpty ? b.name : _businessName.text.trim()
      ..botName =
          _botName.text.trim().isEmpty ? b.botName : _botName.text.trim()
      ..ownerName =
          _owner.text.trim().isEmpty ? b.ownerName : _owner.text.trim()
      ..greeting = _greeting.text.trim()
      ..ownerWhatsapp = ChatbotStore.normalizeWhatsapp(_whatsapp.text).isEmpty
          ? _whatsapp.text.trim()
          : ChatbotStore.normalizeWhatsapp(_whatsapp.text)
      ..colorValue = _color
      ..mascotVariant = _mascot;
    store.selectBusiness('mine');
    store.updateBusiness(b);
    if (!quiet && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save ho gaya!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final answers = store.knowledgeFor('mine');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Apna chatbot banao'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AuroraBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _progress(),
                    const SizedBox(height: 18),
                    FadeSlideIn(
                      key: ValueKey(_step),
                      child: switch (_step) {
                        0 => _stepType(),
                        1 => _stepDetails(),
                        2 => _stepAnswers(answers),
                        3 => _stepTest(),
                        _ => _stepConnect(),
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (_step > 0)
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _step--),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Peeche'),
                          ),
                        const Spacer(),
                        if (_step < 4)
                          GradientButton(
                            label: 'Agla step',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: () {
                              _save(quiet: true);
                              setState(() => _step++);
                            },
                          )
                        else
                          GradientButton(
                            label: 'Ho gaya, Home chalo',
                            icon: Icons.home_rounded,
                            onPressed: () {
                              _save(quiet: true);
                              Navigator.of(context).pop();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            MascotVariantMark(variantId: _mascot, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step ${_step + 1} of 5 · ${_stepTitles[_step]}',
                    style: AppColors.heading(size: 18),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Ek hi generic chatbot — type, naam, jawab sab tumhara.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < 5; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: i <= _step ? AppColors.accentGradient : null,
                    color: i <= _step ? null : AppColors.stroke,
                  ),
                ),
              ),
              if (i < 4) const SizedBox(width: 7),
            ],
          ],
        ),
      ],
    );
  }

  Widget _card(String title, String subtitle, Widget child) => SectionCard(
        title: title,
        subtitle: subtitle,
        child: child,
      );

  Widget _stepType() {
    return _card(
      'Tumhara business kis type ka hai?',
      'School, clinic, restaurant, shop — ya Other mein apna type likho',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final t in BusinessType.values)
                ChoiceChip(
                  avatar: Icon(businessIcon(t),
                      size: 17,
                      color: _type == t ? Colors.white : AppColors.muted),
                  label: Text(t.label),
                  selected: _type == t,
                  selectedColor: AppColors.emerald,
                  labelStyle: TextStyle(
                    color: _type == t ? Colors.white : AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _type = t),
                ),
            ],
          ),
          if (_type == BusinessType.other) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _customType,
              decoration: const InputDecoration(
                labelText: 'Apna type likho',
                hintText: 'Salon, Academy, Property, Workshop…',
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text(
            'Examples/templates Home par neechay milenge — asal bot yehi tumhara apna hoga.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _stepDetails() {
    return _card(
      'Naam, greeting, rang, WhatsApp, mascot',
      'Jo yahan likho ge, customer ko chat mein wahi dikhega',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
              controller: _businessName,
              decoration: const InputDecoration(labelText: 'Business name')),
          const SizedBox(height: 12),
          TextField(
              controller: _botName,
              decoration: const InputDecoration(labelText: 'Bot name')),
          const SizedBox(height: 12),
          TextField(
              controller: _owner,
              decoration:
                  const InputDecoration(labelText: 'Your name (owner)')),
          const SizedBox(height: 12),
          TextField(
            controller: _greeting,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Greeting message',
              helperText: 'Pehla message jo har customer dekhega',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _whatsapp,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Owner WhatsApp number',
              hintText: '0319-4432153',
              helperText: 'Website leads seedha is WhatsApp par ayengi',
            ),
          ),
          const SizedBox(height: 16),
          const Text('Bot colour',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in const [
                0xFF0B5D4E,
                0xFF073F35,
                0xFFC98A1B,
                0xFFB45309,
                0xFF0E6E63,
                0xFF14532D,
                0xFF4A5A55,
                0xFF14201C,
              ])
                InkWell(
                  onTap: () => setState(() => _color = c),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c ? AppColors.ink : Colors.white,
                        width: _color == c ? 3.5 : 2,
                      ),
                    ),
                    child: _color == c
                        ? const Icon(Icons.check_rounded, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('Mascot chuno',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          const Text('Jo pasand aye wahi website bubble par ayega',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MascotVariantMark(
                            variantId: v.id, size: 62, still: _mascot != v.id),
                        const SizedBox(height: 7),
                        Text(v.label,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                MascotVariantMark(variantId: _mascot, size: 54),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _businessName.text.isEmpty
                            ? 'My Business'
                            : _businessName.text,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      Text(
                        '${_botName.text.isEmpty ? 'Nova' : _botName.text} · Online, replies instantly',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _greeting.text.isEmpty
                            ? 'Assalam o alaikum!'
                            : _greeting.text,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepAnswers(List<KnowledgeEntry> answers) {
    final starters = _starters[_type] ?? _starters[BusinessType.other]!;
    return _card(
      'Apnay sawal-jawab khud likho',
      'Starter suggestions optional hain — tap karo to add ho jayenge, phir edit kar lena',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (q, a) in starters)
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 16),
                  label: Text(q),
                  onPressed: () {
                    store.addKnowledge(
                      businessId: 'mine',
                      category: 'General',
                      question: q,
                      answer: a,
                      keywords: ChatBrain.tokenize(q),
                    );
                    setState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _q,
            decoration: const InputDecoration(
              labelText: 'Sawal (customer kya poochega?)',
              hintText: 'Fees kitni hai?',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _a,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Jawab (bot kya bolega?)',
              hintText: 'Monthly fees Rs 3,500 hai.',
            ),
          ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'Jawab add karo',
            icon: Icons.add_rounded,
            onPressed: () {
              if (_q.text.trim().isEmpty || _a.text.trim().isEmpty) return;
              store.addKnowledge(
                businessId: 'mine',
                category: 'General',
                question: _q.text.trim(),
                answer: _a.text.trim(),
                keywords: ChatBrain.tokenize(_q.text),
              );
              _q.clear();
              _a.clear();
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          if (answers.isEmpty)
            const Text('Abhi koi jawab nahi — pehla jawab upar se add karo.',
                style: TextStyle(color: AppColors.muted))
          else
            for (final e in answers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.question_answer_rounded,
                    color: AppColors.emerald),
                title: Text(e.question,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(e.answer),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () {
                    store.deleteKnowledge(e.id);
                    setState(() {});
                  },
                ),
              ),
        ],
      ),
    );
  }

  Widget _stepTest() {
    return _card(
      'Bot ko customer ban kar test karo',
      'Apna sawal poochho — bot tumharay likhay jawab dega',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_testChat.isEmpty)
            const Text('Misal: "Fees kitni hai?" likh kar bhejo.',
                style: TextStyle(color: AppColors.muted)),
          for (final (isUser, text) in _testChat)
            Align(
              alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                constraints: const BoxConstraints(maxWidth: 440),
                decoration: BoxDecoration(
                  color: isUser ? AppColors.amberLight : AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(text),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _testInput,
                  decoration:
                      const InputDecoration(hintText: 'Apna sawal likho…'),
                  onSubmitted: (_) => _sendTest(),
                ),
              ),
              const SizedBox(width: 10),
              GradientButton(
                label: 'Bhejo',
                icon: Icons.send_rounded,
                onPressed: _sendTest,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _sendTest() {
    final q = _testInput.text.trim();
    if (q.isEmpty) return;
    _save(quiet: true);
    final reply = const ChatBrain().respond(
      q,
      business: mine,
      knowledge: store.knowledgeFor('mine'),
    );
    setState(() {
      _testChat.add((true, q));
      _testChat.add((false, reply.text));
      _testInput.clear();
    });
  }

  Widget _stepConnect() {
    final snippet = store.embedSnippetFor(mine);
    const steps = [
      'Neeche wala code Copy karo — tumharay jawab, rang, mascot aur WhatsApp number is ke andar hain.',
      'Apni website kholo: custom HTML / Flutter web — </body> se pehle paste; WordPress — theme footer ya Custom HTML block; Shopify — theme.liquid mein </body> se pehle.',
      'Save / Publish karo.',
      'Apni website refresh karo — neechay corner mein tumhara mascot bubble aa jayega, click karke test kar lo.',
      'Visitor naam/number de to "Send on WhatsApp" se lead seedha tumharay WhatsApp par ayegi.',
      'Jawab badla? BotStudio se naya code copy karke puranay par paste kar do.',
    ];
    return _card(
      'Apni website par lagao',
      'WordPress, Shopify, custom HTML — kisi bhi apni website par',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.amber,
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                      child:
                          Text(steps[i], style: const TextStyle(height: 1.5))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgDeep,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.stroke),
            ),
            child: SelectableText(
              snippet,
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 11.5, height: 1.55),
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
                          'Code copy ho gaya — website par paste kar do.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
