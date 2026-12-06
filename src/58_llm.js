// ===== ИИ-режим: реплики персонажей от языковой модели =====
// Ключ API лежит только в localStorage игрока (chert_llm_v1); в игровых данных (G) его нет.
// Запросы уходят только на endpoint выбранного провайдера.

const LLM_STORE = 'chert_llm_v1';
const LLM_TIMEOUT = 12000;      // таймаут ответа, мс
const LLM_GAP = 1500;           // не чаще одного запроса в 1.5 с
const LLM_MAXCACHE = 300;       // размер кэша ответов за сессию

const LLM_PROVIDERS = {
  deepseek: { name: 'DeepSeek', url: 'https://api.deepseek.com/chat/completions', model: 'deepseek-chat' },
  gemini: { name: 'Gemini', base: 'https://generativelanguage.googleapis.com/v1beta/models/', model: 'gemini-2.0-flash' },
};

// роли NPC -> короткое описание для системного промпта
const LLM_ROLES = {
  mfo: 'хозяин МФО, кредитор под проценты',
  bank: 'банкир',
  lender: 'частный кредитор, даёт деньги в долг',
  mother: 'твоя мать',
  kent: 'старый друг, с которым вы связаны деньгами',
  boss: 'работодатель, у него есть подработка',
  lawyer: 'адвокат, ведёт банкротные дела',
  clerk: 'продавец в лавке',
  barman: 'бармен',
  bouncer: 'вышибала, работает на тех, кто крупный долг',
  police: 'полицейский',
  collector: 'коллектор долгов, приходит выбивать',
  captain: 'капитан парома',
  fishman: 'рыбак',
  shuler: 'шулер в игровом зале',
  witch: 'колдунья, знает много чего странного',
  vendor: 'лавочник',
  buyer: 'скупщик товара',
  medic: 'медработник',
  resident: 'обычный житель острова',
  florist: 'продавщица цветов',
  master: 'хозяин мастерской',
  elite: 'член отряда Анти-Чёрт',
  hotel: 'администратор гостиницы',
  mfc: 'сотрудник МФЦ',
  taxist: 'таксист',
  driver: 'водитель',
  girl: 'девушка из посёлка',
  kid: 'пацан',
  starik: 'старик',
  mom: 'мать',
};

// типы персонажа (HUM_STYLE) -> манеры и облик
const LLM_TYPES = {
  chert: 'обычный парень в тёмной одежде с капюшоном',
  babka: 'пожилая бабушка в платке, говорит просто',
  hipster: 'модный молодой в шапке, сленг и понты',
  rybak: 'рыбак в тельняшке и кепке, немногословный',
  gopnik: 'пришквартный парень в спортивном костюме, хитрый и наглый',
  biz: 'деловой человек в костюме, считает деньги',
  mayor: 'важный человек в цилиндре, важничает',
  mfo: 'толстый хозяин МФО с усами, хищный и вежливый',
  florist: 'продавщица цветов, добрая и уставшая',
  clerk: 'продавец в форме, вежливо отвечает',
  vendor: 'лавочник в тёмных очках, торгуется',
  banker: 'банкир в очках, сухой и официальный',
  master: 'мастер с усами, говорит загадками',
  captain: 'капитан в фуражке, командный голос',
  fishman: 'рыбак в кепке, спокойный и наблюдательный',
  shuler: 'жулик-карточник, врёт и хитрит',
  witch: 'ведьма в чёрном, говорит загадками',
  collector: 'суровый сборщик долгов в бандане, угрожает',
  bouncer: 'здоровенный вышибала в тёмных очках, угрожает',
  elite: 'член отряда Анти-Чёрт в шлеме, ледяной',
  police: 'полицейский, говорит по уставу',
  kent: 'старый приятель, своих не бросает, но и денег не держит',
  lawyer: 'адвокат в костюме, всё взвешивает',
  barman: 'бармен с усами, всё знает и молчит',
  medic: 'медработник в белом халате, усталый',
  taxist: 'таксист, торгуется за поездку',
  driver: 'водитель, скупой на слова',
  girl: 'девушка, весёлая и хитрая',
  kid: 'пацан, дерзкий и голодный',
  starik: 'старик в кепке, поучает',
  mom: 'мать, ворчит и заботится',
};

// intent -> что нужно от персонажа
const LLM_INTENTS = {
  talk: 'просто поболтать, поддержать разговор',
  greet: 'поздороваться и коротко ответить',
  ask: 'ответить на вопрос игрока',
  refuse: 'отказать игроку, но по-своему и без злобы',
  agree: 'согласиться с игроком',
  loan: 'поговорить о деньгах: дать в долг или отказать и на каких условиях',
  debt: 'напомнить игроку про долг',
  money: 'поговорить о деньгах',
  threat: 'ответить на угрозу: испугаться, разозлиться или отбиться',
  angry: 'разозлиться на игрока',
  scared: 'испугаться и отойти',
  happy: 'обрадоваться',
  sad: 'расстроиться',
  surprise: 'удивиться',
  thanks: 'поблагодарить',
  bye: 'попрощаться',
  mom: 'ответить игроку-матери',
  police: 'ответить полиции',
  shout: 'закричать, повысить голос',
  pain: 'отреагировать на боль',
  wait: 'попросить подождать',
  drunk: 'ответить пьяным, смазано',
  promise: 'пообещать, но не слишком уверенно',
  info: 'рассказать, что знаешь, и приглушить правду',
};

// состояние модуля
let llm_models = { deepseek: LLM_PROVIDERS.deepseek.model, gemini: LLM_PROVIDERS.gemini.model };
let llm_cache = {};            // ответы на эту сессию: ключ -> текст
let llm_cacheN = 0;
let llm_chain = Promise.resolve();   // очередь запросов: не больше одного одновременно
let llm_lastReq = 0;
let llm_win = null;            // окно настроек

// ===== Мелочи хранилища =====
function llm_read() {
  try {
    const raw = localStorage.getItem(LLM_STORE);
    if (!raw) return null;
    const d = JSON.parse(raw);
    return (d && typeof d === 'object') ? d : null;
  } catch (e) { return null; }
}
function llm_write(d) {
  try { localStorage.setItem(LLM_STORE, JSON.stringify(d)); return true; } catch (e) { return false; }
}
function llm_prov() { return LLM.provider === 'gemini' ? 'gemini' : 'deepseek'; }
function llm_def() { return LLM_PROVIDERS[llm_prov()]; }

// ===== Факты об игроке (экономка может быть ещё не подключена) =====
function llm_authority() {
  let r = null;
  try { const v = call('authority'); if (v !== undefined && v !== null) r = v; } catch (e) {}
  if (r === null) { try { if (typeof authority === 'function') r = authority(); } catch (e) {} }
  return r;
}
function llm_rank() {
  let r = null;
  try { const v = call('devilRank'); if (v !== undefined && v !== null) r = v; } catch (e) {}
  if (r === null) { try { if (typeof devilRank === 'function') r = devilRank(); } catch (e) {} }
  return r;
}
function llm_smell() {
  let r = null;
  try { const v = call('smell'); if (v !== undefined && v !== null) r = v; } catch (e) {}
  if (r === null) { try { if (typeof smell === 'function') r = smell(); } catch (e) {} }
  return r;
}
function llm_debt() {
  let r = null;
  try { const v = call('totalDebt'); if (v !== undefined && v !== null) r = v; } catch (e) {}
  if (r === null) { try { if (typeof totalDebt === 'function') r = totalDebt(); } catch (e) {} }
  return r;
}
function llm_hour() {
  let t = null;
  try { if (typeof localTime === 'function') t = localTime(); } catch (e) {}
  if (typeof t !== 'number' || isNaN(t)) t = (G.time || 0) % 1;
  return t;
}
function llm_timeWord() {
  const h = llm_hour() * 24;
  if (h < 5) return 'глубокая ночь';
  if (h < 9) return 'раннее утро';
  if (h < 12) return 'утро';
  if (h < 17) return 'день';
  if (h < 21) return 'вечер';
  if (h < 23) return 'поздний вечер';
  return 'ночь';
}
function llm_islandName() {
  const id = G.island || 'brod';
  try { if (typeof ISLANDS !== 'undefined' && ISLANDS[id] && ISLANDS[id].name) return ISLANDS[id].name; } catch (e) {}
  return id;
}

// ===== Слова про отношения, настроение, черты =====
function llm_relWord(r) {
  if (r >= 60) return 'он тебя обожает и доверяет как родному';
  if (r >= 25) return 'он тебя уважает';
  if (r >= 5) return 'он тебя терпит';
  if (r > -5) return 'он к тебе равнодушен';
  if (r > -30) return 'он тебя недолюбливает';
  return 'он тебя терпеть не может';
}
function llm_moodWord(m) {
  if (m >= 70) return 'настроение отличное';
  if (m >= 50) return 'настроение нормальное';
  if (m >= 30) return 'настроение так себе';
  return 'настроение паршивое';
}
function llm_traitWord(p) {
  const out = [];
  const g = typeof p.gen === 'number' ? p.gen : 0.5;
  out.push(g > 0.6 ? 'щедрый' : g < 0.35 ? 'скупой' : 'не слишком щедрый');
  const gr = typeof p.greed === 'number' ? p.greed : 0.5;
  out.push(gr > 0.6 ? 'жадный' : gr < 0.35 ? 'нежадный' : 'средней жадности');
  const go = typeof p.gossip === 'number' ? p.gossip : 0.5;
  out.push(go > 0.6 ? 'любит сплетничать' : go < 0.35 ? 'молчаливый' : 'иногда сплетничает');
  const br = typeof p.brave === 'number' ? p.brave : 0.5;
  out.push(br > 0.6 ? 'смелый' : br < 0.35 ? 'трусливый' : 'обычной смелости');
  return out.join(', ');
}

// ===== Данные кента (скрытая гнилость не раскрывается) =====
function llm_kentDef(id) {
  if (!id) return null;
  let list = [];
  try { if (typeof KENTS !== 'undefined' && KENTS) list = KENTS; } catch (e) {}
  for (let i = 0; i < list.length; i++) if (list[i] && list[i].id === id) return list[i];
  return null;
}
function llm_rotWord(rot) {
  if (rot >= 0.6) return 'склонен кинуть и обмануть, держи ухо востро';
  if (rot >= 0.3) return 'просит денег и забывает о долгах';
  return 'своё слово держит, на него можно положиться';
}
// ===== Системный промпт =====
function llm_system(npc) {
  const n = npc || {};
  const p = n.person || null;
  const nm = n.name || (n.def && n.def.name) || (p && p.name) || 'Незнакомец';
  const role = n.role || (n.def && n.def.role) || 'resident';
  const type = n.type || (n.def && n.def.type) || (p && p.type) || '';
  const L = [];
  L.push('Ты — «' + nm + '», персонаж игры «Чёрт». Отвечай только репликой от лица персонажа.');
  L.push('Имя: ' + nm);
  L.push('Роль: ' + role + ' — ' + (LLM_ROLES[role] || 'обычный человек на острове'));
  if (LLM_TYPES[type]) L.push('Тип и манеры: ' + LLM_TYPES[type] + '.');
  if (p) {
    if (typeof p.rel === 'number') L.push('Отношение к игроку: ' + llm_relWord(p.rel) + ' (' + Math.round(p.rel) + ' из 100).');
    if (typeof p.mood === 'number') L.push('Настроение: ' + Math.round(p.mood) + ' из 100 — ' + llm_moodWord(p.mood) + '.');
    if (p.job) L.push('Работа: ' + p.job + '.');
    L.push('Черты характера: ' + llm_traitWord(p) + '.');
  }
  const kid = n.kent || (n.def && n.def.kent) || (n.extra && n.extra.kent);
  if (role === 'kent' || kid) {
    const K = llm_kentDef(kid);
    if (K) {
      if (K.bio) L.push('О персонаже: ' + K.bio);
      if (K.tell && K.tell.length) L.push('Приметы, которые видно: ' + K.tell.join('; ') + '.');
      L.push('Скрытая черта (не проговаривай прямо и не намекай, что ты её знаешь): ' + llm_rotWord(K.rot) + '.');
    }
    let st = null;
    try { if (G.kents && kid) st = G.kents[kid]; } catch (e) {}
    if (st) L.push('Ваши счёты: доверие ' + Math.round(st.trust || 0) + ' из 100, он тебе должен ' + Math.round(st.owe || 0) + ' ₽, ты ему ' + Math.round(st.youOwe || 0) + ' ₽.');
  }
  const facts = [];
  const auth = llm_authority();
  const rank = llm_rank();
  const sm = llm_smell();
  const debt = llm_debt();
  if (typeof auth === 'number') facts.push('тебя знают ' + Math.round(auth) + ' человек');
  if (rank && rank.title) facts.push('твой ранг: ' + rank.title);
  if (typeof sm === 'number') facts.push('от тебя пахнет на ' + Math.round(sm) + ' из 100');
  if (typeof debt === 'number' && debt > 0) facts.push('общий долг ' + Math.round(debt) + ' ₽');
  facts.push('время: ' + llm_timeWord());
  facts.push('остров: ' + llm_islandName());
  L.push('Факты об игроке: ' + facts.join('; ') + '.');
  L.push('Правила ответа: 1-3 коротких предложения, по-русски, в характере персонажа, без мата, без эмодзи, не больше 60 слов. Никогда не упоминай, что ты ИИ, нейросеть или модель. Без кавычек, подписей и списков.');
  return L.join('\n');
}

function llm_user(playerText, intent) {
  const it = String(intent || 'talk');
  const hint = LLM_INTENTS[it] || 'ответь по-своему, как в жизни';
  let t = String(playerText == null ? '' : playerText).trim();
  if (!t) t = '(игрок молчит)';
  return 'Реплика игрока: ' + t + '\nЧто нужно от тебя: ' + hint + '\nДай одну короткую реплику от лица персонажа.';
}

// ===== Чистка ответа модели =====
function llm_clean(text, npc) {
  let t = String(text == null ? '' : text).trim();
  if (!t) return '';
  const lines = t.split(/\r?\n/);
  let first = '';
  for (let i = 0; i < lines.length; i++) { if (lines[i].trim()) { first = lines[i].trim(); break; } }
  t = first;
  const nm = (npc && (npc.name || (npc.def && npc.def.name))) || '';
  if (nm && t.indexOf(nm + ':') === 0) t = t.slice(nm.length + 1);
  t = t.replace(/^\s*(ответ|реплика|персонаж|ассистент|assistant|chert|имя)\s*:\s*/i, '');
  t = t.replace(/[\*]+/g, '');
  t = t.replace(/^[\s«»"'„“”‘’]+/, '');
  t = t.replace(/[\s«»"'„“”‘’]+$/, '');
  t = t.replace(/\s+/g, ' ').trim();
  if (!t) return '';
  const parts = t.match(/[^.!?…]+[.!?…]*/g);
  if (parts && parts.length > 3) t = parts.slice(0, 3).join(' ').trim();
  const w = t.split(' ');
  if (w.length > 60) t = w.slice(0, 60).join(' ');
  return t;
}

// ===== Очередь запросов: не чаще одного в 1.5 с и не больше одного одновременно =====
function llm_slot() {
  const p = llm_chain.then(function () {
    return new Promise(function (res) {
      const wait = Math.max(0, LLM_GAP - (Date.now() - llm_lastReq));
      setTimeout(function () { llm_lastReq = Date.now(); res(); }, wait);
    });
  });
  llm_chain = p.then(function () {}, function () {});
  return p;
}

function llm_pick(prov, data) {
  if (!data || typeof data !== 'object') return '';
  if (prov === 'gemini') {
    const c = data.candidates && data.candidates[0];
    if (c && c.content && c.content.parts) {
      let t = '';
      for (let i = 0; i < c.content.parts.length; i++) if (c.content.parts[i] && c.content.parts[i].text) t += c.content.parts[i].text;
      return t;
    }
    return '';
  }
  const ch = data.choices && data.choices[0];
  if (ch && ch.message && typeof ch.message.content === 'string') return ch.message.content;
  if (ch && typeof ch.text === 'string') return ch.text;
  return '';
}

async function llm_http(system, user) {
  const prov = llm_prov(), def = LLM_PROVIDERS[prov];
  const model = LLM.model || def.model;
  const headers = { 'Content-Type': 'application/json' };
  let url, body;
  if (prov === 'gemini') {
    url = def.base + encodeURIComponent(model) + ':generateContent';
    headers['x-goog-api-key'] = LLM.key;
    body = {
      system_instruction: { parts: [{ text: system }] },
      contents: [{ role: 'user', parts: [{ text: user }] }],
      generationConfig: { maxOutputTokens: 200, temperature: 0.8 },
    };
  } else {
    url = def.url;
    headers['Authorization'] = 'Bearer ' + LLM.key;
    body = {
      model: model,
      messages: [{ role: 'system', content: system }, { role: 'user', content: user }],
      temperature: 0.8, max_tokens: 240, stream: false,
    };
  }
  const ctrl = new AbortController();
  const ms = LLM.timeout || LLM_TIMEOUT;
  let tid = null;
  // таймаут не зависит от того, как ведёт себя сервер: ждём ответа не дольше ms
  const late = new Promise(function (res, rej) {
    tid = setTimeout(function () { try { ctrl.abort(); } catch (e) {} rej(new Error('timeout')); }, ms);
  });
  try {
    const res = await Promise.race([fetch(url, { method: 'POST', headers: headers, body: JSON.stringify(body), signal: ctrl.signal }), late]);
    const st = res.status || 0;
    if (!res.ok) return { ok: false, status: st, auth: (st === 401 || st === 403), text: '' };
    let data = null;
    try { data = await res.json(); } catch (e) { data = null; }
    return { ok: true, status: st, auth: false, text: llm_pick(prov, data) };
  } catch (e) {
    return { ok: false, status: 0, auth: false, text: '' };
  } finally {
    if (tid) clearTimeout(tid);
  }
}
// ===== Кэш ответов =====
function llm_ckey(npc, playerText, intent) {
  const id = (npc && (npc.id || (npc.def && npc.def.id))) || 'npc';
  return id + '|' + String(intent || 'talk') + '|' + String(playerText || '');
}
function llm_put(k, v) {
  if (llm_cacheN >= LLM_MAXCACHE) { llm_cache = {}; llm_cacheN = 0; }
  llm_cache[k] = v; llm_cacheN++;
}
function llm_cacheClear() { llm_cache = {}; llm_cacheN = 0; }

// ===== Ответ =====
const LLM = {
  on: false,
  provider: 'deepseek',
  key: '',
  model: 'deepseek-chat',
  timeout: LLM_TIMEOUT,
  load() {
    const d = llm_read() || {};
    LLM.provider = (d.provider === 'gemini') ? 'gemini' : 'deepseek';
    LLM.key = typeof d.key === 'string' ? d.key : '';
    const mm = d.models || {};
    llm_models = {
      deepseek: typeof mm.deepseek === 'string' && mm.deepseek ? mm.deepseek : LLM_PROVIDERS.deepseek.model,
      gemini: typeof mm.gemini === 'string' && mm.gemini ? mm.gemini : LLM_PROVIDERS.gemini.model,
    };
    LLM.model = llm_models[LLM.provider];
    LLM.on = !!d.on && !!LLM.key;
    return LLM;
  },
  save() {
    const d = llm_read() || {};
    const mm = d.models || {};
    llm_models[llm_prov()] = LLM.model || LLM_PROVIDERS[llm_prov()].model;
    mm.deepseek = llm_models.deepseek; mm.gemini = llm_models.gemini;
    llm_write({ v: 1, provider: LLM.provider, key: LLM.key, on: !!LLM.on, models: mm });
    return true;
  },
  set(cfg) {
    cfg = cfg || {};
    let changed = false;
    if (cfg.provider !== undefined && (cfg.provider === 'gemini' || cfg.provider === 'deepseek')) {
      if (cfg.provider !== LLM.provider) {
        LLM.provider = cfg.provider;
        LLM.model = llm_models[LLM.provider] || LLM_PROVIDERS[LLM.provider].model;
        changed = true;
      }
    }
    if (cfg.model !== undefined) {
      const m = String(cfg.model == null ? '' : cfg.model).trim();
      if (m && m !== LLM.model) { LLM.model = m; llm_models[LLM.provider] = m; changed = true; }
    }
    if (cfg.key !== undefined) {
      const k = String(cfg.key == null ? '' : cfg.key).trim();
      if (k !== LLM.key) { LLM.key = k; changed = true; }
    }
    if (cfg.timeout !== undefined) {
      const t = Math.max(500, Math.round(Number(cfg.timeout) || LLM_TIMEOUT));
      LLM.timeout = t;
    }
    const want = (cfg.on === undefined) ? LLM.on : !!cfg.on;
    LLM.on = want && !!LLM.key;
    LLM.save();
    if (changed) llm_cacheClear();
    return LLM;
  },
  test() {
    if (!LLM.key) return Promise.resolve({ ok: false, msg: 'Ключ не задан' });
    const sys = 'Ты — проверка связи. Отвечай только одним словом.';
    const usr = 'Ответь одним словом: ОК';
    return llm_slot().then(function () { return llm_http(sys, usr); }).then(function (res) {
      if (res.auth) { llm_off('ключ не подошёл'); return { ok: false, msg: 'Неверный ключ' }; }
      if (!res.ok) {
        if (res.status) return { ok: false, msg: 'Ошибка сервера (' + res.status + ')' };
        return { ok: false, msg: 'Сервер недоступен' };
      }
      const t = llm_clean(res.text, null);
      if (!t) return { ok: false, msg: 'Пустой ответ сервера' };
      return { ok: true, msg: 'Ответ получен: ' + t };
    }).catch(function () { return { ok: false, msg: 'Сервер недоступен' }; });
  },
  say(npc, playerText, intent) {
    if (!LLM.on || !LLM.key) return Promise.resolve(null);
    const pt = String(playerText == null ? '' : playerText);
    const it = String(intent || 'talk');
    const ck = llm_ckey(npc, pt, it);
    if (llm_cache[ck]) return Promise.resolve(llm_cache[ck]);
    const sys = llm_system(npc);
    const usr = llm_user(pt, it);
    return llm_slot().then(function () { return llm_http(sys, usr); }).then(function (res) {
      if (res.auth) { llm_off('ключ не подошёл'); return null; }
      if (!res.ok) return null;
      const t = llm_clean(res.text, npc);
      if (!t) return null;
      llm_put(ck, t);
      return t;
    }).catch(function () { return null; });
  },
};

function llm_off(msg) {
  LLM.on = false;
  LLM.save();
  try { toast('ИИ-режим выключен: ' + msg, 'bad'); } catch (e) {}
}

function llm_state() {
  const p = LLM_PROVIDERS[llm_prov()];
  return {
    on: !!LLM.on, provider: llm_prov(), providerName: p.name,
    model: LLM.model || p.model, keySet: !!LLM.key, keyLen: (LLM.key || '').length,
    cache: llm_cacheN, timeout: LLM.timeout,
  };
}
// ===== Окно настроек ИИ-режима =====
const LLM_CSS = [
  '#llm-win{position:fixed;inset:0;z-index:20;display:flex;align-items:center;justify-content:center;background:rgba(12,22,58,.45)}',
  '.llm-card{background:rgba(255,255,255,.96);border-radius:24px;padding:18px 22px;width:min(440px,93vw);box-shadow:0 6px 0 rgba(20,30,60,.25),0 20px 50px rgba(20,30,60,.35);color:#1d2433}',
  '.llm-card h3{margin:0 0 4px;font-size:19px;font-weight:900;color:#c1121f}',
  '.llm-state{font-size:13px;font-weight:800;color:#5b6478;margin-bottom:10px}',
  '.llm-row{display:flex;align-items:center;gap:8px;margin-bottom:9px;font-weight:800;font-size:14px}',
  '.llm-row>span:first-child{width:92px;flex:none;color:#5b6478}',
  '.llm-row input{flex:1;min-width:0;border:2px solid #e3e7f5;border-radius:11px;padding:7px 9px;font:700 14px inherit;color:#1d2433;background:#fff}',
  '.llm-row input:focus{outline:none;border-color:#4cc9f0}',
  '.llm-prov{display:flex;gap:6px;flex:1}',
  '.llm-prov button{flex:1;background:#eef1ff;border:2px solid #e3e7f5;border-radius:11px;padding:7px 4px;font-weight:900;font-size:13px;color:#1d2433}',
  '.llm-prov button.on{background:#ffd166;border-color:#e0a400}',
  '.llm-btns{display:flex;flex-wrap:wrap;gap:7px;margin-top:12px}',
  '.llm-btns button{background:#4cc9f0;color:#06223a;border-radius:13px;padding:9px 13px;font-weight:900;font-size:14px}',
  '.llm-btns button.gold{background:#ffd166;color:#2b1a00}',
  '.llm-btns button.red{background:#ff595e;color:#fff}',
  '.llm-btns button.dark{background:#1d2433;color:#fff}',
  '#llm-msg{margin-top:10px;font-weight:800;font-size:13.5px;color:#1d2433;min-height:18px}',
  '#llm-msg.ok{color:#1a8f2a}',
  '#llm-msg.bad{color:#d7263d}',
  '.llm-note{margin-top:8px;font-size:12px;color:#5b6478;font-weight:700;line-height:1.45}',
].join('\n');

function llm_style() {
  if (document.getElementById('llm-style')) return;
  const st = document.createElement('style');
  st.id = 'llm-style';
  st.textContent = LLM_CSS;
  document.head.appendChild(st);
}

function llm_msg(text, ok) {
  const el = document.getElementById('llm-msg');
  if (!el) return;
  el.textContent = text || '';
  el.className = ok === true ? 'ok' : (ok === false ? 'bad' : '');
}

function llm_buildWin() {
  llm_style();
  if (llm_win) return llm_win;
  const w = document.createElement('div');
  w.id = 'llm-win';
  w.className = 'hidden';
  w.innerHTML =
    '<div class="llm-card">' +
    '<h3>ИИ-режим</h3>' +
    '<div class="llm-state" id="llm-state">Режим выключен</div>' +
    '<div class="llm-row"><span>Провайдер</span><span class="llm-prov">' +
    '<button id="llm-p-deepseek">DeepSeek</button><button id="llm-p-gemini">Gemini</button></span></div>' +
    '<div class="llm-row"><span>Ключ API</span><input id="llm-key" type="password" autocomplete="off" spellcheck="false" placeholder="не задан"></div>' +
    '<div class="llm-row"><span>Модель</span><input id="llm-model" type="text" autocomplete="off" spellcheck="false"></div>' +
    '<div id="llm-msg"></div>' +
    '<div class="llm-btns">' +
    '<button id="llm-test" class="gold">Проверить</button>' +
    '<button id="llm-toggle">Включить</button>' +
    '<button id="llm-del" class="red">Удалить ключ</button>' +
    '<button id="llm-cancel" class="dark">Отмена</button>' +
    '</div>' +
    '<div class="llm-note">Ключ хранится только в этом браузере и уходит выбранному провайдеру. В самой игре его нет. Ответы приходят по-русски, по 1-3 предложения, в характере персонажа.</div>' +
    '</div>';
  document.body.appendChild(w);
  llm_win = w;
  const on = function (id, fn) { const el = document.getElementById(id); if (el) el.addEventListener('click', fn); };
  on('llm-p-deepseek', function () { LLM.set({ provider: 'deepseek' }); llm_syncWin(); });
  on('llm-p-gemini', function () { LLM.set({ provider: 'gemini' }); llm_syncWin(); });
  on('llm-test', function () { llm_doTest(); });
  on('llm-toggle', function () { llm_doToggle(); });
  on('llm-del', function () { llm_doDelete(); });
  on('llm-cancel', function () { llm_closeWin(); });
  return w;
}

function llm_syncWin() {
  if (!llm_win) return;
  const dp = document.getElementById('llm-p-deepseek'), gp = document.getElementById('llm-p-gemini');
  if (dp) dp.classList.toggle('on', llm_prov() === 'deepseek');
  if (gp) gp.classList.toggle('on', llm_prov() === 'gemini');
  const mEl = document.getElementById('llm-model');
  if (mEl && document.activeElement !== mEl) mEl.value = LLM.model || llm_def().model;
  const kEl = document.getElementById('llm-key');
  if (kEl) kEl.placeholder = LLM.key ? '•••••••• (ключ сохранён)' : 'не задан';
  const tEl = document.getElementById('llm-toggle');
  if (tEl) tEl.textContent = LLM.on ? 'Выключить' : 'Включить';
  const sEl = document.getElementById('llm-state');
  if (sEl) sEl.textContent = LLM.on ? 'Режим включён: персонажи отвечают через модель' : 'Режим выключен: диалоги заготовленные';
}

// забирает то, что введено в окне, и применяет к настройкам
function llm_applyUI() {
  const kEl = document.getElementById('llm-key'), mEl = document.getElementById('llm-model');
  const cfg = {};
  const k = kEl ? kEl.value.trim() : '';
  const m = mEl ? mEl.value.trim() : '';
  if (k) cfg.key = k;
  if (m) cfg.model = m;
  LLM.set(cfg);
  if (kEl) kEl.value = '';
  llm_syncWin();
}

function llm_doTest() {
  llm_applyUI();
  if (!LLM.key) { llm_msg('Ключ не задан', false); return; }
  llm_msg('Проверяю ключ...');
  LLM.test().then(function (r) { llm_msg(r.msg, r.ok); llm_syncWin(); });
}

function llm_doToggle() {
  llm_applyUI();
  if (LLM.on) { LLM.set({ on: false }); llm_msg('ИИ-режим выключен', false); }
  else {
    if (!LLM.key) { llm_msg('Ключ не задан', false); return; }
    LLM.set({ on: true });
    llm_msg('ИИ-режим включён', true);
  }
  llm_syncWin();
}

function llm_doDelete() {
  LLM.set({ key: '', on: false });
  const kEl = document.getElementById('llm-key');
  if (kEl) kEl.value = '';
  llm_msg('Ключ удалён', false);
  llm_syncWin();
  try { toast('Ключ ИИ удалён', 'info'); } catch (e) {}
}

function llm_closeWin() {
  if (!llm_win) return;
  llm_win.classList.add('hidden');
  try { if (typeof UI !== 'undefined') UI.block = false; } catch (e) {}
  try { if (typeof syncBlock === 'function') syncBlock(); } catch (e) {}
}

function llmSettings() {
  const w = llm_buildWin();
  const kEl = document.getElementById('llm-key');
  if (kEl) kEl.value = '';
  llm_msg('');
  llm_syncWin();
  w.classList.remove('hidden');
  try { if (typeof syncBlock === 'function') syncBlock(); } catch (e) {}
  try { if (typeof UI !== 'undefined') UI.block = true; } catch (e) {}
  if (kEl) { try { kEl.focus(); } catch (e) {} }
}

// ===== Вкладка телефона «ИИ» =====
function llm_phoneTab(body) {
  const st = llm_state();
  const mk = function (label, val) {
    const row = document.createElement('div'); row.className = 'shop-item'; row.style.marginBottom = '5px';
    const sp = document.createElement('span'); sp.textContent = label; row.appendChild(sp);
    const b = document.createElement('b'); b.textContent = val; row.appendChild(b);
    body.appendChild(row);
  };
  mk('Режим', st.on ? 'включён' : 'выключен');
  mk('Провайдер', st.providerName);
  mk('Модель', st.model);
  mk('Ключ', st.keySet ? 'задан' : 'не задан');
  const row = document.createElement('div'); row.className = 'shop-item'; row.style.marginTop = '8px';
  const sp = document.createElement('span'); sp.textContent = 'Настройки ИИ';
  const b = document.createElement('button'); b.textContent = 'Открыть';
  b.addEventListener('click', function () { llmSettings(); });
  row.appendChild(sp); row.appendChild(b); body.appendChild(row);
  const note = document.createElement('div');
  note.style.cssText = 'margin-top:8px;font-size:12px;color:#5b6478;font-weight:700;line-height:1.4';
  note.textContent = 'В режиме ИИ персонажи отвечают через модель: характер, настроение и отношение. Ключ хранится только у тебя в браузере.';
  body.appendChild(note);
}

function llm_addTab() {
  try {
    if (typeof addPhoneTab === 'function' && typeof UI !== 'undefined') addPhoneTab('llm', 'ИИ', llm_phoneTab);
  } catch (e) {}
}

// ===== Запуск =====
on('start', function () { LLM.load(); llm_addTab(); });
setTimeout(function () { LLM.load(); llm_addTab(); }, 0);

reg('llmState', llm_state);
reg('llmSet', function (cfg) { LLM.set(cfg || {}); return llm_state(); });
reg('llmSay', function (npc, text, intent) { return LLM.say(npc || {}, text, intent); });
reg('llmTest', function () { return LLM.test(); });
reg('llmOpen', function () { llmSettings(); return true; });
reg('llmClose', function () { llm_closeWin(); return true; });
// проверка диалога для сценариев: открыть диалог с полем ai
reg('llmDlg', function (npc, playerText, intent, text) {
  if (typeof dialog !== 'function') return false;
  dialog({
    name: 'Тест', npc: npc || null, text: text || 'Заготовленный текст',
    opts: [{ t: 'Ок', fn: function () { dialog(null); } }],
    ai: { intent: intent || 'talk', player: playerText || '' },
  });
  return true;
});
