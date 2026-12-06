// ===== Модуль людей: жители острова, LOD-рендер, поведение, погоня =====

// ---------- состояние модуля ----------
const NPCS = [];                       // активные NPC рядом с игроком (для findTarget)
const AI = {
  people: [],                          // все жители острова (те же объекты, что в W.people)
  pers: [],                            // постоянные NPC (runtime)
  slots: [],                           // слоты под полноценных гуманоидов
  act: [],                             // жители рядом с игроком (пересборка 2.5 раза в сек)
  chase: [],                           // преследователи
  inst: null,                          // инстансные меши толпы
  merges: [],                          // слитые геометрии (dispose при выгрузке мира)
  houses: [],                          // дома острова (реальные или запасные)
  matBody: null, matBodyFlat: null,
  umbGeo: null, hatGeo: null, umbMats: {},
  wx: { rain: 0, snow: 0, storm: 0, storming: false, raining: false, snowing: false, splashT: 0 },
  hideouts: [], hide: null, hideT: 0, hideTail: false, burnT: 0, tabDone: false,
  listT: 0, slotT: 0, instT: 0, nearT: 0, round: 0, lost: 0, cap: 0, spawnT: 0, unk: 0,
};

// ---------- данные о жителях ----------
const AI_TITLE = { babka: 'Бабуля', hipster: 'Хипстер', rybak: 'Рыбак', gopnik: 'Гопник', biz: 'Бизнесмен', clerk: 'Клерк', florist: 'Флорист', fishman: 'Рыботорговец', vendor: 'Лавочник', master: 'Мастер' };
const AI_NICK = {
  babka: ['Соседка', 'Первая на площади', 'С лавки', 'Из двенадцатой'],
  hipster: ['Кофеман', 'Скраппер', 'Винтаж', 'Барбер', 'Твиттер'],
  rybak: ['Юнга', 'Капитан лодки', 'Сети', 'Мотор'],
  gopnik: ['Бублик', 'Малой', 'Штырь', 'Дыня', 'Барсет', 'Хмурый'],
  biz: ['Босс', 'Делец', 'Свой'],
  clerk: ['Бухгалтер', 'Секретарь', 'Офисист'],
};
const AI_FIRST = ['Анна', 'Борис', 'Вера', 'Глеб', 'Дарья', 'Егор', 'Жанна', 'Захар', 'Ирина', 'Кирилл', 'Людмила', 'Марат', 'Нина', 'Олег', 'Полина', 'Роман', 'Света', 'Тимур', 'Ульяна', 'Фёдор', 'Юлия', 'Зинаида', 'Валера', 'Степа', 'Клава', 'Агата', 'Мила', 'Дима', 'Никита', 'Артём', 'Рита', 'Костя', 'Лёха', 'Санёк', 'Гоша', 'Тимофей', 'Катя', 'Данил', 'Марк', 'Эльвира'];
const AI_PATR = ['Ивановна', 'Петровна', 'Сидорович', 'Алексеевич', 'Фёдорович', 'Андреевич', 'Николаевич', 'Дмитриевич', 'Сергеевич', 'Павлович', 'Егоровна', 'Михайлович', 'Тарасович', 'Юрьевич', 'Борисович', 'Васильевич', 'Григорьевич'];
const AI_JOBS = ['рыбак', 'продавец', 'грузчик', 'учитель', 'врач', 'повар', 'таксист', 'строитель', 'водитель', 'бухгалтер', 'механик', 'садовник', 'кузнец', 'почтальон', 'уборщик', 'охранник', 'маляр'];
const AI_TYPES = [['babka', 0.15], ['hipster', 0.14], ['rybak', 0.17], ['gopnik', 0.16], ['biz', 0.08], ['clerk', 0.11], ['florist', 0.06], ['fishman', 0.06], ['vendor', 0.05], ['master', 0.02]];
const AI_TOP = ['#a3b18a', '#8d99ae', '#b08968', '#9c6644', '#457b9d', '#2a9d8f', '#6d6875', '#7f5539', '#c9ada7', '#e0ac69', '#5c677d', '#8a8172', '#94a3a5', '#a68a64', '#82939b'];
const AI_PANTS = ['#3d405b', '#495057', '#5c677d', '#6d6875', '#2b2d42', '#4a4e69', '#3f4b3f', '#5b4636', '#4c4a5a'];
const AI_SKIN = ['#f1c27d', '#e0ac69', '#d9b38c', '#c68642'];
const AI_ANCHOR_KIND = { camp: 'fire', bench: 'bench', beach: 'beach', square: 'market', board: 'market', work: 'work', home: 'home', fish: 'work', bar: 'market', mall: 'market', club: 'market' };

// ---------- реплики ----------
const AI_TALK = [
  'Ну и денёжек-то нынче не у всех.',
  'Ты это видел? На площади опять шумят. А я думала — тишина.',
  'Я полдня на рынке простояла, а копейки — ноль.',
  'Не садись на ту скамейку, она липкая.',
  'Сходи к костру, там всегда кто-то есть. И слухи там свежие.',
  'Сосед у меня воет как баран. То ли от астмы, то ли от скуки.',
  'Вода в колодце — как из альтплана. Пей, только не смотри вниз.',
  'Ты, главное, в долг не ходи. Вот я ходила — теперь отдаю.',
  'Яблоки у меня свои, бери, не жадничай.',
  'У меня кот сбежал. Ищет того, кто его кормил.',
];
const AI_RUMOR = [
  'Слышал? У «Золотого телёнка» новый охранник. Пол-острова трясётся.',
  'Говорят, на причале видели кого-то в чёрном. Никто, конечно, не верит.',
  'Дядя Борька опять кредиты раздаёт. Проценты — не дыши.',
  'Кто-то ночью у костра пел про свободу. Утром его не стало.',
  'На рыбном причале улов втрое больше прежнего. Враньё, конечно.',
  'В лесу, говорят, волки. Или собаки. Разницы нет.',
  'Ходят слухи, у коллекторов новый начальник. Злой. В долг лучше не ходить.',
  'Кто-то нашёл чемодан денег в песке. Чемодан утонул, а песок — нет.',
  'Говорят, ночью на площади светло было. Я не выходила, мне спать.',
];
const AI_ROAD = [
  'До причала иди вдоль дороги, только не режь через болото.',
  'Костёр — вон, где дым столбом. Прямо, потом направо.',
  'Площадь там, где фонтан. Ориентируйся на фонтан.',
  'Лавка Димы — рядом с площадью, он всегда на месте.',
  'Банк на севере, мимо базара. Там очередь, как на войну.',
  'На юг иди вдоль забора, дальше повернёшь — и вот лагерь.',
];
const AI_STINK = [
  'Фу, от тебя воняет! Иди мойся, а потом и разговаривать будем.',
  'Брат, ты чем пахнешь?! Я мыла руки и всё равно.',
  'Так, отойди. Мне твоя вонь не нужна, у меня и так забот хватает.',
  'Иди мойся, серьёзно. Люди подумают, что я с тобой общаюсь.',
];
const AI_GREET = [
  'Привет, братан!',
  'Здорово! Опять ты шатаешься?',
  'О, привет! Ты чего-то искал?',
  'Привет! Ну как жизнь, только врать не надо.',
  'Здарова! Ты не кого-то ждёшь?',
];
const AI_HELLO = ['Привет!', 'Здарова!', 'Здорово!', 'О, привет!', 'Здрасьте!'];

// ---------- мелкие помощники ----------
const ai_colCache = {};
function ai_col(hex) { let c = ai_colCache[hex]; if (!c) { c = new THREE.Color(hex).convertSRGBToLinear(); ai_colCache[hex] = c; } return c; }
function ai_dist(ax, az, bx, bz) { const dx = ax - bx, dz = az - bz; return Math.sqrt(dx * dx + dz * dz); }
function ai_dist2(ax, az, bx, bz) { const dx = ax - bx, dz = az - bz; return dx * dx + dz * dz; }
function ai_hour() { return localTime() * 24; }
function ai_pickType() {
  let r = rnd();
  for (const t of AI_TYPES) { r -= t[1]; if (r <= 0) return t[0]; }
  return 'rybak';
}
function ai_name(type) {
  const r = rnd();
  if (r < 0.40 && AI_NICK[type]) { const nk = AI_NICK[type]; return nk[ri(0, nk.length - 1)]; }
  const fn = AI_FIRST[ri(0, AI_FIRST.length - 1)];
  const r2 = rnd();
  if (r2 < 0.26) return fn;
  if (r2 < 0.62) return fn + ' ' + AI_PATR[ri(0, AI_PATR.length - 1)];
  return AI_TITLE[type] + ' ' + fn;
}
function ai_ok(x, z) { return heightAt(x, z) > 0.7 && !inBox(x, z, 1.1) && !isDeep(x, z); }

// ---------- склейка геометрии гуманоида (экономия draw calls) ----------
function ai_canMerge(c) {
  if (!c || !c.isMesh || c.isInstancedMesh) return false;
  const g = c.geometry, m = c.material;
  if (!g || !g.attributes || !g.attributes.position || !g.attributes.normal) return false;
  if (!m || m.map || m.vertexColors || m.transparent || !m.color) return false;
  return true;
}
function ai_bodyMat(flat) {
  if (flat) { if (!AI.matBodyFlat) AI.matBodyFlat = LM({ vertexColors: true, flatShading: true }); return AI.matBodyFlat; }
  if (!AI.matBody) AI.matBody = LM({ vertexColors: true });
  return AI.matBody;
}
function ai_mergeGeo(kids) {
  const pos = [], nor = [], col = [], idx = [];
  const m4 = new THREE.Matrix4(), nm = new THREE.Matrix3(), v = new THREE.Vector3();
  let flat = false, base = 0;
  for (const m of kids) {
    m.updateMatrix();
    m4.copy(m.matrix);
    const g = m.geometry, p = g.attributes.position, nn = g.attributes.normal, c = m.material.color;
    nm.getNormalMatrix(m4);
    for (let i = 0; i < p.count; i++) {
      v.fromBufferAttribute(p, i).applyMatrix4(m4); pos.push(v.x, v.y, v.z);
      v.fromBufferAttribute(nn, i).applyMatrix3(nm).normalize(); nor.push(v.x, v.y, v.z);
      col.push(c.r, c.g, c.b);
    }
    const ix = g.index;
    if (ix) { for (let i = 0; i < ix.count; i++) idx.push(base + ix.getX(i)); }
    else { for (let i = 0; i < p.count; i++) idx.push(base + i); }
    base += p.count;
    if (m.material.flatShading) flat = true;
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  geo.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  geo.setIndex(idx);
  return { geo: geo, flat: flat };
}
function ai_mergeGroup(group, matOverride) {
  if (!group || !group.children) return null;
  const kids = [];
  for (const c of group.children) if (ai_canMerge(c)) kids.push(c);
  if (kids.length < 2) return null;
  const merged = ai_mergeGeo(kids);
  const flat = merged.flat;
  const geo = merged.geo;
  const mesh = new THREE.Mesh(geo, matOverride || ai_bodyMat(flat));
  mesh.castShadow = true; mesh.receiveShadow = false;
  for (const m of kids) group.remove(m);
  group.add(mesh);
  AI.merges.push(geo);
  return mesh;
}
function ai_makeHumanoid(type, o) {
  let h = null;
  try { h = makeHumanoid(type, o); } catch (e) { h = null; }
  if (!h) return null;
  try { h.g.userData.ai = 1; } catch (e) {}
  const geos = [];
  try {
    const own = LM({ vertexColors: true });
    const mg = (g, m) => { const mesh = ai_mergeGroup(g, m); if (mesh) geos.push(mesh.geometry); return mesh; };
    mg(h.b, own);
    h.aiMat = own;
    mg(h.head); mg(h.armL); mg(h.armR); mg(h.legL); mg(h.legR);
  } catch (e) { /* структура изменилась — рисуем как есть */ }
  h.aiGeos = geos;
  return h;
}

// ---------- погода: зонты, мокрые, снег, гроза ----------
const AI_UMB_COLORS = ['#9fb3c8', '#c3b299', '#8fae9b', '#b5a7a0', '#a8b6c4', '#d0bfa8', '#93a89c', '#c2b8a2'];
const AI_SHELTER_LINE = [
  'Давай под навес, а то замёрзнешь!',
  'Ты весь мокрый! Ко мне, под крышу!',
  'Беги вон в тот дом, я рядом!',
  'Под зонт-то можно? Ладно, иди скорее в дом!',
];
function ai_weatherNow() {
  const k = (G.weather && G.weather.kind) || 'clear';
  const e = (typeof ENV !== 'undefined' && ENV) ? ENV : { rain: 0, snow: 0, storm: 0 };
  const rain = Math.max(e.rain || 0, (k === 'rain' || k === 'storm') ? 1 : 0);
  const snow = Math.max(e.snow || 0, k === 'snow' ? 1 : 0);
  const storm = Math.max(e.storm || 0, k === 'storm' ? 1 : 0);
  return { rain: rain, snow: snow, storm: storm, kind: k };
}
function ai_umbrellaGeo() {
  if (AI.umbGeo) return AI.umbGeo;
  const dome = new THREE.Mesh(new THREE.SphereGeometry(1, 14, 6, 0, TAU, 0, Math.PI / 2), LM({ color: 0xffffff }));
  dome.scale.set(0.40, 0.24, 0.40);
  const stick = new THREE.Mesh(GEO.cyl, LM({ color: 0x3a2a1a }));
  stick.scale.set(0.02, 0.52, 0.02);
  stick.position.set(0.17, -0.26, 0);
  AI.umbGeo = ai_mergeGeo([dome, stick]).geo;
  return AI.umbGeo;
}
function ai_hatGeo() {
  if (AI.hatGeo) return AI.hatGeo;
  const cap = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 6, 0, TAU, 0, Math.PI / 2), LM({ color: 0xffffff }));
  cap.scale.set(0.235, 0.17, 0.235);
  AI.hatGeo = ai_mergeGeo([cap]).geo;
  return AI.hatGeo;
}
function ai_umbMat(hex) {
  const key = 'umb' + hex;
  if (!AI.umbMats[key]) AI.umbMats[key] = LM({ vertexColors: true, color: C(hex) });
  return AI.umbMats[key];
}
function ai_makeUmbMesh(p) {
  const hex = AI_UMB_COLORS[(p.umbCol || 0) % AI_UMB_COLORS.length];
  const m = new THREE.Mesh(ai_umbrellaGeo(), ai_umbMat(hex));
  m.position.set(0, 1.68, 0);
  m.castShadow = false; m.receiveShadow = false; m.visible = false;
  return m;
}
function ai_makeHatMesh(p) {
  const hex = AI_UMB_COLORS[(p.umbCol || 0) % AI_UMB_COLORS.length];
  const m = new THREE.Mesh(ai_hatGeo(), ai_umbMat(hex));
  m.position.set(0, 1.66, 0);
  m.castShadow = false; m.receiveShadow = false; m.visible = false;
  return m;
}
function ai_playerSheltered() {
  for (const h of (W.houses || [])) {
    if (!h || !h.door) continue;
    if (ai_dist(PL.x, PL.z, h.door[0], h.door[1]) < 7) return true;
  }
  for (const s of (W.spots || [])) {
    if (s.kind !== 'camp' && s.kind !== 'bar' && s.kind !== 'home' && s.kind !== 'mall') continue;
    if (ai_dist(PL.x, PL.z, s.x, s.z) < 5) return true;
  }
  return false;
}
function ai_shelterPoint(p) {
  const list = AI.houses.length ? AI.houses : (W.houses || []);
  let best = null, bd = 100 * 100;
  for (const h of list) {
    if (!h || !h.door) continue;
    const d = ai_dist2(h.door[0], h.door[1], p.x, p.z);
    if (d < bd) { bd = d; best = h; }
  }
  if (best) return [best.door[0], best.door[1]];
  let a = null, ad = 1e9;
  for (const an of (p.anchors || [])) {
    if (an.kind !== 'home' && an.kind !== 'work') continue;
    const d = ai_dist2(an.x, an.z, p.x, p.z);
    if (d < ad) { ad = d; a = an; }
  }
  if (a) return [a.x, a.z];
  return null;
}
function ai_updateWeather(dt) {
  const w = ai_weatherNow();
  const X = AI.wx;
  const raining = w.rain > 0.4, snowing = w.snow > 0.4, storming = w.storm > 0.4;
  if (raining !== X.raining) {
    X.raining = raining;
    for (const p of AI.people) {
      p.umb = raining ? (rnd() < 0.5 ? 1 : 0) : 0;
      p.umbCol = ri(0, AI_UMB_COLORS.length - 1);
    }
  }
  if (snowing !== X.snowing) {
    X.snowing = snowing;
    for (const p of AI.people) p.hat = snowing ? (rnd() < 0.35 ? 1 : 0) : 0;
  }
  X.rain = w.rain; X.snow = w.snow; X.storm = w.storm; X.storming = storming;
}

// ---------- убежища от коллекторов ----------
function ai_buildHideouts(W) {
  const list = [];
  if (W.hideouts && W.hideouts.length) {
    for (const h of W.hideouts) if (h) list.push(h);
  } else {
    // своих убежищ нет — делаем палатки в лесу, подальше от дорог и домов
    if (!W.hideouts) W.hideouts = [];
    const half = (W.HALF || 300) * 0.82, cells = 8, step = (half * 2) / cells;
    let id = 0;
    for (let j = 0; j < cells && list.length < 8; j++) {
      for (let i = 0; i < cells && list.length < 8; i++) {
        const cx = -half + (i + 0.5) * step, cz = -half + (j + 0.5) * step;
        let best = null, bd = 1e9;
        for (const t of (W.trees || [])) {
          if (!t) continue;
          const d = ai_dist2(t.x, t.z, cx, cz);
          if (d < bd) { bd = d; best = t; }
        }
        if (!best) continue;
        const x = best.x, z = best.z;
        if (!ai_ok(x, z)) continue;
        if (pathMask(x, z) > 0.08) continue;
        if (inBox(x, z, 4)) continue;
        if (Math.hypot(x - W.cfg.town.x, z - W.cfg.town.z) < 70) continue;
        const h = { id: 'h' + (id++), x: x, z: z, r: 2.2, alive: true, ai: 1 };
        W.hideouts.push(h);
        list.push(h);
        try { tent(W, x, z); } catch (e) {}
      }
    }
  }
  // привязываем точки
  for (const h of list) {
    if (h.alive === undefined) h.alive = true;
    if (!h.r) h.r = 2.2;
    if (!h.spot) {
      for (const s of (W.spots || [])) if (s.kind === 'hideout' && s.extra && s.extra.hideout === h) { h.spot = s; break; }
    }
    if (!h.spot) { h.spot = spot(W, 'hideout', h.x, h.z, 2.2, { id: h.id, hideout: h }); }
  }
  AI.hideouts = list;
  return list;
}
function ai_hideoutOf(sp) {
  if (!sp) return null;
  if (sp.hideout) return sp.hideout;
  if (sp.extra && sp.extra.hideout) return sp.extra.hideout;
  for (const h of AI.hideouts) if (h.spot === sp) return h;
  for (const h of AI.hideouts) if (h.x === sp.x && h.z === sp.z) return h;
  return null;
}
function ai_hasTail() {
  if (!AI.chase.length) { AI.tailWhy = 'nochase'; return false; }
  for (const c of AI.chase) {
    if (!c) continue;
    if (!c.hunt) { AI.tailWhy = 'nohunt'; continue; }
    const d = ai_dist(c.x, c.z, PL.x, PL.z);
    if (d < 25) { AI.tailWhy = 'ok:' + d.toFixed(1); return true; }
    AI.tailWhy = 'far:' + d.toFixed(1);
  }
  return false;
}
function hideoutUse(sp) {
  const h = ai_hideoutOf(sp);
  if (!h) { toast('Тут ничего нет. Даже палатки.', 'info'); return; }
  if (!h.alive) { toast('Палатку уже сожгли. Этот путь закрыт.', 'bad'); return; }
  const tail = ai_hasTail();
  dialog({
    name: 'Убежище',
    text: 'Внутри палатки сухо, пахнет хвоей и дымом. ' + (tail ? 'Только слышно, как кто-то топчет совсем рядом...' : 'Вокруг тихо — никого.'),
    opts: [
      { t: 'Переждать тут', fn: () => { ai_hideIn(h); dialog(null); } },
      { t: 'Поспать часик', fn: () => { ai_hideIn(h); G.time += 0.06; G.food = Math.min(100, (G.food || 0) + 25); PL.stam = 100; dialog(null); } },
      { t: 'Помыться', fn: () => { call('wash', 'hideout'); dialog(null); } },
      { t: 'Не сейчас', fn: () => dialog(null) },
    ],
  });
}
function ai_hideIn(h) {
  if (!h || !h.alive) return;
  AI.hide = h;
  AI.hideT = 0;
  AI.hideTail = ai_hasTail();
  PL.hidden = true;
  if (AI.hideTail) {
    for (const c of AI.chase) if (c) { c.hunt = 1; c.tx = h.x; c.tz = h.z; }
    notify('Ты забрался в палатку', 'Но хвост рядом. Плохая идея.', 'bad');
  } else {
    notify('Ты спрятался', 'Тихо тут. Только шорох и дождь.', 'good');
  }
}
function ai_hideOut(msg) {
  AI.hide = null; AI.hideT = 0; AI.hideTail = false;
  PL.hidden = false;
  if (msg) toast(msg, 'info');
}
function ai_burnHideout(h) {
  h.alive = false;
  G.flags['hide_' + h.id] = true;
  const y = groundAt(h.x, h.z);
  AI.burnT = 3.2;
  AI.burnX = h.x; AI.burnY = y; AI.burnZ = h.z;
  try {
    W.emitters.push({ kind: 'fire', x: h.x, y: y + 0.3, z: h.z, t: 0 });
    W.emitters.push({ kind: 'smoke', x: h.x, y: y + 1.0, z: h.z, t: 0, dark: true });
  } catch (e) {}
  Snd.hiss();
  setTimeout(() => { try { Snd.bang(); } catch (e) {} }, 700);
  // игрока вытаскивают
  const a = Math.atan2(PL.x - h.x, PL.z - h.z) || rnd() * TAU;
  PL.x = h.x + Math.sin(a) * 7; PL.z = h.z + Math.cos(a) * 7;
  PL.hidden = false;
  AI.hide = null; AI.hideT = 0; AI.hideTail = false;
  G.wanted = Math.max(1, G.wanted || 0);
  notify('Палатку спалили!', 'Тебя нашли. Уходи, пока не поздно.', 'bad');
  emit('wanted', G.wanted);
}
function ai_updateHideouts(dt) {
  // догорающая палатка
  if (AI.burnT > 0) {
    AI.burnT -= dt;
    if (rnd() < dt * 8) {
      fxSparks(AI.burnX, AI.burnY + 0.5, AI.burnZ, 5, C('#ffb703'), C('#e63946'));
      fxPuff(AI.burnX, AI.burnY + 0.9, AI.burnZ, 2, C('#5c5c5c'), C('#2b2d42'), 1.0, 1.8, 1.0);
    }
  }
  if (!AI.hide) {
    // игрок сам зашёл в палатку
    for (const h of AI.hideouts) {
      if (!h.alive) continue;
      if (ai_dist(PL.x, PL.z, h.x, h.z) < h.r * 0.8) { ai_hideIn(h); break; }
    }
    return;
  }
  const h = AI.hide;
  AI.hideT += dt;
  if (ai_dist(PL.x, PL.z, h.x, h.z) > h.r * 2.4) { ai_hideOut('Ты вылез из палатки.'); return; }
  PL.hidden = true;
  if (AI.hideTail) {
    if (AI.hideT > 4.5) ai_burnHideout(h);
  } else if (AI.hideT > 3 && (G.wanted || 0) > 0) {
    G.wanted = 0;
    AI.lost = 0;
    G.stats.escapes = (G.stats.escapes || 0) + 1;
    notify('Тебя не нашли', 'Погоня сбилась. Уходи тихо.', 'good');
    emit('escape');
  }
}
function ai_hideTab(body) {
  const total = AI.hideouts.length, alive = AI.hideouts.filter(h => h.alive).length;
  const row = document.createElement('div');
  row.className = 'shop-item';
  row.style.marginBottom = '6px';
  row.innerHTML = '<span>Убежищ осталось</span><b>' + alive + ' / ' + total + '</b>';
  body.appendChild(row);
  const tip = document.createElement('div');
  tip.style.cssText = 'font-size:12px;color:#5b6478;font-weight:700;margin-bottom:6px';
  tip.textContent = 'Палатки в лесу. Сожжённые не восстанавливаются — береги их.';
  body.appendChild(tip);
  for (const h of AI.hideouts) {
    const r2 = document.createElement('div');
    r2.className = 'shop-item';
    r2.style.marginBottom = '4px';
    r2.innerHTML = '<span>' + (h.id || 'убежище') + '</span><b>' + (h.alive ? 'цело' : 'сожжено') + '</b>';
    body.appendChild(r2);
  }
}

// ---------- инстансные меши толпы ----------
function ai_instGeo(srcGeo) {
  const g = srcGeo.clone();
  const n = g.attributes.position.count, col = new Float32Array(n * 3);
  col.fill(1);
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  return g;
}
function ai_buildInst(W) {
  const cap = Math.min(1600, Math.max(60, (W.people ? W.people.length : 0) + 40));
  AI.cap = cap;
  const mat = LM({ vertexColors: true });
  // упрощённая геометрия для толпы: вдалеке хватает, а треугольников в разы меньше
  const body = new THREE.InstancedMesh(ai_instGeo(new THREE.SphereGeometry(1, 9, 6)), mat, cap);
  const head = new THREE.InstancedMesh(ai_instGeo(new THREE.SphereGeometry(1, 8, 5)), mat, cap);
  const legs = new THREE.InstancedMesh(ai_instGeo(new THREE.CylinderGeometry(1, 1, 1, 8, 1)), mat, cap);
  const umb = new THREE.InstancedMesh(ai_umbrellaGeo(), LM({ vertexColors: true }), cap);
  for (const m of [body, head, legs, umb]) {
    m.castShadow = false; m.receiveShadow = false; m.frustumCulled = false;
    m.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    m.count = 0;
    scene.add(m);
  }
  AI.inst = { body: body, head: head, legs: legs, umb: umb, mat: mat, geos: [body.geometry, head.geometry, legs.geometry], ids: [], umbIds: [], c1: new THREE.Color(), c2: new THREE.Color(), c3: new THREE.Color(), c4: new THREE.Color(), dummy: new THREE.Object3D() };
  for (let i = 0; i < cap; i++) { AI.inst.ids.push(null); AI.inst.umbIds.push(null); }
}
function ai_clearInst() {
  const I = AI.inst; if (!I) return;
  for (const m of [I.body, I.head, I.legs]) { scene.remove(m); if (m.dispose) m.dispose(); }
  for (const g of I.geos) if (g && g.dispose) g.dispose();
  if (I.mat && I.mat.dispose) I.mat.dispose();
  if (AI.umbGeo && AI.umbGeo.dispose) AI.umbGeo.dispose();
  if (AI.hatGeo && AI.hatGeo.dispose) AI.hatGeo.dispose();
  AI.umbGeo = null; AI.hatGeo = null;
  for (const k in AI.umbMats) { if (AI.umbMats[k] && AI.umbMats[k].dispose) AI.umbMats[k].dispose(); }
  AI.umbMats = {};
  AI.inst = null;
}

// ---------- поселения и жители ----------
function ai_settleAnchors(W, s) {
  const A = [];
  if (s.anchors && s.anchors.length) {
    for (const a of s.anchors) A.push({ kind: a.kind || 'market', x: a.x, z: a.z, r: a.r || 7 });
  } else {
    for (const sp of W.spots) {
      if (!sp || sp.x === undefined) continue;
      if (ai_dist(sp.x, sp.z, s.x, s.z) > s.r) continue;
      const k = AI_ANCHOR_KIND[sp.kind];
      if (k) A.push({ kind: k, x: sp.x, z: sp.z, r: sp.r || 6 });
    }
  }
  let has = k => { for (const a of A) if (a.kind === k) return true; return false; };
  if (!has('market')) A.push({ kind: 'market', x: s.x, z: s.z, r: Math.max(9, s.r * 0.25) });
  if (!has('fire')) {
    const c = ai_findNear(W, s, 'fire');
    if (c) A.push(c);
  }
  if (!has('beach')) {
    const c = ai_findShore(W, s);
    if (c) A.push(c);
  }
  if (!has('sport')) {
    const a = rnd() * TAU, d = s.r * 0.55;
    const x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
    if (ai_ok(x, z)) A.push({ kind: 'sport', x: x, z: z, r: 8 });
  }
  if (!has('work')) {
    const a = rnd() * TAU, d = s.r * 0.15;
    const x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
    A.push({ kind: 'work', x: ai_ok(x, z) ? x : s.x, z: ai_ok(x, z) ? z : s.z, r: 9 });
  }
  return A;
}
function ai_findNear(W, s, kind) {
  for (const sp of W.spots) {
    if (!sp || sp.x === undefined) continue;
    if (kind === 'fire' && sp.kind !== 'camp') continue;
    if (ai_dist(sp.x, sp.z, s.x, s.z) > s.r * 1.4) continue;
    return { kind: kind, x: sp.x, z: sp.z, r: 7 };
  }
  return null;
}
function ai_findShore(W, s) {
  for (let i = 0; i < 40; i++) {
    const a = rnd() * TAU, d = s.r * (0.6 + rnd() * 0.7);
    const x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
    const h = heightAt(x, z);
    if (h > 0.35 && h < 1.15 && !inBox(x, z, 1.5)) return { kind: 'beach', x: x, z: z, r: 8 };
  }
  return null;
}
function ai_settleHomes(W, s, people) {
  const homes = [];
  if (W.houses && W.houses.length) {
    for (const h of W.houses) {
      if (!h || !h.door) continue;
      if (ai_dist(h.x, h.z, s.x, s.z) > s.r * 1.6 && homes.length) continue;
      homes.push(h);
    }
  }
  if (!homes.length) {
    // запасные дома (реальных построек может не быть) — виртуальные, в W.houses не пишем
    const n = clamp(Math.round((s.pop || 200) / 55), 3, 10);
    for (let i = 0; i < n; i++) {
      const a = (i / n) * TAU + rnd() * 0.4, d = s.r * 0.5;
      const x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
      homes.push({ x: x, z: z, w: 7, d: 6, h: 4, front: 0, door: [x, z], residents: [], aiVirtual: 1 });
    }
  }
  for (const h of homes) if (AI.houses.indexOf(h) < 0) AI.houses.push(h);
  // по 5 человек на дом
  const free = people.slice();
  for (let i = free.length - 1; i > 0; i--) { const j = ri(0, i); const t = free[i]; free[i] = free[j]; free[j] = t; }
  let k = 0;
  for (const h of homes) {
    const cnt = Math.min(5, free.length);
    h.residents = [];
    for (let i = 0; i < cnt; i++) {
      const p = free[k++];
      if (!p) break;
      p.home = h;
      h.residents.push(p);
    }
  }
  return homes;
}
function ai_stateFor(hour) {
  if (hour >= 23 || hour < 5.5) return 'sleep';
  if (hour < 7.5) return 'home';
  if (hour < 9) return 'out';
  if (hour < 12) return 'work';
  if (hour < 13.5) return 'out';
  if (hour < 17) return 'work';
  if (hour < 22.5) return 'out';
  return 'home';
}
function ai_pickAnchor(anchors, p) {
  const kinds = ['fire', 'bench', 'market', 'beach', 'sport', 'work'];
  let list = [];
  for (const a of anchors) if (kinds.indexOf(a.kind) >= 0) list.push(a);
  if (!list.length) list = anchors;
  if (!list.length) return null;
  // характер определяет любимое место
  const w = p.gossip, c = p.cash;
  let best = list[0], bs = -1;
  for (const a of list) {
    let s = rnd();
    if (a.kind === 'fire') s += 0.4 + w * 0.3;
    if (a.kind === 'bench') s += 0.35 + (1 - p.brave) * 0.3;
    if (a.kind === 'market') s += 0.35 + c * 0.2;
    if (a.kind === 'beach') s += 0.2 + w * 0.2;
    if (a.kind === 'sport') s += 0.1 + p.brave * 0.3;
    if (s > bs) { bs = s; best = a; }
  }
  return best;
}
function ai_spotNear(x, z, r) {
  for (let i = 0; i < 14; i++) {
    const a = rnd() * TAU, d = Math.sqrt(rnd()) * r;
    const nx = x + Math.cos(a) * d, nz = z + Math.sin(a) * d;
    if (ai_ok(nx, nz)) return [nx, nz];
  }
  return null;
}
function ai_targetFor(p, anchors, hour) {
  const st = ai_stateFor(hour);
  p.state = st;
  if (st === 'sleep' || st === 'home') {
    if (p.home && p.home.door) { p.tx = p.home.door[0]; p.tz = p.home.door[1]; }
    else {
      const a = ai_pickAnchor(anchors, p);
      if (a) { const q = ai_spotNear(a.x, a.z, a.r); if (q) { p.tx = q[0]; p.tz = q[1]; } }
    }
    p.sit = false;
    p.road = 0;
    return;
  }
  if (st === 'work') {
    let a = null;
    for (const an of anchors) if (an.kind === 'work') a = an;
    if (!a) a = ai_pickAnchor(anchors, p);
    if (a) { const q = ai_spotNear(a.x, a.z, (a.rad || a.r) * 0.92); if (q) { p.tx = q[0]; p.tz = q[1]; } }
    p.sit = false;
    p.road = 0;
    return;
  }
  // «out»: отдых, гулялка, дорога
  p.road = rnd() < 0.45 ? 1 : 0;
  if (p.road) {
    const q = ai_roadPoint(W_global(), p);
    if (q) { p.tx = q[0]; p.tz = q[1]; p.sit = false; return; }
  }
  const a = (p.gang !== undefined && anchors[p.gang]) ? anchors[p.gang] : ai_pickAnchor(anchors, p);
  if (a) {
    const q = ai_spotNear(a.x, a.z, a.rad || a.r);
    if (q) { p.tx = q[0]; p.tz = q[1]; }
    p.sit = a.kind === 'bench';
  } else {
    const q = ai_spotNear(p.x, p.z, 14);
    if (q) { p.tx = q[0]; p.tz = q[1]; }
  }
}
let ai_wref = null;
function W_global() { return ai_wref || (typeof W !== 'undefined' ? W : { paths: [] }); }
function ai_roadPoint(Wl, p) {
  const ps = Wl.paths || [];
  if (!ps.length) return null;
  for (let i = 0; i < 8; i++) {
    const pa = ps[ri(0, ps.length - 1)];
    if (!pa) continue;
    const t = rnd();
    const x = pa.x0 + (pa.x1 - pa.x0) * t + rr(-2.5, 2.5);
    const z = pa.z0 + (pa.z1 - pa.z0) * t + rr(-2.5, 2.5);
    if (ai_ok(x, z)) return [x, z];
  }
  return null;
}
function ai_makePeople(W, settlements) {
  const people = [];
  let id = 0;
  for (const s of settlements) {
    const n = Math.max(30, Math.min(520, s.pop || 320));
    const anchors = ai_settleAnchors(W, s);
    const local = [];
    for (let i = 0; i < n; i++) {
      const type = ai_pickType();
      const p = {
        id: 'ai' + (id++), site: s.id, name: ai_name(type), type: type,
        home: null, job: AI_JOBS[ri(0, AI_JOBS.length - 1)],
        gen: rnd(), greed: rnd(), gossip: rnd(), brave: rnd(), cash: ri(0, 600), rel: 0, met: false,
        state: 'out', spot: 0, mood: ri(30, 90), x: s.x, z: s.z, tx: s.x, tz: s.z, ry: rnd() * TAU,
        sp: 0, walk: 0, ph: rnd() * 6, speed: 0.75 + rnd() * 0.85, baseSpeed: 0, sit: false, road: 0,
        umb: 0, umbCol: 0, wet: 0, hat: 0, sheltered: 0, shT: 0,
        cTop: AI_TOP[ri(0, AI_TOP.length - 1)], cPant: AI_PANTS[ri(0, AI_PANTS.length - 1)], cSkin: AI_SKIN[ri(0, AI_SKIN.length - 1)],
        sc: 0.9 + rnd() * 0.22, h: null, fade: 0, greetT: 0, slot: null, stateH: -1, arrT: 0, n: null,
      };
      p.baseSpeed = p.speed;
      p.n = { id: p.id, key: 'p:' + p.id, aiRt: 1, person: p, role: 'resident', type: type, name: p.name, h: null, x: p.x, y: 0, z: p.z, ry: p.ry, sp: 0, mode: '', t: 0 };
      local.push(p);
      people.push(p);
    }
    // круг (место гуляния) для каждого жителя — равномерно по якорям
    const outA = [];
    for (let i = 0; i < anchors.length; i++) if (anchors[i].kind !== 'work' && anchors[i].kind !== 'home') outA.push(anchors[i]);
    for (let i = 0; i < local.length; i++) {
      const p = local[i];
      if (outA.length) { const gi = i % outA.length; p.gang = anchors.indexOf(outA[gi]); outA[gi].cnt = (outA[gi].cnt || 0) + 1; }
      else p.gang = 0;
    }
    for (const a of anchors) {
      a.cnt = a.cnt || 0;
      a.rad = Math.max(a.r || 6, Math.sqrt(a.cnt * 3.6));
      if (a.kind === 'work') a.rad = Math.max(a.r || 6, s.r * 0.45);
    }
    ai_settleHomes(W, s, local);
    const hour = ai_hour();
    for (const p of local) {
      ai_targetFor(p, anchors, hour);
      const q = ai_spotNear(p.tx, p.tz, 3) || [p.tx, p.tz];
      p.x = q[0]; p.z = q[1]; p.tx = q[0]; p.tz = q[1];
      p.anchors = anchors;
    }
    s.aiAnchors = anchors;
  }
  return people;
}

// ---------- постоянные NPC ----------
function ai_makePers(def) {
  const rt = {
    id: def.id, aiRt: 1, def: def, role: def.role, type: def.type, name: def.name,
    x: def.x, y: 0, z: def.z, ry: rnd() * TAU, sp: 0, mode: '', t: 0, r: def.r || 8,
    tx: def.x, tz: def.z, walk: 0, ph: rnd() * 6, h: null, key: 'p:' + def.id, greetT: 0,
    extra: def.extra || null, kent: def.kent || (def.extra && def.extra.kent) || null,
    job: def.job || (def.extra && def.extra.job) || null, shop: def.shop || (def.extra && def.extra.shop) || null,
  };
  return rt;
}
function ai_runtime(n) {
  if (!n) return null;
  if (n.aiRt) return n;
  for (const p of AI.pers) if (p.def === n) return p;
  const rt = ai_makePers(n);
  AI.pers.push(rt);
  return rt;
}

// ---------- слоты полноценных гуманоидов ----------
function ai_freeSlot(s) {
  if (s.h) {
    scene.remove(s.h.g);
    if (s.h.aiGeos) for (const g of s.h.aiGeos) if (g && g.dispose) g.dispose();
  }
  if (s.n) { s.n.h = null; if (s.n.person) s.n.person.h = null; }
  s.h = null; s.n = null; s.key = null; s.fade = 0; s.umb = null; s.hat = null;
}
function ai_makeSlot(rt) {
  const p = rt.person;
  const o = { skin: p ? p.cSkin : '#f1c27d', top: p ? p.cTop : '#8d99ae', pants: p ? p.cPant : '#495057', sc: p ? p.sc : 1 };
  if (p && p.type === 'gopnik') o.acc = 'flatcap';
  const h = ai_makeHumanoid(rt.type, o);
  if (!h) return null;
  h.g.visible = true;
  scene.add(h.g);
  rt.h = h;
  if (rt.person) rt.person.h = h;
  // модель появляется сразу в полный размер: анимация масштаба выглядела как «персонаж растёт»
  return { n: rt, h: h, key: rt.key, fade: 1, free: 0 };
}
function ai_updateSlots(dt) {
  const wp = [], wc = [];
  for (const pn of AI.pers) {
    if (pn.h) continue;
    const d = ai_dist(pn.x, pn.z, PL.x, PL.z);
    if (d < 22) wp.push({ rt: pn, d: d });
  }
  for (const p of AI.act) {
    if (p.h || p.state === 'home' || p.state === 'sleep') continue;
    const d = ai_dist(p.x, p.z, PL.x, PL.z);
    if (d < 16) wc.push({ rt: p.n, d: d });
  }
  wp.sort((a, b) => a.d - b.d);
  wc.sort((a, b) => a.d - b.d);
  const top = wp.slice(0, 4).concat(wc.slice(0, 12));
  const keys = {};
  for (const w of top) keys[w.rt.key] = w.rt;
  for (const s of AI.slots) {
    if (s.free || keys[s.key]) continue;
    const nn = s.n;
    if (!nn) { s.free = 1; continue; }
    if (ai_dist(nn.x, nn.z, PL.x, PL.z) > 19) s.free = 1;
  }
  // плавно убираем
  for (let i = AI.slots.length - 1; i >= 0; i--) {
    const s = AI.slots[i];
    if (!s.free) continue;
    // убираем сразу, без сжатия: упрощённая модель в толпе того же размера
    if (s.n) { s.n.h = null; if (s.n.person) s.n.person.h = null; }
    ai_freeSlot(s);
    AI.slots.splice(i, 1);
  }
  // добавляем новых (не больше одного за кадр — чтобы не было рывков)
  let budget = 1;
  let live = 0;
  for (const s of AI.slots) if (!s.free) live++;
  for (const w of top) {
    if (budget <= 0 || live >= 16) break;
    let has = false;
    for (const s of AI.slots) if (!s.free && s.key === w.rt.key) { has = true; break; }
    if (has) continue;
    const s = ai_makeSlot(w.rt);
    if (!s) continue;
    AI.slots.push(s);
    live++;
    budget--;
  }
  // плавно проявляем и двигаем
  for (const s of AI.slots) {
    if (s.free) continue;
    if (s.fade < 1) { s.fade = Math.min(1, s.fade + dt * 3.5); s.h.g.scale.setScalar(Math.max(0.001, s.fade)); }
    const n = s.n;
    if (!n) continue;
    const y = groundAt(n.x, n.z);
    s.h.g.position.set(n.x, y, n.z);
    s.h.g.rotation.y = n.ry;
    s.h.spd = n.sp || (n.person ? n.person.walk * n.person.speed : 0);
    s.h.sit = !!(n.person && n.person.sit);
    // погода: зонт, шапка, мокрое одеяло, дрожь от холода
    const pp = n.person;
    if (pp) {
      const wantUmb = !!(pp.umb && AI.wx.rain > 0.4);
      if (wantUmb && !s.umb) { s.umb = ai_makeUmbMesh(pp); s.h.g.add(s.umb); }
      if (s.umb) s.umb.visible = wantUmb;
      const wantHat = !!(pp.hat && AI.wx.snow > 0.4);
      if (wantHat && !s.hat) { s.hat = ai_makeHatMesh(pp); s.h.g.add(s.hat); }
      if (s.hat) s.hat.visible = wantHat;
      if (s.h.aiMat) s.h.aiMat.color.setScalar(0.8 + 0.2 * (1 - (pp.wet || 0)));
      s.h.g.rotation.z = (AI.wx.snow > 0.4 && !pp.hat) ? Math.sin(U.time.value * 9 + pp.ph) * 0.016 : 0;
    } else {
      if (s.umb) s.umb.visible = false;
      if (s.hat) s.hat.visible = false;
      s.h.g.rotation.z = 0;
    }
    // смотрит на игрока
    const d = ai_dist(n.x, n.z, PL.x, PL.z);
    if (d < 9) {
      const a = Math.atan2(PL.x - n.x, PL.z - n.z);
      s.h.lookYaw = clamp(angDiff(n.ry, a), -1.05, 1.05);
    } else s.h.lookYaw = damp(s.h.lookYaw, 0, 4, dt);
    poseHumanoid(s.h, dt);
  }
}

// ---------- инстансный рендер толпы ----------
function ai_updateInstances() {
  const I = AI.inst; if (!I) return;
  const px = PL.x, pz = PL.z;
  let n = 0, un = 0;
  const cap = AI.cap, D = I.dummy;
  const raining = AI.wx.rain > 0.4, snowing = AI.wx.snowing;
  for (let i = 0; i < AI.act.length && n < cap; i++) {
    const p = AI.act[i];
    if (p.h) continue;
    if (p.state === 'home' || p.state === 'sleep') continue;
    if (p.fade <= 0.02) continue;
    if (ai_dist2(p.x, p.z, px, pz) > 12100) continue;
    const y = groundAt(p.x, p.z);
    const bob = Math.sin(p.ph * 2) * 0.05 * p.walk;
    const s = p.fade * p.sc;
    const shiver = snowing && !p.hat ? Math.sin(U.time.value * 9 + p.ph) * 0.025 : 0;
    D.position.set(p.x + shiver, y + 1.08 * s + bob, p.z);
    D.rotation.set(0, p.ry, 0);
    D.scale.set(0.30 * s, 0.47 * s, 0.25 * s);
    D.updateMatrix(); I.body.setMatrixAt(n, D.matrix);
    D.position.set(p.x + shiver, y + 1.60 * s + bob, p.z);
    D.scale.setScalar((p.hat ? 0.23 : 0.20) * s);
    D.updateMatrix(); I.head.setMatrixAt(n, D.matrix);
    D.position.set(p.x, y + 0.36 * s, p.z);
    D.scale.set(0.15 * s, 0.36 * s, 0.15 * s);
    D.updateMatrix(); I.legs.setMatrixAt(n, D.matrix);
    if (I.ids[n] !== p.id) {
      I.ids[n] = p.id;
      I.head.setColorAt(n, I.c2.copy(ai_col(p.cSkin)));
      I.legs.setColorAt(n, I.c3.copy(ai_col(p.cPant)));
    }
    // мокрые темнеют
    const dk = 0.8 + 0.2 * (1 - (p.wet || 0));
    I.c1.copy(ai_col(p.cTop)).multiplyScalar(dk);
    I.body.setColorAt(n, I.c1);
    // зонт
    if (p.umb && raining) {
      D.position.set(p.x, y + 1.68 * s, p.z);
      D.rotation.set(0, p.ry, 0);
      D.scale.setScalar(s);
      D.updateMatrix(); I.umb.setMatrixAt(un, D.matrix);
      if (I.umbIds[un] !== p.id) {
        I.umbIds[un] = p.id;
        I.c4.copy(ai_col(AI_UMB_COLORS[(p.umbCol || 0) % AI_UMB_COLORS.length]));
        I.umb.setColorAt(un, I.c4);
      }
      un++;
    }
    n++;
  }
  I.body.count = n; I.head.count = n; I.legs.count = n; I.umb.count = un;
  I.body.instanceMatrix.needsUpdate = true;
  I.head.instanceMatrix.needsUpdate = true;
  I.legs.instanceMatrix.needsUpdate = true;
  I.umb.instanceMatrix.needsUpdate = true;
  if (I.body.instanceColor) I.body.instanceColor.needsUpdate = true;
  if (I.head.instanceColor) I.head.instanceColor.needsUpdate = true;
  if (I.legs.instanceColor) I.legs.instanceColor.needsUpdate = true;
  if (I.umb.instanceColor) I.umb.instanceColor.needsUpdate = true;
  for (let i = n; i < I.ids.length; i++) if (I.ids[i]) { I.ids[i] = null; }
  for (let i = un; i < I.umbIds.length; i++) if (I.umbIds[i]) { I.umbIds[i] = null; }
}

// ---------- поведение жителей ----------
function ai_stepPerson(p, dt) {
  const dx = p.tx - p.x, dz = p.tz - p.z, d = Math.sqrt(dx * dx + dz * dz);
  if (d < 0.8) { p.walk = damp(p.walk, 0, 6, dt); p.sp = 0; p.arrT = (p.arrT || 0) + dt; return; }
  p.arrT = 0;
  const sp = p.speed * (p.state === 'work' ? 0.85 : 1);
  const ux = dx / d, uz = dz / d;
  let nx = p.x + ux * sp * dt, nz = p.z + uz * sp * dt;
  if (!ai_ok(nx, nz)) {
    const px2 = -uz, pz2 = ux;
    if (ai_ok(p.x + px2 * sp * dt, p.z + pz2 * sp * dt)) { nx = p.x + px2 * sp * dt; nz = p.z + pz2 * sp * dt; }
    else if (ai_ok(p.x - px2 * sp * dt, p.z - pz2 * sp * dt)) { nx = p.x - px2 * sp * dt; nz = p.z - pz2 * sp * dt; }
    else { ai_retarget(p); return; }
  }
  p.x = nx; p.z = nz;
  resolveStatic(p, 0.4);
  p.ry = dampAngle(p.ry, Math.atan2(dx, dz), 7, dt);
  p.walk = damp(p.walk, 1, 6, dt);
  p.sp = sp;
  p.ph += dt * (3.4 + p.walk * 2.2);
}
function ai_retarget(p) {
  const anchors = p.anchors || [];
  const hour = ai_hour();
  ai_targetFor(p, anchors, hour);
  const q = ai_spotNear(p.tx, p.tz, 4);
  if (q) { p.tx = q[0]; p.tz = q[1]; }
}
function ai_reactPlayer(p, dt) {
  const d = ai_dist(p.x, p.z, PL.x, PL.z);
  if (d > 7) { p.greetT = Math.max(0, p.greetT - dt); return; }
  p.ry = dampAngle(p.ry, Math.atan2(PL.x - p.x, PL.z - p.z), 6, dt);
  if (p.greetT > 0) { p.greetT -= dt; return; }
  if (AI.wx.rain > 0.4 && !ai_playerSheltered() && d < 3.8 && p.greetT <= 0) {
    p.greetT = 20 + rnd() * 16;
    if (p.h) ai_sayTo(p, AI_SHELTER_LINE[ri(0, AI_SHELTER_LINE.length - 1)]);
    return;
  }
  if (d < 2.6) {
    p.greetT = 22 + rnd() * 20;
    if (p.h) {
      const st = call('stinksFor', 'resident');
      if (st === true) {
        ai_sayTo(p, AI_STINK[ri(0, AI_STINK.length - 1)]);
        ai_stepAway(p);
      } else ai_sayTo(p, AI_GREET[ri(0, AI_GREET.length - 1)]);
    }
  }
}
function ai_stepAway(p) {
  const a = Math.atan2(p.x - PL.x, p.z - PL.z);
  p.tx = p.x + Math.sin(a) * 6; p.tz = p.z + Math.cos(a) * 6;
  p.arrT = 0;
}
function ai_sayTo(p, text) {
  const n = p.n || p;
  if (n.h) say(n, text, 2.6);
}

// ---------- толпа: расписание, движение, очередь кадров ----------
function ai_updateCrowd(dt) {
  const hour = ai_hour();
  const bucket = Math.floor(hour * 2);
  // пересборка списка активных
  AI.listT -= dt;
  if (AI.listT <= 0) {
    AI.listT = 0.4;
    const act = [];
    const px = PL.x, pz = PL.z;
    for (const p of AI.people) {
      const d2 = ai_dist2(p.x, p.z, px, pz);
      if (d2 < 21025) { act.push(p); p.d2 = d2; }
    }
    act.sort((a, b) => a.d2 - b.d2);
    AI.act = act;
  }
  // состояния
  for (const p of AI.act) {
    if (p.stateH !== bucket) {
      p.stateH = bucket;
      const st = ai_stateFor(hour);
      if (st !== p.state) { p.state = st; ai_retarget(p); }
    }
  }
  // погода: мокрота, зонты, бегство в укрытие
  const raining = AI.wx.rain > 0.4, storming = AI.wx.storming;
  for (const p of AI.act) {
    if (p.umb) p.wet = damp(p.wet, 0, 0.45, dt);
    else if (raining && p.state !== 'home' && p.state !== 'sleep') p.wet = damp(p.wet, 1, 0.3, dt);
    else p.wet = damp(p.wet, 0, 0.014, dt);
    if ((raining && !p.umb) || storming) {
      p.shT = (p.shT || 0) - dt;
      if (p.shT <= 0) {
        p.shT = 4 + rnd() * 3;
        const sh = ai_shelterPoint(p);
        if (sh) { p.tx = sh[0]; p.tz = sh[1]; }
      }
      p.sheltered = 1;
      p.speed = p.baseSpeed * (1 + p.wet * 0.45 + (storming ? 0.5 : 0));
    } else {
      if (p.sheltered !== 0) { p.sheltered = 0; p.shT = 0; ai_retarget(p); }
      p.speed = p.baseSpeed;
    }
  }
  // капли с мокрых
  if (raining) {
    AI.wx.splashT -= dt;
    if (AI.wx.splashT <= 0) {
      AI.wx.splashT = 0.1;
      for (let i = 0; i < AI.act.length; i++) {
        const p = AI.act[i];
        if (p.wet < 0.3 || p.umb) continue;
        if (ai_dist2(p.x, p.z, PL.x, PL.z) > 1000) continue;
        fxSplash(p.x, p.z, false);
        break;
      }
    }
  }
  // движение: ближние — каждый кадр, дальше — по очереди
  const n = AI.act.length;
  const near = Math.min(26, n);
  for (let i = 0; i < near; i++) ai_stepPerson(AI.act[i], dt);
  let done = 0;
  for (let i = near; i < n && done < 70; i++) {
    const idx = near + ((AI.round + i - near) % Math.max(1, n - near));
    if (idx < near || idx >= n) continue;
    ai_stepPerson(AI.act[idx], dt);
    done++;
  }
  AI.round++;
  // реакция на игрока
  for (let i = 0; i < Math.min(14, n); i++) ai_reactPlayer(AI.act[i], dt);
  // плавное появление/исчезновение
  for (let i = 0; i < n; i++) {
    const p = AI.act[i];
    const want = (p.state === 'home' || p.state === 'sleep') ? 0 : 1;
    p.fade = damp(p.fade, want, 16, dt);
  }
}

// ---------- публичный API ----------
function npcs() { return NPCS; }
function npcNear(x, z, r) {
  const out = [], r2 = r * r;
  for (const n of NPCS) if (!n.dead && ai_dist2(n.x, n.z, x, z) < r2) out.push(n);
  return out;
}
function npcNearest(x, z, r, filter) {
  let best = null, bd = r * r;
  for (const n of NPCS) {
    if (n.dead) continue;
    if (filter && !filter(n)) continue;
    const d = ai_dist2(n.x, n.z, x, z);
    if (d < bd) { bd = d; best = n; }
  }
  return best;
}
function npcFace(n, x, z) {
  const rt = ai_runtime(n); if (!rt) return;
  rt.ry = Math.atan2(x - rt.x, z - rt.z);
  if (rt.h) rt.h.lookYaw = 0;
}
function npcMoveTo(n, x, z) {
  const rt = ai_runtime(n); if (!rt) return;
  rt.tx = x; rt.tz = z; rt.mode = 'walk'; rt.walkT = 12;
}
function npcSay(n, text, dur) {
  const rt = ai_runtime(n); if (!rt) return;
  if (rt.h) say(rt, text, dur || 2.6);
}
function spawnNPC(def, x, z) {
  const rt = ai_makePers(def);
  rt.x = x !== undefined ? x : def.x; rt.z = z !== undefined ? z : def.z;
  rt.tx = rt.x; rt.tz = rt.z;
  AI.pers.push(rt);
  return rt;
}
function despawnNPC(n) {
  const rt = ai_runtime(n); if (!rt) return;
  if (rt.h) { scene.remove(rt.h.g); rt.h = null; }
  if (rt.def) rt.def.h = null;
  const i = AI.pers.indexOf(rt); if (i >= 0) AI.pers.splice(i, 1);
}
function meet(n) {
  const rt = ai_runtime(n); if (!rt) return;
  const p = rt.person;
  if (p) { if (p.met) return; p.met = true; }
  else if (rt.met) return; else rt.met = true;
  G.known = (G.known || 0) + 1;
  emit('meet', rt);
}

// ---------- погоня ----------
const AI_CHASE_NAME = { collector: 'Коллектор', bouncer: 'Вышибала', elite: 'Боец «Анти-Чёрт»', police: 'Полицейский' };
const AI_CHASE_SPEED = { collector: 5.0, bouncer: 5.3, elite: 6.1, police: 5.7 };
function ai_updateChase(dt) {
  const want = Math.max(0, Math.min(3, G.wanted || 0));
  // держим нужное число преследователей
  while (AI.chase.length > want) {
    const c = AI.chase.pop();
    if (c && c.h) { scene.remove(c.h.g); c.h = null; }
  }
  if (want > 0) {
    const kind = G.wantedBy || 'collector';
    AI.spawnT -= dt;
    if (AI.chase.length < want && AI.spawnT <= 0) {
      AI.spawnT = 1.4;
      const a = rnd() * TAU;
      let x = 0, z = 0, ok = false;
      for (let k = 0; k < 12; k++) {
        const aa = a + k * 0.5, d = 16 + rnd() * 8;
        const nx = PL.x + Math.cos(aa) * d, nz = PL.z + Math.sin(aa) * d;
        if (ai_ok(nx, nz)) { x = nx; z = nz; ok = true; break; }
      }
      if (!ok) { x = PL.x + 22; z = PL.z + 4; }
      const def = { id: 'chase:' + kind + ':' + AI.chase.length, role: kind, type: kind, name: AI_CHASE_NAME[kind] || 'Погоня', x: x, z: z, r: 4 };
      const rt = ai_makePers(def);
      rt.key = 'c:' + kind + ':' + AI.chase.length + ':' + Math.floor(G.time * 4);
      rt.hunt = 1;
      AI.chase.push(rt);
    }
  }
  // движение и поимка
  let seen = false;
  for (const c of AI.chase) {
    if (!c) continue;
    if (want > 0 && !PL.hidden && !PL.swim) c.hunt = 1;
    const d = ai_dist(c.x, c.z, PL.x, PL.z);
    if (d < 34) seen = true;
    if (c.hunt && !PL.hidden && !PL.swim) {
      const sp = AI_CHASE_SPEED[c.role] || 5.2;
      const ux = (PL.x - c.x) / (d || 1), uz = (PL.z - c.z) / (d || 1);
      let nx = c.x + ux * sp * dt, nz = c.z + uz * sp * dt;
      if (!ai_ok(nx, nz)) { nx = c.x + -uz * sp * dt; nz = c.z + ux * sp * dt; }
      c.x = nx; c.z = nz;
      c.ry = dampAngle(c.ry, Math.atan2(PL.x - c.x, PL.z - c.z), 8, dt);
      c.sp = sp; c.walk = 1; c.ph += dt * 9;
      if (d < 1.7) {
        c.hunt = 0;
        G.stats.arrests = (G.stats.arrests || 0) + 1;
        G.wanted = 0;
        emit('arrest', c);
        notify('Тебя схватили', 'Ну вот, договорились...', 'bad');
        Snd.caught();
      }
    } else {
      // потеряли: обыскиваемся
      c.hunt = 0;
      c.sp = 1.2; c.walk = 0.6; c.ph += dt * 3;
      if (rnd() < dt * 0.4) {
        const a = rnd() * TAU, dd = 3 + rnd() * 5;
        c.tx = PL.x + Math.cos(a) * dd; c.tz = PL.z + Math.sin(a) * dd;
      }
      const dx = c.tx - c.x, dz = c.tz - c.z, dl = Math.hypot(dx, dz);
      if (dl > 0.6) { c.x += dx / dl * 1.2 * dt; c.z += dz / dl * 1.2 * dt; }
      c.ry = dampAngle(c.ry, Math.atan2(PL.x - c.x, PL.z - c.z), 4, dt);
    }
    if (c.h) {
      const y = groundAt(c.x, c.z);
      c.h.g.position.set(c.x, y, c.z);
      c.h.g.rotation.y = c.ry;
      c.h.spd = c.sp; c.h.lookYaw = 0;
      poseHumanoid(c.h, dt);
    }
  }
  // отрыв от погони
  if (want > 0) {
    if (!seen || PL.hidden) AI.lost += dt; else AI.lost = Math.max(0, AI.lost - dt * 1.5);
    if (PL.swim) AI.lost += dt * 2;
    if (AI.lost > 4) {
      G.wanted = 0;
      AI.lost = 0;
      G.stats.escapes = (G.stats.escapes || 0) + 1;
      notify('Вы оторвались', 'Никого. Только ветер в ушах.', 'good');
      emit('escape');
    }
  } else AI.lost = 0;
}

// ---------- физика NPC: толчки, падения ----------
function ai_knockNPC(n, vx, vy, vz, stun) {
  const rt = ai_runtime(n); if (!rt) return;
  rt.vx = vx; rt.vy = vy; rt.vz = vz;
  rt.stunT = stun || 1.2;
  rt.down = 1.6;
  rt.mode = 'down';
  if (rt.h) { rt.h.stunT = (stun || 1.2) * 0.6; rt.h.slipT = 1.6; }
}
function ai_stepPhysics(rt, dt) {
  if (!rt.stunT && rt.stunT !== 0) return;
  if (rt.stunT <= 0) {
    if (rt.down > 0) { rt.down -= dt; if (rt.h) rt.h.slipT = Math.max(0, rt.down); }
    return;
  }
  rt.stunT -= dt;
  rt.vy -= 22 * dt;
  rt.x += rt.vx * dt; rt.y += rt.vy * dt; rt.z += rt.vz * dt;
  rt.vx *= (1 - 3 * dt); rt.vz *= (1 - 3 * dt);
  const g = groundAt(rt.x, rt.z);
  if (rt.y <= g) { rt.y = g; rt.vy = 0; rt.vx *= 0.4; rt.vz *= 0.4; }
  if (rt.h) {
    rt.h.g.position.set(rt.x, rt.y, rt.z);
    rt.h.g.rotation.y = rt.ry;
    poseHumanoid(rt.h, dt);
  }
}
function ai_collidePlayer(dt) {
  const r = 0.78;
  const list = AI.act;
  for (let i = 0; i < list.length && i < 30; i++) {
    const p = list[i];
    if (p.state === 'home' || p.state === 'sleep') continue;
    const dx = p.x - PL.x, dz = p.z - PL.z, d = Math.hypot(dx, dz);
    if (d > r || d < 0.001) continue;
    const push = (r - d);
    p.x += dx / d * push; p.z += dz / d * push;
    resolveStatic(p, 0.4);
    p.sp = 0;
    if (d < r - 0.05 && p.greetT <= 0) p.greetT = 3;
  }
}

// ---------- диалоги ----------
function ai_closeOpts(extra) {
  const o = [{ t: 'Пока', fn: () => dialog(null) }];
  if (extra) return extra.concat(o);
  return o;
}
function ai_loanFlow(rt, kind) {
  const off = call('loanOffer', kind, 'self');
  if (!off || !off.ok) {
    dialog({ name: rt.name, text: ai_noLoanLine(rt), opts: ai_closeOpts() });
    return;
  }
  const term = off.term || 1;
  dialog({
    name: rt.name,
    text: 'Держи ' + fmt(off.amount) + '. Под ' + Math.round((off.rate || 0) * 100) + '% в день, вернёшь через ' + term + ' ' + (term === 1 ? 'день' : 'дня') + '.',
    opts: [
      { t: 'Беру ' + fmt(off.amount), fn: () => { const l = call('takeLoan', kind, off.amount, 'self'); if (l) { toast('Деньги получил. Счётчик пошёл.', 'gold'); dialog(null); } else { toast('Не вышло. Попробуй позже.', 'bad'); dialog(null); } } },
      { t: 'Не, я передумал', fn: () => dialog(null) },
    ],
  });
}
function ai_noLoanLine(rt) {
  if (rt.type === 'babka') return 'Денег нет, милок. Сама в долг у соседки брала, так ещё не отдала.';
  if (rt.type === 'gopnik') return 'Денег нет. А ты по совести дай, потом и сам сможешь.';
  if (rt.type === 'biz') return 'Я в кредиты не лезу. Если совсем плохо — в МФО, там быстро.';
  return 'Нет денег. Сам в долг пошёл бы, но боюсь, не отдам.';
}
function ai_repayFlow(rt) {
  const loans = (G.loans || []).filter(l => !l.done && (!l.kind || l.kind === 'people'));
  if (!loans.length) {
    dialog({ name: rt.name, text: 'Тебе бы получше долги отдавать, а не кредиты брать.', opts: ai_closeOpts() });
    return;
  }
  const l = loans[0];
  dialog({
    name: rt.name,
    text: 'Конечно, отдавай. У тебя ' + fmt(l.amount || 0) + ' долга.',
    opts: [
      { t: 'Отдать ' + fmt(l.amount || 0), fn: () => { const r = call('repayLoan', l.id, l.amount); if (r === false) toast('Не вышло. Денег не хватает.', 'bad'); else toast('Долг гашен.', 'good'); dialog(null); } },
      { t: 'Потом', fn: () => dialog(null) },
    ],
  });
}
function ai_dlgResident(rt) {
  const p = rt.person;
  dialog({
    name: rt.name, npc: rt, ai: { intent: 'talk', player: '' },
    text: rt.name + ' кивает тебе. ' + (p ? p.job.charAt(0).toUpperCase() + p.job.slice(1) + ' он сегодня.' : ''),
    opts: [
      { t: 'Поболтать', fn: () => dialog({ name: rt.name, npc: rt, text: AI_TALK[ri(0, AI_TALK.length - 1)], opts: [{ t: 'И ещё', fn: () => ai_dlgResident(rt) }, { t: 'Пока', fn: () => dialog(null) }] }) },
      { t: 'Спросить дорогу', fn: () => dialog({ name: rt.name, npc: rt, text: AI_ROAD[ri(0, AI_ROAD.length - 1)], opts: [{ t: 'Спасибо', fn: () => dialog(null) }] }) },
      { t: 'Узнать слух', fn: () => dialog({ name: rt.name, npc: rt, text: AI_RUMOR[ri(0, AI_RUMOR.length - 1)], opts: [{ t: 'Вот это да', fn: () => dialog(null) }] }) },
      { t: 'Попросить в долг', fn: () => ai_loanFlow(rt, ai_lenderKind(rt)) },
      { t: 'Пока', fn: () => dialog(null) },
    ],
  });
}
function ai_lenderKind(rt) {
  const t = rt.type;
  if (t === 'biz' || t === 'mayor') return 'rich';
  if (t === 'gopnik' || t === 'mfo') return 'mfo';
  return 'naive';
}
function ai_dlgLender(rt) {
  const kind = ai_lenderKind(rt);
  dialog({
    name: rt.name, npc: rt,
    text: rt.name + ' смотрит на тебя с профессиональным интересом. «Чё тебе надо?»',
    opts: [
      { t: 'Деньги нужны', fn: () => ai_loanFlow(rt, kind) },
      { t: 'Отдать долг', fn: () => ai_repayFlow(rt) },
      { t: 'Просто поговорить', fn: () => dialog({ name: rt.name, npc: rt, text: AI_TALK[ri(0, AI_TALK.length - 1)], opts: [{ t: 'Пока', fn: () => dialog(null) }] }) },
      { t: 'Пока', fn: () => dialog(null) },
    ],
  });
}
function ai_dlgBank(rt) {
  dialog({
    name: rt.name, npc: rt,
    text: '«Здравствуйте. Кредит — от двадцати тысяч. Ставка небольшая, но бумажку подпишите.»',
    opts: [
      { t: 'Взять кредит', fn: () => ai_loanFlow(rt, 'bank') },
      { t: 'Погасить долг', fn: () => ai_repayFlow(rt) },
      { t: 'Спросить про кредитную историю', fn: () => dialog({ name: rt.name, npc: rt, text: 'История, говорит, у тебя лучше, чем у половины острова. Я в это не верю, но деньги выдам.', opts: [{ t: 'Понятно', fn: () => dialog(null) }] }) },
      { t: 'Пока', fn: () => dialog(null) },
    ],
  });
}
function ai_dlgMfo(rt) {
  dialog({
    name: rt.name, npc: rt,
    text: '«Деньги есть? Нет? Тогда зачем пришёл. Деньги есть — 10 минут, без вопросов.»',
    opts: [
      { t: 'Быстрые деньги', fn: () => ai_loanFlow(rt, 'mfo') },
      { t: 'Отдать долг', fn: () => ai_repayFlow(rt) },
      { t: 'Пока', fn: () => dialog(null) },
    ],
  });
}
function ai_dlgShop(rt, label) {
  const opened = call('openShop', rt.shop || rt.role, rt);
  if (opened) return;
  dialog({
    name: rt.name, npc: rt,
    text: label + ' Всё есть, но денег у тебя, похоже, нет.',
    opts: ai_closeOpts(),
  });
}
function ai_dlgFerry(rt) {
  const opts = [];
  for (const id of ISLAND_ORDER) {
    if (id === G.island) continue;
    opts.push({ t: 'Плыть: ' + ISLANDS[id].name, fn: () => { const ok = call('ferryTo', id); if (!ok) travel(id); dialog(null); } });
  }
  opts.push({ t: 'Пока', fn: () => dialog(null) });
  dialog({ name: rt.name, npc: rt, text: '«Куда тебе? Только ветер не зря.»', opts: opts });
}
function ai_dlgGeneric(rt) {
  const lines = {
    buyer: '«Цветы? Конечно приноси. Только свежие. Или как обычно — с рынка?»',
    vendor: '«Заходи, всё есть. Если нет — значит, уже разобрали.»',
    hotel: '«Номер есть, но ночью дверь открыта до двух. Дальше — стук в стенку.»',
    disguise: '«Усы, очки, борода — всё есть. Лицо менять не берусь, это не ко мне.»',
    mfc: '«Встать на учёт? Заполните, что угодно. У нас и так всех записали.»',
    captain: '«Паром ходит по расписанию. Расписания, впрочем, нет.»',
    fishman: '«Рыба свежая, цены — как в прошлом году. В общем, дорого.»',
    shuler: '«Хочешь в ящик? Конечно хочешь. Все хотят. Ну, давай, только мелочь.»',
    banya: '«Мыться? Вода горячая, полотенце приноси своё. И не столько в парной.»',
    witch: '«Пришёл за зельем или за судьбой? Зелье дороже, судьба — вообще недоступно.»',
    lawyer: '«Долги? У нас можно списать банковские. Долги «пацанам» — извини, нет.»',
    clerk: '«Спрашивайте, но по существу. У меня очередь.»',
    barman: '«Налить? Вон туда. Только сначала деньги.»',
    bouncer: '«Тебя не пущу. И не проси. Ну, если совсем по-хорошему — могу.»',
  };
  const extra = [];
  if (rt.role === 'captain') extra.push({ t: 'Куда плывём?', fn: () => ai_dlgFerry(rt) });
  if (rt.role === 'buyer' || rt.role === 'vendor' || rt.role === 'clerk') extra.push({ t: 'Что у вас есть?', fn: () => ai_dlgShop(rt, lines[rt.role]) });
  if (rt.role === 'banya') extra.push({ t: 'Помыться', fn: () => { const ok = call('wash', 'banya'); if (!ok) toast('Банщица кивает: «Приходи, когда будет настроение.»', 'info'); dialog(null); } });
  if (rt.role === 'shuler') extra.push({ t: 'Сыграть', fn: () => { const ok = call('playSlots', 100); if (!ok) toast('Автоматы молчат. Похоже, их тут нет.', 'info'); dialog(null); } });
  if (rt.role === 'hotel') extra.push({ t: 'Переночевать', fn: () => { const ok = call('restNight', rt); if (!ok) toast('Сколько? Платишь вперёд, ночуешь.', 'info'); dialog(null); } });
  dialog({ name: rt.name, npc: rt, text: lines[rt.role] || '«Ну?»', opts: ai_closeOpts(extra) });
}
function ai_dlgBoss(rt) {
  const job = rt.job || 'office';
  const ok = call('jobOffer', rt);
  if (ok) return;
  dialog({
    name: rt.name, npc: rt,
    text: '«Работа есть: ' + (JOB_NAME[job] || job) + '. Плата — так себе, но и работа не тяжёлая.»',
    opts: ai_closeOpts([{ t: 'Взять работу', fn: () => { const r = call('startJob', job); if (!r) toast('Пока не выходит. Спроси позже.', 'bad'); dialog(null); } }]),
  });
}
function ai_dlgKent(rt) {
  const id = rt.kent;
  if (id && call('kentTalk', id)) return;
  dialog({ name: rt.name, npc: rt, text: '«Братан! Ну ты куда пропал?»', opts: ai_closeOpts() });
}
function ai_dlgMother(rt) {
  const ok = call('momTalk', rt);
  if (ok) return;
  dialog({ name: rt.name, npc: rt, text: '«СынОК, ты поел? Опять голодный? Ну конечно.»', opts: ai_closeOpts() });
}
function talkTo(n) {
  if (!n) return;
  const rt = ai_runtime(n);
  if (!rt) return;
  meet(rt);
  if (call('stinksFor', rt.role) === true) {
    dialog({ name: rt.name, npc: rt, text: AI_STINK[ri(0, AI_STINK.length - 1)], opts: [{ t: 'Извини, пойду умоюсь', fn: () => dialog(null) }] });
    return;
  }
  const role = rt.role;
  if (role === 'mother') return ai_dlgMother(rt);
  if (role === 'kent') return ai_dlgKent(rt);
  if (role === 'resident') return ai_dlgResident(rt);
  if (role === 'lender') return ai_dlgLender(rt);
  if (role === 'bank') return ai_dlgBank(rt);
  if (role === 'mfo') return ai_dlgMfo(rt);
  if (role === 'boss') return ai_dlgBoss(rt);
  if (role === 'captain') return ai_dlgFerry(rt);
  if (role === 'buyer' || role === 'vendor' || role === 'clerk') {
    const label = role === 'buyer' ? '«Цветы принимаю. Сейчас посмотрю...»' : role === 'vendor' ? '«Заходи, торговаться можно, но недолго.»' : '«Что желаете?»';
    const opened = call('openShop', rt.shop || role, rt);
    if (opened) return;
    return dialog({ name: rt.name, npc: rt, text: label, opts: ai_closeOpts() });
  }
  return ai_dlgGeneric(rt);
}

// ---------- стук в дверь ----------
function ai_houseResidents(house) {
  const out = [];
  if (!house) return out;
  const rs = house.residents || [];
  for (const r of rs) {
    if (r && r.person) out.push(r.person);
    else if (typeof r === 'number' || typeof r === 'string') { const p = ai_findPerson(r); if (p) out.push(p); }
    else if (r && r.id) { const p = ai_findPerson(r.id); if (p) out.push(p); else out.push(r); }
  }
  return out;
}
function ai_findPerson(id) {
  for (const p of AI.people) if (p.id === id) return p;
  return null;
}
function knock(house) {
  if (!house) return { state: 'nobody', person: null, npc: null };
  const hour = ai_hour();
  const res = ai_houseResidents(house);
  const awake = [];
  for (const p of res) if (p.state !== 'sleep' && p.state !== 'home') awake.push(p);
  if (hour >= 22.5 || hour < 6) {
    dialog({ name: 'Дверь', text: 'За дверью кто-то сопит во сне. Стучать ещё раз — невежливо.', opts: [{ t: 'Тихо уйти', fn: () => dialog(null) }] });
    return { state: 'sleep', person: res[0] || null, npc: res[0] ? res[0].n : null };
  }
  if (!awake.length) {
    dialog({ name: 'Дверь', text: 'Никого. Только ветер в щели и часы в глубине квартиры.', opts: [{ t: 'Уйти', fn: () => dialog(null) }] });
    return { state: 'nobody', person: null, npc: null };
  }
  const p = awake[0];
  const rt = p.n;
  const who = rt ? rt.name : 'Жилец';
  dialog({
    name: who, npc: rt,
    text: 'Дверь открывается на цепочку. «Слушаю, только быстро — я в халате.»',
    opts: [
      { t: 'Попросить в долг', fn: () => ai_loanFlow(rt, ai_lenderKind(rt)) },
      { t: 'Переночевать', fn: () => { const ok = call('restNight', rt); if (!ok) toast('«Ну... ладно. Только не разбуди бабушку.»', 'info'); dialog(null); } },
      { t: 'Попить воды', fn: () => { const ok = call('drink', 1); if (!ok) toast('«Вот. Только воду я кипячу для серьёзных людей.»', 'info'); dialog(null); } },
      { t: 'Помыться', fn: () => { const ok = call('wash', 'home'); if (!ok) toast('«Душ есть, но кран течёт. Извини.»', 'info'); dialog(null); } },
      { t: 'Извини, не打扰', fn: () => dialog(null) },
    ],
  });
  return { state: 'open', person: p, npc: rt };
}

// ---------- реакции NPC на события ----------
function ai_class(rt) {
  const role = rt.role, type = rt.type;
  if (role === 'mother') return 'mother';
  if (role === 'kent') return 'kent';
  if (role === 'collector' || role === 'bouncer' || role === 'police' || type === 'collector' || type === 'bouncer' || type === 'elite') return 'collector';
  if (role === 'banker' || role === 'bank' || role === 'biz' || role === 'mayor' || role === 'lawyer' || type === 'biz' || type === 'mayor' || type === 'banker' || type === 'master') return 'respect';
  if (type === 'gopnik') return 'gopnik';
  return 'common';
}
const AI_REACT = {
  respect: {
    hit: 'Оскорбление! Это... это перебор.',
    kick: 'Недопустимо! Я вызову полицию!',
    push: 'Вы в курсе, кто я?',
    splash: 'Вы мокрый! Идёте вон отсюда!',
    smell: 'Иди мойся. Сначала — мойся.',
    noise: 'Что за шум в моем кабинете?!',
    see: 'Кого я вижу? А, это ты.',
    gift: 'Хм. Принято. Запишу на свой счёт.',
    scare: 'Охрана! Сюда!',
  },
  common: {
    hit: 'Ой! Ты чего творишь?!',
    kick: 'За что?! За что?!',
    push: 'Ну ты и наглец!',
    splash: 'Брызги! Ну ты и подлец!',
    smell: 'Фу, от тебя воняет! Иди мойся!',
    noise: 'Что за шум?',
    see: 'О, привет.',
    gift: 'Ой, спасибо тебе!',
    scare: 'Мамочки!',
  },
  gopnik: {
    hit: 'Ты чё, дерзкий?! Сейчас покажу, где тебя ждёт двор!',
    kick: 'Э! Ты меня уважаешь вообще?!',
    push: 'Слышь, ты меня уважаешь?',
    splash: 'Ну ты и свинья, брызги даже.',
    smell: 'Фу, от тебя воняет, иди мойся!',
    noise: 'Э! Это кто шумит?!',
    see: 'О, здорово.',
    gift: 'Ну, нормально. Моё уважение.',
    scare: 'Караул! Стройся!',
  },
  collector: {
    hit: 'Это тебе дорого обойдётся. Очень дорого.',
    kick: 'Сука... ой. Ладно, руки за тебя.',
    push: 'Стоять. Не двигаться.',
    splash: 'Мокрый хмырь. Деньги и живой.',
    smell: 'Вонючий. Деньги, и свалил.',
    noise: 'Эй! Кто шумит?!',
    see: 'А, это ты. Ну-ну.',
    gift: 'Деньги? Откуда у тебя деньги?!',
    scare: 'Он в шоке! Хватаем!',
  },
  kent: {
    hit: 'Братан, ты чего?! Ты же свой!',
    kick: 'Братан, ну ты чего, по рукам?!',
    push: 'Братан, спокойно!',
    splash: 'Братан, ты мокрый весь...',
    smell: 'Братан, от тебя воняет... но я потерплю.',
    noise: 'Братан, кто там шумит?',
    see: 'О, братан!',
    gift: 'О, братан, спасибо!',
    scare: 'Чё?! Братан, ты чё?!',
  },
  mother: {
    hit: 'СЫНОК!!! ЧТО ТЫ ТВОРИШЬ?!',
    kick: 'СЫНОК, НИКАКИХ ОТМЕСТОК!',
    push: 'СынОК, отпусти!',
    splash: 'СынОк, мокрый весь, как кот!',
    smell: 'ФУ! Когда ты мылся?! Иди мойся! Сейчас же!',
    noise: 'Что за шум?! Кто там?!',
    see: 'Сынок? Это ты?',
    gift: 'Мой хороший! Какой ты у меня!',
    scare: 'Мама! Мам! Помогите!',
  },
};
function ai_itemLine(kind, cls) {
  if (kind === 'socks') {
    if (cls === 'gopnik') return 'Фу, носки! Ты что, с помойки пришёл?';
    if (cls === 'respect') return '...Это что такое?! Уберите это немедленно!';
    return 'Фу-фу! Носки?! Уходи, милый!';
  }
  if (kind === 'smoke') return 'Кашель! Не дышу! Что за дым?!';
  if (kind === 'cracker') return 'УХ! Что за хлопок?! У меня уши звенит!';
  if (kind === 'pie') return 'Лицо в повидле?! Ты что за человек?!';
  if (kind === 'spray') return 'Глаза! Не вижу! Что это?!';
  if (kind === 'decoy') return 'Деньги?! Это же деньги! Подожди-ка!';
  if (kind === 'swatter') return 'Ай! Меня мухобойкой?!';
  if (kind === 'banana' || kind === 'soap') return 'Ой, скользко!';
  if (kind === 'pad') return 'Ух! Меня подбросило!';
  return null;
}
function npcReact(n, ev, a, b) {
  if (!n) return;
  const rt = ai_runtime(n);
  if (!rt) return;
  const cls = ai_class(rt);
  const table = AI_REACT[cls] || AI_REACT.common;
  const kind = (ev === 'hit' || ev === 'kick' || ev === 'push') ? b : null;
  let text = table[ev] || table.see;
  if (kind) { const it = ai_itemLine(kind, cls); if (it) text = it; }
  if (ev === 'smell' || ev === 'stink') text = AI_STINK[ri(0, AI_STINK.length - 1)];
  // --- эффекты ---
  const h = rt.h;
  const spd = typeof a === 'number' ? a : 6;
  if (ev === 'hit' || ev === 'kick' || ev === 'push') {
    const dir = Math.atan2(rt.x - PL.x, rt.z - PL.z);
    const power = ev === 'kick' ? 5 : clamp(spd * 0.7, 3, 11);
    ai_knockNPC(rt, Math.sin(dir) * power, ev === 'kick' ? 3.4 : 2.2, Math.cos(dir) * power, 1.1 + Math.min(1.4, spd * 0.12));
    if (kind === 'spray' && h) { h.blindT = 4; h.stunT = 2; }
    if (kind === 'cracker' && h) { h.blindT = 3; h.stunT = 2.4; }
    if (kind === 'pie' && h) { h.blindT = 4.5; }
    if (kind === 'smoke' && h) { h.blindT = 2.5; h.stunT = 1.4; }
    if (kind === 'decoy' && cls === 'collector') { rt.mode = 'decoy'; rt.tx = PL.x + rr(-2, 2); rt.tz = PL.z + rr(-2, 2); }
    if (cls === 'collector' || cls === 'respect' || cls === 'gopnik') {
      G.wanted = Math.min(3, (G.wanted || 0) + 1);
      if (!G.wantedBy) G.wantedBy = cls === 'collector' ? 'collector' : 'police';
      emit('wanted', G.wanted);
    }
    Snd.hit();
  }
  if (ev === 'splash') { if (h) { h.stunT = 1.2; } rt.mode = 'wet'; }
  if (ev === 'noise') { rt.ry = dampAngle(rt.ry, Math.atan2(PL.x - rt.x, PL.z - rt.z), 5, 0.2); }
  if (ev === 'see') { if (typeof a === 'number' && typeof b === 'number') npcFace(rt, a, b); }
  if (ev === 'gift') {
    rt.rel = clamp((rt.rel || 0) + 8, -100, 100);
    if (rt.person) rt.person.rel = rt.rel;
    if (cls !== 'respect') G.known = (G.known || 0) + 1;
  }
  if (ev === 'scare') { if (h) { h.stunT = 1.5; } rt.mode = 'flee'; rt.fleeT = 5; }
  if (ev === 'stun') { if (h) h.stunT = Math.max(h.stunT, a || 2); }
  if (ev === 'slip') { if (h) h.slipT = Math.max(h.slipT, a || 2); }
  if (ev === 'blind') { if (h) h.blindT = Math.max(h.blindT, a || 3); }
  if (ev === 'smell' || ev === 'stink') {
    rt.rel = clamp((rt.rel || 0) - 5, -100, 100);
    if (rt.person) { rt.person.tx = rt.x + rr(-6, 6); rt.person.tz = rt.z + rr(-6, 6); }
  }
  if (ev === 'threat' || ev === 'crime') { G.wanted = Math.min(3, (G.wanted || 0) + 1); emit('wanted', G.wanted); }
  if (ev === 'paid') { rt.rel = clamp((rt.rel || 0) + 4, -100, 100); }
  if (ev === 'talk') { if (h) h.talk = 1.6; }
  // --- реплика ---
  if (text) ai_sayTo(rt.person || rt, text);
  if (cls === 'common' && (ev === 'hit' || ev === 'scare') && rt.person) {
    rt.person.tx = rt.person.x + (rt.person.x - PL.x) * 1.6;
    rt.person.tz = rt.person.z + (rt.person.z - PL.z) * 1.6;
  }
}

// ---------- главный цикл модуля ----------
function updateAI(dt) {
  if (!W) return;
  const hour = ai_hour();
  // постоянные NPC
  for (const rt of AI.pers) {
    if (rt.hunt) continue;
    rt.t += dt;
    const d = ai_dist(rt.x, rt.z, PL.x, PL.z);
    if (rt.stunT !== undefined && rt.stunT > 0) { ai_stepPhysics(rt, dt); continue; }
    if (rt.mode === 'decoy') {
      const dx = rt.tx - rt.x, dz = rt.tz - rt.z, dl = Math.hypot(dx, dz);
      if (dl > 0.5) { rt.x += dx / dl * 3.2 * dt; rt.z += dz / dl * 3.2 * dt; rt.sp = 3.2; }
      else { rt.mode = ''; rt.hunt = 0; }
      rt.ry = dampAngle(rt.ry, Math.atan2(dx, dz), 8, dt);
    } else if (rt.t > 3 && d < 40) {
      rt.t = 0;
      const a = rnd() * TAU, dd = rnd() * (rt.r || 8);
      const nx = rt.def.x + Math.cos(a) * dd, nz = rt.def.z + Math.sin(a) * dd;
      if (ai_ok(nx, nz)) { rt.tx = nx; rt.tz = nz; }
    }
    const dx = rt.tx - rt.x, dz = rt.tz - rt.z, dl = Math.hypot(dx, dz);
    if (dl > 0.6) {
      const sp = 0.85;
      let nx = rt.x + dx / dl * sp * dt, nz = rt.z + dz / dl * sp * dt;
      if (!ai_ok(nx, nz)) { rt.tx = rt.x; rt.tz = rt.z; nx = rt.x; nz = rt.z; }
      rt.x = nx; rt.z = nz;
      rt.ry = dampAngle(rt.ry, Math.atan2(dx, dz), 6, dt);
      rt.sp = sp; rt.walk = 1; rt.ph += dt * 3.2;
    } else { rt.sp = 0; rt.walk = damp(rt.walk || 0, 0, 5, dt); }
    // смотрит на игрока
    if (d < 7) rt.ry = dampAngle(rt.ry, Math.atan2(PL.x - rt.x, PL.z - rt.z), 4, dt);
  }
  // обновление слоёв рендера
  AI.slotT -= dt;
  if (AI.slotT <= 0) { AI.slotT = 0.2; ai_updateSlots(dt); }
  else {
    for (const s of AI.slots) {
      if (s.free || !s.n) continue;
      const n = s.n, y = groundAt(n.x, n.z);
      s.h.g.position.set(n.x, y, n.z);
      s.h.g.rotation.y = n.ry;
      s.h.spd = n.sp || 0;
      s.h.sit = !!(n.person && n.person.sit);
      poseHumanoid(s.h, dt);
    }
  }
  // погоня
  ai_updateChase(dt);
  // список NPC для findTarget
  AI.nearT -= dt;
  if (AI.nearT <= 0) {
    AI.nearT = 0.16;
    NPCS.length = 0;
    for (const rt of AI.pers) { rt.x; NPCS.push(rt); }
    for (const rt of AI.chase) NPCS.push(rt);
    for (const p of AI.act) {
      if (p.state === 'home' || p.state === 'sleep') continue;
      if (ai_dist2(p.x, p.z, PL.x, PL.z) > 400) continue;
      p.n.x = p.x; p.n.z = p.z; p.n.ry = p.ry; p.n.h = p.h; p.n.sp = p.sp;
      NPCS.push(p.n);
    }
  } else {
    for (const p of AI.act) { if (p.n) { p.n.x = p.x; p.n.z = p.z; p.n.ry = p.ry; p.n.h = p.h; p.n.sp = p.sp; } }
  }
  ai_collidePlayer(dt);
  // E на точке «убежище» — забираем клавишу себе, если досуг модуль её не поймал
  try {
    if (INPUT.hits && INPUT.hits.indexOf('KeyE') >= 0 && target && target.kind === 'spot' && target.o && target.o.kind === 'hideout') {
      INPUT.hits.splice(INPUT.hits.indexOf('KeyE'), 1);
      hideoutUse(target.o);
    }
  } catch (e) {}
}
function updatePopulation(dt) {
  if (!W) return;
  ai_updateWeather(dt);
  ai_updateCrowd(dt);
  ai_updateHideouts(dt);
  AI.instT -= dt;
  if (AI.instT <= 0) { AI.instT = 0.07; ai_updateInstances(); }
}

// ---------- жизнь и смерть мира ----------
function ai_clearWorld() {
  for (const s of AI.slots) { if (s.h) scene.remove(s.h.g); }
  AI.slots.length = 0;
  for (const c of AI.chase) if (c.h) scene.remove(c.h.g);
  AI.chase.length = 0;
  for (const p of AI.pers) if (p.h) scene.remove(p.h.g);
  AI.pers.length = 0;
  ai_clearInst();
  for (const g of AI.merges) if (g && g.dispose) g.dispose();
  AI.merges.length = 0;
  AI.tailWhy = '';
  AI.matBody = null; AI.matBodyFlat = null;
  AI.people.length = 0;
  AI.act.length = 0;
  AI.houses.length = 0;
  AI.hideouts.length = 0;
  AI.hide = null; AI.hideT = 0; AI.hideTail = false; AI.burnT = 0;
  AI.wx.rain = 0; AI.wx.snow = 0; AI.wx.storm = 0;
  AI.wx.raining = false; AI.wx.snowing = false; AI.wx.storming = false;
  NPCS.length = 0;
  AI.lost = 0;
}
function ai_fallbackSettlements(W) {
  const out = [];
  const t = W.cfg.town;
  out.push({ id: 'town', name: 'Город', kind: 'city', x: t.x, z: t.z, r: 96, pop: 380, anchors: [] });
  let camp = null;
  for (const sp of W.spots) if (sp.kind === 'camp') { camp = sp; break; }
  if (!camp) for (const sp of W.spots) if (sp.kind === 'square' || sp.kind === 'bench') { camp = sp; break; }
  if (camp) out.push({ id: 'camp', name: 'Лагерь', kind: 'camp', x: camp.x, z: camp.z, r: 24, pop: 70, anchors: [{ kind: 'fire', x: camp.x, z: camp.z, r: 9 }] });
  return out;
}
function onEnterWorld(W) {
  ai_clearWorld();
  if (!G.ai) G.ai = { met: 0, wantedBy: null, lost: 0, greet: 0 };
  ai_wref = W;
  let settlements = W.interior ? [] : (W.settlements && W.settlements.length ? W.settlements : ai_fallbackSettlements(W));
  settlements = settlements.slice(0, 12);
  const people = ai_makePeople(W, settlements);
  W.people = people;
  AI.people = people;
  for (const h of (W.houses || [])) if (!h.residents) h.residents = [];
  ai_buildInst(W);
  for (const def of W.npcs) {
    const rt = ai_makePers(def);
    AI.pers.push(rt);
    def.h = null;
  }
  ai_buildHideouts(W);
  try { addPhoneTab('hideouts', 'Убежища', ai_hideTab); } catch (e) {}
  try { if (SPOT_LABEL && !SPOT_LABEL.hideout) SPOT_LABEL.hideout = 'убежище'; } catch (e) {}
  AI.listT = 0;
  AI.instT = 0;
  AI.slotT = 0;
  AI.nearT = 0;
}
function onLeaveWorld() {
  ai_clearWorld();
  ai_wref = null;
}
function initAI() {
  G.ai = { met: 0, wantedBy: null, lost: 0, greet: 0, debtAsk: 0 };
  NPCS.length = 0;
  AI.people.length = 0;
  AI.pers.length = 0;
  AI.slots.length = 0;
  AI.act.length = 0;
  AI.chase.length = 0;
  AI.houses.length = 0;
  AI.hideouts.length = 0;
  AI.hide = null; AI.hideT = 0; AI.hideTail = false; AI.burnT = 0;
  AI.wx.rain = 0; AI.wx.snow = 0; AI.wx.storm = 0;
  AI.wx.raining = false; AI.wx.snowing = false; AI.wx.storming = false;
  AI.lost = 0;
  AI.listT = 0; AI.slotT = 0; AI.instT = 0; AI.nearT = 0; AI.round = 0;
}

// ---------- хуки ----------
reg('initAI', initAI);
reg('onEnterWorld', onEnterWorld);
reg('onLeaveWorld', onLeaveWorld);
reg('updateAI', updateAI);
reg('updatePopulation', updatePopulation);
reg('npcs', npcs);
reg('talkTo', talkTo);
reg('knock', knock);
reg('npcReact', npcReact);
reg('hideoutUse', hideoutUse);
