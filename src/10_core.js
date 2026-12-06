// ===== Утилиты =====
const TAU = Math.PI * 2;
const clamp = (v, a, b) => v < a ? a : (v > b ? b : v);
const lerp = (a, b, t) => a + (b - a) * t;
const sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const damp = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt));
const angDiff = (a, b) => { let d = (b - a) % TAU; if (d > Math.PI) d -= TAU; else if (d < -Math.PI) d += TAU; return d; };
const dampAngle = (a, b, k, dt) => a + angDiff(a, b) * (1 - Math.exp(-k * dt));
function mulberry32(a) { return function () { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
let rnd = mulberry32(1);
const rr = (a, b) => a + (b - a) * rnd();
const ri = (a, b) => Math.floor(rr(a, b + 1));
const pick = arr => arr[Math.floor(rnd() * arr.length)];
const rand = (a, b) => a + (b - a) * Math.random();
const chance = p => Math.random() < p;
const fmt = n => Math.round(n).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ' ') + ' ₽';
const C = hex => new THREE.Color(hex).convertSRGBToLinear();
function hash2(ix, iz) { let h = Math.imul(ix, 374761393) + Math.imul(iz, 668265263) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); h ^= h >>> 16; return (h >>> 0) / 4294967296; }
function vnoise(x, z) { const x0 = Math.floor(x), z0 = Math.floor(z), fx = x - x0, fz = z - z0, sx = fx * fx * (3 - 2 * fx), sy = fz * fz * (3 - 2 * fz); const a = hash2(x0, z0), b = hash2(x0 + 1, z0), c = hash2(x0, z0 + 1), d = hash2(x0 + 1, z0 + 1); return lerp(lerp(a, b, sx), lerp(c, d, sx), sy); }
function fbm(x, z) { return vnoise(x, z) * 0.6 + vnoise(x * 2.1 + 5, z * 2.1 + 9) * 0.28 + vnoise(x * 4.3 + 1, z * 4.3 + 7) * 0.12; }

// ===== Общие константы =====
const DAY_LEN = 900;                // 1 игровой день = 15 минут
const HOUR = DAY_LEN / 24;
const TOWN_Y = 1.2;
const SEASON_DAYS = 3;              // смена времён года на главном острове
const SEASONS = ['Весна', 'Лето', 'Осень', 'Зима'];
const BOAT_PRICE = 50000, PASSPORT_PRICE = 50000, HONEST_CASH = 25000;

// ===== Кредиторы =====
const LENDERS = {
  naive: { min: 500, max: 3000, rate: 0, term: 2, grace: 0.4, squad: 'collector', who: 'коллекторы' },
  rich: { min: 5000, max: 15000, rate: 0.10 / 1.5, term: 1.5, grace: 0.3, squad: 'bouncer', who: 'вышибалы' },
  mfo: { min: 2000, max: 10000, rate: 0.5, term: 1, grace: 0.12, squad: 'collector', who: 'коллекторы' },
  bank: { min: 20000, max: 50000, rate: 0.15 / 3, term: 3, grace: 0.2, squad: 'elite', who: 'отряд «Анти-Чёрт»' },
};

// ===== Средства защиты и прочие предметы =====
const ITEMS = {
  socks: { name: 'Вонючие носки', icon: '🧦', price: 150, kind: 'throw', desc: 'Облако вони: преследователи разбегаются на 5 сек' },
  smoke: { name: 'Дымовая шашка', icon: '💨', price: 600, kind: 'throw', desc: 'Дым закрывает обзор на 10 сек' },
  cracker: { name: 'Петарда', icon: '🧨', price: 200, kind: 'throw', desc: 'Громкий хлопок отвлекает коллекторов' },
  banana: { name: 'Банан', icon: '🍌', price: 80, kind: 'drop', desc: 'Кто наступит — поскользнётся' },
  soap: { name: 'Мыло', icon: '🧼', price: 250, kind: 'drop', desc: 'Скользкая лужа на 12 сек' },
  spray: { name: 'Баллончик', icon: '🌶️', price: 900, kind: 'use', desc: 'Оглушает всех перед собой на 4 сек' },
  decoy: { name: 'Фальшивые купюры', icon: '💵', price: 300, kind: 'throw', desc: 'Коллекторы бросаются собирать деньги' },
  pie: { name: 'Пирог с повидлом', icon: '🥧', price: 350, kind: 'throw', desc: 'Точно в лицо — и коллектор ослеплён' },
  swatter: { name: 'Мухобойка', icon: '🪰', price: 1200, kind: 'use', reusable: true, desc: 'Бьёт и отбрасывает. Не тратится' },
  pad: { name: 'Надувной батут', icon: '🎪', price: 1500, kind: 'drop', desc: 'Подбросит и вас, и коллекторов' },
  potion: { name: 'Зелье невидимости', icon: '🧪', price: 1800, kind: 'use', desc: 'Невидимость на 20 секунд' },
  energy: { name: 'Энергетик', icon: '⚡', price: 250, kind: 'use', desc: 'Силы не кончаются 12 секунд' },
  gum: { name: 'Жвачка', icon: '🍬', price: 40, kind: 'use', desc: 'Свежее дыхание на полдня' },
  wipes: { name: 'Влажные салфетки', icon: '🧻', price: 120, kind: 'use', desc: 'Чистота +35' },
  disguise: { name: 'Усы и очки', icon: '🥸', price: 1200, kind: 'use', desc: 'Маскировка на целый день' },
  cloak: { name: 'Плащ-невидимка', icon: '🧥', price: 5000, kind: 'use', desc: 'Невидимость на полдня' },
};
const HOTBAR = ['socks', 'smoke', 'cracker', 'banana', 'pie'];

// ===== Навыки =====
const SKILLS = {
  charisma: { name: 'Харизма', icon: '⭐', desc: 'Шанс убедить, занять и отсрочить долг' },
  stealth: { name: 'Скрытность', icon: '🥷', desc: 'Коллекторы дольше вас не замечают' },
  stamina: { name: 'Выносливость', icon: '🏃', desc: 'Больше сил на спринт' },
  luck: { name: 'Удача', icon: '🍀', desc: 'Редкие находки и удача в напёрстках' },
  trade: { name: 'Торговля', icon: '🤝', desc: 'Дороже продаёте, дешевле покупаете' },
};
function xp(skill, n) {
  if (G.skills[skill] >= 10) return;
  G.xp[skill] += n;
  const need = 30 + G.skills[skill] * 30;
  if (G.xp[skill] >= need) { G.xp[skill] -= need; G.skills[skill]++; toast(SKILLS[skill].icon + ' ' + SKILLS[skill].name + ' повышена до ' + G.skills[skill] + '!', 'good'); Snd.levelup(); }
}

// ===== Игровое состояние (только данные — уходит в localStorage) =====
const G = {
  v: 4, state: 'menu', time: 8 / 24, island: 'brod', cash: 3000, bank: 97000, job: 'office', rep: 50,
  devil: 0, human: 100, known: 0, odor: 0, hang: 0,
  skills: { charisma: 5, stealth: 1, stamina: 1, luck: 1, trade: 1 },
  xp: { charisma: 0, stealth: 0, stamina: 0, luck: 0, trade: 0 },
  loans: [], nextLoan: 1, inv: {}, slot: 0,
  food: 85, clean: 90, breath: 90,
  propiska: { island: 'brod', x: -34, z: 52, address: 'ул. Луговая, 3', tier: 0, raidAt: 0 },
  stash: 0, box: 0,
  wanted: 0, wantedT: 0, mom: { mood: 55, pocketT: 0, nagT: 0 },
  pyr: { unlocked: false, coins: 0, rate: 100, hist: [], investors: [], divT: 0, misses: 0 },
  flags: {}, missions: { active: {}, done: {} }, contracts: [], ach: {},
  stats: { days: 0, maxDebt: 0, borrowed: 0, repaid: 0, earned: 0, caught: 0, robbed: 0, arrests: 0, escapes: 0, flowers: 0, fish: 0, sold: 0, acorns: 0, loans: 0, calls: 0, washed: 0, meals: 0 },
  disguise: 0, cloak: 0, energy: 0,
  bag: { daisy: 0, poppy: 0, corn: 0, truffle: 0, mushroom: 0, herb: 0, gem: 0, bottle: 0, honey: 0, pearl: 0, acorn: 0, egg: 0 },
  fish: [], courier: null, pos: null, won: null,
  weather: { kind: 'clear', t: 0 },
};
const GOODS = {
  daisy: { name: 'Ромашки', icon: '🌼', price: 35, sell: 'florist' },
  poppy: { name: 'Маки', icon: '🌺', price: 50, sell: 'florist' },
  corn: { name: 'Васильки', icon: '💠', price: 65, sell: 'florist' },
  truffle: { name: 'Трюфели', icon: '🍄', price: 900, sell: 'florist' },
  mushroom: { name: 'Грибы', icon: '🍄', price: 120, sell: 'florist' },
  herb: { name: 'Травы', icon: '🌿', price: 220, sell: 'florist' },
  honey: { name: 'Мёд', icon: '🍯', price: 450, sell: 'florist' },
  egg: { name: 'Яйца', icon: '🥚', price: 90, sell: 'florist' },
  gem: { name: 'Самоцветы', icon: '💎', price: 1800, sell: 'florist' },
  pearl: { name: 'Жемчуг', icon: '🦪', price: 1300, sell: 'florist' },
  bottle: { name: 'Бутылки', icon: '🍾', price: 45, sell: 'florist' },
  acorn: { name: 'Крипто-жёлуди', icon: '🌰', price: 600, sell: 'florist' },
};
const FISH = [
  { name: 'Карась', price: 160, w: 40 }, { name: 'Окунь', price: 260, w: 28 }, { name: 'Щука', price: 520, w: 16 },
  { name: 'Сом', price: 900, w: 9 }, { name: 'Золотой карп', price: 1900, w: 5 }, { name: 'Легендарный осётр', price: 5000, w: 2 },
];

// ===== Общие uniform-ы для шейдеров =====
const U = {
  time: { value: 0 }, wind: { value: new THREE.Vector2(0.86, 0.5) }, windStr: { value: 1 },
  player: { value: new THREE.Vector3() }, sunDir: { value: new THREE.Vector3(0.4, 0.8, 0.3).normalize() },
  sunColor: { value: new THREE.Color(1, 1, 1) }, skyTop: { value: new THREE.Color() }, skyHor: { value: new THREE.Color() },
  fogColor: { value: new THREE.Color() }, fogNear: { value: 100 }, fogFar: { value: 520 }, light: { value: 1 },
  night: { value: 0 }, cloud: { value: 0.2 }, noise: { value: null }, grassR: { value: 94 }, outGamma: { value: 1 }, detail: { value: null },
  lamps: { value: [] }, lampCol: { value: new THREE.Color(1.0, 0.74, 0.42) }, wet: { value: 0 },
};

const MATS = {};
// MeshLambertMaterial в r128 не принимает flatShading в конструкторе, но шейдер читает это свойство — задаём его после создания
function LM(o) { const flat = !!(o && o.flatShading), p = flat ? Object.assign({}, o) : o; if (flat) delete p.flatShading; const m = new THREE.MeshLambertMaterial(p); if (flat) m.flatShading = true; m.onBeforeCompile = sh => { if (typeof patchLampLight === 'function') patchLampLight(sh); }; m.customProgramCacheKey = () => 'lm' + (flat ? 'f' : 's'); return m; }
function M(hex, o) { const key = hex + (o ? JSON.stringify(o) : ''); if (!MATS[key]) MATS[key] = LM(Object.assign({ color: C(hex) }, o)); return MATS[key]; }
const GEO = {
  box: new THREE.BoxGeometry(1, 1, 1), sphere: new THREE.SphereGeometry(1, 14, 10), cyl: new THREE.CylinderGeometry(1, 1, 1, 12),
  cone: new THREE.ConeGeometry(1, 1, 8), ico: new THREE.IcosahedronGeometry(1, 1), ico0: new THREE.IcosahedronGeometry(1, 0),
  pyr: (() => { const g = new THREE.ConeGeometry(1, 1, 4); g.rotateY(Math.PI / 4); return g; })(),
  plane: new THREE.PlaneGeometry(1, 1), circle: (() => { const g = new THREE.CircleGeometry(1, 28); g.rotateX(-Math.PI / 2); return g; })(),
};
// Скруглённая коробка и капсула — «спокойные» формы без острых углов
function rboxGeo(seg, rad) {
  const g = new THREE.BoxGeometry(1, 1, 1, seg, seg, seg), p = g.attributes.position, n = g.attributes.normal, v = new THREE.Vector3(), c = new THREE.Vector3(), d = new THREE.Vector3(), h = 0.5 - rad;
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i); c.set(clamp(v.x, -h, h), clamp(v.y, -h, h), clamp(v.z, -h, h)); d.copy(v).sub(c);
    if (d.lengthSq() > 1e-10) { d.normalize(); v.copy(c).addScaledVector(d, rad); n.setXYZ(i, d.x, d.y, d.z); }
    p.setXYZ(i, v.x, v.y, v.z);
  }
  return g;
}
GEO.rbox = rboxGeo(4, 0.14);
GEO.cap = (() => { const pts = []; for (let i = 0; i <= 6; i++) { const a = -Math.PI / 2 + i / 6 * Math.PI / 2; pts.push(new THREE.Vector2(Math.max(0.0001, Math.cos(a) * 0.5), -0.5 + Math.sin(a) * 0.5)); } for (let i = 0; i <= 6; i++) { const a = i / 6 * Math.PI / 2; pts.push(new THREE.Vector2(Math.max(0.0001, Math.cos(a) * 0.5), 0.5 + Math.sin(a) * 0.5)); } return new THREE.LatheGeometry(pts, 14); })();
function part(geo, mat, sx, sy, sz, x, y, z, parent, shadow) {
  const m = new THREE.Mesh(geo, mat); m.scale.set(sx, sy, sz); m.position.set(x, y, z); m.castShadow = shadow !== false; m.receiveShadow = !!shadow; if (parent) parent.add(m); return m;
}

// Пакетная сборка статичной геометрии: много деталей -> один меш (экономия draw calls)
//   const b = makeBatch(); b.add(GEO.box, C('#aabbcc'), w, h, d, x, y, z, ry); W.group.add(b.build());
// Крупная сборка (больше 300 деталей) режется на ячейки по 220 м: отсечение по видимости и по теням.
function makeBatch() {
  const cells = new Map(), m4 = new THREE.Matrix4(), v = new THREE.Vector3(), n = new THREE.Vector3(), nm = new THREE.Matrix3(), q = new THREE.Quaternion(), e = new THREE.Euler(), s = new THREE.Vector3(), c = new THREE.Color();
  const b = {
    n: 0,
    add(geo, color, sx, sy, sz, x, y, z, ry, rx, rz) {
      m4.compose(v.set(x, y, z), q.setFromEuler(e.set(rx || 0, ry || 0, rz || 0)), s.set(sx, sy, sz)); nm.getNormalMatrix(m4);
      c.set(color); if (typeof color === 'string') c.convertSRGBToLinear();
      const k = Math.floor(x / 220) + '|' + Math.floor(z / 220);
      let q2 = cells.get(k); if (!q2) cells.set(k, q2 = { pos: [], nor: [], col: [], idx: [] });
      const p = geo.attributes.position, nn = geo.attributes.normal, base = q2.pos.length / 3;
      for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i).applyMatrix4(m4); q2.pos.push(v.x, v.y, v.z); n.fromBufferAttribute(nn, i).applyMatrix3(nm).normalize(); q2.nor.push(n.x, n.y, n.z); q2.col.push(c.r, c.g, c.b); }
      const ix = geo.index; if (ix) for (let i = 0; i < ix.count; i++) q2.idx.push(base + ix.getX(i)); else for (let i = 0; i < p.count; i++) q2.idx.push(base + i);
      b.n++; return b;
    },
    build(o) {
      const mo = Object.assign({}, o || {}), mat = mo.mat; delete mo.mat; delete mo.shadow;
      const material = mat || LM(Object.assign({ vertexColors: true }, mo)), sh = !(o && o.shadow === false);
      const mk = q2 => {
        const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(q2.pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(q2.nor, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(q2.col, 3)); g.setIndex(q2.idx);
        const mesh = new THREE.Mesh(g, material); mesh.castShadow = sh; mesh.receiveShadow = true; return mesh;
      };
      if (b.n <= 300) { for (const q2 of cells.values()) return mk(q2); }
      const grp = new THREE.Group(); for (const q2 of cells.values()) grp.add(mk(q2)); grp.material = material; return grp;
    },
  };
  return b;
}
// ===== Шина событий и реестр модулей =====
const EVH = {};
function on(ev, fn) { (EVH[ev] = EVH[ev] || []).push(fn); }
function emit(ev, a, b, c) { const l = EVH[ev]; if (l) for (let i = 0; i < l.length; i++) l[i](a, b, c); }
const MODS = {}, HOOKS = {};
// хуки вида onEnterWorld/onLeaveWorld/onBuildWorld могут регистрировать несколько модулей
function reg(name, fn) { if (name.charCodeAt(0) === 111 && name.charCodeAt(1) === 110) (HOOKS[name] = HOOKS[name] || []).push(fn); else MODS[name] = fn; }
function call(name, a, b, c, d) {
  const h = HOOKS[name];
  if (h) { let r; for (let i = 0; i < h.length; i++) { if (h[i].noInterior && a && a.interior) continue; const v = h[i](a, b, c, d); if (v !== undefined) r = v; } return r; }
  const f = MODS[name]; return f ? f(a, b, c, d) : undefined;
}
