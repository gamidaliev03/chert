// ===== Сюжет: кенты, миссии, мать, концовки (владелец: story) =====

// --- Кенты: 6 друзей. rot — скрытая гнилость: 0 = надёжный, 1 = кинет без предупреждения ---
const KENTS = [
  { id: 'sanych', name: 'Санёк', nick: 'Санёк', site: 'brod', type: 'gopnik', rot: 0.85,
    bio: 'Знает на Броде всех и никого по-настоящему. Дружит с тобой с первого класса и ни разу не отдал долг.',
    tell: ['на вопрос про долг отвечает «ну конечно, братан»', 'вечно должен и вечно «забыл»', 'позовёт гулять ровно тогда, когда нужны деньги'],
    teach: null },
  { id: 'timur', name: 'Тимур', nick: 'Тимурчик', site: 'brod', type: 'biz', rot: 0.3,
    bio: 'Торгует всем подряд и почти всегда в плюсе. Дружит надёжно, но в разговоре всегда считает проценты.',
    tell: ['считает деньги прямо при тебе', 'вспоминает о долге в разговоре о погоде'],
    teach: 'online' },
  { id: 'zhenya', name: 'Женя', nick: 'Женек', site: 'sad', type: 'hipster', rot: 0.6,
    bio: 'В саду у него цветы, в кармане — терминал. Рассказал про даркнет, но что-то там недоговорил.',
    tell: ['бегающие зрачки', 'слишком быстро говорит про деньги'],
    teach: 'darknet' },
  { id: 'mikhail', name: 'Михалыч', nick: 'Михалыч', site: 'ryzhy', type: 'rybak', rot: 0.08,
    bio: 'Рыбак с Яра. Единственный, кто отдаёт деньги вовремя и зовёт тебя в помощь без выгоды.',
    tell: ['считает вслух и всегда даёт сдачу', 'напоминает про мать и что ты много валяешь'],
    teach: null },
  { id: 'olga', name: 'Ольга', nick: 'Оля', site: 'palm', type: 'hipster', rot: 0.7,
    bio: 'Приехала на Пальмовый берег и сразу ходит в самые дорогие места. Зовёт только тогда, когда нужны деньги.',
    tell: ['зовёт только тогда, когда у тебя есть деньги', 'никогда не платит за себя сразу — «я потом переведу»'],
    teach: 'online' },
  { id: 'petr', name: 'Пётр', nick: 'Петрович', site: 'tuman', type: 'gopnik', rot: 0.45,
    bio: 'Туман, болото и очень много обещаний. Половину своих историй рассказывает дважды.',
    tell: ['много обещает и ничего не делает', 'вечно «забыл», о чём договаривались'],
    teach: null },
];

// --- Манера каждого кента: приветствие, ответ про деньги, отказ ---
const MS_VOICE = {
  sanych: {
    hi: 'Чё, здарова! Ты как, не загнулся ещё? А я вот тоже не загнулся... пока.',
    money: '«Денег? Брат, ты же знаешь — я вчера отдавал. Ну или собирался. Или ты путаешь с кем-то».',
    give: 'Санёк лезет в карман, вытаскивает мятые купюры и суёт тебе в ладонь: «на, только не считай».',
    forget: 'Санёк смотрит в сторону: «А, это... ну это давно было, не считай».',
    party: 'Санёк берёт на себя все счета — от клуба до такси. Ты просто киваешь и идёшь за ним.',
    refuse: 'Санёк отмахивается руками: «Не, не, давай без этого».'
  },
  timur: {
    hi: 'Чёрт, здорово! Слушай, есть разговор — выгодный, как всегда.',
    money: 'Тимур достаёт телефон, показывает сумму и убирает: «Сейчас неудобно, давай в пятницу».',
    give: 'Тимур переводит сразу, без разговоров: «Держи, забирай. С меня приятно».',
    forget: 'Тимур хлопает себя по карману: «Ой, а я тебе уже отдал? Значит, не отдал».',
    party: 'Тимур сам платит за всех и потом ещё считает в уме, кому сколько должен.',
    refuse: 'Тимур мотает головой: «Нет-нет, так нельзя. И вообще, у меня пятница».'
  },
  zhenya: {
    hi: 'О, братан! Ты вовремя — я как раз кое-что проверял.',
    money: 'Женя мнётся, не отрывая глаз от телефона: «Сейчас, секунду... а, нет, не сейчас».',
    give: 'Женя скидывает перевод и сразу отводит взгляд: «Только не спрашивай, откуда».',
    forget: 'Женя очень долго смотрит на телефон, потом: «Какие деньги, братан?».',
    party: 'Женя берёт на себя все траты и потом долго пересчитывает, кому сколько должен.',
    refuse: 'Женя смеётся: «Не, это не ко мне, это не ко мне совсем».'
  },
  mikhail: {
    hi: 'Здорово, Чёрт. Ну как ты? Опять не спал?',
    money: 'Михалыч лезет в карман, считает мелочь и отдаёт всё до рубля: «Держи. Отдашь, когда сможешь».',
    give: 'Михалыч отдаёт сразу и спрашивает потом, как ты живёшь.',
    forget: 'Михалыч сразу вспоминает: «Ты мне должен, я не записываю — помню».',
    party: 'Михалыч платит за всех, но потом стыдит, что много потратил.',
    refuse: 'Михалыч качает головой: «Нет, Чёрт. Так не надо».'
  },
  olga: {
    hi: 'Братан! Я тут в отпуске, но мысль есть одна — денежная.',
    money: 'Ольга улыбается: «У меня сейчас нет, но я переведу завтра». Завтра не наступает никогда.',
    give: 'Ольга переводит и тут же просит: «Только не спрашивай, зачем».',
    forget: 'Ольга пожимает плечами: «Я не понимаю, о каких деньгах ты».',
    party: 'Ольга берёт на себя счёт — но только потому, что рассчитывает свой выигрыш.',
    refuse: 'Ольга смеётся: «Ну ты чего, это же не моя тема».'
  },
  petr: {
    hi: 'Слышь, братан, туман сегодня какой... ничего не видать. И я, кажется, ничего не помню.',
    money: 'Пётр мнётся: «Запиши... нет, нечем. Ладно, потом».',
    give: 'Пётр отдаёт половину и обещает довезти остальное завтра.',
    forget: 'Пётр щурится: «Я? Что? Ничего не помню, туман же».',
    party: 'Пётр ведёт всех в поляну и рассказывает, как отлично он тут живёт.',
    refuse: 'Пётр качает головой: «Не-не, я мимо. Я тут мимо».'
  }
};

// --- Миссии: цепочка от пролога до финала ---
const MS_DEFS = [
  { id: 'prologue', name: 'Пролог: сбросить честность',
    desc: 'В первый день выкинь 100 000 ₽ и работу. Пока ты «честный человек», это не работает.',
    goal: 'Баланс ≤ 0 и никакой работы',
    goalText: function () { return 'Баланс: ' + fmt(ms_balance()) + ', работа: ' + (G.job ? 'есть (' + G.job + ')' : 'бросил'); },
    check: function () { return ms_balance() <= 0 && !G.job; } },
  { id: 'meet', name: 'Свои люди',
    desc: 'Найди трёх кентов и поговори с ними. Друзья — это и есть твой капитал.',
    goal: '3 знакомых кента',
    goalText: function () { return 'Знакомо кентов: ' + ms_kentsMet() + ' из 3'; },
    check: function () { return ms_kentsMet() >= 3; } },
  { id: 'debt', name: 'Первые долги',
    desc: 'Возьми в долг: своими словами, у мамы, у пацанов. Долг — это поводок, а не беда.',
    goal: 'Любой долг',
    goalText: function () { return 'Долгов: ' + (G.loans ? G.loans.length : 0); },
    check: function () { return !!(G.loans && G.loans.length); } },
  { id: 'job', name: 'Подработки',
    desc: 'Отработай смену. Платить будут мало — зато деньги свои, а не кентовы.',
    goal: '1 смена',
    goalText: function () { return 'Смен отработано: ' + ((G.mstory && G.mstory.shifts) || 0); },
    check: function () { return !!(G.mstory && G.mstory.shifts); } },
  { id: 'credit', name: 'Кредиты',
    desc: 'Оформи кредит — на себя или на мать. Банки любят тех, у кого есть родня.',
    goal: 'Кредит (банк или на мать)',
    goalText: function () { return 'Кредитов: ' + ms_creditCount(); },
    check: function () { return ms_creditCount() > 0; } },
  { id: 'lottery', name: 'Лотерейный билет',
    desc: 'Лотерейный билет не найти специально. Но можно купить подозрительно дешёвый.',
    goal: 'Найти билет',
    goalText: function () { return 'Билет: ' + (G.flags && G.flags.lottery ? 'есть' : 'нет'); },
    check: function () { return !!(G.flags && G.flags.lottery) || !!G.won; } },
  { id: 'bankrupt', name: 'Банкротство',
    desc: 'Списывай банковские кредиты — лучше вместе с матерью и в адвокатуре.',
    goal: 'Списание долгов',
    goalText: function () { return 'Банковских долгов: ' + fmt(ms_bankDebt()); },
    check: function () { return !!(G.flags && G.flags.bankrupt); } },
  { id: 'final', name: 'Большой Чёрт',
    desc: 'Стань самым большим чёртом — но за счёт друзей, а не за счёт своей совести.',
    goal: 'Чёртовость 100 и 60 очков утянутых друзей',
    goalText: function () { return 'Чёртовость: ' + Math.round(G.devil || 0) + ' / 100, утянуто: ' + ms_usedScore() + ' / 60'; },
    check: function () { return (G.devil || 0) >= 100 && ms_usedScore() >= 60; } }
];

// --- Мелкие помощники (мягкие вызовы чужих модулей) ---
function ms_hasMod(name) { return typeof MODS !== 'undefined' && !!MODS[name]; }
function ms_balance() { if (typeof balance === 'function') return balance(); return (G.cash || 0) + (G.bank || 0); }
function ms_debt() { if (typeof totalDebt === 'function') return totalDebt(); return 0; }
function ms_pay(n, why) {
  n = Math.round(n || 0);
  if (n <= 0) return true;
  if (ms_hasMod('pay')) return call('pay', n, why) !== false;
  if (typeof pay === 'function') return pay(n, why) !== false;
  if (ms_balance() < n) return false;
  if ((G.cash || 0) >= n) G.cash -= n;
  else { const c = G.cash || 0; G.cash = 0; G.bank = (G.bank || 0) - (n - c); }
  return true;
}
function ms_earn(n, why) {
  n = Math.round(n || 0);
  if (n <= 0) return true;
  if (ms_hasMod('earn')) { call('earn', n, why); return true; }
  if (typeof earn === 'function') { earn(n, why); return true; }
  G.cash = (G.cash || 0) + n;
  return true;
}
function ms_devil(n, why) {
  if (ms_hasMod('addDevil')) { call('addDevil', n, why); return; }
  if (typeof addDevil === 'function') { addDevil(n, why); return; }
  G.devil = clamp((G.devil || 0) + n, 0, 100);
  G.human = clamp((G.human || 0) - n * 0.7, 0, 100);
}
function ms_human(n) {
  if (ms_hasMod('addHuman')) { call('addHuman', n, 'человек'); return; }
  if (typeof addHuman === 'function') { addHuman(n, 'человек'); return; }
  G.human = clamp((G.human || 0) + n, 0, 100);
}
function ms_drink(n) {
  n = Math.round(n || 0);
  if (n <= 0) return;
  if (ms_hasMod('drink')) { call('drink', n); return; }
  if (typeof drink === 'function') { drink(n); return; }
  G.hang = clamp((G.hang || 0) + n * 0.7, 0, 100);
}
function ms_wash(kind) {
  if (ms_hasMod('wash')) { call('wash', kind || 'water'); return; }
  if (typeof wash === 'function') { wash(kind || 'water'); return; }
  G.clean = 100;
}

// --- Данные кентов ---
function ms_kentDef(id) { for (let i = 0; i < KENTS.length; i++) if (KENTS[i].id === id) return KENTS[i]; return null; }
function ms_kent(id) {
  if (!G.kents) G.kents = {};
  if (!G.kents[id]) {
    const K = ms_kentDef(id);
    G.kents[id] = { trust: 0, lvl: 60, cash: K ? (K.rot > 0.5 ? 2500 : 7000) : 3000, owe: 0, youOwe: 0, met: 0, down: 0, up: 0, calls: 0, known: 0, last: 0 };
  }
  return G.kents[id];
}
function ms_kentsMet() { let n = 0; if (!G.kents) return 0; for (const k in G.kents) if (G.kents[k].met) n++; return n; }
// суммарно утянуто друзей вниз — по этому счёту идёт победа
function ms_usedScore() { let n = 0; if (!G.kents) return 0; for (const k in G.kents) n += (G.kents[k].down || 0); return Math.round(n); }
function ms_creditCount() { let n = 0; if (!G.loans) return 0; for (const l of G.loans) if (l.kind === 'bank' || l.who === 'mom') n++; return n; }
function ms_bankDebt() { let n = 0; if (!G.loans) return 0; for (const l of G.loans) if (l.kind === 'bank') n += (l.left || l.amount || 0); return n; }
// найти живого кента рядом с игроком
function ms_kentNpc(id) {
  const list = call('npcs');
  if (list) for (const n of list) { const d = n.def || n; if (d && d.kent === id) return n; }
  return null;
}
function ms_kentWhere(id) {
  const n = ms_kentNpc(id);
  if (n) return { near: true, island: (n.def && n.def.island) || G.island };
  if (typeof W !== 'undefined' && W && W.npcs) {
    for (const d of W.npcs) if (d.role === 'kent' && d.kent === id) return { near: false, island: d.island || W.id };
  }
  const K = ms_kentDef(id);
  return { near: false, island: K ? K.site : null };
}
function ms_islandName(id) { return (ISLANDS[id] && ISLANDS[id].name) || id || 'неизвестный остров'; }
// чем выше доверие, тем яснее видно, кто есть кто
function ms_rotGuess(id) {
  const K = ms_kentDef(id), st = ms_kent(id);
  if (!K) return null;
  if (st.known) return Math.round(K.rot * 100);
  if (!st.met) return null;
  if (st.trust >= 60) return Math.round(K.rot * 100);
  if (st.trust >= 30) return Math.round(K.rot * 100 / 10) * 10;
  return null;
}

// ===== Диалог с кентом =====
function kentTalk(id) {
  const K = ms_kentDef(id);
  if (!K) { toast('Такого друга нет', 'bad'); return; }
  const st = ms_kent(id);
  if (!st.met) {
    st.met = 1;
    G.known = (G.known || 0) + 1;
    toast('Знакомство: ' + K.name + ' (' + K.nick + ')', 'info');
  }
  ms_kentMenu(id, null);
}

// главное меню кента
function ms_kentMenu(id, note) {
  const K = ms_kentDef(id), st = ms_kent(id);
  if (!K) return;
  const npc = ms_kentNpc(id);
  if (npc && npc.h) npc.h.shifty = K.rot > 0.5 ? 1 : 0;
  const V = MS_VOICE[id] || {};
  const text = note || (V.hi || (K.name + ': привет'));
  const opts = [];
  opts.push({ t: 'Поболтать', fn: function () {
    st.trust = clamp(st.trust + 3, 0, 100);
    st.up = (st.up || 0) + 1;
    ms_kentMenu(id, ms_kentChat(id));
  } });
  opts.push({ t: 'Проверить на честность (попросить 100 ₽)', fn: function () {
    ms_kentMenu(id, ms_kentTest(id));
  } });
  opts.push({ t: 'Как его развести', fn: function () { ms_kentDown(id); } });
  opts.push({ t: 'Чему он научит / позвать на работу', fn: function () { ms_kentUp(id); } });
  opts.push({ t: 'Спросить про долг', fn: function () { ms_kentMenu(id, ms_kentDebtLine(id)); } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  dialog({ name: K.name + ' · ' + K.nick, text: text, opts: opts, npc: npc });
}

// обычная болтовня: у надёжных — про жизнь, у гнилых — уход от темы
function ms_kentChat(id) {
  const K = ms_kentDef(id), st = ms_kent(id), V = MS_VOICE[id] || {};
  if (K.rot > 0.5) {
    st.trust = clamp(st.trust - 1, 0, 100);
    return (V.forget || 'Он вдруг переводит разговор на погоду.') + '\nТы так и не понял, о чём он.';
  }
  st.trust = clamp(st.trust + 1, 0, 100);
  if (id === 'mikhail') return 'Михалыч рассказывает про рыбу, про погоду и про то, что мать просила тебя позвонить.';
  if (id === 'timur') return 'Тимур рассказывает про схему, которая «работает всегда», и называет три цифры.';
  if (id === 'zhenya') return 'Женя рассказывает про сад, про серверы и про то, как «всё можно решить тихо».';
  if (id === 'olga') return 'Ольга рассказывает про берег, про людей и про то, как все вокруг должны.';
  if (id === 'petr') return 'Пётр рассказывает, что у него самого денег нет, но у его друга есть.';
  return 'Санёк рассказывает, как они с пацанами «раскрутили» кого-то на Броде. Имя он не помнит.';
}

// проверка честности: гнилый уходит от ответа, надёжный отдаёт сразу
function ms_kentTest(id) {
  const K = ms_kentDef(id), st = ms_kent(id), V = MS_VOICE[id] || {};
  if (K.rot >= 0.5) {
    st.trust = clamp(st.trust - 4, 0, 100);
    st.down = (st.down || 0) + 2;
    return (V.money || 'Он мнётся и переводит взгляд.') + '\nПризнак: он гнилой.';
  }
  if (K.rot >= 0.3) {
    st.trust = clamp(st.trust + 1, 0, 100);
    return (V.money || 'Он откладывает до пятницы.') + '\nПризнак: не совсем честный, но и не подлец.';
  }
  st.trust = clamp(st.trust + 6, 0, 100);
  st.up = (st.up || 0) + 3;
  ms_earn(100, 'вернул 100 ₽');
  return (V.give || 'Он даёт 100 ₽.') + '\nПризнак: надёжный. Долг можно просить.';
}

function ms_kentDebtLine(id) {
  const K = ms_kentDef(id), st = ms_kent(id), V = MS_VOICE[id] || {};
  if ((st.owe || 0) > 0) {
    if (K.rot > 0.5) return (V.forget || 'Он не помнит долга.') + ' Долг: ' + fmt(st.owe) + '\nТы можешь забрать долг хоть сейчас — или подождать, когда он сам принесёт.';
    return '«Держи, не копей, только отдай потом». Долг: ' + fmt(st.owe) + '\nТы можешь потребовать долг сейчас.';
  }
  if ((st.youOwe || 0) > 0) return 'Ты должен ему: ' + fmt(st.youOwe) + '. Он напомнит — обязательно.';
  return 'Долгов нет. Пока.';
}

// подменю: как утянуть кента вниз
function ms_kentDown(id) {
  const K = ms_kentDef(id);
  if (!K) return;
  const n = ms_kentCashFor(id);
  const opts = [];
  opts.push({ t: 'Позвать на гулянку — за его счёт (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'party', n)); } });
  opts.push({ t: 'Дать кредит — он не отдаст (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'loan', n)); } });
  opts.push({ t: 'Уговорить его влезть в кредит (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'credit', n)); } });
  opts.push({ t: 'Кинуть таксиста на его счёт (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'car', n)); } });
  opts.push({ t: 'Развести его, подставить (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'setup', n)); } });
  opts.push({ t: 'Втянуть в пирамидку (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'pyramid', n)); } });
  opts.push({ t: 'Бухать в баре в долг (' + fmt(n) + ')', fn: function () { ms_downResult(id, pullDown(id, 'drink', n)); } });
  opts.push({ t: 'Назад', fn: function () { ms_kentMenu(id, null); } });
  dialog({ name: K.name + ' — развести', text: 'Выбери, как ты его обработаешь. Он пока не знает, что ты что-то задумал.', opts: opts });
}

function ms_downResult(id, res) {
  const K = ms_kentDef(id);
  const opts = [];
  opts.push({ t: 'Дальше', fn: function () { ms_kentMenu(id, null); } });
  dialog({ name: K ? K.name : 'Кент', text: res && res.text ? res.text : 'Ничего не вышло.', opts: opts });
}

// сколько можно с него взять
function ms_kentCashFor(id) {
  const st = ms_kent(id);
  return clamp(Math.round((st.cash || 0) * 0.35), 500, 20000);
}

// подменю: кент тянет тебя вверх
function ms_kentUp(id) {
  const K = ms_kentDef(id);
  if (!K) return;
  const opts = [];
  if (K.teach === 'online') opts.push({ t: 'Научить заработку в интернете', fn: function () { ms_upResult(id, pullUp(id, 'teach')); } });
  if (K.teach === 'darknet') opts.push({ t: 'Рассказать про даркнет', fn: function () { ms_upResult(id, pullUp(id, 'teach')); } });
  if (!K.teach) opts.push({ t: 'Спросить, чему он научит', dis: true, tip: 'Он ничему не учит' });
  opts.push({ t: 'Взять у него подработку', fn: function () { ms_upResult(id, pullUp(id, 'work')); } });
  opts.push({ t: 'Назад', fn: function () { ms_kentMenu(id, null); } });
  dialog({ name: K.name + ' — вверх', text: 'Друзья тянут тебя вверх. Твоя задача — тянуть их вниз.', opts: opts });
}

function ms_upResult(id, res) {
  const K = ms_kentDef(id);
  const opts = [];
  opts.push({ t: 'Дальше', fn: function () { ms_kentMenu(id, null); } });
  dialog({ name: K ? K.name : 'Кент', text: res && res.text ? res.text : 'Ничего.', opts: opts });
}

// ===== Тянуть вниз =====
// how: party | loan | credit | car | setup | pyramid | drink
function pullDown(id, how, n) {
  const K = ms_kentDef(id), st = ms_kent(id);
  if (!K) return { ok: false, text: 'Такого друга нет.' };
  n = Math.max(0, Math.round(n || 0));
  const V = MS_VOICE[id] || {};
  let text = '', ok = false, gained = 0;
  if (how === 'party') {
    const cost = Math.min(n, Math.max(0, st.cash || 0));
    if (cost < 300) {
      text = V.refuse || 'У него нет денег.';
      st.trust = clamp(st.trust - 3, 0, 100);
    } else {
      st.cash -= cost;
      st.down = (st.down || 0) + 12;
      st.lvl = clamp((st.lvl || 50) - 5, 0, 100);
      st.up = Math.max(0, (st.up || 0) - 4);
      ms_drink(Math.round(cost / 150));
      ms_devil(9, 'гулянка за счёт ' + K.name);
      ok = true;
      text = (V.party || 'Он платит за всех.') + '\nТы нагулялся за ' + fmt(cost) + ' его денег. ' + K.name + ' теперь чуть ниже, чем был.';
    }
  } else if (how === 'loan') {
    if (ms_balance() < n) {
      text = 'У тебя самого нет столько. Сначала разведи кого-нибудь ещё.';
    } else {
      ms_pay(n, 'кредит ' + K.name);
      st.owe = (st.owe || 0) + n;
      st.down = (st.down || 0) + 9;
      st.lvl = clamp((st.lvl || 50) - 3, 0, 100);
      ms_devil(6, 'кредит ' + K.name);
      ok = true;
      text = (K.rot > 0.5 ? (V.money || 'Он берёт и тут же забывает.') : 'Он берёт и честно обещает отдать.') + '\nТеперь он должен тебе ' + fmt(n) + '. Долг можно забрать досрочно — с процентами.';
    }
  } else if (how === 'credit') {
    if ((st.trust || 0) < 15 && K.rot > 0.5) {
      text = V.refuse || 'Он не соглашается: без доверия кредит не дадут и ему.';
      st.trust = clamp(st.trust - 2, 0, 100);
    } else {
      const debt = Math.round(n * 1.5);
      st.owe = (st.owe || 0) + debt;
      st.down = (st.down || 0) + 14;
      st.lvl = clamp((st.lvl || 50) - 6, 0, 100);
      ms_devil(7, 'кредит под ' + K.name);
      ok = true;
      text = 'Он подписал кредит на себя — ' + fmt(debt) + ' с процентами. Теперь его будут доставать.\nТы можешь прийти за долгом, когда ему будет совсем плохо.';
    }
  } else if (how === 'car') {
    const fare = clamp(n, 200, 3000);
    st.cash = Math.max(0, (st.cash || 0) - Math.round(fare * 0.6));
    st.down = (st.down || 0) + 8;
    st.lvl = clamp((st.lvl || 50) - 2, 0, 100);
    ms_earn(fare, 'такси за чужой счёт');
    gained = fare;
    ms_devil(5, 'такси за чужой счёт');
    ok = true;
    text = 'Вы сели с ним в такси. Ты вышел у лавки, а счёт ушёл ему — водитель поверил кенту.\nСэкономлено: ' + fmt(fare) + '. Кент теперь должен чуть больше, чем раньше.';
  } else if (how === 'setup') {
    st.cash = Math.max(0, (st.cash || 0) - n);
    ms_earn(n, 'развёл ' + K.name);
    gained = n;
    st.down = (st.down || 0) + 16;
    st.lvl = clamp((st.lvl || 50) - 8, 0, 100);
    st.trust = clamp(st.trust - 12, 0, 100);
    ms_devil(11, 'развёл ' + K.name);
    ok = true;
    text = 'Ты подсунул ему «редкий товар» и взял свои ' + fmt(n) + '. ' + K.name + ' потом поймёт, что его развели.\nУтянуто очков: ' + st.down + '.';
  } else if (how === 'pyramid') {
    const knows = (G.flags && G.flags.pyr) || (G.pyr && G.pyr.unlocked) || (G.flags && G.flags.online);
    if (!knows) {
      text = 'Ты ещё не знаешь, как устроены пирамидки. Спроси у кента, который торгует в интернете.';
    } else {
      st.cash = Math.max(0, (st.cash || 0) - n);
      ms_earn(n, 'пирамидка');
      gained = n;
      st.down = (st.down || 0) + 12;
      st.lvl = clamp((st.lvl || 50) - 5, 0, 100);
      ms_devil(8, 'пирамидка');
      if (G.pyr && G.pyr.investors) G.pyr.investors.push({ id: id, amount: n, t: 0 });
      ok = true;
      text = 'Ты втянул его в «пирамидку». Деньги он отдал тебе, а проценты обещаны на следующий месяц.\nПроцент с ' + fmt(n) + ' ты, конечно, не отдашь.';
    }
  } else if (how === 'drink') {
    const cost = Math.min(n, Math.max(0, st.cash || 0));
    if (cost < 200) { text = V.refuse || 'Он не потянет даже на кружку.'; }
    else {
      st.cash -= cost;
      st.down = (st.down || 0) + 10;
      st.lvl = clamp((st.lvl || 50) - 4, 0, 100);
      ms_drink(Math.round(cost / 90));
      ms_devil(7, 'выпил за чужой счёт');
      ok = true;
      text = 'Вы напились в баре, и он оплатил счёт — в долг, разумеется.\nТеперь от тебя воняет, а у него — долг ' + fmt(Math.round(cost / 3)) + ' в бар.';
    }
  } else {
    text = 'Такого способа нет.';
  }
  // гнилый кент может кинуть тебя в ответ
  if (ok && K.rot >= 0.6 && (how === 'setup' || how === 'loan') && chance(0.22)) {
    if (how === 'loan') ms_earn(Math.round(n * 0.6), 'вернули деньги');
    st.owe = Math.max(0, (st.owe || 0) - (how === 'loan' ? n : 0));
    st.trust = 0;
    emit('betray', id);
    text += '\nНо потом он тебя кинул: деньги исчезли, а он уже не узнаёт тебя. Признак: бегающие зрачки.';
    st.last = 1;
  }
  if (ok) { emit('kent', id, how); emit('betrayed', id); }
  if (gained) toast('Ты снял ' + fmt(gained) + ' за счёт ' + K.name, 'devil');
  return { ok: ok, text: text, gained: gained };
}

// ===== Тянуть вверх (это делает кент) =====
// what: teach | work
function pullUp(id, what) {
  const K = ms_kentDef(id), st = ms_kent(id);
  if (!K) return { ok: false, text: 'Такого друга нет.' };
  let text = '', ok = false;
  if (what === 'teach') {
    if (!K.teach) { text = 'Он тебе ничему учить не умеет — только пить и рассказывать байки.'; }
    else if (K.teach === 'online' && G.flags && G.flags.online) { text = 'Он уже рассказывал про интернет-деньги. Повторяет то же самое.'; }
    else if (K.teach === 'darknet' && G.flags && G.flags.darknet) { text = 'Про даркнет ты уже знаешь. Он только добавляет деталей.'; }
    else {
      st.up = (st.up || 0) + 15;
      st.lvl = clamp((st.lvl || 50) + 8, 0, 100);
      st.trust = clamp(st.trust + 10, 0, 100);
      G.flags = G.flags || {};
      if (K.teach === 'online') {
        G.flags.online = 1;
        text = K.name + ' объясняет, как зарабатывать в интернете, не выходя из дома.\nТеперь ты знаешь: онлайн-заработок. Открылась доска объявлений.';
      } else {
        G.flags.darknet = 1;
        text = K.name + ' объясняет, что такое даркнет.\nТеперь ты знаешь про даркнет. На островах есть терминал, где продают всякое.';
      }
      ms_human(2);
      ok = true;
    }
  } else if (what === 'work') {
    const pay = 400 + Math.round(Math.random() * 600);
    ms_earn(pay, 'подработка у ' + K.name);
    st.up = (st.up || 0) + 10;
    st.trust = clamp(st.trust + 5, 0, 100);
    ms_human(3);
    ok = true;
    text = K.name + ' взял тебя с собой на смену: таскать коробки, держать баннер, отдавать товар.\nЗаплатили ' + fmt(pay) + '. Денег немного, зато свои.';
  } else {
    text = 'Он не понял, чего ты от него хочешь.';
  }
  if (ok) emit('kent', id, what);
  return { ok: ok, text: text };
}

// ===== Миссии =====
function ms_missionDef(id) { for (let i = 0; i < MS_DEFS.length; i++) if (MS_DEFS[i].id === id) return MS_DEFS[i]; return null; }
function ms_currentMission() {
  const act = G.missions && G.missions.active;
  if (!act) return null;
  for (const k in act) if (act[k]) return k;
  return null;
}
function startMission(id) {
  const d = ms_missionDef(id);
  if (!d) return false;
  G.missions = G.missions || { active: {}, done: {} };
  G.missions.active = G.missions.active || {};
  G.missions.done = G.missions.done || {};
  if (G.missions.done[id]) return false;
  G.missions.active[id] = { t: 0, p: 0 };
  notify('Дело: ' + d.name, d.desc);
  return true;
}
function completeMission(id) {
  const d = ms_missionDef(id);
  if (!d) return false;
  G.missions = G.missions || { active: {}, done: {} };
  if (G.missions.done[id]) return false;
  G.missions.done[id] = 1;
  if (G.missions.active) delete G.missions.active[id];
  notify('Дело закрыто: ' + d.name, 'Одна гора снята. Дальше будет хуже.', 'good');
  ms_devil(4, 'миссия ' + id);
  if (id === 'prologue') emit('prologue', true);
  ms_advance();
  return true;
}
// запустить следующее дело по цепочке
function ms_advance() {
  for (const d of MS_DEFS) {
    if (!G.missions.done[d.id]) { startMission(d.id); return d.id; }
  }
  return null;
}

function updateMissions(dt) {
  if (!G.missions) return;
  G.mstory = G.mstory || {};
  // бегающие зрачки у гнилых кентов, которые сейчас рядом
  const list = call('npcs');
  if (list) for (const n of list) {
    const d = n.def || n;
    if (d && d.kent && n.h) { const K = ms_kentDef(d.kent); if (K) n.h.shifty = K.rot > 0.5 ? 1 : 0; }
  }
  ms_kentCalls(dt);
  // проверка активного дела
  G.mstory.checkT = (G.mstory.checkT || 0) - dt;
  if (G.mstory.checkT <= 0) {
    G.mstory.checkT = 0.5;
    const cur = ms_currentMission();
    if (cur) {
      const d = ms_missionDef(cur);
      if (d && d.check && d.check()) completeMission(cur);
    }
  }
}

// ===== Концовки =====
function winGame(kind) {
  if (G.mstory && G.mstory.won) return;
  G.mstory = G.mstory || {};
  G.mstory.won = 1;
  const stats = {
    'Дней прожито': Math.floor(G.time) + 1,
    'Чёртовость': Math.round(G.devil || 0),
    'Человечность': Math.round(G.human || 0),
    'Утянуто друзей': ms_usedScore(),
    'Тебя знают': (G.known || 0) + ' чел.',
    'Долг': fmt(ms_debt()),
    'Денег': fmt(ms_balance())
  };
  if (kind === 'human') {
    gameOverScreen('Остался человеком', 'Ты так и не стал чёртом. Работа, мама, кредит под 8 процентов. Зато ты — человек.', stats);
    return;
  }
  winScreen('БОЛЬШОЙ ЧЁРТ', 'Работают за тебя чужие руки, а долги — чужие. Ты не вор: ты просто умеешь пользоваться друзьями.\nМихали всё ещё звонит по пятницам.', stats);
}

// ===== Мать =====
function momTalk(n) {
  const M = G.mom || (G.mom = { mood: 55, pocketT: 0, nagT: 0 });
  const opts = [];
  opts.push({ t: 'Попросить денег', fn: function () { ms_momMenu(n, ms_momMoney()); } });
  opts.push({ t: 'Взять кредит на мать', fn: function () { ms_momMenu(n, ms_momLoan()); } });
  opts.push({ t: 'Поехать с матерью к адвокату', fn: function () { ms_momMenu(n, ms_momLawyer()); } });
  opts.push({ t: 'Поговорить', fn: function () {
    M.mood = clamp(M.mood + 6, 0, 100);
    ms_momMenu(n, '«Опять ты, Чёрт...» Настроение матери: ' + Math.round(M.mood) + '/100.');
  } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  dialog({ name: 'Мать', text: '«Ну как ты, сынок? Опять голодный? Опять долг?»', opts: opts, npc: n });
}
function ms_momMenu(n, text) {
  const M = G.mom || (G.mom = { mood: 55, pocketT: 0, nagT: 0 });
  const opts = [];
  opts.push({ t: 'Попросить денег', fn: function () { ms_momMenu(n, ms_momMoney()); } });
  opts.push({ t: 'Взять кредит на мать', fn: function () { ms_momMenu(n, ms_momLoan()); } });
  opts.push({ t: 'Поехать с матерью к адвокату', fn: function () { ms_momMenu(n, ms_momLawyer()); } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  dialog({ name: 'Мать', text: text + '\nНастроение: ' + Math.round(M.mood) + '/100, ты должен матери: ' + fmt(M.owe || 0), opts: opts, npc: n });
}
function ms_momMoney() {
  const M = G.mom;
  if ((M.owe || 0) > 0) return '«Денег? Ты и так должен мне ' + fmt(M.owe) + '. Сначала отдай, потом проси.»';
  if (M.mood < 35) return '«Денег нет, сынок. Сама в долгу, а ты...» Она отворачивается.';
  const sum = 500 + Math.round(Math.random() * 1500);
  M.mood = clamp(M.mood - 8, 0, 100);
  M.owe = (M.owe || 0) + sum;
  ms_earn(sum, 'мать дала денег');
  return 'Мать отдала ' + fmt(sum) + ' и записала в блокноте: «Ты должен мне ' + fmt(M.owe) + '».';
}
function ms_momLoan() {
  const amount = 10000;
  const loan = ms_takeLoan(amount, 'mom');
  if (!loan) return '«Кредит? Ты же знаешь, как ты живёшь. Нет уж, не надо.» Мать отговаривает.';
  return 'Мать расписалась поручительницей. Кредит на ' + fmt(amount) + ' оформлен на мать. Её будут доставать — не тебя. Почти.';
}
// взять кредит (мягко: экономика может и не дать)
function ms_takeLoan(amount, who) {
  amount = Math.round(amount || 0);
  if (amount <= 0) return null;
  if (ms_hasMod('takeLoan')) return call('takeLoan', 'mfo', amount, who || 'self') || null;
  if (typeof takeLoan === 'function') return takeLoan('mfo', amount, who || 'self') || null;
  // запасной путь: экономики нет — оформляем вручную
  if (!G.loans) G.loans = [];
  const id = G.nextLoan || 1;
  G.nextLoan = id + 1;
  const loan = { id: id, lender: 'mfo', kind: 'people', amount: amount, left: amount, rate: 0.5, term: 1, who: who || 'self', t: 0 };
  G.loans.push(loan);
  ms_earn(amount, 'кредит');
  emit('loan', loan);
  return loan;
}
function ms_momLawyer() {
  G.flags = G.flags || {};
  const hasLaw = (typeof ISLANDS !== 'undefined' && !!ISLANDS['law']) || (typeof hasInterior === 'function' && hasInterior('law'));
  if (!hasLaw) return '«Адвокатура далеко, сынок. Давай подождём, пока не прижмёт.» Мать боится дороги.';
  G.flags.momLawyer = 1;
  if (typeof travel === 'function' && travel('law')) return 'Мать взяла тебя под руку: «Поехали к адвокату. Я рядом, не боюсь.»';
  return 'Мать поехала с тобой к адвокату. Главное, что она рядом.';
}

// ===== Банкротство (адвокат) =====
function ms_bankruptFlow() {
  const hasMom = !!(G.flags && G.flags.momLawyer);
  const bank = ms_bankDebt();
  const opts = [];
  opts.push({ t: 'Списать банковские кредиты (' + fmt(bank) + ')', fn: function () { ms_bankruptDo(); } });
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({ name: 'Адвокат', text: 'Адвокат устало перебирает бумаги.\nСписываются только банковские кредиты. Долги «пацанам», на мать и по поручительству — нет.\n' + (hasMom ? 'Мать рядом: с её подписью банк пойдёт навстречу.' : 'Мать не пришла: без её подписи банк будет спорить.'), opts: opts });
}
function ms_bankruptDo() {
  let done = false;
  if (ms_hasMod('doBankrupt')) done = call('doBankrupt') !== false;
  else if (typeof doBankrupt === 'function') done = doBankrupt() !== false;
  else {
    let n = 0;
    G.loans = (G.loans || []).filter(function (l) { if (l.kind === 'bank') { n++; return false; } return true; });
    done = n > 0;
  }
  if (done) {
    G.flags.bankrupt = 1;
    notify('Банкротство', 'Банковские кредиты списаны. Остались только те, кому ты должен пацанам.', 'good');
    emit('bankrupt');
  } else {
    toast('Адвокат: «Сначала приходите с матерью. И с заявлением.»', 'bad');
  }
}

// ===== Звонки от кентов =====
// гнилый звонит только когда у тебя есть деньги, надёжный — когда просто соскучился
function ms_kentCall(id) {
  const K = ms_kentDef(id), st = ms_kent(id);
  if (!K) return;
  const rotten = K.rot > 0.5;
  const ask = 2000 + Math.round(Math.random() * 3000);
  const opts = [];
  if (rotten) {
    opts.push({ t: 'Дать ' + fmt(ask), fn: function () {
      if (!ms_pay(ask, 'Занял для ' + K.name)) { toast('Не хватило денег', 'bad'); return; }
      st.youOwe = (st.youOwe || 0) + ask;
      st.trust = clamp(st.trust + 5, 0, 100);
      toast(K.name + ' взял у тебя ' + fmt(ask) + '. Отдаст ли — вопрос', 'bad');
    } });
    opts.push({ t: 'Отказать', fn: function () { st.trust = clamp(st.trust - 4, 0, 100); toast('Ты отказал ' + K.name, 'info'); } });
  } else {
    opts.push({ t: 'Взять подработку', fn: function () { pullUp(id, 'work'); } });
    opts.push({ t: 'Просто поговорить', fn: function () { kentTalk(id); } });
  }
  callIncoming({
    name: K.name,
    text: rotten ? ('«Братан, выручай: ' + fmt(ask) + ' на пару дней. Отдам, честно-честно.»') : '«Слушай, как дела? Я тут подумал про тебя. Заедь ко мне.»',
    timer: 16,
    opts: opts,
    onMiss: function () { st.trust = clamp(st.trust - 5, 0, 100); st.calls = (st.calls || 0) + 1; toast('Ты не взял звонок: ' + K.name, 'bad'); }
  });
}
function ms_kentCalls(dt) {
  const M = G.mstory;
  if (!M) return;
  M.callT = (M.callT || 0) - dt;
  if (M.callT > 0) return;
  M.callT = 150 + Math.random() * 180;
  if (typeof UI !== 'undefined' && (UI.call || UI.dlg || UI.phoneOpen || UI.over)) return;
  if (G.state !== 'play') return;
  const cands = [];
  for (const K of KENTS) { const st = ms_kent(K.id); if (st.met) cands.push(K); }
  if (!cands.length) return;
  const K = cands[Math.floor(Math.random() * cands.length)];
  const st = ms_kent(K.id);
  if (K.rot > 0.5 && ms_balance() < 3000) return;   // зовёт только когда нужны деньги
  st.calls = (st.calls || 0) + 1;
  ms_kentCall(K.id);
}

// ===== Телефон: вкладка «Кенты» =====
function ms_renderKents(body) {
  const top = document.createElement('div');
  top.className = 'shop-item';
  top.style.marginBottom = '8px';
  const s1 = document.createElement('span'); s1.textContent = 'Кенты';
  const b1 = document.createElement('b'); b1.textContent = 'знакомо: ' + ms_kentsMet() + ' / ' + KENTS.length;
  top.appendChild(s1); top.appendChild(b1);
  body.appendChild(top);
  for (const K of KENTS) {
    const st = ms_kent(K.id);
    const w = ms_kentWhere(K.id);
    const card = document.createElement('div'); card.className = 'loan'; card.style.marginBottom = '7px';
    const ln = document.createElement('div'); ln.className = 'ln';
    const n1 = document.createElement('span'); n1.textContent = K.name + ' · ' + K.nick;
    const n2 = document.createElement('b'); n2.textContent = st.met ? 'знаком' : 'не знаком';
    ln.appendChild(n1); ln.appendChild(n2);
    card.appendChild(ln);
    const l1 = document.createElement('div'); l1.className = 'lt';
    l1.textContent = ms_islandName(w.island) + (w.near ? ' — рядом с тобой' : ' — не рядом');
    card.appendChild(l1);
    const l2 = document.createElement('div'); l2.className = 'lt';
    if (st.met) l2.textContent = 'Доверие ' + Math.round(st.trust) + '/100 · Уровень ' + Math.round(st.lvl) + ' · Вниз ' + Math.round(st.down) + ' · Вверх ' + Math.round(st.up);
    else l2.textContent = 'Ты его ещё не знаешь. Найди и поговори.';
    card.appendChild(l2);
    const l3 = document.createElement('div'); l3.className = 'lt';
    const g = ms_rotGuess(K.id);
    l3.textContent = 'Надёжность: ' + (g === null ? '?' : g + '%') + (st.owe > 0 ? ' · он должен тебе ' + fmt(st.owe) : '') + (st.youOwe > 0 ? ' · ты должен ему ' + fmt(st.youOwe) : '');
    card.appendChild(l3);
    if (st.met) {
      const l4 = document.createElement('div'); l4.className = 'lt';
      l4.textContent = 'Признаки: ' + K.tell.join('; ');
      card.appendChild(l4);
    }
    const row = document.createElement('div'); row.className = 'shop-item'; row.style.marginTop = '6px';
    const sp = document.createElement('span'); sp.textContent = st.met ? 'Поговорить' : 'Позвонить';
    const btn = document.createElement('button'); btn.textContent = st.met ? 'Поговорить' : 'Позвонить';
    btn.addEventListener('click', function () { closePhone(); if (st.met) kentTalk(K.id); else ms_kentCall(K.id); });
    row.appendChild(sp); row.appendChild(btn);
    card.appendChild(row);
    body.appendChild(card);
  }
}

// ===== Телефон: вкладка «Дела» (миссии и объявления) =====
function ms_renderDeals(body) {
  const cur = ms_currentMission();
  const d = ms_missionDef(cur);
  const card = document.createElement('div'); card.className = 'loan';
  const ln = document.createElement('div'); ln.className = 'ln';
  const n1 = document.createElement('span'); n1.textContent = d ? d.name : 'Дел нет';
  const n2 = document.createElement('b'); n2.textContent = d ? d.goal : '—';
  ln.appendChild(n1); ln.appendChild(n2);
  card.appendChild(ln);
  const l1 = document.createElement('div'); l1.className = 'lt';
  l1.textContent = d ? d.desc : 'Найди, с кем поговорить, и начнётся цепочка.';
  card.appendChild(l1);
  if (d) {
    const l2 = document.createElement('div'); l2.className = 'lt';
    l2.textContent = 'Сейчас: ' + d.goalText();
    card.appendChild(l2);
  }
  body.appendChild(card);
  const done = document.createElement('div');
  done.style.cssText = 'font-size:12px;font-weight:900;color:#5b6478;margin:10px 0 4px';
  done.textContent = 'Закрытые дела';
  body.appendChild(done);
  let any = false;
  for (const md of MS_DEFS) {
    if (!G.missions.done[md.id]) continue;
    any = true;
    const r = document.createElement('div'); r.className = 'shop-item'; r.style.marginBottom = '4px';
    const sp = document.createElement('span'); sp.textContent = '✓ ' + md.name;
    const b = document.createElement('b'); b.textContent = 'готово';
    r.appendChild(sp); r.appendChild(b);
    body.appendChild(r);
  }
  if (!any) {
    const e = document.createElement('div'); e.className = 'empty'; e.style.padding = '10px';
    e.textContent = 'Пока ни одного дела не закрыто';
    body.appendChild(e);
  }
  const bh = document.createElement('div');
  bh.style.cssText = 'font-size:12px;font-weight:900;color:#5b6478;margin:12px 0 4px';
  bh.textContent = 'Объявления';
  body.appendChild(bh);
  const cons = G.contracts || [];
  if (!cons.length) {
    const e2 = document.createElement('div'); e2.className = 'empty'; e2.style.padding = '10px';
    e2.textContent = 'Объявлений нет. Загляни на доску в городе.';
    body.appendChild(e2);
  }
  for (const c of cons) {
    const r = document.createElement('div'); r.className = 'shop-item'; r.style.marginBottom = '5px';
    const sp = document.createElement('span'); sp.textContent = c.title + ' — ' + fmt(c.pay);
    const btn = document.createElement('button'); btn.textContent = 'Взять';
    btn.addEventListener('click', function () { closePhone(); if (typeof openBoard === 'function') openBoard(null); else emit('contract', c); });
    r.appendChild(sp); r.appendChild(btn);
    body.appendChild(r);
  }
}

// ===== Инициализация и события =====
function initMissions() {
  G.kents = {};
  for (const K of KENTS) {
    G.kents[K.id] = { trust: 0, lvl: 60, cash: K.rot > 0.5 ? 2500 : 7000, owe: 0, youOwe: 0, met: 0, down: 0, up: 0, calls: 0, known: 0, last: 0 };
  }
  G.missions = { active: {}, done: {} };
  G.mstory = { callT: 150, checkT: 0.5, shifts: 0, won: 0, hintT: 0 };
  G.flags = G.flags || {};
  G.mom = G.mom || { mood: 55, pocketT: 0, nagT: 0 };
  G.mom.owe = 0;
  addPhoneTab('kents', 'Кенты', ms_renderKents);
  addPhoneTab('deals', 'Дела', ms_renderDeals);
  startMission('prologue');
}

// конец первого дня: если не выкинул деньги и работу — остаёшься человеком
on('day', function (n) {
  if (n !== 1) return;
  if (G.missions && G.missions.done['prologue']) return;
  emit('prologue', false);
  if (ms_hasMod('initEconomy')) return;   // проигрыш пролога проверяет экономика
  call('gameOver', 'prologue');
});
on('jobEnd', function () { if (G.mstory) G.mstory.shifts = (G.mstory.shifts || 0) + 1; });
on('talk', function (npc) {
  if (!npc) return;
  const d = npc.def || npc;
  if (!d) return;
  if (typeof UI !== 'undefined' && UI.dlg) return;
  if (d.role === 'kent' && d.kent) kentTalk(d.kent);
  else if (d.role === 'mother') momTalk(npc);
});

reg('initMissions', initMissions);
reg('updateMissions', updateMissions);
reg('kentTalk', kentTalk);
reg('momTalk', momTalk);
reg('pullDown', pullDown);
reg('pullUp', pullUp);
reg('startMission', startMission);
reg('completeMission', completeMission);
reg('winGame', winGame);
