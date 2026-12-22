import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'leads.dart' show CustomersSection;

/// Complete in-app user manual — اردو (RTL) | English toggle.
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
  final ValueChanged<CustomersSection> onOpenCustomers;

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
    icon: Icons.home_rounded,
    titleEn: 'Home — is my bot awake?',
    titleUr: 'ہوم — کیا میرا بوٹ جاگ رہا ہے؟',
    introEn:
        'Home shows your bot alive: the mascot hero, chats answered, new leads and live activity.',
    introUr:
        'ہوم پر آپ کا بوٹ زندہ نظر آتا ہے: ماسکوٹ کارڈ، جواب دی گئی چیٹس، نئی لیڈز اور لائیو سرگرمی۔',
    stepsEn: [
      'Open Home from the sidebar (or bottom bar on mobile).',
      'The green "I\'m awake" card means your bot is live and answering.',
      'Chats Answered % and New Leads cards show today\'s result.',
      'Live activity shows the latest customer moments as they happen.',
      'Tap any quick action — My Answers, Try My Bot, Customers, Reports.',
    ],
    stepsUr: [
      'سائیڈ بار سے ہوم کھولیں (موبائل پر نیچے والی بار سے)۔',
      'سبز "میں جاگ رہا ہوں" کارڈ کا مطلب ہے بوٹ لائیو ہے اور جواب دے رہا ہے۔',
      'جواب دی گئی چیٹس اور نئی لیڈز والے کارڈ آج کا نتیجہ دکھاتے ہیں۔',
      'لائیو سرگرمی میں گاہکوں کے تازہ لمحات اسی وقت نظر آتے ہیں۔',
      'کوئی بھی کوئیک ایکشن دبائیں — میرے جواب، بوٹ آزمائیں، گاہک یا رپورٹس۔',
    ],
    exampleEn:
        'Example: "88% chats answered, 2 new leads" means the bot handled most questions itself and 2 people are waiting for your call.',
    exampleUr:
        'مثال: "۸۸٪ چیٹس کے جواب، ۲ نئی لیڈز" کا مطلب ہے بوٹ نے زیادہ تر سوال خود سنبھالے اور ۲ لوگ آپ کی کال کے منتظر ہیں۔',
    go: 0,
  ),
  _Section(
    icon: Icons.swap_horiz_rounded,
    titleEn: 'Setup wizard — build your own bot',
    titleUr: 'سیٹ اپ — اپنا بوٹ خود بنائیں',
    introEn:
        'One generic chatbot, made yours in 5 steps. The four ready bots are only examples/templates.',
    introUr:
        'ایک ہی عام چیٹ بوٹ، ۵ مرحلوں میں آپ کا اپنا۔ چار تیار بوٹ صرف مثالیں ہیں۔',
    stepsEn: [
      'On Home, tap "Setup shuru karo" on the green card.',
      'Step 1: pick your type — School, Clinic, Restaurant, Shop, or Other with your own type name.',
      'Step 2: business/bot name, greeting, colour, Owner WhatsApp and your mascot (6 variants).',
      'Step 3: write your own questions and answers (starter suggestions optional).',
      'Step 4: test the bot like a customer. Step 5: copy the code and paste it on your own website.',
    ],
    stepsUr: [
      'ہوم پر سبز کارڈ پر "سیٹ اپ شروع کرو" دبائیں۔',
      'مرحلہ ۱: قسم چنیں — اسکول، کلینک، ریسٹورنٹ، دکان، یا دیگر میں اپنا نام لکھیں۔',
      'مرحلہ ۲: کاروبار/بوٹ کا نام، سلام، رنگ، واٹس ایپ نمبر اور ماسکوٹ (۶ اقسام)۔',
      'مرحلہ ۳: اپنے سوال اور جواب خود لکھیں (تیار تجاویز اختیاری ہیں)۔',
      'مرحلہ ۴: گاہک بن کر بوٹ آزمائیں۔ مرحلہ ۵: کوڈ کاپی کر کے اپنی ویب سائٹ پر پیسٹ کریں۔',
    ],
    exampleEn:
        'Example: a salon picks Other → "Salon", names the bot, picks the coral mascot, writes price/timing answers, pastes the code — done.',
    exampleUr:
        'مثال: سیلون والا دیگر ← "سیلون" چنے، بوٹ کا نام رکھے، مرجانی ماسکوٹ چنے، قیمت/اوقات کے جواب لکھے، کوڈ پیسٹ کرے — ہو گیا۔',
    go: 0,
  ),
  _Section(
    icon: Icons.storefront_rounded,
    titleEn: 'My Shop — tailor it from the app',
    titleUr: 'میری دکان — ایپ سے اپنے مطابق بنائیں',
    introEn:
        'This is where tailoring happens — no code. Your name, bot name, colour and greeting, saved in the app.',
    introUr:
        'اپنے مطابق بنانا یہیں سے ہوتا ہے — کوئی کوڈ نہیں۔ آپ کا نام، بوٹ کا نام، رنگ اور سلام، سب ایپ میں محفوظ۔',
    stepsEn: [
      'Open My Shop.',
      'Write your business name, your name, and pick the business type.',
      'Name your bot and write its greeting in your own words.',
      'Pick a colour — the whole app and widget follow it.',
      'Write your Owner WhatsApp number — website leads come straight to this WhatsApp.',
      'Pick your mascot variant (emerald, amber, teal, coral, violet, mono) — live preview shows it.',
      'Save. Refresh the page: your changes stay saved.',
    ],
    stepsUr: [
      'میری دکان کھولیں۔',
      'اپنے کاروبار کا نام اور اپنا نام لکھیں، کاروبار کی قسم چنیں۔',
      'بوٹ کا نام رکھیں اور اس کا سلام اپنے الفاظ میں لکھیں۔',
      'رنگ چنیں — پوری ایپ اور ویجیٹ اسی رنگ کے ہو جائیں گے۔',
      'اپنا واٹس ایپ نمبر لکھیں — ویب سائٹ کی لیڈز سیدھی اسی واٹس ایپ پر آئیں گی۔',
      'اپنا ماسکوٹ چنیں (زمرد، عنبر، نیلگوں، مرجانی، بنفشی، سادہ) — لائیو پیش نظارہ دکھائے گا۔',
      'محفوظ کریں۔ صفحہ ریفریش کریں: تبدیلیاں برقرار رہیں گی۔',
    ],
    exampleEn:
        'Example: "City Mobile Shop", bot "Shop Dost", greeting "Assalam o alaikum! Mobile chahiye ya repair?" — customers see exactly this.',
    exampleUr:
        'مثال: "سٹی موبائل شاپ"، بوٹ "شاپ دوست"، سلام "السلام علیکم! موبائل چاہیے یا مرمت؟" — گاہک کو بالکل یہی نظر آئے گا۔',
    go: 5,
  ),
  _Section(
    icon: Icons.menu_book_rounded,
    titleEn: 'My Answers — teach your bot',
    titleUr: 'میرے جواب — بوٹ کو سکھائیں',
    introEn:
        'Every answer your bot gives comes from here. Add, edit, pause — in simple words.',
    introUr:
        'بوٹ کا ہر جواب یہیں سے آتا ہے۔ شامل کریں، بدلیں، روکیں — آسان الفاظ میں۔',
    stepsEn: [
      'Open My Answers and tap "Add answer".',
      'Write the question customers ask, e.g. "What is the monthly fee?"',
      'Write the answer in your own words, e.g. "Rs 3,500 per month."',
      'Add keywords customers might type: fee, fees, monthly, charges.',
      'Save, then test it in Try My Bot. Use the toggle to pause an answer.',
    ],
    stepsUr: [
      'میرے جواب کھولیں اور "جواب شامل کریں" دبائیں۔',
      'وہ سوال لکھیں جو گاہک پوچھتے ہیں، مثلاً "ماہانہ فیس کتنی ہے؟"',
      'جواب اپنے الفاظ میں لکھیں، مثلاً "ماہانہ ۳،۵۰۰ روپے۔"',
      'وہ الفاظ شامل کریں جو گاہک لکھ سکتے ہیں: فیس، ماہانہ، چارجز۔',
      'محفوظ کریں، پھر "بوٹ آزمائیں" میں آزمائیں۔ جواب روکنے کے لیے ٹوگل استعمال کریں۔',
    ],
    exampleEn:
        'Example: customer types "fees kitni hai?" — keyword "fees" matches, bot replies with your exact answer.',
    exampleUr:
        'مثال: گاہک لکھے "فیس کتنی ہے؟" — لفظ "فیس" مل جائے گا اور بوٹ آپ کا لکھا ہوا جواب دے گا۔',
    go: 2,
  ),
  _Section(
    icon: Icons.chat_bubble_rounded,
    titleEn: 'Try My Bot — test like a customer',
    titleUr: 'بوٹ آزمائیں — گاہک بن کر آزمائیں',
    introEn:
        'Chat with your own bot exactly as a customer would, before anyone else sees it.',
    introUr:
        'اپنے بوٹ سے بالکل گاہک کی طرح بات کریں، اس سے پہلے کہ کوئی اور اسے دیکھے۔',
    stepsEn: [
      'Open Try My Bot.',
      'Tap a quick question chip, or type your own question.',
      'Watch the typing dots, then the answer with its intent and confidence.',
      'Wrong or missing answer? Go to My Answers, fix it, test again.',
    ],
    stepsUr: [
      'بوٹ آزمائیں کھولیں۔',
      'کوئی تیار سوال دبائیں، یا اپنا سوال خود لکھیں۔',
      'ٹائپنگ کے نقطے دیکھیں، پھر جواب اس کے ارادے اور اعتماد کے ساتھ آئے گا۔',
      'جواب غلط یا غائب ہے؟ میرے جواب میں جا کر ٹھیک کریں، پھر دوبارہ آزمائیں۔',
    ],
    exampleEn:
        'Example: type "timing kya hai?" — if the bot answers your saved timings, your customers will get the same.',
    exampleUr:
        'مثال: لکھیں "اوقات کیا ہیں؟" — اگر بوٹ آپ کے محفوظ اوقات بتا دے تو گاہک کو بھی یہی ملے گا۔',
    go: 1,
  ),
  _Section(
    icon: Icons.people_rounded,
    titleEn: 'Customers & leads',
    titleUr: 'گاہک اور لیڈز',
    introEn:
        'Every chat and every callback request lands here, ready for you to follow up.',
    introUr:
        'ہر چیٹ اور ہر کال بیک کی درخواست یہاں آتی ہے، آپ کے رابطے کے لیے تیار۔',
    stepsEn: [
      'Open Customers to see all chats; tap one to read the full conversation.',
      'Open the Leads tab for people who left their name and number.',
      'Call new leads first — they are marked "waiting for a reply".',
      'Mark a lead done after you have spoken to them.',
    ],
    stepsUr: [
      'گاہک کھولیں، ساری چیٹس دیکھیں؛ کسی ایک کو دبا کر پوری گفتگو پڑھیں۔',
      'لیڈز ٹیب میں وہ لوگ ہیں جنہوں نے نام اور نمبر چھوڑا۔',
      'نئی لیڈز کو پہلے کال کریں — ان پر "جواب کا منتظر" لکھا ہوتا ہے۔',
      'بات ہو جائے تو لیڈ کو مکمل نشان زد کر دیں۔',
    ],
    exampleEn:
        'Example: "Ayesha Khan — 03xx-xxxxxxx — asked about admission" is a lead: call her, she is already interested.',
    exampleUr:
        'مثال: "عائشہ خان — ۰۳xx-xxxxxxx — داخلے کے بارے میں پوچھا" یہ لیڈ ہے: اسے کال کریں، وہ پہلے سے دلچسپی رکھتی ہے۔',
    go: -2,
  ),
  _Section(
    icon: Icons.language_rounded,
    titleEn: 'Website Widget — put the bot on any site',
    titleUr: 'ویب سائٹ ویجیٹ — بوٹ کسی بھی سائٹ پر لگائیں',
    introEn:
        'One copy-paste code puts the sweet mascot bubble on ANY website you own — WordPress, Shopify, custom HTML, Flutter web, anything. Your My Shop settings and My Answers travel inside the code.',
    introUr:
        'ایک کاپی پیسٹ کوڈ سے پیارا ماسکوٹ ببل آپ کی کسی بھی ویب سائٹ پر آ جاتا ہے — ورڈپریس، شاپیفائی، کسٹم ایچ ٹی ایم ایل، فلٹر ویب، کوئی بھی۔ آپ کی دکان کی ترتیبات اور جواب اسی کوڈ کے اندر جاتے ہیں۔',
    stepsEn: [
      'First tailor in My Shop and write answers in My Answers.',
      'Open Customers → Website widget, set label/colour/position/welcome, tap "Copy embed code".',
      'Paste it on your own website: custom HTML / Flutter web — just before </body>; WordPress — theme footer or a Custom HTML block; Shopify — theme.liquid before </body>.',
      'Save / publish, then refresh your site and check the mascot bubble bottom-right.',
      'Changed an answer later? Copy the fresh code from BotStudio and paste it over the old one — that is how updates reach your site.',
      'When a visitor leaves name/number, the widget opens WhatsApp with the lead prefilled — one tap on Send and it reaches your WhatsApp.',
    ],
    stepsUr: [
      'پہلے میری دکان میں اپنے مطابق بنائیں اور میرے جواب میں جواب لکھیں۔',
      'گاہک ← ویب سائٹ ویجیٹ کھولیں، لیبل/رنگ/جگہ/خوش آمدید مقرر کریں، "ایمبیڈ کوڈ کاپی کریں" دبائیں۔',
      'کوڈ اپنی ویب سائٹ پر پیسٹ کریں: کسٹم ایچ ٹی ایم ایل / فلٹر ویب — </body> سے پہلے؛ ورڈپریس — تھیم فوٹر یا کسٹم ایچ ٹی ایم ایل بلاک؛ شاپیفائی — theme.liquid میں </body> سے پہلے۔',
      'محفوظ / شائع کریں، پھر سائٹ ریفریش کر کے نیچے دائیں طرف ماسکوٹ ببل دیکھیں۔',
      'بعد میں جواب بدلا؟ بوٹ اسٹوڈیو سے نیا کوڈ کاپی کر کے پرانے پر پیسٹ کر دیں — تبدیلی اسی طرح سائٹ تک پہنچتی ہے۔',
      'جب کوئی نام/نمبر دے تو ویجیٹ واٹس ایپ کھول دیتا ہے، لیڈ پہلے سے لکھی ہوتی ہے — سینڈ دباتے ہی آپ کے واٹس ایپ پر آ جاتی ہے۔',
    ],
    exampleEn:
        'Example only (a portfolio): paste the code in web/index.html before </body>, push, and the bubble appears answering about your projects. The same code works on a shop, school or clinic website.',
    exampleUr:
        'صرف مثال (پورٹ فولیو): کوڈ web/index.html میں </body> سے پہلے پیسٹ کریں، پش کریں، اور ببل آ کر آپ کے پروجیکٹس کے جواب دے گا۔ یہی کوڈ دکان، اسکول یا کلینک کی ویب سائٹ پر بھی چلے گا۔',
    go: -3,
  ),
  _Section(
    icon: Icons.bar_chart_rounded,
    titleEn: 'Reports — what customers ask most',
    titleUr: 'رپورٹس — گاہک سب سے زیادہ کیا پوچھتے ہیں',
    introEn:
        'See answered %, top topics and unanswered questions — so you know what to teach next.',
    introUr:
        'جواب کی شرح، اہم موضوعات اور بے جواب سوال دیکھیں — تاکہ معلوم ہو آگے کیا سکھانا ہے۔',
    stepsEn: [
      'Open Reports.',
      'Check the answered % ring and top topics bars.',
      'Read unanswered questions — each one is a missing answer.',
      'Tap "Teach the bot" to add that answer in My Answers.',
    ],
    stepsUr: [
      'رپورٹس کھولیں۔',
      'جواب کی شرح والا دائرہ اور اہم موضوعات کی سلاخیں دیکھیں۔',
      'بے جواب سوال پڑھیں — ہر ایک غائب جواب ہے۔',
      '"بوٹ کو سکھائیں" دبا کر وہ جواب میرے جواب میں شامل کریں۔',
    ],
    exampleEn:
        'Example: many people ask "transport hai?" with no answer — add it once, and the bot answers everyone after that.',
    exampleUr:
        'مثال: بہت سے لوگ پوچھیں "ٹرانسپورٹ ہے؟" اور جواب نہ ہو — ایک بار شامل کریں، پھر بوٹ سب کو جواب دے گا۔',
    go: 4,
  ),
  _Section(
    icon: Icons.chat_rounded,
    titleEn: 'WhatsApp lead handoff — leads on your WhatsApp',
    titleUr: 'واٹس ایپ لیڈ — لیڈ سیدھی آپ کے واٹس ایپ پر',
    introEn:
        'No lead gets lost: a visitor who leaves name/number is handed to your own WhatsApp, message prefilled.',
    introUr:
        'کوئی لیڈ ضائع نہیں ہوتی: نام/نمبر دینے والا آپ کے اپنے واٹس ایپ پر بھیج دیا جاتا ہے، پیغام پہلے سے لکھا ہوتا ہے۔',
    stepsEn: [
      'In My Shop, write your Owner WhatsApp number (e.g. 0319-4432153) and Save.',
      'Copy the fresh embed code (Customers → Website widget) and paste it on your site — your number travels inside the code.',
      'Visitor taps Callback, writes name, number and message, taps "Send on WhatsApp".',
      'WhatsApp opens with the lead prefilled; visitor taps Send and it lands on your WhatsApp.',
      'Later, full WhatsApp auto-replies can come via Meta\'s WhatsApp Business API — same answers, same mascot.',
    ],
    stepsUr: [
      'میری دکان میں اپنا واٹس ایپ نمبر لکھیں (مثلاً ۰۳۱۹-۴۴۳۲۱۵۳) اور محفوظ کریں۔',
      'نیا ایمبیڈ کوڈ کاپی کر کے (گاہک ← ویب سائٹ ویجیٹ) اپنی سائٹ پر پیسٹ کریں — نمبر کوڈ کے اندر جاتا ہے۔',
      'آنے والا کال بیک دبائے، نام، نمبر اور پیغام لکھے، "واٹس ایپ پر بھیجیں" دبائے۔',
      'واٹس ایپ کھلے گا، لیڈ پہلے سے لکھی ہوگی؛ سینڈ دباتے ہی آپ کے واٹس ایپ پر آ جائے گی۔',
      'بعد میں مکمل واٹس ایپ خودکار جواب میٹا کے واٹس ایپ بزنس اے پی آئی سے آ سکتا ہے — وہی جواب، وہی ماسکوٹ۔',
    ],
    exampleEn:
        'Example: at night a parent asks fees, leaves number, taps Send on WhatsApp — in the morning the lead is sitting in your WhatsApp.',
    exampleUr:
        'مثال: رات کو کوئی والد فیس پوچھے، نمبر دے، واٹس ایپ پر بھیجیں دبائے — صبح لیڈ آپ کے واٹس ایپ میں موجود ہوگی۔',
    go: -3,
  ),
];

class _ManualScreenState extends State<ManualScreen> {
  bool _urdu = true;

  void _takeMeThere(_Section s) {
    if (s.go >= 0) {
      widget.onNavigate(s.go);
    } else {
      widget.onOpenCustomers(switch (s.go) {
        -2 => CustomersSection.leads,
        -3 => CustomersSection.widget,
        _ => CustomersSection.chats,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final urdu = _urdu;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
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
          onTap: () => setState(() => _urdu = urdu),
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
        children: [option('اردو', true), option('English', false)],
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
              icon:
                  urdu ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
              onPressed: () => _takeMeThere(s),
            ),
          ],
        ),
      ),
    );
  }
}
