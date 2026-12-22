/* BotStudio website chat widget — https://fahad-ai-chatbot.web.app/widget.js
   Install (paste before </body> on any website):
   <script async src="https://fahad-ai-chatbot.web.app/widget.js"
     data-business="Bright Future School" data-bot="Nova"
     data-profile="school" data-color="#0B5D4E" data-position="right"
     data-label="Chat with us"
     data-welcome="Assalam o alaikum! Main Nova hun."></script>
   Portfolio mode: data-profile="fahad" (or a data-business containing
   "Portfolio") tailors answers to Fahad Riaz — projects, skills, hiring.
   Demo brain: answers fees / timings / admission / location / contact.
   Callback leads: data-whatsapp / data-config whatsapp = owner's
   WhatsApp; submit opens wa.me with the lead prefilled (Send on
   WhatsApp), so the lead reaches the owner. Also kept in localStorage.
*/
(function () {
  'use strict';
  if (window.__botstudioWidget) return;
  window.__botstudioWidget = true;

  var script = document.currentScript || {};
  var d = script.dataset || {};
  var cfg = window.BotStudio || {};
  // Tailoring comes from BotStudio: data-config is base64url JSON with
  // the owner's My Shop customization + My Answers, encoded by the app
  // when the snippet is copied. Edit answers in BotStudio, copy the new
  // snippet, paste it over the old one — no code editing needed.
  var packed = {};
  if (d.config) {
    try {
      var b64 = d.config.replace(/-/g, '+').replace(/_/g, '/');
      while (b64.length % 4) b64 += '=';
      packed = JSON.parse(decodeURIComponent(atob(b64).split('')
        .map(function (c) {
          return '%' + ('00' + c.charCodeAt(0).toString(16)).slice(-2);
        }).join(''))) || {};
    } catch (e) { packed = {}; }
  }
  var packedAnswers = Array.isArray(packed.answers) ? packed.answers : [];
  var business = packed.business || d.business || cfg.businessName || 'Our Business';
  var bot = packed.bot || d.bot || cfg.botName || 'Nova';
  var color = packed.color || d.color || cfg.accent || '#0B5D4E';
  var position = (packed.position || d.position || cfg.position || 'right') === 'left' ? 'left' : 'right';
  var profile = (packed.profile || d.profile || cfg.profile || '').toLowerCase();
  var isFahad = profile === 'fahad' || /portfolio/i.test(business);
  var label = packed.label || d.label || cfg.launcherLabel || '';
  if (!label || label === 'Chat with us') label = 'Meet ' + bot + ' ✨';
  function normalizeWhatsapp(raw) {
    var digits = String(raw || '').replace(/\D/g, '');
    if (digits.indexOf('00') === 0) digits = digits.slice(2);
    if (digits.charAt(0) === '0') digits = '92' + digits.slice(1);
    return digits.length >= 10 && digits.length <= 15 ? digits : '';
  }
  var ownerWhatsapp = normalizeWhatsapp(
    packed.whatsapp || d.whatsapp || cfg.whatsapp ||
    (isFahad ? '923194432153' : ''));
  var welcome = packed.welcome || d.welcome || cfg.welcome || '';
  if (isFahad && !/fahad|project|portfolio/i.test(welcome)) {
    welcome = 'Assalam o alaikum! Main ' + bot + ' hun, Fahad Riaz ki ' +
      'assistant. Us ke projects, skills ya hire karne ke baare mein ' +
      'jo poochna hai, pooch lein.';
  } else if (!welcome) {
    welcome = 'Assalam o alaikum! Main ' + bot + ' hun, ' + business +
      ' ka assistant. Fees, timings ya admission — jo poochna hai pooch lein.';
  }

  var MASCOT_VARIANTS = {
    emerald: ['#17b98a', '#0b7a5c', '#075e47', '#f2b134'],
    amber: ['#f6c453', '#e39a1c', '#b45309', '#0b5d4e'],
    teal: ['#2bb3c0', '#0e7c86', '#0a5a66', '#f2b134'],
    coral: ['#f08a6b', '#e15a3c', '#b23a24', '#f6c453'],
    violet: ['#9b7ede', '#7c5cbf', '#5b4396', '#f2b134'],
    mono: ['#9aa5a1', '#5a6660', '#39423e', '#f2b134']
  };
  var mascotId = String(packed.mascot || d.mascot || cfg.mascot || 'emerald').toLowerCase();
  var mv = MASCOT_VARIANTS[mascotId] || MASCOT_VARIANTS.emerald;
  function mascotSvg() {
    return '<svg viewBox="0 0 100 100" width="100%" height="100%" aria-hidden="true">' +
      '<defs><linearGradient id="bsg" x1="0" y1="0" x2="1" y2="1">' +
      '<stop offset="0" stop-color="' + mv[0] + '"/>' +
      '<stop offset=".55" stop-color="' + mv[1] + '"/>' +
      '<stop offset="1" stop-color="' + mv[2] + '"/></linearGradient></defs>' +
      '<line x1="50" y1="16" x2="50" y2="6" stroke="' + mv[1] + '" stroke-width="3.5" stroke-linecap="round"/>' +
      '<circle cx="50" cy="5" r="4.5" fill="' + mv[3] + '"/>' +
      '<path d="M14 30 Q14 16 30 16 L70 16 Q86 16 86 30 L86 58 Q86 72 70 72 L58 72 L46 88 Q43 91 42 86 L41 72 L30 72 Q14 72 14 58 Z" fill="url(#bsg)"/>' +
      '<ellipse cx="34" cy="27" rx="13" ry="6" fill="rgba(255,255,255,.35)"/>' +
      '<circle cx="37" cy="44" r="6.5" fill="#12211c"/><circle cx="63" cy="44" r="6.5" fill="#12211c"/>' +
      '<circle cx="39.5" cy="41.5" r="2.2" fill="#fff"/><circle cx="65.5" cy="41.5" r="2.2" fill="#fff"/>' +
      '<ellipse cx="27" cy="55" rx="5" ry="3" fill="rgba(255,150,170,.75)"/>' +
      '<ellipse cx="73" cy="55" rx="5" ry="3" fill="rgba(255,150,170,.75)"/>' +
      '<path d="M42 56 Q50 63 58 56" fill="none" stroke="#12211c" stroke-width="3" stroke-linecap="round"/></svg>';
  }
  var side = position + ':18px';
  var css =
    '#bs-launcher{position:fixed;bottom:20px;' + side + ';z-index:2147483000;' +
    'display:flex;align-items:center;gap:10px;border:none;cursor:pointer;' +
    'background:transparent;padding:0;font:700 14px/1 system-ui,sans-serif;' +
    (position === 'right' ? 'flex-direction:row-reverse;' : '') + '}' +
    '.bs-face{position:relative;width:76px;height:76px;flex:none;border-radius:50%;' +
    'animation:bs-bob 3s ease-in-out infinite;transition:transform .25s}' +
    '#bs-launcher:hover .bs-face{transform:translateY(-4px) scale(1.07)}' +
    '.bs-face:before{content:"";position:absolute;inset:-7px;border-radius:50%;' +
    'border:3px solid rgba(242,177,52,.85);animation:bs-pulse 2.4s ease-out infinite}' +
    '.bs-face:after{content:"";position:absolute;inset:-2px;border-radius:50%;' +
    'box-shadow:0 18px 38px rgba(4,36,30,.5),0 0 28px rgba(242,177,52,.5);' +
    'border:none}' +
    '.bs-face svg{display:block;filter:drop-shadow(0 14px 22px rgba(4,36,30,.45))}' +
    '.bs-online{position:absolute;right:1px;bottom:5px;width:15px;height:15px;z-index:2;' +
    'border-radius:50%;background:#2ee66b;border:3px solid #fff;' +
    'box-shadow:0 2px 8px rgba(0,0,0,.35)}' +
    '@keyframes bs-bob{0%,100%{transform:translateY(0) rotate(-1.5deg)}' +
    '50%{transform:translateY(-7px) rotate(1.5deg)}}' +
    '@keyframes bs-pulse{0%{transform:scale(.92);opacity:.95}' +
    '70%{transform:scale(1.22);opacity:0}100%{transform:scale(1.22);opacity:0}}' +
    '.bs-pill{display:flex;align-items:center;gap:8px;white-space:nowrap;' +
    'background:rgba(6,38,32,.88);color:#fff;padding:12px 17px;border-radius:999px;' +
    'box-shadow:0 16px 36px rgba(4,36,30,.45);' +
    'border:1.5px solid rgba(242,177,52,.65);backdrop-filter:blur(10px);' +
    'opacity:0;transform:translateX(' + (position === 'right' ? '12px' : '-12px') + ') scale(.94);' +
    'pointer-events:none;transition:opacity .28s,transform .28s cubic-bezier(.2,.9,.3,1.2)}' +
    '#bs-launcher:hover .bs-pill,#bs-launcher:focus-visible .bs-pill{' +
    'opacity:1;transform:none}' +
    '.bs-pill i{width:9px;height:9px;border-radius:50%;background:#2ee66b;flex:none;' +
    'box-shadow:0 0 0 4px rgba(46,230,107,.22)}' +
    '@media(max-width:560px){.bs-face{width:66px;height:66px}' +
    '.bs-pill{padding:10px 14px;font-size:13px}}' +
    '#bs-panel{position:fixed;bottom:112px;' + side + ';z-index:2147483000;' +
    'width:min(380px,calc(100vw - 24px));height:min(580px,calc(100vh - 136px));' +
    'display:none;flex-direction:column;overflow:hidden;color:#f4efe3;' +
    'background:linear-gradient(165deg,rgba(10,62,52,.96),rgba(4,32,27,.97));' +
    'backdrop-filter:blur(18px);border-radius:28px;' +
    'border:1.5px solid rgba(242,177,52,.45);' +
    'box-shadow:0 34px 80px rgba(2,20,16,.6),0 0 40px rgba(242,177,52,.14);' +
    'font:400 14px/1.5 system-ui,sans-serif;' +
    'transform-origin:' + (position === 'right' ? 'bottom right' : 'bottom left') + '}' +
    '#bs-panel.open{display:flex;animation:bs-in .38s cubic-bezier(.2,.9,.3,1.15)}' +
    '@keyframes bs-in{from{opacity:0;transform:translateY(26px) scale(.82)}' +
    'to{opacity:1;transform:none}}' +
    '.bs-head{position:relative;color:#fff;padding:16px;display:flex;gap:12px;' +
    'align-items:center;border-bottom:1px solid rgba(255,255,255,.1);background:' +
    'radial-gradient(circle at 88% -30%,rgba(242,177,52,.75),transparent 48%),' +
    'radial-gradient(circle at 4% 130%,rgba(46,230,107,.35),transparent 52%)}' +
    '.bs-avatar{position:relative;width:56px;height:56px;flex:none;border-radius:50%;' +
    'border:2.5px solid #f2b134;box-shadow:0 8px 20px rgba(0,0,0,.4),' +
    '0 0 20px rgba(242,177,52,.55);animation:bs-bob 3.4s ease-in-out infinite}' +
    '.bs-avatar svg{display:block}' +
    '.bs-head b{font-size:16.5px;letter-spacing:.1px}' +
    '.bs-head small{display:block;opacity:.9;font-size:12.5px}' +
    '.bs-dot{display:inline-block;width:8px;height:8px;border-radius:50%;' +
    'background:#2ee66b;margin-right:5px;box-shadow:0 0 0 3px rgba(46,230,107,.25)}' +
    '.bs-head-btns{margin-left:auto;display:flex;gap:7px}' +
    '#bs-min,#bs-close{background:rgba(255,255,255,.14);border:1px solid rgba(255,255,255,.18);' +
    'color:#fff;width:33px;height:33px;border-radius:50%;cursor:pointer;font-size:15px;' +
    'transition:background .2s,transform .2s}' +
    '#bs-min:hover,#bs-close:hover{background:rgba(242,177,52,.4);transform:scale(1.1)}' +
    '#bs-msgs{flex:1;overflow-y:auto;padding:16px;display:flex;flex-direction:column;gap:9px;' +
    'background:radial-gradient(circle at 100% 0,rgba(242,177,52,.14),transparent 42%),' +
    'radial-gradient(circle at 0 100%,rgba(46,230,107,.1),transparent 46%)}' +
    '.bs-msg{max-width:85%;padding:10px 14px;border-radius:18px;white-space:pre-wrap;' +
    'word-break:break-word;animation:bs-msg .28s ease-out}' +
    '@keyframes bs-msg{from{opacity:0;transform:translateY(7px)}to{opacity:1;transform:none}}' +
    '.bs-bot{background:linear-gradient(145deg,#0e6b57,#0a4f41);color:#f4efe3;' +
    'border:1px solid rgba(255,255,255,.1);border-bottom-left-radius:6px;' +
    'box-shadow:0 6px 16px rgba(0,0,0,.3);align-self:flex-start}' +
    '.bs-user{background:linear-gradient(135deg,#f6c453,#e39a1c);color:#3a2703;' +
    'font-weight:600;border-radius:999px;border-bottom-right-radius:8px;' +
    'align-self:flex-end;box-shadow:0 7px 18px rgba(227,154,28,.35)}' +
    '.bs-msg a{color:#f6c453;font-weight:700;text-decoration:underline;' +
    'text-underline-offset:2px}.bs-user a{color:#5a3c04}' +
    '.bs-chips{display:flex;gap:7px;flex-wrap:nowrap;overflow-x:auto;' +
    'padding:2px 14px 11px;scrollbar-width:none}.bs-chips::-webkit-scrollbar{display:none}' +
    '.bs-chip{flex:none;border:1.5px solid rgba(246,196,83,.65);color:#f6c453;' +
    'background:rgba(255,255,255,.05);cursor:pointer;border-radius:999px;' +
    'padding:7px 13px;font:700 12.5px system-ui;transition:all .2s}' +
    '.bs-chip:hover{background:#f2b134;border-color:#f2b134;color:#3a2703;' +
    'transform:translateY(-2px)}' +
    '.bs-lead{background:rgba(255,255,255,.07);border-radius:16px;padding:13px;' +
    'border:1.5px solid rgba(242,177,52,.55)}' +
    '.bs-lead input{width:100%;box-sizing:border-box;margin:5px 0;padding:11px;' +
    'border:1.5px solid rgba(255,255,255,.2);border-radius:11px;font:inherit;' +
    'background:rgba(255,255,255,.08);color:#fff}.bs-lead input::placeholder{color:rgba(255,255,255,.55)}' +
    '.bs-lead button{width:100%;padding:12px;border:none;border-radius:11px;cursor:pointer;' +
    'background:linear-gradient(135deg,#f6c453,#d98a16);color:#3a2703;font:800 14px system-ui}' +
    '.bs-row{display:flex;gap:8px;padding:11px 12px 13px;' +
    'border-top:1px solid rgba(255,255,255,.1)}' +
    '.bs-composer{flex:1;display:flex;align-items:center;gap:6px;min-width:0;' +
    'background:rgba(255,255,255,.08);border:1.5px solid rgba(255,255,255,.16);' +
    'border-radius:999px;padding:4px 4px 4px 16px}' +
    '.bs-composer:focus-within{border-color:#f2b134}' +
    '#bs-input{flex:1;border:none;background:transparent;color:#fff;' +
    'padding:9px 0;font:inherit;outline:none;min-width:0}' +
    '#bs-input::placeholder{color:rgba(255,255,255,.55)}' +
    '#bs-send{border:none;border-radius:50%;width:42px;height:42px;flex:none;cursor:pointer;' +
    'color:#3a2703;font-size:16px;background:linear-gradient(135deg,#f6c453,#e39a1c);' +
    'box-shadow:0 7px 17px rgba(227,154,28,.4);transition:transform .2s}' +
    '#bs-send:hover{transform:scale(1.1) rotate(-8deg)}' +
    '.bs-typing i{display:inline-block;width:7px;height:7px;margin-right:3px;' +
    'border-radius:50%;background:#2ee66b;animation:bs-t 1s infinite}' +
    '.bs-typing i:nth-child(2){animation-delay:.15s;background:#f2b134}' +
    '.bs-typing i:nth-child(3){animation-delay:.3s}' +
    '@keyframes bs-t{0%,100%{transform:translateY(0);opacity:.4}' +
    '50%{transform:translateY(-4px);opacity:1}}';

  var style = document.createElement('style');
  style.textContent = css;
  document.head.appendChild(style);

  function face(cls) {
    return '<span class="' + cls + '">' + mascotSvg() +
      (cls === 'bs-face' ? '<span class="bs-online"></span>' : '') + '</span>';
  }

  var launcher = document.createElement('button');
  launcher.id = 'bs-launcher';
  launcher.setAttribute('aria-label', label);
  launcher.innerHTML = face('bs-face') +
    '<span class="bs-pill"><i></i><span></span></span>';
  launcher.querySelector('.bs-pill span').textContent = label;

  var panel = document.createElement('div');
  panel.id = 'bs-panel';
  panel.innerHTML =
    '<div class="bs-head">' + face('bs-avatar') +
    '<div><b></b><small><span class="bs-dot"></span>Online · replies instantly</small></div>' +
    '<span class="bs-head-btns"><button id="bs-min" aria-label="Minimize">–</button>' +
    '<button id="bs-close" aria-label="Close">✕</button></span></div>' +
    '<div id="bs-msgs"></div>' +
    '<div class="bs-chips"></div>' +
    '<div class="bs-row"><span class="bs-composer">' +
    '<input id="bs-input" placeholder="Type your question…">' +
    '<button id="bs-send" aria-label="Send">➤</button></span></div>';
  panel.querySelector('.bs-head b').textContent = isFahad
    ? bot + ' · Fahad Riaz'
    : bot + ' · ' + business;

  document.body.appendChild(launcher);
  document.body.appendChild(panel);

  var msgs = panel.querySelector('#bs-msgs');
  var input = panel.querySelector('#bs-input');
  var greeted = false;

  function linkify(el, text) {
    var parts = text.split(/(https?:\/\/[^\s]+|[\w.+-]+@[\w-]+\.[\w.]+)/g);
    parts.forEach(function (part) {
      if (/^https?:\/\//.test(part) || /^[\w.+-]+@/.test(part)) {
        var a = document.createElement('a');
        a.href = part.indexOf('@') > -1 && part.indexOf('http') !== 0
          ? 'mailto:' + part : part;
        a.textContent = part;
        a.target = '_blank';
        a.rel = 'noopener';
        el.appendChild(a);
      } else {
        el.appendChild(document.createTextNode(part));
      }
    });
  }

  function add(text, who) {
    var el = document.createElement('div');
    el.className = 'bs-msg ' + (who === 'user' ? 'bs-user' : 'bs-bot');
    if (who === 'user') el.textContent = text;
    else linkify(el, text);
    msgs.appendChild(el);
    msgs.scrollTop = msgs.scrollHeight;
    return el;
  }

  function fahadAnswer(t) {
    if (/(project|kaam|work|app|banaya|demo|portfolio)/.test(t))
      return 'Fahad ke main projects ye hain:\n' +
        '• AI Chatbot for Business — https://fahad-ai-chatbot.web.app\n' +
        '• Phintech School LMS — https://phintech-school-lms.web.app\n' +
        '• ChatFlow messenger (calls ke sath) — https://chatflow-cbcb1.web.app\n' +
        '• Inventory System — https://fahad-inventory.web.app\n' +
        '• MessMaster — us ka Final Year Project (A+), hostel mess system\n' +
        'Poori tafseel portfolio par hai: https://fahad-portfolio-547d5.web.app';
    if (/(skill|tech|stack|flutter|firebase|supabase|language|expert)/.test(t))
      return 'Fahad Flutter developer hai — Dart/Flutter (mobile + web), ' +
        'Firebase (Auth, Firestore, Hosting), Supabase (Postgres, RLS, Edge ' +
        'Functions), GetX state management aur AI chatbot/automation ' +
        'integration us ki khaas skills hain.';
    if (/(hire|job|intern|role|vacancy|opportunity|kaam par|rakhna)/.test(t))
      return 'Fahad software engineer / mobile app developer roles ke liye ' +
        'open hai — on-site ya hybrid, Lahore / Faisalabad. Paid Flutter ' +
        'internship ya job ho to email kar dein: riazfahad952@gmail.com — ' +
        'ya yahin apna naam aur number de dein, wo khud rabta kar lega.';
    if (/(contact|email|whatsapp|phone|number|rabta|call)/.test(t))
      return 'Fahad se rabta asaan hai:\n' +
        '• Email: riazfahad952@gmail.com\n' +
        '• WhatsApp: https://wa.me/923194432153\n' +
        '• Portfolio: https://fahad-portfolio-547d5.web.app';
    if (/(resume|cv)/.test(t))
      return 'Fahad ka resume portfolio par "Download Resume" button se mil ' +
        'jayega: https://fahad-portfolio-547d5.web.app — chahiye to email ' +
        'par bhi bhej dega: riazfahad952@gmail.com';
    if (/(github|code|repo)/.test(t))
      return 'Fahad ka GitHub: https://github.com/fahadRiaz008 — wahan us ke ' +
        'projects ka code aur roz ki streak dekh sakte hain.';
    if (/(education|degree|university|study|parhai|cgpa)/.test(t))
      return 'Fahad ne BS Software Engineering University of Gujrat se ki ' +
        'hai (2022–2026, CGPA 3.38). Us ka Final Year Project MessMaster ' +
        'tha, jis par A+ mila.';
    if (/(experience|tajurba|company|creattorz|devex)/.test(t))
      return 'Fahad ko Creattorz mein trainee aur DevEx mein intern ka ' +
        'tajurba hai, is ke ilawa wo apne live projects (Phintech, ChatFlow, ' +
        'Inventory, AI Chatbot) khud bana kar deploy karta hai.';
    if (/(price|rate|charge|cost|fees|kitne|kitni|website|app ban)/.test(t))
      return 'App ya website banwani ho to rate kaam ke hisaab se hota hai. ' +
        'Apna naam aur number de dein ya WhatsApp kar dein ' +
        '(https://wa.me/923194432153), Fahad khud tafseel se bata dega.';
    if (/(salam|hello|hi|hey)/.test(t))
      return 'Wa alaikum assalam! Main ' + bot + ' hun. Fahad ke projects, ' +
        'skills ya hire karne ke baare mein pooch lein.';
    if (/(thank|shukriya)/.test(t))
      return 'Bohat shukriya! Fahad ke baare mein aur kuch janna ho to main yahin hun.';
    return 'Acha sawal hai! Main Fahad ke projects, skills, resume aur hire ' +
      'karne ke baare mein bata sakti hun — ya seedha us se rabta kar lein: ' +
      'riazfahad952@gmail.com';
  }

  // Owner's own My Answers (from BotStudio) win over every fallback.
  function packedAnswer(t) {
    var words = t.replace(/[^a-z0-9\s]/g, ' ').split(/\s+/)
      .filter(function (w) { return w.length > 2; });
    var best = null, bestScore = 0;
    packedAnswers.forEach(function (entry) {
      if (!entry || !entry.a) return;
      var score = 0;
      (entry.k || []).forEach(function (kw) {
        var k = String(kw).toLowerCase().trim();
        if (!k) return;
        if (t.indexOf(k) > -1) score += k.indexOf(' ') > -1 ? 4 : 3;
      });
      var qWords = String(entry.q || '').toLowerCase()
        .replace(/[^a-z0-9\s]/g, ' ').split(/\s+/);
      words.forEach(function (w) {
        if (qWords.indexOf(w) > -1) score += 1;
      });
      if (score > bestScore) { bestScore = score; best = entry; }
    });
    return bestScore >= 3 ? best.a : null;
  }

  function answer(q) {
    var t = q.toLowerCase();
    var own = packedAnswer(t);
    if (own) return own;
    if (isFahad) return fahadAnswer(t);
    if (/(fee|fees|price|cost|charge|kitni|kitne|rate)/.test(t))
      return business + ' ki fees class/service ke hisaab se hoti hai — aam tor par Rs 3,500 per month se shuru. Exact fees ke liye apna naam aur number de dein, hum call karke bata denge.';
    if (/(time|timing|hour|open|close|kab|schedule)/.test(t))
      return 'Hum Monday se Saturday, subah 8:00 se dopahar 2:30 tak open hote hain. Sunday band hota hai.';
    if (/(admission|admit|join|enroll|register|apply|dakhla)/.test(t))
      return 'Admission open hai! Office visit karke form bhar dein, ya yahin apna naam aur mobile number de dein — hum aap ko call karke poora tareeqa bata denge.';
    if (/(where|location|address|kahan|map)/.test(t))
      return business + ' main road par hai, asaan location par. Visit se pehle call kar lein to hum guide kar denge.';
    if (/(call|phone|number|contact|whatsapp|rabta)/.test(t))
      return 'Bilkul! Apna naam aur mobile number neeche likh dein, hum jald call karenge.';
    if (/(salam|hello|hi|hey)/.test(t))
      return 'Wa alaikum assalam! ' + business + ' mein khush amdeed. Fees, timings ya admission — kya janna chahenge?';
    if (/(thank|shukriya)/.test(t))
      return 'Bohat shukriya! Aur kuch poochna ho to main yahin hun.';
    return 'Acha sawal hai! Is ka exact jawab hamari team de degi. Apna naam aur number de dein, hum call karke bata denge — ya fees/timings/admission pooch lein.';
  }

  function showLeadForm() {
    if (panel.querySelector('.bs-lead')) return;
    var form = document.createElement('div');
    form.className = 'bs-lead';
    form.innerHTML = '<b>' + (isFahad
      ? 'Fahad aap se rabta kare — number dein'
      : 'Callback ke liye number dein') + '</b>' +
      '<input name="name" placeholder="Your name" autocomplete="name">' +
      '<input name="phone" placeholder="Mobile number (03xx-xxxxxxx)" autocomplete="tel">' +
      '<input name="message" placeholder="Message (optional)">' +
      '<button type="button">' +
      (ownerWhatsapp ? 'Send on WhatsApp' : 'Request callback') + '</button>';
    msgs.appendChild(form);
    msgs.scrollTop = msgs.scrollHeight;
    form.querySelector('button').onclick = function () {
      var name = form.querySelector('[name=name]').value.trim();
      var phone = form.querySelector('[name=phone]').value.trim();
      var message = form.querySelector('[name=message]').value.trim();
      if (!name || phone.replace(/\D/g, '').length < 10) {
        add('Meharbani karke sahi naam aur mobile number likhein.', 'bot');
        return;
      }
      try {
        var leads = JSON.parse(localStorage.getItem('botstudio_leads') || '[]');
        leads.push({ name: name, phone: phone, message: message, business: business, bot: bot, at: new Date().toISOString() });
        localStorage.setItem('botstudio_leads', JSON.stringify(leads));
      } catch (e) { /* storage unavailable */ }
      form.remove();
      if (ownerWhatsapp) {
        var text = 'Assalam o alaikum! Main ' + name + ' hun.\n' +
          'Mera number: ' + phone + '\n' +
          (message ? 'Message: ' + message + '\n' : '') +
          'Website: ' + business + ' (bot ' + bot + ' se aya hun)';
        var url = 'https://wa.me/' + ownerWhatsapp +
          '?text=' + encodeURIComponent(text);
        add('Shukriya ' + name + '! WhatsApp khul raha hai — wahan Send ' +
          'daba dein, aap ka message seedha ' +
          (isFahad ? 'Fahad' : business) + ' ko mil jayega. ' +
          'Na khule to yahan tap karein: ' + url, 'bot');
        window.open(url, '_blank', 'noopener');
      } else {
        add('Shukriya ' + name + '! Aap ka number mil gaya hai, ' +
          business + ' ki team jald call karega.', 'bot');
      }
    };
  }

  function ask(q) {
    if (!q.trim()) return;
    add(q, 'user');
    var typing = add('', 'bot');
    typing.innerHTML = '<span class="bs-typing"><i></i><i></i><i></i></span>';
    setTimeout(function () {
      typing.textContent = '';
      linkify(typing, answer(q));
      msgs.scrollTop = msgs.scrollHeight;
      if (/(call|phone|number|contact|whatsapp|rabta|admission|fee|fees|price|hire|job|intern)/i.test(q))
        showLeadForm();
    }, 650);
  }

  var chips = (Array.isArray(packed.chips) && packed.chips.length)
    ? packed.chips.slice(0, 4)
    : isFahad
      ? ['Projects dekhao', 'Skills kya hain?', 'Hire kaise karun?', 'Contact']
      : ['Fees kitni hai?', 'Timings kya hain?', 'Admission kaise ho?', 'Callback chahiye'];
  var chipBox = panel.querySelector('.bs-chips');
  chips.forEach(function (c) {
    var b = document.createElement('button');
    b.className = 'bs-chip';
    b.textContent = c;
    b.onclick = function () { ask(c); };
    chipBox.appendChild(b);
  });

  launcher.onclick = function () {
    panel.classList.toggle('open');
    if (panel.classList.contains('open') && !greeted) {
      greeted = true;
      add(welcome, 'bot');
    }
    if (panel.classList.contains('open')) input.focus();
  };
  panel.querySelector('#bs-close').onclick = function () {
    panel.classList.remove('open');
  };
  panel.querySelector('#bs-min').onclick = function () {
    panel.classList.remove('open');
  };
  panel.querySelector('#bs-send').onclick = function () {
    ask(input.value);
    input.value = '';
  };
  input.addEventListener('keydown', function (e) {
    if (e.key === 'Enter') {
      ask(input.value);
      input.value = '';
    }
  });
})();
