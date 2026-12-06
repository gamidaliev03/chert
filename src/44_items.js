// ===== Предметы: инвентарь, броски, ловушки, реакции NPC =====

// --- состояние модуля ---
const it_LOG = [];        // журнал действий (сценарий, отладка)
const it_PROJ = [];       // летящие снаряды
const it_TRAPS = [];      // ловушки на земле (банан, мыло, батут)
const it_CLOUD = [];      // облака дыма и вони
let it_STEALTH = 0;       // остаток невидимости, сек
let it_TAB = false;       // вкладка «Рюкзак» уже добавлена

// --- новые предметы в общий список (ITEMS не переобъявляем) ---
ITEMS.beer = { name: 'Пиво', icon: '🍺', price: 250, kind: 'use', desc: 'Расслабляет. Немного.' };
ITEMS.shawarma = { name: 'Шаурма', icon: '🌯', price: 300, kind: 'use', desc: 'Дёшево и сытно, почти счастье.' };
ITEMS.deodorant = { name: 'Дезодорант', icon: '🧴', price: 400, kind: 'use', desc: 'Гасит воню. Почти.' };
ITEMS.ticket = { name: 'Лотерейный билет', icon: '🎟️', price: 100, kind: 'use', desc: 'Миллион или ничего.' };
ITEMS.earrings = { name: 'Серёжки', icon: '💎', price: 900, kind: 'throw', desc: 'Блестят. Люди начинают расспрашивать.' };
ITEMS.canister = { name: 'Канистра', icon: '⛽', price: 700, kind: 'use', desc: 'Заправляет машину до полного.' };

// --- типажи и их реакции на предметы ---
// порядок в массивах: respect (банкир, бизнес, мэр, адвокат, полиция), common (обычный житель),
// gopnik, collector (коллектор, вышибала), kent (друг), mother (мать)
const it_CL = ['respect', 'common', 'gopnik', 'collector', 'kent', 'mother'];
const it_REACT = {
  socks: ['Это... что вы принесли?! Уберите это. Немедленно.', 'Фу-фу! Носки?! Иди домой, милый!', 'Фу, носки! Ты с помойки, что ли?', 'Вонючее... деньги давай.', 'Братан, от тебя носками пахнет. Но я привык.', 'СЫНОК! СНИМАЙ СЕБЯ! Я ВСЁ ВИЖУ!'],
  smoke: ['Дым?! Это пожар? Где пожарный?', 'Ой, дыма! Что горит?!', 'Красиво, дымим.', 'Сырость пошла. Деньги.', 'Братан, красиво дымишь.', 'СЫНОК, ТЫ ЧТО ЗАЖЁГ?!'],
  cracker: ['Это... что это было?!', 'БАБАХ! Что за бабах?!', 'Красота! Ещё!', 'Тихо тут было...', 'Братан, ты меня оглушил!', 'СЫНОК!!! ЧТО ЭТО БЫЛО?!'],
  banana: ['Никаких бананов в приёмной!', 'Бананы?.. Ой, скользко!', 'Бананы? Мне ещё.', 'Скользко. Деньги.', 'Братан, ты банан мимо кинул.', 'СЫНОК, ПОЛ СКОЛЬЗКИЙ! УБЕРИ БАНАНЫ!'],
  soap: ['Мыло? У вас тут прачечная?', 'Мыло?.. Ой, скользко!', 'Мыло! Хорошо выдул.', 'Скользко. Не помогает.', 'Братан, ты пол намылил.', 'СЫНОК, ПОЛ МЫЛЬНЫЙ! Я ЗНАЛА!'],
  spray: ['ЭТО ЧТО?! УХОД С ЭТОГО МЕСТА!', 'АЙ! В ГЛАЗА!', 'АЙ! Кто?!', 'Слепой?.. Деньги.', 'Братан, ну ты и зверь.', 'СЫНОК!!! Я ТЕБЯ В СПИМУ СОБАКУ ВЫГНАЛА!'],
  decoy: ['Это... фальшивка?!', 'Деньги?.. Ой, красивые.', 'ДЕНЬГИ! ДЕНЬГИ!', 'ДЕНЬГИ!!! ДАВАЙТЕ ВСЕ!!!', 'Братан, ты фальшивки бросаешь? Прикольно.', 'СЫНОК, ЭТО ПОДДЕЛКА?!'],
  pie: ['Это... пирог?! В лицо?!', 'Пирог?! В моё лицо?!', 'ПИРОГ! ДАВАЙ ЕЩЁ!', 'Грязь. Деньги.', 'Братан, ты мне в лицо кинул пирог...', 'СЫНОК!!! ПИРОГ?!'],
  swatter: ['Это... мухобойка? Мне?!', 'Ай! За что?!', 'Мухобойка? ДАВАЙ!', 'Ты меня задом бей?', 'Братан, ты меня мухобойкой?!', 'СЫНОК, ОТОЙДИ ОТ МЕНЯ С ЭТОЙ ПАЛОЧКОЙ!'],
  pad: ['Это... надувной?!', 'Ой! Меня подбросило!', 'БА-АТУТ! ЕЩЁ!', 'Ноги... Деньги.', 'Братан, я лечу!', 'СЫНОК, УБЕРИ БАРУШТУ! СЫНОК!'],
  potion: ['Что за дымка?..', 'Что это было?', 'Невидимка? Круто.', 'Пропал? Деньги.', 'Братан, ты куда делся?', 'СЫНОК, Я ТЕБЯ НЕ ВИЖУ! ГДЕ ТЫ?'],
  energy: ['Энергетик? Молодец.', 'Ой, горячо! Но бодрит.', 'Энергетик! ДАВАЙ!', 'Бодрый. Деньги.', 'Братан, ты как заряженный.', 'СЫНОК, НЕ ПЕЙ ЭТУ ХИМИЮ!'],
  gum: ['Жвачка? Хм, приличный выбор.', 'Ой, мята! Свежесть!', 'Жвачка? ДАВАЙ!', 'Чистый стал. Деньги.', 'Братан, дышишь как человек.', 'СЫНОК, ЖУЙ! А ДЫШАТЬ КАК?'],
  wipes: ['Влажные салфетки? Вы серьёзно?', 'Салфетки? Спасибо!', 'Салфетки? Мне на руки!', 'Чистый. Деньги.', 'Братан, ты теперь как человек.', 'СЫНОК, ВЫТЕР РУКИ! МОЛОДЕЦ!'],
  disguise: ['Усы и очки?.. Неплохо, молодой человек.', 'Ты... это... усы надел?', 'Усы?! Уважаю!', 'С твоими усами я тебя узнаю.', 'Братан, ты в очках! Не узнал!', 'СЫНОК, ЗАЧЕМ ТЕБЕ УСЫ?!'],
  cloak: ['Плащ? Красиво, но подозрительно.', 'Ой, ты как в кино.', 'Плащ! Как у босса!', 'Скрываешься? Деньги всё равно отдашь.', 'Братан, ты прямо исчез!', 'СЫНОК, Я ТЕБЯ ПОТЕРЯЛА!'],
  beer: ['Пиво? Днём?!', 'Пиво? Ну, давай!', 'ПИВО! ЕЩЁ!', 'Пьёшь? Деньги не забудь.', 'Братан, пей! За счёт казны!', 'СЫНОК, ТЫ ЕЩЁ НЕ ВЫРОС!'],
  shawarma: ['Шаурма? Дёшево и сердито.', 'Ой, вкусно! Спасибо!', 'ШАУРМА! ДАВАЙ ДВЕ!', 'Кушай. Деньги не забудь.', 'Братан, шаурма — это святое.', 'СЫНОК, ПОЕШЬ! ХУДОЙ СТАЛ!'],
  deodorant: ['А, чем это пахнет?.. Хорошо!', 'Ой, пахнет хорошо! Спасибо!', 'Пахнет как цветочек. Ну ладно.', 'Вонючий был. Теперь терпимо.', 'Братан, ты чистый стал. Странно.', 'СЫНОК, ВОТ ТЕПЕРЬ ДРУГОЕ ДЕЛО!'],
  ticket: ['Билет? Удачи. Она тебе понадобится.', 'Билет?! Я тоже покупал!', 'БИЛЕТ! Крути барабан!', 'Выиграешь — отдашь долг.', 'Братан, крути! Я тоже верю в лотерею!', 'СЫНОК, ТЫ ЭТО... ОТКУДА ВЗЯЛ?!'],
  earrings: ['Серёжки? Солидно. Мужик за работой.', 'Ой, какие серёжки! Красиво!', 'СЕРЁЖКИ! НУ КРАСИВО!', 'Украл? Ну, держи.', 'Братан, ты теперь как модный.', 'СЫНОК, ОТКУДА СЕРЁЖКИ?! УКРАЛ?!'],
};

// цвета предметов для простых мешей
const it_COL = {
  socks: '#cfc8bb', smoke: '#8d99ae', cracker: '#c1121f', banana: '#f2c14e', soap: '#a8dadc',
  spray: '#e76f51', decoy: '#2a9d8f', pie: '#d4a373', swatter: '#6b705c', pad: '#e07a5f',
  potion: '#9d4edd', energy: '#f4a261', gum: '#ffb4a2', wipes: '#a2d2ff', disguise: '#4a4e69',
  cloak: '#3d405b', beer: '#e09f3e', shawarma: '#c68e4e', deodorant: '#48cae4', ticket: '#ffd166',
  earrings: '#ffd166',
};

// что предмет делает с попавшим (сверх того, что делает ИИ)
const it_EFFECT = {
  socks: { ev: 'stink' },
  cracker: { noise: 1 },
  decoy: { ev: 'gift' },
  earrings: { ev: 'gift' },
};

// ===== Инвентарь =====
function hasItem(kind) { return (G.inv && G.inv[kind]) ? G.inv[kind] : 0; }
function giveItem(kind, n) {
  if (!kind) return 0;
  n = Math.max(1, Math.round(n || 1));
  G.inv = G.inv || {};
  G.inv[kind] = (G.inv[kind] || 0) + n;
  emit('item', kind, n);
  return G.inv[kind];
}
function takeItem(kind, n) {
  n = Math.max(1, Math.round(n || 1));
  const c = hasItem(kind);
  if (c < n) return false;
  G.inv[kind] = c - n;
  if (G.inv[kind] <= 0) delete G.inv[kind];
  emit('item', kind, -n);
  return true;
}

// ===== Применение и бросок =====
// Q — применить выбранный предмет
function useItem(kind) {
  if (!kind) kind = HOTBAR[G.slot || 0];
  if (!kind) return false;
  let def = ITEMS[kind];
  if (!def) return false;
  if (!hasItem(kind)) {
    const other = it_nextInv();
    if (other) { kind = other; def = ITEMS[kind]; }
    else { toast('Пусто: ' + (def.name || kind), 'info'); Snd.fail(); return false; }
  }
  const mode = def.kind || 'use';
  if (mode === 'throw') { if (!it_throw(kind)) return false; }
  else if (mode === 'drop') { if (!it_drop(kind)) return false; }
  else { if (!it_apply(kind)) return false; if (!def.reusable) takeItem(kind, 1); emit('use', kind); }
  return true;
}
// первый предмет в инвентаре, если выбранный слот пуст
function it_nextInv() {
  const inv = G.inv || {};
  for (const k in inv) if (inv[k] > 0 && ITEMS[k]) return k;
  return null;
}

// ЛКМ — бросить выбранное
function throwItem(kind) {
  if (!kind) kind = HOTBAR[G.slot || 0];
  if (!kind) return false;
  if (!hasItem(kind)) { toast('Пусто.', 'info'); return false; }
  const def = ITEMS[kind] || {};
  if (def.kind === 'drop') return it_drop(kind);
  return it_throw(kind);
}

function it_throw(kind) {
  if (!takeItem(kind, 1)) return false;
  const hx = -Math.sin(CAM.yaw), hz = -Math.cos(CAM.yaw), sp = 15;
  const p = { kind, x: PL.x + hx * 0.7, y: PL.y + 1.45, z: PL.z + hz * 0.7, vx: hx * sp, vy: 3.2, vz: hz * sp, life: 7, spin: rand(0, TAU), mesh: it_mesh(kind) };
  p.mesh.position.set(p.x, p.y, p.z);
  scene.add(p.mesh);
  it_PROJ.push(p);
  it_LOG.push({ t: 'throw', kind, x: Math.round(p.x), z: Math.round(p.z) });
  emit('use', kind);
  Snd.whoosh();
  return true;
}

function it_drop(kind) {
  if (!takeItem(kind, 1)) return false;
  const y = groundAt(PL.x, PL.z);
  const m = new THREE.Mesh(GEO.circle, M(it_COL[kind] || '#cccccc', { transparent: true, opacity: 0.9 }));
  m.scale.set(0.6, 1, 0.6);
  m.position.set(PL.x, y + 0.04, PL.z);
  m.receiveShadow = true;
  scene.add(m);
  it_TRAPS.push({ kind, x: PL.x, z: PL.z, y, mesh: m, t: 0 });
  it_LOG.push({ t: 'drop', kind });
  emit('use', kind);
  return true;
}

// применение «используемых» предметов
function it_apply(kind) {
  const dx = -Math.sin(CAM.yaw), dz = -Math.cos(CAM.yaw);
  const front = function (x) {
    const ax = x.x - PL.x, az = x.z - PL.z, l = Math.hypot(ax, az) || 1;
    return (ax * dx + az * dz) / l > 0.2;
  };
  if (kind === 'spray') {
    const n = it_nearestNpc(PL.x, PL.z, 3.8, front);
    if (!n) { toast('Никого в упор. Струя впустую.', 'info'); return false; }
    it_hitNpc(n, 4, 'spray');
    Snd.hiss();
    return true;
  }
  if (kind === 'swatter') {
    const n = it_nearestNpc(PL.x, PL.z, 2.6, front);
    if (!n) { toast('Мухи сегодня не летают.', 'info'); return false; }
    it_hitNpc(n, 8, 'swatter');
    if (n.h) { n.h.throwT = 0.3; n.h.kickT = 0.3; }
    return true;
  }
  if (kind === 'potion') { it_STEALTH = 20; G.cloak = 1; toast('Тебя почти не видно. 20 секунд.', 'good'); Snd.success(); return true; }
  if (kind === 'cloak') { it_STEALTH = 300; G.cloak = 1; toast('Плащ-невидимка. Полдня можно ходить мимо.', 'good'); return true; }
  if (kind === 'energy') { PL.energy = 12; toast('Сил хватит на 12 секунд.', 'good'); return true; }
  if (kind === 'gum') { G.breath = 100; G.odor = Math.max(0, (G.odor || 0) - 4); toast('Свежее дыхание. Почти.', 'good'); return true; }
  if (kind === 'wipes') { const ok = call('wash', 'wipes'); if (ok === undefined) G.clean = Math.min(100, (G.clean || 0) + 35); toast('Стало чище. Руки тоже.', 'good'); return true; }
  if (kind === 'disguise') { G.disguise = 1; toast('Усы, очки. Теперь ты почти свой.', 'good'); return true; }
  if (kind === 'beer') { G.hang = Math.min(100, (G.hang || 0) + 6); if (G.eco) G.eco.mood = Math.min(100, (G.eco.mood || 70) + 5); toast('Тепло и легко.', 'good'); Snd.gulp(); return true; }
  if (kind === 'shawarma') { G.food = Math.min(100, (G.food || 0) + 38); toast('Сочно!', 'good'); Snd.eat(); return true; }
  if (kind === 'deodorant') { G.odor = Math.max(0, (G.odor || 0) - 45); toast('Пахнешь как человек. Почти.', 'good'); Snd.hiss(); return true; }
  if (kind === 'canister') {
    let best = null, bd = 9 * 9;
    for (const c of CARS) {
      const d = (c.x - PL.x) * (c.x - PL.x) + (c.z - PL.z) * (c.z - PL.z);
      if (d < bd) { bd = d; best = c; }
    }
    if (!best) { toast('Машины рядом нет.', 'info'); return false; }
    if (best.fuel > 0.95) { toast('Бак и так полный.', 'info'); return false; }
    best.fuel = 1;
    toast('Заправил. Бензин пахнет деньгами.', 'good');
    return true;
  }
  if (kind === 'ticket') {
    const ok = call('cashTicket');
    if (ok === false) { toast('Билет не сработал.', 'bad'); return false; }
    if (ok === undefined) { G.flags = G.flags || {}; G.flags.ticket = 1; }
    toast('Билет в деле.', 'gold');
    return true;
  }
  toast('Ничего не вышло.', 'info');
  return false;
}

// ===== Предметы в мире =====
function it_mesh(kind) {
  const base = itemMesh(kind);
  if (base && base.children && base.children.length) return base;
  const g = new THREE.Group();
  const mat = M(it_COL[kind] || '#b0b0b0');
  if (kind === 'banana') { part(GEO.cap, mat, 0.12, 0.42, 0.12, 0, 0.21, 0, g, true).rotation.z = 0.4; }
  else if (kind === 'pie') part(GEO.cyl, mat, 0.28, 0.1, 0.28, 0, 0.05, 0, g, true);
  else if (kind === 'soap') part(GEO.rbox, mat, 0.22, 0.11, 0.15, 0, 0.06, 0, g, true);
  else if (kind === 'potion') { part(GEO.cyl, mat, 0.11, 0.26, 0.11, 0, 0.13, 0, g, true); part(GEO.cyl, M('#6b705c'), 0.05, 0.08, 0.05, 0, 0.3, 0, g); }
  else if (kind === 'spray') { part(GEO.cyl, mat, 0.1, 0.3, 0.1, 0, 0.15, 0, g, true); part(GEO.cyl, M('#495057'), 0.05, 0.08, 0.05, 0, 0.33, 0, g); }
  else if (kind === 'swatter') part(GEO.box, mat, 0.3, 0.05, 0.22, 0, 0.04, 0, g, true);
  else if (kind === 'wipes') part(GEO.rbox, mat, 0.2, 0.12, 0.14, 0, 0.06, 0, g, true);
  else if (kind === 'ticket') part(GEO.box, mat, 0.26, 0.02, 0.16, 0, 0.03, 0, g, true);
  else if (kind === 'earrings') { part(GEO.sphere, mat, 0.07, 0.07, 0.07, 0, 0.12, 0, g, true); part(GEO.sphere, mat, 0.07, 0.07, 0.07, 0.16, 0.12, 0, g, true); }
  else if (kind === 'disguise') { part(GEO.box, M('#2b2d42'), 0.26, 0.02, 0.06, 0, 0.05, 0, g, true); part(GEO.box, M('#2b2d42'), 0.26, 0.02, 0.06, 0, 0.05, 0.12, g, true); }
  else if (kind === 'beer') part(GEO.cyl, mat, 0.09, 0.28, 0.09, 0, 0.14, 0, g, true);
  else if (kind === 'shawarma') part(GEO.cap, mat, 0.16, 0.3, 0.16, 0, 0.15, 0, g, true);
  else if (kind === 'deodorant') part(GEO.cyl, mat, 0.08, 0.26, 0.08, 0, 0.13, 0, g, true);
  else if (kind === 'socks') { part(GEO.cap, mat, 0.14, 0.16, 0.14, 0, 0.08, 0, g, true); }
  else part(GEO.rbox, mat, 0.2, 0.16, 0.16, 0, 0.08, 0, g, true);
  return g;
}

function spawnPickup(kind, x, z, extra) {
  if (!W) return null;
  const o = Object.assign({ kind, x, z, y: groundAt(x, z), taken: false, t: 0 }, extra || {});
  const mesh = it_mesh(kind);
  mesh.position.set(o.x, o.y + 0.08, o.z);
  W.group.add(mesh);
  o.mesh = mesh;
  W.items.push(o);
  return o;
}

// E — подобрать (и товары из мира, и инвентарные предметы)
function pickupItem(o) {
  if (!o || o.taken) return false;
  const kind = o.kind;
  if (ITEMS[kind]) giveItem(kind, 1);
  else if (GOODS[kind]) {
    G.bag = G.bag || {};
    G.bag[kind] = (G.bag[kind] || 0) + 1;
    toast('Забрал: ' + GOODS[kind].name, 'good');
  } else return false;
  o.taken = true;
  if (o.mesh && o.mesh.parent) o.mesh.parent.remove(o.mesh);
  Snd.pickup();
  it_LOG.push({ t: 'pick', kind });
  return true;
}

// ===== Типажи, реакции, поиск =====
function it_class(n) {
  const role = (n && n.role) || (n && n.def && n.def.role) || '';
  const type = (n && n.type) || (n && n.def && n.def.type) || '';
  if (role === 'mother') return 'mother';
  if (role === 'kent') return 'kent';
  if (role === 'collector' || role === 'bouncer' || role === 'police' || type === 'collector' || type === 'bouncer' || type === 'elite') return 'collector';
  if (role === 'banker' || role === 'bank' || role === 'biz' || role === 'mayor' || role === 'lawyer' || type === 'biz' || type === 'mayor' || type === 'banker' || type === 'master') return 'respect';
  if (type === 'gopnik') return 'gopnik';
  if (G.disguise && type === 'gopnik') return 'respect';
  return 'common';
}

function it_line(kind, cls) {
  const arr = it_REACT[kind];
  if (!arr) return null;
  const i = it_CL.indexOf(cls);
  return arr[i < 0 ? 1 : i] || null;
}

// ближайший живой NPC (сначала ИИ-модуль, потом запасной список острова)
function it_nearestNpc(x, z, r, filter) {
  if (typeof npcNearest === 'function') return npcNearest(x, z, r, filter) || null;
  const list = call('npcs');
  if (list && list.length) {
    let best = null, bd = r * r;
    for (const n of list) {
      if (!n || n.dead) continue;
      if (filter && !filter(n)) continue;
      const d = (n.x - x) * (n.x - x) + (n.z - z) * (n.z - z);
      if (d < bd) { bd = d; best = n; }
    }
    if (best) return best;
  }
  if (W && W.npcs) {
    let best = null, bd = r * r;
    for (const n of W.npcs) {
      if (filter && !filter(n)) continue;
      const d = (n.x - x) * (n.x - x) + (n.z - z) * (n.z - z);
      if (d < bd) { bd = d; best = n; }
    }
    return best;
  }
  return null;
}

function it_nearestLamp(x, z, r) {
  if (!W || !W.lamps) return null;
  let best = null, bd = r * r;
  for (const l of W.lamps) {
    if (l.broken) continue;
    const d = (l.x - x) * (l.x - x) + (l.z - z) * (l.z - z);
    if (d < bd) { bd = d; best = l; }
  }
  return best;
}

function it_nearestProp(x, y, z, r) {
  if (!W || !W.props) return null;
  let best = null, bd = r * r;
  for (const p of W.props) {
    if (p.dead) continue;
    if (Math.abs(p.y - y) > 1.6) continue;
    const d = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
    if (d < bd) { bd = d; best = p; }
  }
  return best;
}

// ===== Попадание по NPC =====
function it_react(n, ev, a) {
  if (typeof npcReact === 'function') { npcReact(n, ev, a); return true; }
  return false;
}
function it_say(n, text) {
  if (typeof npcSay === 'function') { npcSay(n, text); return true; }
  return false;
}

function it_hitNpc(n, speed, kind) {
  if (!n) return false;
  const cls = it_class(n);
  const eff = it_EFFECT[kind] || {};
  if (eff.ev) it_react(n, eff.ev, eff.a || 2);
  if (eff.noise) it_react(n, 'noise', 1);
  if (typeof npcReact === 'function') npcReact(n, 'hit', speed, kind);
  else if (n.h) { n.h.stunT = Math.max(n.h.stunT || 0, 1.1); n.stun = 1.1; }
  const line = it_line(kind, cls);
  if (line && !it_say(n, line)) n.react = line;
  emit('hit', n, Math.max(1, Math.round(speed * 1.6)));
  it_LOG.push({ t: 'hit', kind, npc: n.name || '', cls, sp: Math.round(speed * 10) / 10 });
  Snd.hit();
  return true;
}

// ===== Обновление мира предметов =====
function updateItems(dt) {
  // невидимость
  if (it_STEALTH > 0) {
    it_STEALTH -= dt;
    if (it_STEALTH <= 0) { it_STEALTH = 0; G.cloak = 0; toast('Плащ перестал работать. Жаль.', 'info'); }
  }
  // снаряды
  for (let i = it_PROJ.length - 1; i >= 0; i--) {
    const p = it_PROJ[i];
    p.life -= dt;
    p.vy -= 16 * dt;
    p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
    const sp = Math.hypot(p.vx, p.vz);
    const n = it_nearestNpc(p.x, p.z, 1.15);
    if (n) { it_hitNpc(n, sp, p.kind); it_killProj(p, i); continue; }
    const lamp = it_nearestLamp(p.x, p.z, 1.0);
    if (lamp) { call('hitLamp', lamp, sp); it_killProj(p, i); continue; }
    const pr = it_nearestProp(p.x, p.y, p.z, 0.95);
    if (pr) { it_hitProp(pr, p, sp); it_killProj(p, i); continue; }
    const g = groundAt(p.x, p.z);
    if (p.y <= g + 0.14 || p.life <= 0) { it_landProj(p, i); continue; }
    p.mesh.position.set(p.x, p.y, p.z);
    p.mesh.rotation.x += p.spin * dt * 7;
  }
  // ловушки
  for (let i = it_TRAPS.length - 1; i >= 0; i--) {
    const t = it_TRAPS[i];
    t.t += dt;
    if (t.t < 0.35) continue;
    if (!PL.inCar && Math.abs(PL.y - t.y) < 1.5 && Math.hypot(PL.x - t.x, PL.z - t.z) < 0.95) { it_trapHit(null, t); it_killTrap(t, i); continue; }
    const n = it_nearestNpc(t.x, t.z, 1.15);
    if (n) { it_trapHit(n, t); it_killTrap(t, i); }
  }
  // облака дыма и вони
  for (let i = it_CLOUD.length - 1; i >= 0; i--) {
    const c = it_CLOUD[i];
    c.t += dt;
    if (c.t > c.life) { scene.remove(c.mesh); it_CLOUD.splice(i, 1); continue; }
    c.tipT = (c.tipT || 0) - dt;
    if (c.tipT <= 0) {
      c.tipT = 1.1;
      const n = it_nearestNpc(c.x, c.z, c.r);
      if (n) { if (c.kind === 'smoke') it_react(n, 'blind', 2.5); else it_react(n, 'stink'); }
    }
    c.mesh.position.y = c.y + 0.5 + Math.sin(c.t * 1.6) * 0.12;
    const s = 1 + c.t * 0.35;
    c.mesh.scale.set(s, s, s);
  }
}

function it_killProj(p, i) {
  scene.remove(p.mesh);
  it_PROJ.splice(i, 1);
}
function it_killTrap(t, i) {
  scene.remove(t.mesh);
  it_TRAPS.splice(i, 1);
}

function it_hitProp(pr, p, sp) {
  pr.vx += p.vx * 0.42; pr.vz += p.vz * 0.42; pr.vy += 1.9;
  wake(pr);
  Snd.pop();
  it_LOG.push({ t: 'prop', kind: p.kind, x: Math.round(pr.x), z: Math.round(pr.z) });
}

// предмет упал: сработала или осталась лежать
function it_landProj(p, i) {
  const x = p.x, z = p.z;
  if (p.kind === 'cracker') {
    Snd.bang();
    CAM.shake = Math.max(CAM.shake || 0, 0.5);
    const n = it_nearestNpc(x, z, 9);
    if (n) { it_react(n, 'noise', 1); it_hitNpc(n, 6, 'cracker'); }
    it_cloud(x, z, 'smoke', 2.2, 4);
    it_LOG.push({ t: 'bang', x: Math.round(x), z: Math.round(z) });
  } else if (p.kind === 'smoke') {
    it_cloud(x, z, 'smoke', 10, 4.5);
    Snd.hiss();
  } else if (p.kind === 'socks') {
    it_cloud(x, z, 'stink', 8, 3.5);
  } else if (p.kind === 'decoy') {
    const n = it_nearestNpc(x, z, 8);
    if (n) { it_hitNpc(n, 3, 'decoy'); }
    spawnPickup('decoy', x, z);
  } else if (p.kind === 'pie') {
    spawnPickup('pie', x, z);
  } else {
    spawnPickup(p.kind, x, z);
  }
  it_killProj(p, i);
}

function it_cloud(x, z, kind, life, r) {
  const y = groundAt(x, z);
  const g = new THREE.Group();
  const mat = LM({ color: C(kind === 'smoke' ? '#9aa5b1' : '#8fa37a'), transparent: true, opacity: 0.45, depthWrite: false });
  for (let i = 0; i < 4; i++) {
    const s = part(GEO.sphere, mat, 1.5, 1.2, 1.5, rand(-1, 1), rand(0.4, 1.4), rand(-1, 1), g, false);
    s.renderOrder = 5;
  }
  g.position.set(x, y, z);
  scene.add(g);
  it_CLOUD.push({ kind, x, z, y, mesh: g, t: 0, life: life, r: r, tipT: 0.2 });
}

function it_trapHit(n, t) {
  if (t.kind === 'pad') {
    if (n) {
      it_hitNpc(n, 9, 'pad');
      if (n.h) { n.h.vy = 9; }
    } else {
      PL.vy = 12; PL.grounded = false;
      Snd.boing();
      toast('БАЦ! Ты как пружина.', 'good');
    }
    return;
  }
  const sec = t.kind === 'soap' ? 3.2 : 2.4;
  if (n) {
    it_react(n, 'slip', sec);
    const line = it_line(t.kind, it_class(n));
    if (line && !it_say(n, line)) n.react = line;
    it_LOG.push({ t: 'slip', kind: t.kind, npc: n.name || '' });
  } else {
    plSlip(sec);
    toast('Скользко!', 'info');
  }
}

// ПКМ — пнуть ближайшее
function kick() {
  if (PL.kickCd > 0) return false;
  if (PL.inCar) { toast('Из машины так не пинают.', 'info'); return false; }
  PL.kickCd = 0.6;
  const dx = -Math.sin(CAM.yaw), dz = -Math.cos(CAM.yaw);
  const power = 5.4;
  const r = call('kickBase', PL.x, PL.z, dx, dz, power);
  if (r === undefined) {
    PHYS.kick(PL.x, PL.y + 0.9, PL.z, dx, dz, power, 2.6);
    const n = it_nearestNpc(PL.x, PL.z, 2.6);
    if (n) it_hitNpc(n, power, 'kick');
  }
  Snd.whoosh();
  it_LOG.push({ t: 'kick', x: Math.round(PL.x), z: Math.round(PL.z) });
  return true;
}

// невидимость (плащ, зелье) — между updatePlayer и updateAI, иначе ИИ её не видит
function it_stealthOn() { return it_STEALTH > 0; }

// ===== Рюкзак в телефоне =====
function it_renderBag(body) {
  const inv = G.inv || {};
  const keys = Object.keys(inv).filter(k => inv[k] > 0 && ITEMS[k]);
  body.innerHTML = '';
  if (!keys.length) {
    const d = document.createElement('div');
    d.style.cssText = 'font-size:12px;color:#5b6478';
    d.textContent = 'Пусто. Деньги в кармане, а вещи — в башке.';
    body.appendChild(d);
    return;
  }
  for (const k of keys) {
    const def = ITEMS[k];
    const row = document.createElement('div');
    row.className = 'shop-item';
    row.style.marginBottom = '5px';
    const sp = document.createElement('span');
    sp.textContent = def.icon + ' ' + def.name + ' ×' + inv[k];
    row.appendChild(sp);
    const b = document.createElement('button');
    b.textContent = 'Применить';
    b.addEventListener('click', function () { closePhone(); useItem(k); });
    row.appendChild(b);
    body.appendChild(row);
  }
}

function it_addTab() {
  if (it_TAB) return;
  if (typeof addPhoneTab !== 'function') return;
  it_TAB = true;
  addPhoneTab('inv', 'Рюкзак', it_renderBag);
}

// ===== Запуск =====
function initItems() {
  G.inv = G.inv || {};
  G.bag = G.bag || {};
  if (!G.slot) G.slot = 0;
  it_addTab();
}

on('start', function () { it_addTab(); });
on('day', function () { G.disguise = 0; });

reg('initItems', initItems);
reg('updateItems', updateItems);
reg('useItem', useItem);
reg('throwItem', throwItem);
reg('kick', kick);
reg('pickupItem', pickupItem);
reg('giveItem', giveItem);
reg('takeItem', takeItem);
reg('hasItem', hasItem);
reg('itemLog', function () { return it_LOG.slice(-40); });
reg('itemCount', function () { return { proj: it_PROJ.length, traps: it_TRAPS.length, cloud: it_CLOUD.length, stealth: Math.round(it_STEALTH) }; });
