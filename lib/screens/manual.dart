import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';

/// Complete in-app user manual — English first, اردو (RTL) toggle.
/// The language choice is remembered for next time.
/// Every section: numbered steps, a worked example, and a
/// "Take me there / وہاں لے چلو" button that jumps to that screen.
class ManualScreen extends StatefulWidget {
  const ManualScreen({
    super.key,
    required this.onNavigate,
    required this.onOpenCustomers,
  });

  /// Shell page index: 0 Home, 1 Try, 2 Answers, 3 Customers,
  /// 4 Reports, 5 My Shop, 6 Manual.
  final ValueChanged<int> onNavigate;
  final ValueChanged<int> onOpenCustomers;

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _Section {
  const _Section({
    required this.icon,
    required this.titleEn,
    required this.titleUr,
    required this.introEn,
    required this.introUr,
    required this.stepsEn,
    required this.stepsUr,
    required this.exampleEn,
    required this.exampleUr,
    required this.go,
  });

  final IconData icon;
  final String titleEn;
  final String titleUr;
  final String introEn;
  final String introUr;
  final List<String> stepsEn;
  final List<String> stepsUr;
  final String exampleEn;
  final String exampleUr;

  /// Where "Take me there" goes: page index, or -1/-2/-3 for
  /// Customers chats / leads / widget.
  final int go;
}

const _sections = <_Section>[
  _Section(
    icon: Icons.edit_note_rounded,
    titleEn: '1. Basics',
    titleUr: '۱۔ بنیادی معلومات',
    introEn: 'One simple form builds your chatbot. It saves automatically as you type — there is no Save button to remember.',
    introUr: 'ایک آسان فارم سے آپ کا چیٹ بوٹ بنتا ہے۔ لکھتے ہی خود محفوظ ہو جاتا ہے — محفوظ کرنے کا بٹن یاد رکھنے کی ضرورت نہیں۔',
    stepsEn: [
      'Write your website name — a business, a personal site, a portfolio, anything.',
      'Add your website URL if you have one (optional).',
      'Write what the website is about in one or two lines.',
      'Name your bot and write its welcome message in your own words.',
    ],
    stepsUr: [
      'اپنی ویب سائٹ کا نام لکھیں — کاروبار ہو، ذاتی سائٹ ہو یا پورٹ فولیو، کوئی بھی۔',
      'اگر ویب سائٹ کا پتہ ہے تو لکھیں (اختیاری ہے)۔',
      'ایک دو سطروں میں لکھیں کہ ویب سائٹ کس بارے میں ہے۔',
      'بوٹ کا نام رکھیں اور خوش آمدید کا پیغام اپنے الفاظ میں لکھیں۔',
    ],
    exampleEn: 'Example: Website "Bright Smile Dental", bot "Nova", welcome "Hello! Ask me about appointments and prices."',
    exampleUr: 'مثال: ویب سائٹ "برائٹ سمائل ڈینٹل"، بوٹ "نووا"، خوش آمدید "السلام علیکم! اپائنٹمنٹ اور قیمت کے بارے میں پوچھیں۔"',
    go: 0,
  ),
  _Section(
    icon: Icons.language_rounded,
    titleEn: '2. Your Website',
    titleUr: '۲۔ آپ کی ویب سائٹ',
    introEn: 'The important information visitors ask about, plus how they can reach you.',
    introUr: 'وہ اہم معلومات جو آنے والے پوچھتے ہیں، اور آپ سے رابطے کا طریقہ۔',
    stepsEn: [
      'Write important information: prices, services, offers.',
      'Add contact email and phone number.',
      'Write your WhatsApp number — visitor leads will open in your WhatsApp.',
      'Add location, opening hours and useful links.',
    ],
    stepsUr: [
      'اہم معلومات لکھیں: قیمتیں، خدمات، آفرز۔',
      'رابطے کا ای میل اور فون نمبر لکھیں۔',
      'اپنا واٹس ایپ نمبر لکھیں — آنے والوں کی لیڈز آپ کے واٹس ایپ میں کھلیں گی۔',
      'پتہ، اوقات اور مفید لنکس شامل کریں۔',
    ],
    exampleEn: 'Example: WhatsApp 0319 4432153 — a visitor who leaves their number is handed straight to this WhatsApp.',
    exampleUr: 'مثال: واٹس ایپ ۰۳۱۹ ۴۴۳۲۱۵۳ — نمبر دینے والا سیدھا اسی واٹس ایپ پر بھیج دیا جائے گا۔',
    go: 0,
  ),
  _Section(
    icon: Icons.help_outline_rounded,
    titleEn: '3. Questions & Answers',
    titleUr: '۳۔ سوال اور جواب',
    introEn:
        'Teach the bot at least 3 answers. It replies in your exact words.',
    introUr:
        'بوٹ کو کم از کم ۳ جواب سکھائیں۔ وہ آپ کے ہی الفاظ میں جواب دے گا۔',
    stepsEn: [
      'Tap a suggestion chip to add that question, or tap "Add a question".',
      'Or use the Bulk Q&A Importer: paste many Q:/A: pairs at once, tap "Check my paste", then add every ready answer in one tap. Questions your bot already knows are skipped.',
      'Write the answer visitors should see.',
      'Check the Answer Polish Studio: it previews safe tidies (spacing, punctuation, ALL-CAPS) and flags short answers or missing next steps. Tap "Polish" to apply — your meaning never changes.',
      'Add other ways visitors may ask, e.g. price, charges, rate.',
      'Optionally add a button label and link under an answer.',
      'Write what the bot should say when it does not know.',
    ],
    stepsUr: [
      'تجویز والے سوال کو دبا کر شامل کریں، یا "سوال شامل کریں" دبائیں۔',
      'یا بلک درآمد استعمال کریں: بہت سے سوال جواب ایک ساتھ چسپاں کریں، جانچیں، پھر تیار جواب ایک ہی دباؤ میں شامل کریں۔ جو سوال بوٹ پہلے سے جانتا ہے وہ چھوڑ دیے جاتے ہیں۔',
      'وہ جواب لکھیں جو آنے والوں کو نظر آنا چاہیے۔',
      'جواب پالش اسٹوڈیو دیکھیں: یہ محفوظ درستگیاں پہلے دکھاتا ہے اور چھوٹے جواب یا اگلے قدم کی کمی بتاتا ہے۔ لگانے کے لیے پالش دبائیں — آپ کا مطلب کبھی نہیں بدلتا۔',
      'وہ الفاظ بھی لکھیں جن سے لوگ پوچھ سکتے ہیں، مثلاً قیمت، چارجز، ریٹ۔',
      'چاہیں تو جواب کے نیچے بٹن اور لنک بھی لگائیں۔',
      'لکھیں کہ جب بوٹ کو جواب نہ آئے تو وہ کیا کہے۔',
    ],
    exampleEn: 'Example: Question "How much does it cost?" Answer "Prices start from Rs 2,500. Leave your number for an exact quote."',
    exampleUr: 'مثال: سوال "قیمت کتنی ہے؟" جواب "قیمتیں ۲،۵۰۰ روپے سے شروع ہیں۔ درست قیمت کے لیے نمبر چھوڑ دیں۔"',
    go: 0,
  ),
  _Section(
    icon: Icons.palette_rounded,
    titleEn: '4. Appearance',
    titleUr: '۴۔ شکل و صورت',
    introEn: 'Choose one of 6 assistant mascots (Sweet Bubble, Helmet Companion, Glass Orb, Bot Friend, Star Comet, Headphones Bubble), a colour, the bubble position and quick questions. The mascot you pick is exactly what visitors see on your website.',
    introUr:
        '۶ ماسکوٹس میں سے ایک چنیں، رنگ، ببل کی جگہ اور تیار سوال مقرر کریں۔',
    stepsEn: [
      'Tap a mascot — the live preview changes immediately.',
      'Pick a bot colour and bottom-left or bottom-right position.',
      'Write up to 4 quick questions visitors can tap.',
      'Check Smart Quick Questions: every chip is tested against your bot, and the best four from your own answers can be put on in one tap — or swap a single chip in.',
      'Set the bubble label, e.g. "Chat with us".',
    ],
    stepsUr: [
      'ماسکوٹ دبائیں — لائیو پیش نظارہ فوراً بدل جائے گا۔',
      'بوٹ کا رنگ اور نیچے بائیں یا دائیں جگہ چنیں۔',
      'زیادہ سے زیادہ ۴ تیار سوال لکھیں جو آنے والے دبا سکیں۔',
      'اسمارٹ تیار سوال دیکھیں: ہر چپ بوٹ پر آزمائی جاتی ہے اور آپ کے اپنے جوابوں میں سے بہترین چار ایک دباؤ میں لگ سکتے ہیں۔',
      'ببل کا نام مقرر کریں، مثلاً "ہم سے بات کریں"۔',
    ],
    exampleEn: 'Example: Sweet Bubble mascot, emerald colour, bottom right — or Helmet Companion, Glass Orb, Bot Friend, Star Comet, Headphones Bubble.',
    exampleUr: 'مثال: زمردی ماسکوٹ، زمردی رنگ، نیچے دائیں — بوٹ اسٹوڈیو کی پہچان والی شکل۔',
    go: 0,
  ),
  _Section(
    icon: Icons.chat_bubble_rounded,
    titleEn: '5. Test Your Bot',
    titleUr: '۵۔ بوٹ آزمائیں',
    introEn: 'Chat like a visitor in the live preview before you publish.',
    introUr: 'شائع کرنے سے پہلے لائیو پیش نظارے میں آنے والے کی طرح بات کریں۔',
    stepsEn: [
      'Check the readiness list: name, 3 answers, WhatsApp, welcome message.',
      'Tap a quick question or type your own in the preview.',
      'If an answer is wrong or missing, tap "Fix this answer" and edit it in step 3.',
      'Test again until every answer sounds right.',
      'Check Confusion Guard: every question you taught is asked to the real bot, and any answer that steals another answer\'s question is named with the shared words behind the mix-up. Tap "Add distinguishing words" to help the bot tell them apart.',
      'Check the Roman Urdu Bridge: each answer is asked in Roman Urdu the way visitors really type ("Fees kitni hai?"). If the bot cannot reach an answer, tap "Teach Roman Urdu words" and it learns them in one tap.',
      'Check the Privacy Shield: your answers travel inside the embed code, so a CNIC, bank IBAN, card number, password or internal staff note pasted into an answer could be read by visitors. Risky items are shown masked — tap "Hide this from visitors" to remove each one before publishing.',
      'Check Link Doctor: every link a visitor can tap — website address, useful links, contact email, WhatsApp, answer links and buttons — is checked for placeholders, missing https://, spaces and mistyped starts. Tap "Fix this link" for the safe corrections; placeholder links and wrong numbers are named for you to replace.',
    ],
    stepsUr: [
      'تیاری کی فہرست دیکھیں: نام، ۳ جواب، واٹس ایپ، خوش آمدید پیغام۔',
      'تیار سوال دبائیں یا پیش نظارے میں اپنا سوال لکھیں۔',
      'جواب غلط یا غائب ہو تو "یہ جواب ٹھیک کریں" دبا کر مرحلہ ۳ میں بدلیں۔',
      'ہر جواب درست ہونے تک دوبارہ آزمائیں۔',
      'کنفیوژن گارڈ دیکھیں: سکھایا گیا ہر سوال اصل بوٹ سے پوچھا جاتا ہے اور جو جواب دوسرے کا سوال چرا لے وہ مشترکہ الفاظ سمیت بتایا جاتا ہے۔ فرق واضح کرنے والے الفاظ ایک دباؤ میں شامل کریں۔',
      'رومن اردو برج دیکھیں: ہر جواب رومن اردو میں پوچھا جاتا ہے جیسے آنے والے واقعی لکھتے ہیں۔ جواب نہ ملے تو ایک دباؤ میں رومن اردو الفاظ سکھا دیں۔',
      'پرائیویسی شیلڈ دیکھیں: آپ کے جواب ایمبیڈ کوڈ کے اندر جاتے ہیں، اس لیے جواب میں لکھا شناختی کارڈ نمبر، بینک آئی بین، کارڈ نمبر، پاس ورڈ یا اندرونی نوٹ آنے والے پڑھ سکتے ہیں۔ خطرناک چیزیں چھپی ہوئی دکھائی جاتی ہیں — شائع کرنے سے پہلے ایک دباؤ میں چھپا دیں۔',
      'لنک ڈاکٹر دیکھیں: ہر وہ لنک جسے آنے والا دبا سکتا ہے — ویب سائٹ کا پتہ، مفید لنک، رابطہ ای میل، واٹس ایپ، جوابوں کے لنک اور بٹن — مثال والے لنک، غائب https://، خالی جگہوں اور غلط آغاز کے لیے جانچا جاتا ہے۔ محفوظ درستگی ایک دباؤ میں کریں؛ مثال والے لنک اور غلط نمبر آپ کو خود بدلنے ہوں گے۔',
    ],
    exampleEn: 'Example: ask "price?" — if the bot gives your saved price answer, visitors will get the same.',
    exampleUr: 'مثال: پوچھیں "قیمت؟" — اگر بوٹ آپ کا محفوظ جواب دے تو آنے والوں کو بھی یہی ملے گا۔',
    go: 0,
  ),
  _Section(
    icon: Icons.rocket_launch_rounded,
    titleEn: '6. Publish / Connect',
    titleUr: '۶۔ شائع کریں / جوڑیں',
    introEn: 'Add the bot to any website. Pick your platform and follow only its steps.',
    introUr: 'بوٹ کسی بھی ویب سائٹ پر لگائیں۔ اپنا پلیٹ فارم چنیں اور صرف اسی کے مراحل پر عمل کریں۔',
    stepsEn: [
      'Choose where your website is built: Custom HTML, WordPress, Shopify, Wix, React, Next.js, Flutter Web or Other.',
      'Tap "Copy embed code" — your answers and settings travel inside the code.',
      'Follow the numbered steps shown for your platform only.',
      'Publish, refresh your website, and tap the mascot bubble to test.',
      'Changed an answer later? Copy the new code and paste it over the old one.',
    ],
    stepsUr: [
      'چنیں کہ آپ کی ویب سائٹ کہاں بنی ہے: کسٹم ایچ ٹی ایم ایل، ورڈپریس، شاپیفائی، وکس، ری ایکٹ، نیکسٹ، فلٹر ویب یا دیگر۔',
      '"ایمبیڈ کوڈ کاپی کریں" دبائیں — آپ کے جواب اور ترتیبات کوڈ کے اندر جاتی ہیں۔',
      'صرف اپنے پلیٹ فارم کے نمبر وار مراحل پر عمل کریں۔',
      'شائع کریں، ویب سائٹ ریفریش کریں اور ماسکوٹ ببل دبا کر آزمائیں۔',
      'بعد میں جواب بدلا؟ نیا کوڈ کاپی کر کے پرانے پر پیسٹ کر دیں۔',
    ],
    exampleEn: 'Example: a WordPress owner pastes the code in the footer scripts box, publishes, and the bubble appears on every page.',
    exampleUr: 'مثال: ورڈپریس والا کوڈ فوٹر اسکرپٹس میں پیسٹ کرے، شائع کرے، اور ببل ہر صفحے پر آ جائے گا۔',
    go: 0,
  ),
  _Section(
    icon: Icons.chat_rounded,
    titleEn: '7. WhatsApp Bot — how it works',
    titleUr: '۷۔ واٹس ایپ بوٹ — یہ کیسے کام کرتا ہے',
    introEn: 'Two different things: (1) WhatsApp lead handoff — already live in your widget; (2) a bot that replies inside WhatsApp itself — a later Meta setup.',
    introUr: 'دو الگ چیزیں ہیں: (۱) واٹس ایپ لیڈ — آپ کے وِجٹ میں پہلے سے موجود ہے؛ (۲) بوٹ جو واٹس ایپ کے اندر خود جواب دے — یہ بعد میں میٹا سیٹ اپ سے ہوگا۔',
    stepsEn: [
      'Now (free): visitor leaves name/number in the website bot, taps Send on WhatsApp, and the lead lands on your WhatsApp. The real lead always reaches WhatsApp first.',
      'Later (Meta WhatsApp Business API): register a dedicated number with Meta, connect a server (webhook) that receives messages and replies using your BotStudio answers.',
      'Meta gives some free service conversations, then charges per conversation — so switch it on when a paying client asks.',
      'The same answers power both: website bot and WhatsApp bot stay grounded in your information only.',
    ],
    stepsUr: [
      'ابھی (مفت): وزیٹر ویب سائٹ بوٹ میں نام/نمبر دیتا ہے، واٹس ایپ پر بھیجیں دباتا ہے، اور لیڈ آپ کے واٹس ایپ پر آ جاتی ہے۔ اصل لیڈ ہمیشہ پہلے واٹس ایپ پر آتی ہے۔',
      'بعد میں (میٹا واٹس ایپ بزنس اے پی آئی): ایک الگ نمبر میٹا کے ساتھ رجسٹر کریں، سرور جوڑیں جو پیغام وصول کر کے آپ کے بوٹ اسٹوڈیو جوابات سے جواب دے۔',
      'میٹا کچھ مفت گفتگو دیتا ہے، پھر فی گفتگو چارج کرتا ہے — اس لیے یہ تب آن کریں جب کوئی ادائیگی والا کلائنٹ مانگے۔',
      'دونوں جگہ وہی جوابات چلیں گے: ویب سائٹ بوٹ اور واٹس ایپ بوٹ صرف آپ کی معلومات سے جواب دیں گے۔',
    ],
    exampleEn: 'Example: a school gets admission questions on WhatsApp at night; the bot answers fees/timings from BotStudio, and interested parents become leads on the owner WhatsApp.',
    exampleUr: 'مثال: اسکول کو رات کو واٹس ایپ پر داخلے کے سوال آئیں؛ بوٹ بوٹ اسٹوڈیو سے فیس/اوقات بتا دے، اور دلچسپی والے والدین مالک کے واٹس ایپ پر لیڈ بن جائیں۔',
    go: 0,
  ),
];

class _ManualScreenState extends State<ManualScreen> {
  static const _languageKey = 'manual_language_urdu';

  /// English the first time; afterwards the saved choice.
  bool _urdu = false;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_languageKey);
    if (saved != null && mounted && saved != _urdu) {
      setState(() => _urdu = saved);
    }
  }

  Future<void> _setLanguage(bool urdu) async {
    setState(() => _urdu = urdu);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_languageKey, urdu);
  }

  void _takeMeThere(_Section s) => widget.onNavigate(0);

  @override
  Widget build(BuildContext context) {
    final urdu = _urdu;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 104, 18, 30),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(urdu),
                const SizedBox(height: 16),
                for (var i = 0; i < _sections.length; i++) ...[
                  ScrollReveal(
                    delay: Duration(milliseconds: 40 * (i % 4)),
                    child: _sectionCard(_sections[i], urdu),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(bool urdu) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF12805F), Color(0xFF0B5D4E), Color(0xFF06362D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDeep.withValues(alpha: 0.4),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const BotMark(size: 84),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Directionality(
              textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    urdu ? 'صارف رہنما' : 'User Manual',
                    style: AppColors.display(size: 27, color: Colors.white),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    urdu
                        ? 'ہر حصہ مرحلہ وار، مثال کے ساتھ۔ جہاں جانا ہو، "وہاں لے چلو" دبا دیں — بوٹ آپ کو وہیں لے جائے گا۔'
                        : 'Every section step by step, with an example. Tap "Take me there" and the bot takes you straight to that screen.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 14,
                      height: urdu ? 1.9 : 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _languageToggle(),
        ],
      ),
    );
  }

  Widget _languageToggle() {
    Widget option(String label, bool urdu) {
      final selected = _urdu == urdu;
      return PressScale(
        scale: 0.94,
        child: InkWell(
          onTap: () => _setLanguage(urdu),
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            decoration: BoxDecoration(
              gradient: selected
                  ? const LinearGradient(
                      colors: [Color(0xFFF0C56B), Color(0xFFD99A26)],
                    )
                  : null,
              color: selected ? null : Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.emeraldDeep : Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('English', false), option('اردو', true)],
      ),
    );
  }

  Widget _sectionCard(_Section s, bool urdu) {
    final steps = urdu ? s.stepsUr : s.stepsEn;
    const urduDigits = ['۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.stroke),
        boxShadow: AppColors.softShadow,
      ),
      child: Directionality(
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF12805F), Color(0xFF0B5D4E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emerald.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(s.icon, color: Colors.white, size: 23),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        urdu ? s.titleUr : s.titleEn,
                        style: AppColors.heading(size: 17.5),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        urdu ? s.introUr : s.introEn,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.5,
                          height: urdu ? 1.9 : 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.amberLight, AppColors.amber],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Text(
                        urdu ? urduDigits[i] : '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          steps[i],
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                            height: urdu ? 1.95 : 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.amberLight.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.amber.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_rounded,
                    color: AppColors.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      urdu ? s.exampleUr : s.exampleEn,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13.5,
                        height: urdu ? 1.95 : 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            GradientButton(
              label: urdu ? 'وہاں لے چلو' : 'Take me there',
              icon: urdu
                  ? Icons.arrow_back_rounded
                  : Icons.arrow_forward_rounded,
              onPressed: () => _takeMeThere(s),
            ),
          ],
        ),
      ),
    );
  }
}
