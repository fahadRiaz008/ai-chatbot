/* BotStudio website chat widget — https://fahad-ai-chatbot.web.app/widget.js
   Install (paste before </body> on any website):
   <script async src="https://fahad-ai-chatbot.web.app/widget.js"
     data-business="Bright Future School" data-bot="Nova"
     data-color="#0B5D4E" data-position="right"
     data-label="Chat with us"
     data-welcome="Assalam o alaikum! Main Nova hun."></script>
   Demo brain: answers fees / timings / admission / location / contact.
   Callback leads are saved in the visitor's localStorage (botstudio_leads).
*/
(function () {
  'use strict';
  if (window.__botstudioWidget) return;
  window.__botstudioWidget = true;

  var script = document.currentScript || {};
  var d = script.dataset || {};
  var cfg = window.BotStudio || {};
  var business = d.business || cfg.businessName || 'Our Business';
  var bot = d.bot || cfg.botName || 'Nova';
  var color = d.color || cfg.accent || '#0B5D4E';
  var position = (d.position || cfg.position || 'right') === 'left' ? 'left' : 'right';
  var label = d.label || cfg.launcherLabel || 'Chat with us';
  var welcome = d.welcome || cfg.welcome ||
    ('Assalam o alaikum! Main ' + bot + ' hun, ' + business +
     ' ka assistant. Fees, timings ya admission — jo poochna hai pooch lein.');

  var side = position + ':18px';
  var css =
    '#bs-launcher{position:fixed;bottom:18px;' + side + ';z-index:2147483000;' +
    'display:flex;align-items:center;gap:9px;border:none;cursor:pointer;' +
    'background:' + color + ';color:#fff;padding:10px 18px 10px 10px;' +
    'border-radius:999px;font:700 14px/1 system-ui,sans-serif;' +
    'box-shadow:0 14px 34px rgba(4,36,30,.38);animation:bs-bob 2.6s ease-in-out infinite}' +
    '@keyframes bs-bob{0%,100%{transform:translateY(0)}50%{transform:translateY(-5px)}}' +
    '.bs-mascot{position:relative;width:38px;height:38px;border-radius:50% 50% 50% 12px;' +
    'background:linear-gradient(145deg,#17b978,#0b7a5c);flex:none;' +
    'box-shadow:inset 0 -6px 12px rgba(0,0,0,.18),inset 0 6px 10px rgba(255,255,255,.35)}' +
    '.bs-mascot:before{content:"";position:absolute;top:-9px;left:50%;width:3px;height:9px;' +
    'background:#0b7a5c;border-radius:3px;transform:translateX(-50%)}' +
    '.bs-mascot:after{content:"";position:absolute;top:-15px;left:50%;width:9px;height:9px;' +
    'border-radius:50%;background:radial-gradient(circle at 35% 30%,#ffe9b0,#f2a81d);' +
    'transform:translateX(-50%);box-shadow:0 0 10px #f2b134}' +
    '.bs-eye{position:absolute;top:14px;width:6px;height:8px;border-radius:50%;background:#06231c}' +
    '.bs-eye.l{left:10px}.bs-eye.r{right:10px}' +
    '.bs-smile{position:absolute;left:50%;top:21px;width:13px;height:7px;' +
    'border-bottom:3px solid #06231c;border-radius:50%;transform:translateX(-50%)}' +
    '.bs-blush{position:absolute;top:21px;width:7px;height:4px;border-radius:50%;' +
    'background:rgba(255,150,160,.75)}.bs-blush.l{left:4px}.bs-blush.r{right:4px}' +
    '#bs-panel{position:fixed;bottom:86px;' + side + ';z-index:2147483000;width:min(360px,calc(100vw - 24px));' +
    'height:min(540px,calc(100vh - 110px));display:none;flex-direction:column;overflow:hidden;' +
    'background:#f7f3ea;border-radius:24px;box-shadow:0 26px 60px rgba(4,36,30,.42);' +
    'font:400 14px/1.45 system-ui,sans-serif;color:#17263a}' +
    '#bs-panel.open{display:flex;animation:bs-in .32s cubic-bezier(.2,.9,.3,1.2)}' +
    '@keyframes bs-in{from{opacity:0;transform:translateY(16px) scale(.97)}to{opacity:1;transform:none}}' +
    '.bs-head{background:linear-gradient(135deg,' + color + ',#073f35);color:#fff;padding:16px;' +
    'display:flex;gap:12px;align-items:center}' +
    '.bs-head b{font-size:16px}.bs-head small{display:block;opacity:.85}' +
    '.bs-dot{display:inline-block;width:8px;height:8px;border-radius:50%;background:#3ddc84;margin-right:5px}' +
    '#bs-close{margin-left:auto;background:rgba(255,255,255,.18);border:none;color:#fff;' +
    'width:32px;height:32px;border-radius:50%;cursor:pointer;font-size:16px}' +
    '#bs-msgs{flex:1;overflow-y:auto;padding:14px;display:flex;flex-direction:column;gap:9px}' +
    '.bs-msg{max-width:84%;padding:10px 13px;border-radius:17px;white-space:pre-wrap;word-break:break-word}' +
    '.bs-bot{background:#fff;border-bottom-left-radius:5px;box-shadow:0 3px 10px rgba(0,0,0,.06);align-self:flex-start}' +
    '.bs-user{background:' + color + ';color:#fff;border-bottom-right-radius:5px;align-self:flex-end}' +
    '.bs-chips{display:flex;gap:7px;flex-wrap:wrap;padding:0 14px 10px}' +
    '.bs-chip{border:1.5px solid ' + color + ';color:' + color + ';background:#fff;cursor:pointer;' +
    'border-radius:999px;padding:7px 12px;font:700 12.5px system-ui}' +
    '.bs-lead{background:#fff;border-radius:16px;padding:13px;box-shadow:0 3px 10px rgba(0,0,0,.06)}' +
    '.bs-lead input{width:100%;box-sizing:border-box;margin:5px 0;padding:11px;border:1.5px solid #ddd;' +
    'border-radius:11px;font:inherit}' +
    '.bs-lead button{width:100%;padding:12px;border:none;border-radius:11px;cursor:pointer;' +
    'background:#d99a26;color:#fff;font:800 14px system-ui}' +
    '.bs-row{display:flex;gap:8px;padding:11px;border-top:1px solid #e6dfd0;background:#fff}' +
    '#bs-input{flex:1;border:1.5px solid #ddd;border-radius:999px;padding:11px 15px;font:inherit;outline:none}' +
    '#bs-send{border:none;border-radius:50%;width:44px;height:44px;cursor:pointer;color:#fff;' +
    'background:' + color + ';font-size:17px}' +
    '.bs-typing i{display:inline-block;width:7px;height:7px;margin-right:3px;border-radius:50%;' +
    'background:#0b7a5c;animation:bs-t 1s infinite}.bs-typing i:nth-child(2){animation-delay:.15s}' +
    '.bs-typing i:nth-child(3){animation-delay:.3s}' +
    '@keyframes bs-t{0%,100%{transform:translateY(0);opacity:.4}50%{transform:translateY(-4px);opacity:1}}';

  var style = document.createElement('style');
  style.textContent = css;
  document.head.appendChild(style);

  function mascot() {
    return '<span class="bs-mascot"><span class="bs-eye l"></span><span class="bs-eye r"></span>' +
      '<span class="bs-blush l"></span><span class="bs-blush r"></span><span class="bs-smile"></span></span>';
  }

  var launcher = document.createElement('button');
  launcher.id = 'bs-launcher';
  launcher.setAttribute('aria-label', label);
  launcher.innerHTML = mascot() + '<span></span>';
  launcher.lastChild.textContent = label;

  var panel = document.createElement('div');
  panel.id = 'bs-panel';
  panel.innerHTML =
    '<div class="bs-head">' + mascot() +
    '<div><b></b><small><span class="bs-dot"></span>Online · replies instantly</small></div>' +
    '<button id="bs-close" aria-label="Close">✕</button></div>' +
    '<div id="bs-msgs"></div>' +
    '<div class="bs-chips"></div>' +
    '<div class="bs-row"><input id="bs-input" placeholder="Type your question…">' +
    '<button id="bs-send" aria-label="Send">➤</button></div>';
  panel.querySelector('.bs-head b').textContent = bot + ' · ' + business;

  document.body.appendChild(launcher);
  document.body.appendChild(panel);

  var msgs = panel.querySelector('#bs-msgs');
  var input = panel.querySelector('#bs-input');
  var greeted = false;

  function add(text, who) {
    var el = document.createElement('div');
    el.className = 'bs-msg ' + (who === 'user' ? 'bs-user' : 'bs-bot');
    el.textContent = text;
    msgs.appendChild(el);
    msgs.scrollTop = msgs.scrollHeight;
    return el;
  }

  function answer(q) {
    var t = q.toLowerCase();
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
    form.innerHTML = '<b>Callback ke liye number dein</b>' +
      '<input name="name" placeholder="Your name" autocomplete="name">' +
      '<input name="phone" placeholder="Mobile number (03xx-xxxxxxx)" autocomplete="tel">' +
      '<button type="button">Request callback</button>';
    msgs.appendChild(form);
    msgs.scrollTop = msgs.scrollHeight;
    form.querySelector('button').onclick = function () {
      var name = form.querySelector('[name=name]').value.trim();
      var phone = form.querySelector('[name=phone]').value.trim();
      if (!name || phone.replace(/\D/g, '').length < 10) {
        add('Meharbani karke sahi naam aur mobile number likhein.', 'bot');
        return;
      }
      try {
        var leads = JSON.parse(localStorage.getItem('botstudio_leads') || '[]');
        leads.push({ name: name, phone: phone, business: business, bot: bot, at: new Date().toISOString() });
        localStorage.setItem('botstudio_leads', JSON.stringify(leads));
      } catch (e) { /* storage unavailable */ }
      form.remove();
      add('Shukriya ' + name + '! Aap ka number mil gaya hai, ' + business + ' ki team jald call karegi.', 'bot');
    };
  }

  function ask(q) {
    if (!q.trim()) return;
    add(q, 'user');
    var typing = add('', 'bot');
    typing.innerHTML = '<span class="bs-typing"><i></i><i></i><i></i></span>';
    setTimeout(function () {
      typing.textContent = answer(q);
      msgs.scrollTop = msgs.scrollHeight;
      if (/(call|phone|number|contact|whatsapp|rabta|admission|fee|fees|price)/i.test(q)) showLeadForm();
    }, 650);
  }

  var chips = ['Fees kitni hai?', 'Timings kya hain?', 'Admission kaise ho?', 'Callback chahiye'];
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
