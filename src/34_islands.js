// ===== Острова =====
const ISLANDS = {
  brod: { name: 'Солнечный Брод', R: 780, seed: 101, season: 1, cycle: true, tz: 0, biome: 'meadow', hc: 3,
    flat: { r0: 150, r1: 225 }, clearR: 138, settles: 9,
    trees: 3400, bushes: 560, talls: 220, rocks: 320, patches: 150, forestBias: 0.10,
    forest: [{ x: -320, z: -400, r: 320 }, { x: 560, z: 430, r: 280 }, { x: 430, z: -560, r: 210 }, { x: -620, z: 110, r: 190 }, { x: 250, z: -300, r: 250 }, { x: -230, z: -300, r: 230 }, { x: 430, z: -140, r: 170 }],
    open: [{ x: 0, z: 0, r: 165 }, { x: -180, z: 130, r: 150 }, { x: 370, z: 110, r: 140 }],
    river: { x0: 225, a1: 26, k1: 0.008, a2: 10, k2: 0.019, ph: 0.8, w: 11 },
    lake: { x: 120, z: 330, r: 58 }, bridges: [0, -250], pierAng: 2.7,
    bumps: [
      { x: -115, z: -100, h: 9, r: 30 },
      { x: 250, z: -235, h: 152, r: 118 },
      { x: 330, z: -340, h: 126, r: 104 },
      { x: 140, z: -305, h: 98, r: 94 },
      { x: 52, z: -388, h: 84, r: 88 },
      { x: -185, z: -335, h: 112, r: 110 },
      { x: -305, z: -252, h: 88, r: 96 },
      { x: 452, z: -140, h: 64, r: 92 },
      { x: -455, z: 96, h: 50, r: 84 },
    ],
    mount: null,
    swamp: { x: -360, z: 320, r: 130 },
    flats: [{ x: 205, z: 0, r0: 58, r1: 88, h: 0 }, { x: -190, z: 190, r0: 48, r1: 80, h: 0.6 }, { x: 212, z: -185, r0: 20, r1: 38, h: 7 }],
    fields: [{ x0: -260, x1: -90, z0: 60, z1: 190 }, { x0: 300, x1: 440, z0: 40, z1: 170 }],
    roads: [
      [0, -20, 225, -20, 3.4], [0, 0, 190, -250, 2.8], [220, -250, 212, -185, 2.4],
      [225, -20, 330, 230, 2.8], [0, 0, -250, 120, 2.6], [0, 0, 120, 330, 2.6],
      [0, 0, -200, 176, 2.4], [0, 0, -185, -335, 2.4], [0, 0, -360, 320, 2.2],
      [-60, 0, -60, -150, 3.2], [0, -20, 0, -120, 3.0],
    ],
    weather: { clear: 55, cloudy: 25, rain: 15, storm: 5 }, houses: 0,
    desc: 'Один большой материк: мегаполис, пригороды, сёла, река, озеро, болото и горы, закрывающие горизонт.' },
  ryzhy: { name: 'Рыжий Яр', R: 320, seed: 202, season: 2, tz: 1, biome: 'autumn', hc: 2, settles: 4,
    trees: 330, bushes: 80, talls: 40, rocks: 50, patches: 26, forestBias: 0.26,
    forest: [{ x: 60, z: -140, r: 150 }],
    river: { x0: -75, a1: 16, k1: 0.018, a2: 6, k2: 0.045, ph: 1.0, w: 8 }, lake: null, bridges: [0], pierAng: 1.2,
    bumps: [{ x: 120, z: -120, h: 12, r: 45 }, { x: -170, z: -180, h: 46, r: 80 }, { x: 210, z: 190, h: 38, r: 70 }],
    mount: null, flats: [{ x: 150, z: 90, r0: 30, r1: 55, h: 1 }], fields: [],
    roads: [[-18, 0, -50, 0, 3], [8, 18, 40, 60, 2.6], [40, 60, 150, 90, 2.6], [-20, 18, -90, 90, 2.4]],
    weather: { clear: 30, cloudy: 30, rain: 28, storm: 7, fog: 5 }, houses: 13, desc: 'Осенний лес, грибы, трюфели и вечные дожди.' },
  ples: { name: 'Снежный Плёс', R: 320, seed: 303, season: 3, tz: 2, biome: 'winter', hc: 2, settles: 4,
    trees: 210, bushes: 55, talls: 14, rocks: 70, patches: 6, forestBias: 0.12,
    river: null, lake: { x: 95, z: 45, r: 46 }, frozen: true, aurora: true, bridges: [], pierAng: 2.2,
    bumps: [], mount: { x0: -110, x1: -250, z0: -70, z1: -210, h: 24 },
    flats: [{ x: -60, z: 110, r0: 26, r1: 46, h: 0.5 }], fields: [],
    roads: [[18, 0, 46, 20, 2.8], [-18, 18, -60, 110, 2.6], [-18, -18, -110, -90, 2.2]],
    weather: { clear: 45, cloudy: 25, snow: 30 }, houses: 12, desc: 'Зима, лёд, баня и северное сияние.' },
  sad: { name: 'Цветущий Сад', R: 320, seed: 404, season: 0, tz: -1, biome: 'spring', hc: 2, settles: 5,
    trees: 290, bushes: 100, talls: 44, rocks: 40, patches: 80, forestBias: 0.1,
    forest: [{ x: -170, z: 60, r: 130 }],
    river: { x0: 80, a1: 14, k1: 0.02, a2: 5, k2: 0.05, ph: 0.3, w: 7 }, lake: null, bridges: [0], pierAng: 0.6,
    bumps: [{ x: -130, z: 110, h: 10, r: 40 }, { x: 180, z: -160, h: 44, r: 78 }],
    mount: null, flats: [{ x: -120, z: -110, r0: 30, r1: 55, h: 1 }], fields: [],
    roads: [[18, 0, 66, 0, 3], [-18, 0, -90, -60, 2.6], [-90, -60, -120, -110, 2.4], [0, 20, 20, 80, 2.4]],
    weather: { clear: 60, cloudy: 25, rain: 15 }, houses: 13, desc: 'Весна: сакура, пасеки и цветочные поля.' },
  palm: { name: 'Пальмовый Берег', R: 320, seed: 505, season: 1, tz: -3, biome: 'tropic', hc: 2, settles: 5,
    trees: 170, bushes: 60, talls: 20, rocks: 45, patches: 30, forestBias: -0.05,
    river: null, lake: { x: -95, z: 65, r: 40 }, bridges: [], pierAng: -1.2,
    bumps: [{ x: 110, z: -110, h: 14, r: 40 }, { x: -180, z: -170, h: 40, r: 76 }],
    mount: null, flats: [{ x: 130, z: 90, r0: 45, r1: 75, h: 0.2 }], fields: [],
    roads: [[-18, 0, -50, 35, 2.8], [18, 18, 80, 60, 2.6], [80, 60, 130, 90, 2.6]],
    weather: { clear: 75, cloudy: 15, rain: 10 }, houses: 11, desc: 'Тропики: пляж, туристы, жемчуг и закаты.' },
  tuman: { name: 'Туманный Брод', R: 320, seed: 606, season: 1, tz: 3, biome: 'swamp', hc: 2, settles: 4,
    trees: 150, bushes: 70, talls: 60, rocks: 40, patches: 16, forestBias: 0.1,
    river: null, lake: null, swamp: { x: -20, z: 150, r: 95 }, bridges: [], pierAng: 3.0,
    bumps: [], mount: null, flats: [{ x: 95, z: -95, r0: 16, r1: 34, h: 1.5 }], fields: [],
    roads: [[0, 20, -10, 60, 2.4], [18, -18, 95, -95, 2.2], [-18, 0, -80, 30, 2.2]],
    weather: { clear: 20, cloudy: 25, fog: 40, rain: 15 }, houses: 10, desc: 'Болото, туман, ведьма и редкие травы.' },
  law: { name: 'Остров Адвокатуры', R: 330, seed: 707, season: 2, cycle: false, tz: 5, biome: 'meadow', hc: 2, settles: 4,
    trees: 240, bushes: 90, talls: 34, rocks: 80, patches: 40, forestBias: 0.08,
    forest: [{ x: 175, z: -150, r: 130 }],
    river: null, lake: { x: 118, z: 128, r: 34 }, bridges: [], pierAng: 1.95,
    bumps: [{ x: -95, z: -85, h: 24, r: 62 }, { x: 165, z: -195, h: 36, r: 72 }],
    mount: null, flats: [{ x: 0, z: 0, r0: 40, r1: 74, h: 0 }], fields: [{ x0: -180, x1: -70, z0: 60, z1: 160 }],
    roads: [[0, 0, 118, 128, 2.8], [-20, 0, -80, -70, 2.4], [0, 40, 120, 90, 2.4]],
    weather: { clear: 60, cloudy: 20, rain: 15, fog: 5 }, houses: 12, desc: 'Судебный остров: адвокаты, бумаги и очень скучные коридоры.' },
};
const ISLAND_ORDER = ['brod', 'ryzhy', 'ples', 'sad', 'palm', 'tuman', 'law'];
for (const k in ISLANDS) ISLANDS[k].town = { x: 0, z: 0, r: 26 };
function riverX(rv, z) { return rv.x0 + rv.a1 * Math.sin(z * rv.k1) + rv.a2 * Math.sin(z * rv.k2 + rv.ph) - rv.a2 * Math.sin(rv.ph); }

function makeHeightFn(cfg) {
  const rv = cfg.river, lake = cfg.lake, R = cfg.R, sd = cfg.seed % 97, tx = cfg.town.x, tz = cfg.town.z;
  const fr0 = cfg.flat ? cfg.flat.r0 : 52, fr1 = cfg.flat ? cfg.flat.r1 : 98;
  const cn = a => 22 * Math.sin(a * 3 + sd) + 13 * Math.sin(a * 7 + sd * 2.3) + 7 * Math.sin(a * 13 + sd * 0.7);
  return function (x, z) {
    let land = 1, hm = 1;
    if (rv) { const dR = Math.abs(x - riverX(rv, z)) * 0.86; land = Math.min(land, sstep(rv.w - 3, rv.w + 5, dR)); hm *= sstep(rv.w + 8, rv.w + 55, dR); }
    if (lake) { const dL = Math.hypot(x - lake.x, z - lake.z); land = Math.min(land, sstep(lake.r - 6, lake.r + 6, dL)); hm *= sstep(lake.r + 8, lake.r + 55, dL); }
    hm *= sstep(fr0, fr1, Math.hypot(x - tx, z - tz));   // в городе ровно, дальше — холмы
    let hills = 5 + 4.5 * Math.sin(x * 0.021 + 1.0) * Math.cos(z * 0.017 + 0.5) + 2.4 * Math.sin(x * 0.052 + z * 0.033) + 1.0 * Math.sin(x * 0.11 - z * 0.09);
    for (const b of cfg.bumps) hills += b.h * Math.exp(-((x - b.x) ** 2 + (z - b.z) ** 2) / (2 * b.r * b.r));
    if (cfg.mount) { const m = cfg.mount, mm = sstep(m.x0, m.x1, x) * sstep(m.z0, m.z1, z); hills += mm * (m.h + 12 * Math.sin(x * 0.045) * Math.cos(z * 0.05) + 5 * Math.sin(x * 0.13 + z * 0.11)); }
    if (cfg.swamp) { const s = cfg.swamp, k = 1 - sstep(s.r * 0.6, s.r * 1.3, Math.hypot(x - s.x, z - s.z)); hills = lerp(hills, -0.95 + 0.5 * Math.sin(x * 0.13) * Math.sin(z * 0.17) - 0.7 * sstep(0.52, 0.75, vnoise(x * 0.06, z * 0.06)), k); }
    for (const f of cfg.flats) { const m = 1 - sstep(f.r0, f.r1, Math.hypot(x - f.x, z - f.z)); if (m > 0) hills = lerp(hills, f.h, m); }
    const h = TOWN_Y + hills * hm;
    const e = Math.hypot(x, z), a = Math.atan2(z, x), n = cn(a) * 0.6, co = sstep(R - 78 + n, R - 34 + n, e);
    return -2.6 + (h + 2.6) * land * (1 - co) + (-7) * co;
  };
}

// ===== Быстрые сетки: дороги, дома, занятость =====
// Дороги: точная маска через сетку ячеек (иначе при 700+ дорогах сборка мира встаёт)
const w_PATH_PAD = 12;
function w_pathGrid(W) {
  const cell = 8, m = new Map();
  for (const p of W.paths) {
    const w = p.w + w_PATH_PAD, dx = p.x1 - p.x0, dz = p.z1 - p.z0, len2 = dx * dx + dz * dz;
    const x0 = Math.min(p.x0, p.x1) - w, x1 = Math.max(p.x0, p.x1) + w, z0 = Math.min(p.z0, p.z1) - w, z1 = Math.max(p.z0, p.z1) + w;
    const i0 = Math.floor(x0 / cell), i1 = Math.floor(x1 / cell), j0 = Math.floor(z0 / cell), j1 = Math.floor(z1 / cell);
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
      const cx = (i + 0.5) * cell, cz = (j + 0.5) * cell;
      let t = len2 > 0 ? ((cx - p.x0) * dx + (cz - p.z0) * dz) / len2 : 0; t = t < 0 ? 0 : (t > 1 ? 1 : t);
      const ex = cx - (p.x0 + dx * t), ez = cz - (p.z0 + dz * t);
      if (Math.sqrt(ex * ex + ez * ez) < w) { const k = i + ',' + j; let a = m.get(k); if (!a) { a = []; m.set(k, a); } a.push(p); }
    }
  }
  return { cell, m, n: W.paths.length };
}
// Дома: сетка ячеек для быстрой проверки "занято"
const w_BOX_PAD = 12;
function w_boxGrid(W) {
  const cell = 16, m = new Map();
  for (const b of W.boxes) {
    const i0 = Math.floor((b.x0 - w_BOX_PAD) / cell), i1 = Math.floor((b.x1 + w_BOX_PAD) / cell);
    const j0 = Math.floor((b.z0 - w_BOX_PAD) / cell), j1 = Math.floor((b.z1 + w_BOX_PAD) / cell);
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const k = i + ',' + j; let a = m.get(k); if (!a) { a = []; m.set(k, a); } a.push(b); }
  }
  return { cell, m, n: W.boxes.length };
}
// Занятость точек (деревья, точки мира) — для быстрых проверок
function w_occ(cell) { return { cell, m: new Map() }; }
function w_occAdd(g, x, z) { const k = Math.floor(x / g.cell) + ',' + Math.floor(z / g.cell); let a = g.m.get(k); if (!a) { a = []; g.m.set(k, a); } a.push(x, z); }
function w_occHas(g, x, z, d) {
  const c = g.cell, d2 = d * d, i0 = Math.floor((x - d) / c), i1 = Math.floor((x + d) / c), j0 = Math.floor((z - d) / c), j1 = Math.floor((z + d) / c);
  for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
    const a = g.m.get(i + ',' + j); if (!a) continue;
    for (let k = 0; k < a.length; k += 2) { const dx = a[k] - x, dz = a[k + 1] - z; if (dx * dx + dz * dz < d2) return true; }
  }
  return false;
}

// ===== Дороги, настилы, поверхность =====
function pathMask(x, z) {
  if (!W) return 0;
  if (!W.pgrid || W.pgrid.n !== W.paths.length) W.pgrid = w_pathGrid(W);
  const g = W.pgrid, a = g.m.get(Math.floor(x / g.cell) + ',' + Math.floor(z / g.cell));
  if (!a) return 0;
  let m = 0;
  for (const p of a) {
    const dx = p.x1 - p.x0, dz = p.z1 - p.z0, len2 = dx * dx + dz * dz;
    let t = len2 > 0 ? ((x - p.x0) * dx + (z - p.z0) * dz) / len2 : 0; t = t < 0 ? 0 : (t > 1 ? 1 : t);
    const ex = x - (p.x0 + dx * t), ez = z - (p.z0 + dz * t), v = 1 - sstep(p.w - 0.6, p.w + 1.6, Math.sqrt(ex * ex + ez * ez));
    if (v > m) m = v;
  }
  return m;
}
function deckAt(x, z) {
  let best = -1e9;
  for (const b of W.bridges) if (Math.abs(z - b.z) < b.w && Math.abs(x - b.x) < b.half) { const t = (x - b.x) / b.half, y = TOWN_Y + 1.5 * (1 - t * t); if (y > best) best = y; }
  for (const p of W.piers) { const dx = x - p.x0, dz = z - p.z0, s = dx * p.ux + dz * p.uz, l = dx * p.uz - dz * p.ux; if (s > -1.5 && s < p.len && Math.abs(l) < p.w) { const y = p.y0 + (p.y1 - p.y0) * sstep(0, 7, s); if (y > best) best = y; } }
  return best;
}
function onIce(x, z) { const l = W.cfg.lake; return !!(W.cfg.frozen && l && heightAt(x, z) < -0.05 && Math.hypot(x - l.x, z - l.z) < l.r + 8); }
function groundAt(x, z) { const h = heightAt(x, z), d = deckAt(x, z); if (d > h) return d; if (h < -0.05 && onIce(x, z)) return 0.05; return h; }
function isDeep(x, z) { return heightAt(x, z) < -0.75 && deckAt(x, z) < -1e8 && !onIce(x, z); }
function inBox(x, z, m) {
  if (!W) return false;
  if (!W.bgrid || W.bgrid.n !== W.boxes.length) W.bgrid = w_boxGrid(W);
  const g = W.bgrid, a = g.m.get(Math.floor(x / g.cell) + ',' + Math.floor(z / g.cell));
  if (!a) return false;
  for (const b of a) if (x > b.x0 - m && x < b.x1 + m && z > b.z0 - m && z < b.z1 + m) return true;
  return false;
}
function resolveStatic(p, r) {
  const B = W.boxes, C = W.circles;
  for (let i = 0; i < B.length; i++) {
    const b = B[i];
    if (p.x > b.x0 - r && p.x < b.x1 + r && p.z > b.z0 - r && p.z < b.z1 + r) {
      const cx = clamp(p.x, b.x0, b.x1), cz = clamp(p.z, b.z0, b.z1), dx = p.x - cx, dz = p.z - cz, d2 = dx * dx + dz * dz;
      if (d2 > 1e-8) { if (d2 < r * r) { const d = Math.sqrt(d2); p.x = cx + dx / d * r; p.z = cz + dz / d * r; } }
      else { const l = p.x - b.x0, rt = b.x1 - p.x, t = p.z - b.z0, bt = b.z1 - p.z, m = Math.min(l, rt, t, bt); if (m === l) p.x = b.x0 - r; else if (m === rt) p.x = b.x1 + r; else if (m === t) p.z = b.z0 - r; else p.z = b.z1 + r; }
    }
  }
  for (let i = 0; i < C.length; i++) { const c = C[i], dx = p.x - c.x, dz = p.z - c.z, rr = r + c.r, d2 = dx * dx + dz * dz; if (d2 < rr * rr && d2 > 1e-8) { const d = Math.sqrt(d2); p.x = c.x + dx / d * rr; p.z = c.z + dz / d * rr; } }
}
function crossesWater(x0, z0, x1, z1) {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, z1 - z0) / 1.5));
  for (let i = 1; i <= n; i++) { const t = i / n; if (isDeep(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t)) return true; }
  return false;
}
function walkable(x, z) { return heightAt(x, z) > 0.6 && !inBox(x, z, 1.2); }

// ===== Маски поверхности =====
function computeMasks(W) {
  const HN = W.HN, H = W.H, S = W.S, G = W.G, cfg = W.cfg, half = W.HALF, hc = W.HC;
  const sqr = cfg.town.r - 1;
  for (let j = 0; j < HN; j++) for (let i = 0; i < HN; i++) {
    const k = j * HN + i, x = -half + i * hc, z = -half + j * hc, h = H[k]; let s = 0;
    if (pathMask(x, z) > 0.45) s |= S_PATH;
    if (cfg.mount && x > cfg.mount.x0 && z < cfg.mount.z0) s |= S_ROCK;
    if (cfg.swamp && Math.hypot(x - cfg.swamp.x, z - cfg.swamp.z) < cfg.swamp.r) s |= S_MUD;
    if (Math.hypot(x - cfg.town.x, z - cfg.town.z) < sqr) s |= S_SQUARE;
    for (const f of cfg.fields) if (x > f.x0 && x < f.x1 && z > f.z0 && z < f.z1) s |= S_FIELD;
    if (h < 0.95) s |= S_SAND;
    S[k] = s;
  }
  for (let j = 0; j < HN; j++) for (let i = 0; i < HN; i++) {
    const k = j * HN + i, x = -half + i * hc, z = -half + j * hc, h = H[k], s = S[k]; let g = 0;
    if (h >= 1.0 && !(s & (S_PATH | S_SQUARE | S_FIELD | S_SAND))) { g = 110 + fbm(x * 0.05, z * 0.05) * 190; if (s & S_ROCK) g *= 0.3; if (s & S_MUD) g *= 0.7; }
    G[k] = clamp(g, 0, 255);
  }
  for (const b of W.boxes) {
    const i0 = Math.max(0, Math.floor((b.x0 - 1.5 + half) / hc)), i1 = Math.min(HN - 1, Math.ceil((b.x1 + 1.5 + half) / hc)), j0 = Math.max(0, Math.floor((b.z0 - 1.5 + half) / hc)), j1 = Math.min(HN - 1, Math.ceil((b.z1 + 1.5 + half) / hc));
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) G[j * HN + i] = 0;
  }
}
function setWaterTex(W) {
  const S = 512, data = new Uint8Array(S * S * 4), half = W.HALF;
  for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const h = heightAt(-half + (i + 0.5) / S * half * 2, -half + (j + 0.5) / S * half * 2), v = clamp(Math.round((h + 3) / 6 * 255), 0, 255), k = (j * S + i) * 4; data[k] = data[k + 1] = data[k + 2] = v; data[k + 3] = 255; }
  if (W.waterTex) W.waterTex.dispose();
  const t = new THREE.DataTexture(data, S, S, THREE.RGBAFormat); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; W.waterTex = t;
  waterMat.uniforms.uHeightTex.value = t; waterMat.uniforms.uHalf.value = half;
}

// ===== Флора: расстановка =====
function near(x, z, list, d) { const d2 = d * d; for (const o of list) { const dx = x - o.x, dz = z - o.z; if (dx * dx + dz * dz < d2) return true; } return false; }
function siteFree(x, z, m) {
  if (heightAt(x, z) < 1.35 || pathMask(x, z) > 0.05) return false;
  if (inBox(x, z, m)) return false;
  for (const p of W.piers) { const dx = x - p.x0, dz = z - p.z0, s = dx * p.ux + dz * p.uz, l = dx * p.uz - dz * p.ux; if (s > -9 && s < p.len + 5 && Math.abs(l) < p.w + 6) return false; }
  for (const b of W.bridges) if (Math.abs(z - b.z) < b.w + 5 && Math.abs(x - b.x) < b.half + 7) return false;
  return true;
}
function genFlora(W) {
  const cfg = W.cfg, R = cfg.R, B = cfg.biome, T = W.trees, tx = cfg.town.x, tz = cfg.town.z;
  const clearR = cfg.clearR || 62, forest = cfg.forest || [], open = cfg.open || [];
  const occ = w_occ(8), keepG = w_occ(8);
  for (const k of W.keep) w_occAdd(keepG, k.x, k.z);
  let tries = 0;
  while (T.length < cfg.trees && tries++ < cfg.trees * 45) {
    const a = rnd() * TAU, d = Math.sqrt(rnd()) * (R - 55), x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (Math.hypot(x - tx, z - tz) < clearR) continue;
    let thr = cfg.forestBias;
    for (const f of forest) if (Math.hypot(x - f.x, z - f.z) < f.r) thr -= 0.22;
    for (const f of open) if (Math.hypot(x - f.x, z - f.z) < f.r) thr += 0.34;
    if (fbm(x * 0.011 + cfg.seed, z * 0.011) + thr < 0.52 && rnd() > 0.12) continue;
    if (!siteFree(x, z, 3) || w_occHas(occ, x, z, 4.2) || w_occHas(keepG, x, z, 7)) continue;
    const r = rnd(); let type = 0;
    if (B === 'tropic') type = r < 0.72 ? 3 : 0; else if (B === 'swamp') type = r < 0.55 ? 4 : 0; else if (B === 'winter') type = r < 0.7 ? 1 : 0;
    else if (B === 'autumn') type = r < 0.3 ? 1 : 0; else if (B === 'spring') type = r < 0.5 ? 2 : (r < 0.6 ? 1 : 0); else type = r < 0.14 ? 1 : (r < 0.26 ? 2 : 0);
    if (cfg.mount && x > cfg.mount.x0 && z < cfg.mount.z0) type = 1;
    T.push({ x, z, s: 0.85 + rnd() * 0.7, type });
    w_occAdd(occ, x, z);
  }
  tries = 0;
  while (W.bushes.length < cfg.bushes && tries++ < cfg.bushes * 45) {
    const a = rnd() * TAU, d = 30 + Math.sqrt(rnd()) * (R - 90), x = tx + Math.cos(a) * d, z = tz + Math.sin(a) * d;
    if (Math.hypot(x - tx, z - tz) < 34 || !siteFree(x, z, 2.5) || w_occHas(occ, x, z, 2.5) || w_occHas(keepG, x, z, 4)) continue;
    W.bushes.push({ x, z, s: 0.9 + rnd() * 0.6 });
  }
  tries = 0;
  while (W.talls.length < cfg.talls && tries++ < cfg.talls * 45) {
    const a = rnd() * TAU, d = 34 + Math.sqrt(rnd()) * (R - 100), x = tx + Math.cos(a) * d, z = tz + Math.sin(a) * d, r = 4.5 + rnd() * 3.5;
    if (Math.hypot(x - tx, z - tz) < 40 || !siteFree(x, z, r + 1) || w_occHas(keepG, x, z, r + 3)) continue;
    W.talls.push({ x, z, r });
  }
  tries = 0;
  while (W.rocks.length < cfg.rocks && tries++ < cfg.rocks * 45) {
    const a = rnd() * TAU, d = Math.sqrt(rnd()) * (R - 40), x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (Math.hypot(x - tx, z - tz) < 40 || heightAt(x, z) < 0.8 || pathMask(x, z) > 0.1 || inBox(x, z, 3) || w_occHas(keepG, x, z, 4)) continue;
    W.rocks.push({ x, z, s: 0.5 + rnd() * rnd() * 2.2, sy: 0.5 + rnd() * 0.9, sz: 0.7 + rnd() * 0.6, rx: rnd() * 3, ry: rnd() * 6 });
  }
  for (let p = 0; p < cfg.patches; p++) {
    let px = 0, pz = 0, ok = false;
    for (let k = 0; k < 30 && !ok; k++) { const a = rnd() * TAU, d = 38 + Math.sqrt(rnd()) * (R - 105), x = tx + Math.cos(a) * d, z = tz + Math.sin(a) * d; if (siteFree(x, z, 2) && heightAt(x, z) > 1.5 && Math.hypot(x - tx, z - tz) > 42) { px = x; pz = z; ok = true; } }
    if (!ok) continue;
    const type = ri(0, 2), n = 18 + ri(0, 16);
    for (let i = 0; i < n; i++) {
      const a = rnd() * TAU, d = Math.sqrt(rnd()) * 8, x = px + Math.cos(a) * d, z = pz + Math.sin(a) * d;
      if (!siteFree(x, z, 1) || heightAt(x, z) < 1.1) continue;
      W.flowers.push({ x, z, y: heightAt(x, z) - 0.03, type: rnd() < 0.2 ? ri(0, 2) : type, s: 0.85 + rnd() * 0.5, rot: rnd() * TAU, taken: false });
    }
  }
}

// ===== Сборка и выгрузка мира =====
function buildWorld(id) {
  const cfg = ISLANDS[id]; rnd = mulberry32(cfg.seed);
  const HALF = cfg.R + 30, HC = cfg.hc || 2, HN = Math.round(HALF * 2 / HC) + 1;
  W = { id, cfg, HALF, HC, HN, H: new Float32Array(HN * HN), S: new Uint8Array(HN * HN), G: new Uint8Array(HN * HN), group: new THREE.Group(),
    boxes: [], circles: [], hides: [], paths: [], bridges: [], piers: [], trees: [], bushes: [], talls: [], rocks: [], flowers: [], props: [], npcs: [], spots: [], emitters: [], win: [], lamps: [], bins: [], items: [], keep: [], zones: [], hives: [], nests: [],
    settlements: [], houses: [], people: [], hideouts: [],
    pal: null, palAt: -1, rc: null, wob: false, sm: [], home: null, ferry: null, boat: null };
  const hf = W.hf = makeHeightFn(cfg);
  // причал парома: ищем берег по выбранному направлению
  { const a = cfg.pierAng, cx = Math.cos(a), cz = Math.sin(a); let rs = cfg.R - 110; while (rs < cfg.R + 40 && hf(cx * rs, cz * rs) > 1.0) rs += 1;
    const x0 = cx * (rs - 1), z0 = cz * (rs - 1), len = 36; W.piers.push({ x0, z0, ux: cx, uz: cz, len, w: 2.2, y0: 1.0, y1: 1.0, ferry: true });
    W.ferry = { x: x0 + cx * (len - 5), z: z0 + cz * (len - 5), bx: x0 - cx * 5, bz: z0 - cz * 5 };
    cfg.flats.push({ x: x0 - cx * 5, z: z0 - cz * 5, r0: 6, r1: 20, h: -0.2 }); W.pierFlat = cfg.flats[cfg.flats.length - 1];
    W.paths.push({ x0: cfg.town.x, z0: cfg.town.z, x1: x0 - cx * 3, z1: z0 - cz * 3, w: 2.6 }); }
  for (let j = 0; j < HN; j++) for (let i = 0; i < HN; i++) W.H[j * HN + i] = hf(-HALF + i * HC, -HALF + j * HC);
  cfg.flats.pop();   // временная площадка у причала не должна накапливаться при повторной сборке
  for (const r of cfg.roads) W.paths.push({ x0: r[0], z0: r[1], x1: r[2], z1: r[3], w: r[4] });
  if (cfg.river) for (const bz of cfg.bridges) W.bridges.push({ x: riverX(cfg.river, bz), z: bz, half: cfg.river.w + 8, w: 2.4 });
  populate(W);
  genFlora(W);
  // укрытия от коллекторов — в чаще, подальше от дорог и жилья
  w_hideouts(W, id === 'brod' ? 8 : 6);
  // весь статичный город — одним мешем (1 draw call)
  if (W.batch && W.batch.n) { const cm = W.batch.build(); W.group.add(cm); W.cityMesh = cm; }
  ISLAND_ITEMS[id](W);
  computeMasks(W);
  const sv = cfg.season + (cfg.cycle ? G.time / SEASON_DAYS : 0);
  W.palAt = ((sv % 4) + 4) % 4; W.pal = PALS[Math.floor(W.palAt) % 4];
  buildTerrain(W); setWaterTex(W);
  buildFlowers(W); buildTalls(W); buildBushes(W); buildTrees(W); buildRocks(W); buildShoreLife(W); buildTownMeshes(W);
  seasonFlora(W);
  scene.add(W.group);
  if (GRASS.cells) GRASS.cells.fill(32767);
  return W;
}
function unloadWorld() {
  if (!W) return;
  scene.remove(W.group);
  const shared = new Set(Object.values(GEO)), smat = new Set(Object.values(MATS));
  W.group.traverse(o => {
    if (o.geometry && !shared.has(o.geometry)) o.geometry.dispose();
    const ms = Array.isArray(o.material) ? o.material : (o.material ? [o.material] : []);
    for (const m of ms) if (!smat.has(m)) { if (m.map && m.map !== DETAIL && m.map !== COBBLE) m.map.dispose(); m.dispose(); }
  });
  if (W.waterTex) W.waterTex.dispose();
  for (const p of W.props) scene.remove(p.mesh);
  for (const n of W.npcs) if (n.h) scene.remove(n.h.g);
  W = null;
}
function rollWeather() {
  const t = W.cfg.weather; let tot = 0; for (const k in t) tot += t[k];
  let r = Math.random() * tot, kind = 'clear'; for (const k in t) { r -= t[k]; if (r <= 0) { kind = k; break; } }
  if (kind === 'rain' && Math.floor(((ENV.season % 4) + 4) % 4) === 3) kind = 'snow';
  G.weather.kind = kind; G.weather.t = 35 + Math.random() * 50;
}
