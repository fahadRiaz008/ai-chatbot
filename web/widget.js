/* BotStudio website chat widget — https://fahad-ai-chatbot.web.app/widget.js
   Install (paste before </body> on any website):
   <script async src="https://fahad-ai-chatbot.web.app/widget.js"
     data-business="My Website" data-bot="Nova"
     data-color="#0B5D4E" data-position="right"
     data-label="Chat with us"
     data-welcome="Hello! How can I help you?"></script>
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
  // the owner's the form customization + Questions & Answers, encoded by the app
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
  var business = packed.business || d.business || cfg.businessName || 'My Website';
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
    welcome = 'Hello! I am ' + bot + ', Fahad Riaz\'s assistant. ' +
      'Ask me about his projects, skills, or hiring him.';
  } else if (!welcome) {
    welcome = 'Hello! I am ' + bot + ' from ' + business +
      '. Ask me anything.';
  }

  // Six distinct assistant characters (original designs), mirrored
  // from the BotStudio form preview. Old colour ids still map.
  var MASCOT_ALIAS = { emerald: 'bubble', teal: 'helmet', coral: 'orb',
    amber: 'botfriend', mono: 'comet', violet: 'headphones' };
  var mascotId = String(packed.mascot || d.mascot || cfg.mascot || 'bubble').toLowerCase();
  mascotId = MASCOT_ALIAS[mascotId] || mascotId;
  function eyes(y, gap, c, r) {
    c = c || '#12211c'; r = r || 6;
    return '<circle cx="' + (50 - gap) + '" cy="' + y + '" r="' + r + '" fill="' + c + '"/>' +
      '<circle cx="' + (50 + gap) + '" cy="' + y + '" r="' + r + '" fill="' + c + '"/>' +
      '<circle cx="' + (52.5 - gap) + '" cy="' + (y - 2.5) + '" r="2.1" fill="#fff"/>' +
      '<circle cx="' + (52.5 + gap) + '" cy="' + (y - 2.5) + '" r="2.1" fill="#fff"/>';
  }
  function blush(y, gap) {
    return '<ellipse cx="' + (50 - gap) + '" cy="' + y + '" rx="5.5" ry="3" fill="rgba(255,150,170,.75)"/>' +
      '<ellipse cx="' + (50 + gap) + '" cy="' + y + '" rx="5.5" ry="3" fill="rgba(255,150,170,.75)"/>';
  }
  function smile(y, c) {
    return '<path d="M42 ' + y + ' Q50 ' + (y + 7) + ' 58 ' + y + '" fill="none" stroke="' +
      (c || '#12211c') + '" stroke-width="3" stroke-linecap="round"/>';
  }
  function grad(id, c1, c2, c3) {
    return '<defs><linearGradient id="' + id + '" x1="0" y1="0" x2="1" y2="1">' +
      '<stop offset="0" stop-color="' + c1 + '"/><stop offset=".55" stop-color="' + c2 +
      '"/><stop offset="1" stop-color="' + c3 + '"/></linearGradient></defs>';
  }
  var MASCOTS = {
    bubble: function () {
      return grad('bsg', '#17b98a', '#0b7a5c', '#075e47') +
        '<line x1="50" y1="17" x2="50" y2="7" stroke="#0b7a5c" stroke-width="3.5" stroke-linecap="round"/>' +
        '<circle cx="50" cy="6" r="4.5" fill="#f2b134"/>' +
        '<path d="M14 32 Q14 16 32 16 L68 16 Q86 16 86 32 L86 57 Q86 73 68 73 L58 73 L45 89 Q42 92 41 87 L40 73 L32 73 Q14 73 14 57 Z" fill="url(#bsg)"/>' +
        '<ellipse cx="34" cy="27" rx="13" ry="5.5" fill="rgba(255,255,255,.35)"/>' +
        eyes(44, 13, '#12211c', 6.5) + blush(55, 23) + smile(55);
    },
    helmet: function () {
      return grad('bsg', '#2bb3c0', '#0e7c86', '#0a5a66') +
        '<circle cx="50" cy="52" r="38" fill="url(#bsg)"/>' +
        '<path d="M12 52 A38 38 0 0 1 88 52 L76 52 A26 26 0 0 0 24 52 Z" fill="#f2b134" opacity=".92"/>' +
        '<ellipse cx="50" cy="56" rx="28" ry="25" fill="#fff1dc"/>' +
        '<path d="M24 48 Q34 28 52 34 Q70 28 76 48 Q62 38 50 42 Q36 38 24 48 Z" fill="#20302b"/>' +
        '<circle cx="50" cy="15" r="5" fill="#f2b134"/>' +
        eyes(58, 11, '#12211c', 5) + blush(67, 19) + smile(66);
    },
    orb: function () {
      return grad('bsg', '#f6a57a', '#e9764a', '#c6532e') +
        '<circle cx="50" cy="50" r="36" fill="url(#bsg)" opacity=".62"/>' +
        '<circle cx="50" cy="50" r="36" fill="none" stroke="rgba(255,255,255,.8)" stroke-width="2.5"/>' +
        '<ellipse cx="50" cy="52" rx="48" ry="15" fill="none" stroke="#ffc7d1" stroke-width="4" transform="rotate(-18 50 52)"/>' +
        '<circle cx="88" cy="34" r="5.5" fill="#ffc7d1"/>' +
        '<ellipse cx="34" cy="30" rx="13" ry="5.5" fill="rgba(255,255,255,.45)"/>' +
        eyes(48, 12, '#ffffff', 5.5) + blush(58, 21) + smile(58, '#ffffff');
    },
    botfriend: function () {
      return grad('bsg', '#f6c453', '#e39a1c', '#b45309') +
        '<rect x="7" y="43" width="11" height="22" rx="6" fill="#0b5d4e"/>' +
        '<rect x="82" y="43" width="11" height="22" rx="6" fill="#0b5d4e"/>' +
        '<line x1="50" y1="20" x2="50" y2="9" stroke="#e39a1c" stroke-width="4" stroke-linecap="round"/>' +
        '<circle cx="50" cy="8" r="5" fill="#0b5d4e"/>' +
        '<rect x="16" y="20" width="68" height="64" rx="24" fill="url(#bsg)"/>' +
        '<rect x="25" y="31" width="50" height="42" rx="18" fill="#10231e"/>' +
        eyes(48, 11, '#7cf2d3', 5) + smile(60, '#7cf2d3');
    },
    comet: function () {
      return grad('bsg', '#ffffff', '#f3eee2', '#e2dac8') +
        '<path d="M58 74 Q38 92 12 90 Q34 80 44 66 Z" fill="#17b98a" opacity=".9"/>' +
        '<path d="M52 8 L62 34 L90 35 L68 52 L76 80 L52 64 L28 80 L36 52 L14 35 L42 34 Z" fill="url(#bsg)" stroke="#f2b134" stroke-width="2.5" stroke-linejoin="round"/>' +
        eyes(47, 10, '#12211c', 5) + blush(56, 17) + smile(56);
    },
    headphones: function () {
      return grad('bsg', '#9b7ede', '#7c5cbf', '#5b4396') +
        '<path d="M18 34 Q18 18 36 18 L64 18 Q82 18 82 34 L82 56 Q82 72 64 72 L56 72 L43 88 Q40 91 39 86 L38 72 L36 72 Q18 72 18 56 Z" fill="url(#bsg)"/>' +
        '<path d="M14 46 A36 36 0 0 1 86 46" fill="none" stroke="#20302b" stroke-width="7" stroke-linecap="round"/>' +
        '<rect x="7" y="33" width="14" height="26" rx="7" fill="#7cf2d3"/>' +
        '<rect x="79" y="33" width="14" height="26" rx="7" fill="#7cf2d3"/>' +
        '<path d="M86 58 Q84 78 64 80" fill="none" stroke="#20302b" stroke-width="4" stroke-linecap="round"/>' +
        '<circle cx="60" cy="80" r="4.5" fill="#7cf2d3"/>' +
        eyes(44, 12, '#12211c', 6) + blush(54, 22) + smile(54);
    }
  };
  function mascotSvg() {
    if (mascotId === 'bubble') {
      // Sweet Bubble: the alive 3D mascot image (same as Fahad's
      // portfolio), bobbing with an amber glow ring via CSS.
      return '<img class="bs-alive" alt="" aria-hidden="true" ' +
        'src="https://fahad-ai-chatbot.web.app/icons/Icon-512.png">';
    }
    var draw = MASCOTS[mascotId] || MASCOTS.bubble;
    return '<svg viewBox="0 0 100 100" width="100%" height="100%" aria-hidden="true">' +
      draw() + '</svg>';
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
    '.bs-alive{width:100%;height:100%;display:block;border-radius:50%;object-fit:cover;' +
    'box-shadow:0 18px 38px rgba(4,36,30,.55),0 0 30px rgba(242,177,52,.55);' +
    'animation:bs-blink 4.6s ease-in-out infinite;transform-origin:50% 42%}' +
    '@keyframes bs-blink{0%,92%,100%{transform:scaleY(1)}95%{transform:scaleY(.965)}}' +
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
    '.bs-avatar svg{display:block}' + '.bs-avatar .bs-alive{border-radius:50%}' +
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
    '.bs-action{display:flex;align-items:center;justify-content:center;gap:8px;margin-top:11px;padding:11px 14px;border-radius:999px;background:linear-gradient(135deg,#25d366,#128c4a);color:#fff!important;font:800 13.5px system-ui;text-decoration:none!important;box-shadow:0 8px 18px rgba(37,211,102,.35);transition:transform .2s}.bs-action:hover{transform:translateY(-2px) scale(1.02)}' +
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
    if (/(project|work|app|demo|portfolio|built|kaam|banaya|banaye|dikhao)/.test(t))
      return 'Here are Fahad\'s main projects:\n' +
        '• AI Chatbot — https://fahad-ai-chatbot.web.app\n' +
        '• Phintech School LMS — https://phintech-school-lms.web.app\n' +
        '• ChatFlow messenger with calls — https://chatflow-cbcb1.web.app\n' +
        '• Inventory System — https://fahad-inventory.web.app\n' +
        '• MessMaster — his Final Year Project (A+), a hostel mess system\n' +
        'Full details: https://fahad-portfolio-547d5.web.app';
    if (/(skill|tech|stack|flutter|firebase|supabase|language|expert|hunar|maharat|aata|ata hai)/.test(t))
      return 'Fahad is a Flutter developer — Dart/Flutter for mobile and ' +
        'web, Firebase (Auth, Firestore, Hosting), Supabase (Postgres, ' +
        'RLS, Edge Functions), GetX, and AI chatbot/automation integration.';
    if (/(hire|job|intern|role|vacancy|opportunity|nokri|naukri|mulazmat|kaise karun|chahiye)/.test(t))
      return 'Fahad is open to software engineer / mobile app developer ' +
        'roles, on-site or hybrid in Lahore / Faisalabad. Email him at ' +
        'riazfahad952@gmail.com, or leave your name and number here.';
    if (/(contact|email|whatsapp|phone|number|call|rabta)/.test(t))
      return 'You can reach Fahad here:\n' +
        '• Email: riazfahad952@gmail.com\n' +
        '• WhatsApp / call: 03194432153\n' +
        '• Portfolio: https://fahad-portfolio-547d5.web.app';
    if (/(resume|cv|download)/.test(t))
      return 'Use the "Download Resume" button on his portfolio: ' +
        'https://fahad-portfolio-547d5.web.app';
    if (/(github|code|repo)/.test(t))
      return 'Fahad\'s GitHub: https://github.com/fahadRiaz008';
    if (/(education|degree|university|study|cgpa|taleem|parhai|qualification|qualified)/.test(t))
      return 'Fahad completed his BS in Software Engineering at the ' +
        'University of Gujrat (2022–2026, CGPA 3.38). His Final Year ' +
        'Project, MessMaster, earned an A+.';
    if (/(experience|company|creattorz|devex|tajurba)/.test(t))
      return 'Fahad trained at Creattorz and interned at DevEx, and he ' +
        'builds and deploys his own live projects (Phintech, ChatFlow, ' +
        'Inventory, AI Chatbot).';
    if (/(price|rate|charge|cost|fee|qeemat|kitna|kitni|website|build|chatbot|bot lagana|lagao)/.test(t))
      return 'Pricing depends on the project. Leave your name and number, ' +
        'or message on WhatsApp (https://wa.me/923194432153) for a quote.';
    if (/(assalam|salaam|salam|hello|hi|hey|aoa)/.test(t))
      return 'Wa alaikum assalam! I am ' + bot + ', Fahad Riaz\'s ' +
        'assistant. Ask me about his projects, skills, qualification, ' +
        'or how to hire him.';
    if (/(thank|shukriya)/.test(t))
      return 'You are welcome! Anything else about Fahad?';
    return 'I do not have that answer yet. Please contact Fahad ' +
      'directly:\n• Email: riazfahad952@gmail.com\n' +
      '• WhatsApp: 03194432153';
  }

  // English + Roman Urdu topic synonyms: any word in a group matches
  // the whole group ("fees kitni", "qeemat", "how much" -> same answer;
  // "projects dikhao", "skills kya hain", "hire kaise karun" likewise).
  var TOPICS = [
    'fee fees price prices cost charges charge rate rates qeemat kimat paisa paise rupees rs kitna kitni kitne payment pay billing bill',
    'timing timings time hours hour open opening close closing waqt khulta khulna band kab',
    'admission admissions enroll enrollment join dakhla dakhila apply application register registration',
    'appointment book booking reserve reservation visit mulaqat milna',
    'menu food dishes dish items khana khaana',
    'delivery deliver home ghar bhijwao bhejo',
    'location address located pata kahan jagah where',
    'phone contact number call whatsapp rabta mobile email mail',
    'discount offer offers deal riayat concession scholarship wazifa',
    'transport bus van pick drop',
    'project projects work built build demo portfolio kaam banaya banaye dikhao apps app website sites',
    'skill skills tech stack technology technologies expertise expert hunar maharat flutter firebase supabase dart language languages',
    'hire hiring job jobs intern internship role roles vacancy opportunity nokri naukri mulazmat chahiye',
    'resume cv download dekho',
    'chatbot bot chat lagana lagao install connect widget',
    'education degree university study studies cgpa taleem parhai bs qualification qualifications qualified taleemi parha likha',
    'experience company companies tajurba worked training',
    'github code repo repository',
    'service services provide khadmat karte karta',
    'doctor clinic patient ilaaj treatment',
    'course courses class classes subject subjects parhate sikhate',
    'order orders buy purchase kharidna mangwana',
    'available availability stock milega milta'
  ].map(function (g) { return g.split(' '); });
  function expandWords(words) {
    var out = {};
    words.forEach(function (w) {
      out[w] = true;
      TOPICS.forEach(function (g) {
        if (g.indexOf(w) > -1) g.forEach(function (x) { out[x] = true; });
      });
      if (w.length > 3 && w.charAt(w.length - 1) === 's') out[w.slice(0, -1)] = true;
    });
    return out;
  }

  // Owner's own Questions & Answers (from BotStudio) win over every fallback.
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
      var qWords = String((entry.q || '') + ' ' + (entry.alt || '')).toLowerCase()
        .replace(/[^a-z0-9\s]/g, ' ').split(/\s+/);
      var expanded = expandWords(words);
      qWords.forEach(function (w) {
        if (w.length > 2 && expanded[w]) score += 1.6;
      });
      (entry.k || []).forEach(function (kw) {
        if (expanded[String(kw).toLowerCase().trim()]) score += 1.6;
      });
      if (score > bestScore) { bestScore = score; best = entry; }
    });
    return bestScore >= 2.5 ? best : null;
  }

  function answerInfo(q) {
    var t = q.toLowerCase();
    if (/^\s*(assalam|salaam|salam|aoa|hello|hi|hey)\b/.test(t) ||
        /(assalam|salaam) o alaikum|assalamualaikum/.test(t)) {
      return { text: 'Wa alaikum assalam! ' + (isFahad
        ? 'I am ' + bot + ', Fahad Riaz\'s assistant. Ask me about his ' +
          'projects, skills, qualification, or how to hire him.'
        : 'I am ' + bot + ' from ' + business + '. How can I help you?'),
        btn: '', url: '' };
    }
    var own = packedAnswer(t);
    if (own) {
      return { text: own.a, btn: own.btn || '', url: own.url || '' };
    }
    if (isFahad) {
      var fText = fahadAnswer(t);
      var fUnknown = fText.indexOf('I do not have that answer') === 0;
      var fWa = fUnknown || /(contact|whatsapp|rabta|number|phone|call)/.test(t);
      return { text: fText, btn: fWa ? 'Chat on WhatsApp · 03194432153' : '',
        url: fWa ? 'https://wa.me/923194432153' : '' };
    }
    if (/(contact|email|phone|number|whatsapp|call|rabta)/.test(t)) {
      var parts = [];
      if (packed.email) parts.push('Email: ' + packed.email);
      if (packed.phone) parts.push('Phone: ' + packed.phone);
      if (ownerWhatsapp) parts.push('WhatsApp: https://wa.me/' + ownerWhatsapp);
      return { text: parts.length ? 'You can reach ' + business + ' here:\n' + parts.join('\n') : 'Leave your name and number below and we will get back to you.', btn: ownerWhatsapp ? 'Chat on WhatsApp' : '', url: ownerWhatsapp ? 'https://wa.me/' + ownerWhatsapp : '' };
    }
    if (/(where|location|address|hour|timing|open|when|pata|kahan|waqt|khulta|band)/.test(t) &&
        packed.locationHours)
      return { text: packed.locationHours, btn: '', url: '' };
    if (/(about|offer|service|product|what do you|kya karte|khadmat)/.test(t) &&
        (packed.about || packed.importantInfo))
      return { text: [packed.about, packed.importantInfo].filter(Boolean).join('\n'), btn: '', url: '' };
    // Grounded compose: best-matching sentence from owner info only.
    var infoText = [packed.about, packed.importantInfo, packed.locationHours].filter(Boolean).join(' ');
    if (infoText) {
      var qWords = expandWords(t.replace(/[^a-z0-9\s]/g, ' ').split(/\s+/).filter(function(w){return w.length>2;}));
      var bestSent = '', bestHit = 0;
      infoText.split(/(?<=[.!?])\s+|\n+/).forEach(function(sent){
        var hit = 0;
        sent.toLowerCase().replace(/[^a-z0-9\s]/g,' ').split(/\s+/).forEach(function(w){ if (qWords[w]) hit++; });
        if (hit > bestHit) { bestHit = hit; bestSent = sent.trim(); }
      });
      if (bestSent && bestHit >= 2) return { text: bestSent, btn: '', url: '' };
    }
    if (/(assalam|salaam|salam|hello|hi|hey|aoa)/.test(t)) return { text: 'Wa alaikum assalam! ' + welcome, btn: '', url: '' };
    if (/(thank|shukriya)/.test(t)) return { text: 'You are welcome! Anything else?', btn: '', url: '' };
    var fb = packed.fallback ||
      'Sorry, I do not have an answer for that yet.';
    if (packed.email && fb.indexOf(packed.email) === -1)
      fb += '\n• Email: ' + packed.email;
    if (ownerWhatsapp && fb.indexOf(ownerWhatsapp) === -1 &&
        fb.indexOf('03194432153') === -1)
      fb += '\n• WhatsApp: ' + (packed.phone || ownerWhatsapp);
    return { text: fb, btn: ownerWhatsapp ? 'Chat on WhatsApp' : '',
      url: ownerWhatsapp ? 'https://wa.me/' + ownerWhatsapp : '' };
  }

  function showLeadForm() {
    if (panel.querySelector('.bs-lead')) return;
    var form = document.createElement('div');
    form.className = 'bs-lead';
    form.innerHTML = '<b>Leave your number — we will get back to you</b>' +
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
        add('Please enter your name and a valid mobile number.', 'bot');
        return;
      }
      try {
        var leads = JSON.parse(localStorage.getItem('botstudio_leads') || '[]');
        leads.push({ name: name, phone: phone, message: message, business: business, bot: bot, at: new Date().toISOString() });
        localStorage.setItem('botstudio_leads', JSON.stringify(leads));
        // Optional copy to owner's lead endpoint (dashboard backend).
        // WhatsApp handoff below stays the primary route.
        var leadEndpoint = d.leadEndpoint || packed.leadEndpoint || '';
        if (leadEndpoint) {
          try { fetch(leadEndpoint, { method: 'POST', headers: {'Content-Type':'application/json'},
            body: JSON.stringify({ name: name, phone: phone, message: message, business: business, bot: bot, at: new Date().toISOString() }) }); } catch (e) {}
        }
      } catch (e) { /* storage unavailable */ }
      form.remove();
      if (ownerWhatsapp) {
        var text = 'Hello! I am ' + name + '.\n' +
          'My number: ' + phone + '\n' +
          (message ? 'Message: ' + message + '\n' : '') +
          'Website: ' + business + ' (via bot ' + bot + ')';
        var url = 'https://wa.me/' + ownerWhatsapp +
          '?text=' + encodeURIComponent(text);
        add('Thank you ' + name + '! WhatsApp is opening — tap Send ' +
          'there and your message will reach ' +
          (isFahad ? 'Fahad' : business) + ' directly. ' +
          'If it does not open, tap here: ' + url, 'bot');
        window.open(url, '_blank', 'noopener');
      } else {
        add('Thank you ' + name + '! We have your number and the ' +
          business + ' team will call you soon.', 'bot');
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
      var info = answerInfo(q);
      linkify(typing, info.text);
      if (info.btn && info.url) {
        var act = document.createElement('a');
        act.className = 'bs-action';
        act.href = info.url;
        act.target = '_blank';
        act.rel = 'noopener';
        act.textContent = (/wa\.me|whatsapp/i.test(info.url + info.btn) ? '💬 ' : '') + info.btn;
        typing.appendChild(act);
      }
      msgs.scrollTop = msgs.scrollHeight;
      if (/(call|phone|number|contact|whatsapp|rabta|admission|dakhla|fee|fees|price|qeemat|hire|job|nokri|intern|chatbot)/i.test(q))
        showLeadForm();
    }, 650);
  }

  var chips = (Array.isArray(packed.chips) && packed.chips.length)
    ? packed.chips.slice(0, 4)
    : isFahad
      ? ['Show projects', 'What are his skills?', 'How can I hire him?', 'Contact']
      : ['What do you offer?', 'How much does it cost?', 'How can I contact you?', 'Request a callback'];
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
