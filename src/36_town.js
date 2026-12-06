// ===== Постройки =====
const FRONT = [{ nx: 0, nz: 1, tx: 1, tz: 0, ry: 0 }, { nx: 1, nz: 0, tx: 0, tz: -1, ry: Math.PI / 2 }, { nx: 0, nz: -1, tx: -1, tz: 0, ry: Math.PI }, { nx: -1, nz: 0, tx: 0, tz: 1, ry: -Math.PI / 2 }];
GEO.cyl3 = (() => { const g = new THREE.CylinderGeometry(1, 1, 1, 3); g.rotateX(-Math.PI / 2); return g; })();
const GOLD = new THREE.MeshPhongMaterial({ color: C('#ffc933'), specular: C('#fff6c8'), shininess: 90, emissive: C('#6a4800'), emissiveIntensity: 0.6 });
function frontTo(x, z, cx, cz) { const dx = cx - x, dz = cz - z; return Math.abs(dx) > Math.abs(dz) ? (dx > 0 ? 1 : 3) : (dz > 0 ? 0 : 2); }
function FP(b, l, dist) { const f = FRONT[b.front], off = (b.front % 2 === 0 ? b.d : b.w) / 2; return [f.nx * (off + dist) + f.tx * l, f.nz * (off + dist) + f.tz * l]; }
function addBox(W, x, z, w, d, h) { W.boxes.push({ x0: x - w / 2, x1: x + w / 2, z0: z - d / 2, z1: z + d / 2, h }); }
function rrect(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }
function signTex(lines, o = {}) {
  const cv = document.createElement('canvas'); cv.width = o.w || 512; cv.height = o.h || 128; const g = cv.getContext('2d');
  g.fillStyle = o.bg || '#ffffff'; g.fillRect(0, 0, cv.width, cv.height);
  if (o.border) { g.strokeStyle = o.border; g.lineWidth = 10; g.strokeRect(5, 5, cv.width - 10, cv.height - 10); }
  g.textAlign = 'center'; g.textBaseline = 'middle';
  lines.forEach((ln, i) => {
    const t = typeof ln === 'string' ? { text: ln } : ln;
    g.font = '900 ' + (t.size || o.size || 64) + 'px "Trebuchet MS", "Arial Black", Arial, sans-serif';
    g.fillStyle = t.color || o.color || '#222'; if (o.glow) { g.shadowColor = t.color || o.color || '#fff'; g.shadowBlur = 16; }
    g.fillText(t.text, cv.width / 2, cv.height * (i + 0.5) / lines.length + (t.dy || 0), cv.width - 24);
  });
  const t = new THREE.CanvasTexture(cv); t.encoding = THREE.sRGBEncoding; t.anisotropy = 4; return t;
}
function addSign(g, lines, x, y, z, ry, w, h, o) {
  const m = new THREE.Mesh(GEO.plane, o && o.neon ? new THREE.MeshBasicMaterial({ map: signTex(lines, o) }) : new THREE.MeshLambertMaterial({ map: signTex(lines, o) }));
  m.scale.set(w, h, 1); m.position.set(x, y, z); m.rotation.y = ry; g.add(m); return m;
}
// дом: отдельный меш (для важных объектов) + запись в W.houses
function house(W, x, z, w, d, h, wall, roof, o = {}) {
  const g = new THREE.Group(); g.position.set(x, TOWN_Y, z); W.group.add(g);
  const b = { x, z, w, d, h, g, front: o.front === undefined ? frontTo(x, z, W.cfg.town.x, W.cfg.town.z) : o.front, door: null };
  part(GEO.rbox, M(wall), w, h, d, 0, h / 2, 0, g, true);
  part(GEO.rbox, M('#f4f1e8'), w + 0.3, 0.45, d + 0.3, 0, 0.22, 0, g);
  const rh = o.roofH === undefined ? 2.8 : o.roofH;
  if (rh > 0.1) part(GEO.pyr, M(roof, { flatShading: true }), (w + 1.6) * 0.7071, rh, (d + 1.6) * 0.7071, 0, h + rh / 2, 0, g, true);
  const f = FRONT[b.front], p = FP(b, 0, 0.05);
  part(GEO.box, M(o.door || '#6b3e26'), 1.3, 2.2, 0.16, p[0], 1.1, p[1], g).rotation.y = f.ry;
  b.door = [x + p[0] + f.nx * 1.7, z + p[1] + f.nz * 1.7];
  const hw = (b.front % 2 === 0 ? w : d) / 2;
  for (const l of [-1, 1]) { const q = FP(b, l * hw * 0.6, 0.04); W.win.push({ x: x + q[0], y: TOWN_Y + Math.min(h - 1.1, 2.7), z: z + q[1], ry: f.ry, sx: 1.25, sy: 1.35 }); }
  if (o.chimney !== false) { const cx = w * 0.24, cz = -d * 0.18; part(GEO.box, M('#b5651d'), 0.8, 2.0, 0.8, cx, h + rh * 0.5, cz, g, true); W.emitters.push({ kind: 'smoke', x: x + cx, y: TOWN_Y + h + rh * 0.5 + 1.1, z: z + cz, t: rnd() }); }
  addBox(W, x, z, w, d, h + rh);
  w_houseRec(W, b, o.zone);
  return b;
}
function awning(b, c1, c2, width, y) {
  const f = FRONT[b.front], n = Math.max(3, Math.round(width / 0.8) | 1), seg = width / n;
  for (let i = 0; i < n; i++) { const p = FP(b, (i - (n - 1) / 2) * seg, 0.75); part(GEO.box, M(i % 2 ? c1 : c2), seg, 0.12, 1.5, p[0], y, p[1], b.g, true).rotation.y = f.ry; }
}
function bSimple(W, x, z, w, d, h, wall, roof, front, sign, o = {}) {
  const b = house(W, x, z, w, d, h, wall, roof, Object.assign({ front }, o));
  const f = FRONT[b.front], fw = b.front % 2 === 0 ? w : d;
  if (sign) { const p = FP(b, 0, 0.08); addSign(b.g, [sign], p[0], o.signY || h - 0.75, p[1], f.ry, fw * 0.82, 1.05, o.signOpt || { bg: '#fffaf0', color: '#7a1c1c', size: 70, border: '#7a1c1c' }); }
  if (o.awn) awning(b, o.awn[0], o.awn[1], fw - 0.6, 2.95);
  W.addRoad(b.door[0], b.door[1]);
  return b;
}
function bull(g, x, y, z, s) {
  const grp = new THREE.Group(); grp.position.set(x, y, z); grp.scale.setScalar(s); grp.rotation.y = -Math.PI / 2; g.add(grp);
  part(GEO.sphere, GOLD, 1.5, 0.95, 0.8, 0, 1.5, 0, grp, true); part(GEO.sphere, GOLD, 0.6, 0.6, 0.55, 1.6, 2.0, 0, grp, true);
  for (const sg of [-1, 1]) part(GEO.cone, GOLD, 0.13, 0.6, 0.13, 1.6, 2.65, sg * 0.4, grp, true).rotation.x = sg * 0.5;
  for (const lx of [-0.9, 0.9]) for (const lz of [-0.45, 0.45]) part(GEO.cyl, GOLD, 0.2, 1.1, 0.2, lx, 0.55, lz, grp, true);
}
function bBank(W, x, z) {
  const b = house(W, x, z, 30, 15, 10, '#f6e7c1', '#d9d2c0', { front: 0, chimney: false, roofH: 0, door: '#3b2f2f' });
  for (let i = 0; i < 6; i++) part(GEO.cyl, M('#fffaf0'), 0.7, 8.6, 0.7, -12.5 + i * 5, 4.3, 8.6, b.g, true);
  part(GEO.box, M('#fffaf0'), 31, 1.9, 3.4, 0, 9.6, 7.8, b.g, true);
  part(GEO.cyl3, M('#fffaf0'), 17.9, 2.8, 3.4, 0, 11.95, 7.8, b.g, true);
  addSign(b.g, ['ЗОЛОТОЙ ТЕЛЕЦ'], 0, 9.6, 9.56, 0, 21, 1.7, { bg: '#1b4332', color: '#ffd166', size: 84, w: 1024, h: 96, border: '#ffd166' });
  bull(b.g, 0, 10.55, 3, 1.25);
  part(GEO.box, M('#e9e2d0'), 27, 0.3, 3.4, 0, 0.15, 9.2, b.g);
  addBox(W, x, z + 8.6, 30, 3, 10);
  W.addRoad(b.door[0], b.door[1]);
  return b;
}
function bMfo(W, x, z, front) {
  const b = house(W, x, z, 7, 5.5, 3.6, '#ffd23f', '#ff4d8d', { front, chimney: false, roofH: 1.2, door: '#3a2a2a' });
  awning(b, '#ff4d8d', '#ffffff', 6.6, 3.0);
  const f = FRONT[b.front], p = FP(b, 0, 0.3);
  W.neon = addSign(b.g, [{ text: 'БЫСТРОГРОШ', color: '#ff4fd8', size: 92 }, { text: 'деньги у дяди Борьки', color: '#5ef2ff', size: 50 }], p[0], 5.7, p[1], f.ry, 8.6, 2.7, { bg: '#14081f', glow: true, w: 768, h: 240, neon: true });
  part(GEO.cyl, GOLD, 1.0, 0.16, 1.0, 0, 6.6, 0, b.g, true).rotation.x = Math.PI / 2; W.spinners.push(b.g.children[b.g.children.length - 1]);
  W.emitters.push({ kind: 'spark', x, y: TOWN_Y + 6.6, z, t: 0 });
  W.addRoad(b.door[0], b.door[1]);
  return b;
}
function bMoustache(b) {
  const f = FRONT[b.front], grp = new THREE.Group(); grp.position.set(0, b.h + 1.7, 0); grp.rotation.y = f.ry; b.g.add(grp);
  for (const s of [-1, 1]) { const t = new THREE.Mesh(new THREE.TorusGeometry(1.1, 0.34, 8, 14, Math.PI), M('#1b1b1b')); t.position.set(s * 1.15, 0.6, 0); t.rotation.z = Math.PI; t.castShadow = true; grp.add(t); }
}

// ===== Жители и точки =====
const NAMES = {
  babka: ['Бабуля Зинаида', 'Баба Глаша', 'Бабуля Нина', 'Бабуля Вера', 'Бабуля Тоня', 'Бабуля Рая', 'Бабуля Дуся'],
  hipster: ['Хипстер Тёма', 'Бариста Лера', 'Хипстер Гоша', 'Хипстер Яра', 'Хипстер Нео', 'Хипстер Бублик'],
  rybak: ['Рыбак Михалыч', 'Рыбак Петрович', 'Рыбачка Тоня', 'Рыбак Кузьмич', 'Рыбак Васян', 'Рыбачка Люба'],
  gopnik: ['Гопник Санёк', 'Гопник Жека', 'Гопник Малой', 'Гопник Хмурый', 'Гопник Лёха', 'Гопник Штырь'],
  biz: ['Бизнесмен Аркадий', 'Бизнесвумен Изольда', 'Бизнесмен Борис', 'Бизнесмен Глеб', 'Бизнесвумен Роза', 'Бизнесмен Тимур'],
  mayor: ['Мэр Гена', 'Мэр Изольда', 'Мэр Борис', 'Мэр Глафира', 'Мэр Олег'],
};
function npc(W, role, type, name, x, z, r, extra) { const n = Object.assign({ id: W.id + ':' + role + ':' + W.npcs.length, role, type, name, x, z, r: r || 8, island: W.id }, extra || {}); W.npcs.push(n); W.keep.push({ x, z }); return n; }
function lenders(W, counts, zone) {
  const off = ISLAND_ORDER.indexOf(W.id) * 2;
  for (const type in counts) for (let k = 0; k < counts[type]; k++) {
    let x = zone.x, z = zone.z, tries = 0;
    do { const a = rnd() * TAU, d = zone.r0 + rnd() * (zone.r1 - zone.r0); x = zone.x + Math.cos(a) * d; z = zone.z + Math.sin(a) * d; } while ((heightAt(x, z) < 1.3 || inBox(x, z, 3) || pathMask(x, z) > 0.5 || Math.hypot(x - W.cfg.town.x, z - W.cfg.town.z) < 30) && tries++ < 80);
    const rich = type === 'biz' || type === 'mayor';
    npc(W, 'lender', type, NAMES[type][(off + k) % NAMES[type].length], x, z, zone.wander || 9, { wallet: rich ? 4000 + ri(0, 8000) : 300 + ri(0, 2200) });
  }
}
function spot(W, kind, x, z, r, extra) { const s = Object.assign({ kind, x, z, r: r || 2.6 }, extra || {}); W.spots.push(s); W.keep.push({ x, z }); return s; }
function item(W, kind, x, z, extra) { const it = Object.assign({ kind, x, z, y: groundAt(x, z), taken: false, t: 0 }, extra || {}); W.items.push(it); return it; }
function prop(W, type, x, z, extra) { return spawnProp(type, x, z, extra); }
function genHouses(W, n, pal) {
  const t = W.cfg.town; let made = 0, tries = 0;
  while (made < n && tries++ < 4000) {
    const a = rnd() * TAU, d = 46 + rnd() * 36, x = t.x + Math.cos(a) * d, z = t.z + Math.sin(a) * d, w = 8 + rnd() * 3, dd = 7 + rnd() * 2.5;
    if (inBox(x, z, 7) || heightAt(x, z) < 1.3) continue;
    let bad = false;
    for (const c of [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 0]]) if (pathMask(x + c[0] * (w / 2 + 1.5), z + c[1] * (dd / 2 + 1.5)) > 0.2) bad = true;
    if (bad) continue;
    house(W, x, z, w, dd, 4 + rnd() * 2, pick(pal.walls), pick(pal.roofs));
    made++;
  }
}
const HOUSE_PAL = {
  brod: { walls: ['#ffd6a5', '#ffadad', '#caffbf', '#9bf6ff', '#fdffb6', '#ffc6ff', '#bde0fe'], roofs: ['#e63946', '#f4a261', '#2a9d8f', '#6d597a', '#bc4749'] },
  ryzhy: { walls: ['#e9c46a', '#f4a261', '#d4a373', '#ccd5ae'], roofs: ['#7f4f24', '#9c6644', '#582f0e', '#6f1d1f'] },
  ples: { walls: ['#f8f9fa', '#e9ecef', '#dee2e6', '#fff3bf'], roofs: ['#c1121f', '#2b2d42', '#495057', '#a4161a'] },
  sad: { walls: ['#fff0f3', '#ffe5ec', '#fde2e4', '#e8f5e9', '#fff9db'], roofs: ['#ff8fab', '#fb6f92', '#7fb77e', '#c8a2c8'] },
  palm: { walls: ['#fff1e6', '#fde4cf', '#ffedd8', '#e0fbfc'], roofs: ['#00a8e8', '#f77f00', '#2ec4b6', '#e63946'] },
  tuman: { walls: ['#a3b18a', '#bc6c25', '#dda15e', '#9a8c98'], roofs: ['#344e41', '#3a5a40', '#4a4e69', '#283618'] },
  law: { walls: ['#e6e1d6', '#d8d2c4', '#cfc7b4', '#efe9dc'], roofs: ['#6d6559', '#59544b', '#7a7264', '#4f4a42'] },
};

// ===== Поселения: имена, палитры, застройка =====
const w_NAME_A = ['Верхний', 'Нижний', 'Дальний', 'Кривой', 'Тихий', 'Мшистый', 'Ржавый', 'Старый', 'Новый', 'Гнилой', 'Крутой', 'Песчаный', 'Глубокий', 'Высокий', 'Сосновый', 'Берёзовый', 'Ивовый', 'Тёплый', 'Скрипучий', 'Полый', 'Кислый', 'Гарь', 'Поросший'];
const w_NAME_B = ['Дуб', 'Яр', 'Луг', 'Брод', 'Ольх', 'Груст', 'Лопух', 'Щавель', 'Гарь', 'Мох', 'Пень', 'Клин', 'Дол', 'Угол', 'Лес', 'Холм', 'Яма', 'Порог', 'Стык', 'Край', 'Завод', 'Мыс'];
const w_POP = { city: 500, town: 380, village: 320, hamlet: 300, camp: 300 };
const w_PAL_CITY = { walls: ['#b6b0a2', '#a7a193', '#c2b9a7', '#9fa4a4', '#aeaa9c', '#a49e93', '#bdb4a0'], roofs: ['#6e6a61', '#5f5c55', '#797468', '#666a6b', '#5a5750', '#736d60'] };
const w_PAL_VILL = { walls: ['#d8cdb8', '#c9b99c', '#cdbfae', '#bfae95', '#d2c6ae'], roofs: ['#8c5a3c', '#7a4b33', '#94604a', '#6f4630', '#82543a'] };
const w_PAL_IND = { walls: ['#9aa0a0', '#8b9295', '#a3a89f', '#8e9691'], roofs: ['#6b7377', '#5f676b', '#767b74', '#5a6165'] };

function w_name() { return pick(w_NAME_A) + ' ' + pick(w_NAME_B); }
function w_frontVec(nx, nz) { if (Math.abs(nx) > Math.abs(nz)) return nx > 0 ? 1 : 3; return nz > 0 ? 0 : 2; }
function w_houseRec(W, b, zone) { W.houses.push({ x: b.x, z: b.z, w: b.w, d: b.d, h: b.h, front: b.front, door: [b.door[0], b.door[1]], zone: zone || null, residents: [] }); }
function w_add(W, geo, col, sx, sy, sz, x, y, z, ry, rx, rz) { if (!W.batch) W.batch = makeBatch(); W.batch.add(geo, col, sx, sy, sz, x, y, z, ry, rx, rz); }
function w_lamp(W, x, z, zone) {
  const l = { x, z, zone: zone || null, on: true, broken: false };
  W.lamps.push(l); if (zone) zone.lamps.push(l); W.keep.push({ x, z });
  return l;
}
// двор / квартал со щитком
function w_zone(W, name, x, z) {
  const zn = { id: W.id + ':z' + W.zones.length, name, power: true, sw: { x, z }, lamps: [] };
  W.zones.push(zn);
  const y = heightAt(x, z);
  w_add(W, GEO.box, '#8d9299', 0.5, 1.5, 0.35, x, y + 1.15, z, 0);
  w_add(W, GEO.box, '#5d646b', 0.36, 0.5, 0.14, x, y + 1.35, z + 0.24, 0);
  spot(W, 'switch', x, z, 2, { zone: zn });
  return zn;
}
// улица с фонарями
function w_street(W, x0, z0, x1, z1, w, zone) {
  W.paths.push({ x0, z0, x1, z1, w });
  const len = Math.hypot(x1 - x0, z1 - z0); if (len < 6) return;
  const ux = (x1 - x0) / len, uz = (z1 - z0) / len, step = 23, n = Math.floor(len / step);
  for (let s = 1; s < n; s++) {
    const t = s * step / len, side = (s % 2) ? 1 : -1;
    const x = x0 + (x1 - x0) * t + uz * side * (w + 1.6), z = z0 + (z1 - z0) * t - ux * side * (w + 1.6);
    if (heightAt(x, z) < 0.9 || inBox(x, z, 1.2)) continue;
    w_lamp(W, x, z, zone);
  }
}
// дом в общем пакете (1 draw call на весь остров)
function w_bldg(W, x, z, w, d, h, pal, front, opt) {
  opt = opt || {};
  if (inBox(x, z, 1.5)) return null;
  const y0 = heightAt(x, z);
  const wall = opt.wall || pick(pal.walls), roof = opt.roof || pick(pal.roofs);
  const B = W.batch;
  B.add(GEO.box, '#8d857a', w + 0.6, 0.5, d + 0.6, x, y0 + 0.25, z, 0);
  B.add(GEO.rbox, wall, w, h, d, x, y0 + h / 2, z, 0);
  const rh = opt.roofH === undefined ? 2.6 : opt.roofH;
  if (rh > 0.25) {
    B.add(GEO.box, roof, w + 1.0, 0.26, d + 1.0, x, y0 + h + 0.13, z, 0);
    B.add(GEO.pyr, roof, (w + 1.6) / 1.41421, rh, (d + 1.6) / 1.41421, x, y0 + h + 0.26 + rh / 2, z, 0);
  } else B.add(GEO.box, roof, w + 0.8, 0.4, d + 0.8, x, y0 + h + 0.2, z, 0);
  const f = FRONT[front], off = (front % 2 === 0 ? d : w) / 2;
  B.add(GEO.box, opt.door || '#6b4a34', 1.25, 2.15, 0.2, x + f.nx * (off + 0.06), y0 + 1.07, z + f.nz * (off + 0.06), f.ry);
  const door = [x + f.nx * (off + 1.8), z + f.nz * (off + 1.8)];
  const hw = (front % 2 === 0 ? w : d) / 2 - 1.3;
  const rows = h > 16 ? Math.floor((h - 3) / 3.3) : 1;
  for (let r = 0; r < rows; r++) for (const l of [-1, 1]) {
    W.win.push({ x: x + f.nx * (off + 0.09) + f.tx * l * hw, y: y0 + 2.4 + r * 3.3, z: z + f.nz * (off + 0.09) + f.tz * l * hw, ry: f.ry, sx: 1.1, sy: 1.25 });
  }
  if (opt.chimney) B.add(GEO.box, '#a5643c', 0.7, 1.9, 0.7, x + w * 0.22, y0 + h + rh * 0.5 + 0.9, z - d * 0.18, 0);
  addBox(W, x, z, w, d, h + rh + 0.4);
  const rec = { x, z, w, d, h, front, door };
  w_houseRec(W, rec, opt.zone);
  return rec;
}
// высотка
function w_tower(W, x, z, w, d, h, pal, zone) {
  const o = { zone, wall: pal.walls[0], roof: pal.roofs[0], roofH: 0, door: '#5c5348' };
  const b = w_bldg(W, x, z, w, d, h, pal, frontTo(x, z, W.cfg.town.x, W.cfg.town.z), o);
  if (!b) return null;
  const y0 = heightAt(x, z);
  W.batch.add(GEO.rbox, pal.walls[1], w * 0.62, 2.6, d * 0.62, x, y0 + h + 1.3, z, 0);
  W.batch.add(GEO.box, pal.roofs[1], w * 0.7, 0.5, d * 0.7, x, y0 + h + 2.85, z, 0);
  W.batch.add(GEO.box, '#8d9299', 1.1, 1.4, 1.1, x + w * 0.2, y0 + h + 3.7, z - d * 0.2, 0);
  return b;
}
// квартал: сетка улиц и дома по краям ячеек
function w_block(W, x0, x1, z0, z1, st, pal, opt) {
  opt = opt || {};
  const zone = opt.zone, sw = opt.sw || 2.3;
  const nx = Math.max(1, Math.round((x1 - x0) / st)), nz = Math.max(1, Math.round((z1 - z0) / st));
  for (let i = 0; i <= nx; i++) { const x = x0 + (x1 - x0) * i / nx; w_street(W, x, z0, x, z1, sw, zone); }
  for (let j = 0; j <= nz; j++) { const z = z0 + (z1 - z0) * j / nz; w_street(W, x0, z, x1, z, sw, zone); }
  const inset = opt.inset === undefined ? 2.6 : opt.inset;
  for (let i = 0; i < nx; i++) for (let j = 0; j < nz; j++) {
    const ax0 = x0 + (x1 - x0) * i / nx + inset, ax1 = x0 + (x1 - x0) * (i + 1) / nx - inset;
    const az0 = z0 + (z1 - z0) * j / nz + inset, az1 = z0 + (z1 - z0) * (j + 1) / nz - inset;
    if (ax1 - ax0 < 10 || az1 - az0 < 10) continue;
    const bw = Math.min(11, (ax1 - ax0) / 2 - 1.6), bd = Math.min(10, (az1 - az0) / 2 - 1.6);
    if (bw < 4.5 || bd < 4.5) continue;
    const h = opt.h ? opt.h[0] + rnd() * (opt.h[1] - opt.h[0]) : 7 + rnd() * 4;
    const mx = (ax0 + ax1) / 2, mz = (az0 + az1) / 2, g = 0.9;
    w_bldg(W, mx - bw / 2 - g, mz - bd / 2 - g, bw, bd, h, pal, 3, { zone });
    w_bldg(W, mx + bw / 2 + g, mz - bd / 2 - g, bw, bd, h, pal, 1, { zone });
    w_bldg(W, mx - bw / 2 - g, mz + bd / 2 + g, bw, bd, h, pal, 3, { zone });
    w_bldg(W, mx + bw / 2 + g, mz + bd / 2 + g, bw, bd, h, pal, 1, { zone });
  }
}
// ===== План поселений =====
function w_settlePlan(W) {
  const cfg = W.cfg, R = cfg.R, out = [];
  if (W.id === 'brod') out.push({ kind: 'city', x: 0, z: 0, r: 150, name: 'Солнечный Брод' });
  else if (W.id === 'law') out.push({ kind: 'town', x: 0, z: 0, r: 54, name: 'Правовая Столица' });
  else out.push({ kind: 'town', x: cfg.town.x, z: cfg.town.z, r: 46, name: null });
  const kinds = ['village', 'village', 'village', 'hamlet', 'hamlet', 'town', 'camp', 'village', 'hamlet'];
  const n = cfg.settles || 4, used = out.map(o => ({ x: o.x, z: o.z }));
  for (let i = 0; i < n; i++) {
    let x = 0, z = 0, ok = false, tries = 0;
    while (!ok && tries++ < 500) {
      const a = rnd() * TAU, d = 115 + Math.sqrt(rnd()) * (R - 200);
      x = Math.cos(a) * d; z = Math.sin(a) * d;
      if (heightAt(x, z) < 2.4) continue;
      if (Math.hypot(x, z) < 200) continue;
      if (pathMask(x, z) > 0.05) continue;
      if (inBox(x, z, 14)) continue;
      let bad = false;
      for (const u of used) if (Math.hypot(x - u.x, z - u.z) < 115) { bad = true; break; }
      if (bad) continue;
      ok = true;
    }
    if (!ok) continue;
    used.push({ x, z });
    const kind = kinds[i % kinds.length];
    out.push({ kind, x, z, r: kind === 'town' ? 52 : kind === 'village' ? 36 : kind === 'hamlet' ? 22 : 14, name: null });
  }
  return out;
}
// ===== Небольшое поселение =====
function w_small(W, s) {
  const pal = s.kind === 'town' ? w_PAL_VILL : w_PAL_VILL;
  const zone = w_zone(W, s.name, s.x + s.r * 0.62, s.z - s.r * 0.62);
  if (s.kind === 'camp') {
    for (let i = 0; i < 3; i++) {
      const a = rnd() * TAU, d = 4 + rnd() * (s.r - 5), x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
      tent(W, x, z);
    }
    campfire(W, s.x, s.z);
    spot(W, 'camp', s.x, s.z, 2.4);
    s.anchors.push({ kind: 'fire', x: s.x, z: s.z, r: 3 });
    s.anchors.push({ kind: 'home', x: s.x, z: s.z, r: 4 });
    spot(W, 'home', s.x + 6, s.z, 2.2);
    spot(W, 'bench', s.x - 5, s.z + 4, 2.4);
    return;
  }
  const a = rnd() * TAU, L = s.r * 1.7, ux = Math.cos(a), uz = Math.sin(a);
  const x0 = s.x - ux * L / 2, z0 = s.z - uz * L / 2, x1 = s.x + ux * L / 2, z1 = s.z + uz * L / 2;
  w_street(W, x0, z0, x1, z1, 2.6, zone);
  const n = s.kind === 'town' ? 7 : s.kind === 'village' ? 6 : 4;
  for (let i = 0; i < n; i++) {
    const t = (i + 0.5) / n, px = x0 + (x1 - x0) * t, pz = z0 + (z1 - z0) * t;
    for (const side of [-1, 1]) {
      const off = 9 + rnd() * 2;
      const bx = px + uz * side * off, bz = pz - ux * side * off;
      const w = 8 + rnd() * 3, d = 7 + rnd() * 2, h = 4.2 + rnd() * 2.4;
      const front = w_frontVec(-side * uz, side * ux);
      w_bldg(W, bx, bz, w, d, h, pal, front, { zone, chimney: rnd() < 0.6 });
    }
  }
  // сарай
  { const a2 = rnd() * TAU, d = s.r * 0.5, x = s.x + Math.cos(a2) * d, z = s.z + Math.sin(a2) * d;
    w_bldg(W, x, z, 5, 4, 2.8, pal, frontTo(x, z, s.x, s.z), { zone, roofH: 1.4 }); }
  s.anchors.push({ kind: 'home', x: s.x, z: s.z, r: 5 });
  s.anchors.push({ kind: 'work', x: s.x + Math.cos(a + 1.5) * s.r * 0.6, z: s.z + Math.sin(a + 1.5) * s.r * 0.6, r: 5 });
  s.anchors.push({ kind: 'bench', x: x0 + (x1 - x0) * 0.3, z: z0 + (z1 - z0) * 0.3, r: 3 });
  if (s.kind !== 'hamlet') s.anchors.push({ kind: 'market', x: s.x + Math.cos(a - 1.5) * s.r * 0.55, z: s.z + Math.sin(a - 1.5) * s.r * 0.55, r: 4 });
  // точки досуга
  const set = s.kind === 'town' ? [['shop', 2], ['bar', 1], ['bench', 2], ['work', 2], ['garage', 1], ['table', 1], ['home', 1]]
    : s.kind === 'village' ? [['bench', 2], ['work', 1], ['shop', 1], ['home', 1], ['forest', 1], ['table', 1]]
    : [['bench', 1], ['work', 1], ['home', 1], ['forest', 1]];
  for (const sp of set) for (let k = 0; k < sp[1]; k++) w_spotAt(W, s, sp[0], sp[0] === 'work' ? { job: s.kind === 'town' ? 'office' : 'fish' } : (sp[0] === 'shop' ? { shop: 'lavka' } : null));
}
// случайная точка внутри поселения
function w_spotAt(W, s, kind, extra) {
  for (let k = 0; k < 60; k++) {
    const a = rnd() * TAU, d = Math.sqrt(rnd()) * s.r * 0.9;
    const x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
    if (heightAt(x, z) < 1.3) continue;
    if (inBox(x, z, 2.6)) continue;
    return spot(W, kind, x, z, 2.8, extra || null);
  }
  return null;
}
// средний жилой дом: плоская крыша и надстройка
function w_mid(W, x, z, w, d, h, pal, zone) {
  const o = { zone, wall: pick(pal.walls), roof: pick(pal.roofs), roofH: 0, door: '#5c5348' };
  const b = w_bldg(W, x, z, w, d, h, pal, frontTo(x, z, W.cfg.town.x, W.cfg.town.z), o);
  if (!b) return null;
  const y0 = heightAt(x, z);
  W.batch.add(GEO.box, pal.roofs[1], w + 0.8, 0.4, d + 0.8, x, y0 + h + 0.2, z, 0);
  W.batch.add(GEO.rbox, pal.walls[2], w * 0.45, 2.4, d * 0.45, x + w * 0.12, y0 + h + 1.6, z, 0);
  W.batch.add(GEO.box, '#8d9299', 1.0, 1.3, 1.0, x - w * 0.22, y0 + h + 1.05, z + d * 0.2, 0);
  return b;
}
// пригород: кольцо улиц и отдельные дома с садами
function w_suburb(W, cx, cz, zone) {
  const n = 13, rr = 186;
  for (let i = 0; i < n; i++) {
    const a0 = i / n * TAU, a1 = (i + 1) / n * TAU;
    const x0 = cx + Math.cos(a0) * rr, z0 = cz + Math.sin(a0) * rr, x1 = cx + Math.cos(a1) * rr, z1 = cz + Math.sin(a1) * rr;
    w_street(W, x0, z0, x1, z1, 2.4, zone);
    let nx = -(z1 - z0), nz = (x1 - x0); const l = Math.hypot(nx, nz); nx /= l; nz /= l;
    for (let k = 0; k < 3; k++) {
      const t = (k + 0.5) / 3, px = x0 + (x1 - x0) * t, pz = z0 + (z1 - z0) * t, side = k % 2 ? 1 : -1;
      const bx = px + nx * side * 12, bz = pz + nz * side * 12;
      w_bldg(W, bx, bz, 9 + rnd() * 3, 7 + rnd() * 2, 5 + rnd() * 2.5, w_PAL_VILL, w_frontVec(-side * nx, -side * nz), { zone, chimney: rnd() < 0.5 });
    }
  }
}
// ===== Мегаполис =====
function w_megapolis(W, s) {
  const cx = s.x, cz = s.z;
  const zC = w_zone(W, 'Центральный квартал', cx + 62, cz - 60);
  const zN = w_zone(W, 'Северный квартал', cx - 58, cz - 118);
  const zW = w_zone(W, 'Западный квартал', cx - 118, cz + 4);
  const zE = w_zone(W, 'Восточный квартал', cx + 118, cz - 8);
  const zS = w_zone(W, 'Южный квартал', cx + 2, cz + 118);
  const zI = w_zone(W, 'Промзона', cx - 128, cz + 96);
  const zM = w_zone(W, 'Рынок', cx + 104, cz + 62);
  const zP = w_zone(W, 'Набережная', cx + 178, cz + 6);
  // магистрали
  w_street(W, cx - 158, cz - 20, cx + 176, cz - 20, 3.6, zC);
  w_street(W, cx - 60, cz - 148, cx - 60, cz + 148, 3.2, zN);
  w_street(W, cx - 142, cz - 126, cx + 142, cz - 126, 2.6, zN);
  w_street(W, cx - 142, cz + 124, cx + 142, cz + 124, 2.6, zS);
  w_street(W, cx + 142, cz - 126, cx + 142, cz + 124, 2.6, zE);
  w_street(W, cx - 142, cz - 126, cx - 142, cz + 124, 2.6, zW);
  // набережная вдоль реки
  const rv = W.cfg.river;
  if (rv) for (let z = -96; z < 96; z += 32) {
    const x1 = riverX(rv, z) - 17, x2 = riverX(rv, z + 32) - 17;
    w_street(W, cx + x1, cz + z, cx + x2, cz + z + 32, 3.2, zP);
  }
  // средние высотки в кольце центра
  const mid = [[-34, -40, 22, 18, 26], [-56, -14, 18, 16, 15], [78, 8, 18, 16, 17], [-84, 22, 17, 15, 13], [30, 62, 18, 16, 12], [-20, -84, 18, 15, 14], [104, -64, 16, 14, 12], [-116, -44, 16, 14, 11]];
  for (const m of mid) w_mid(W, cx + m[0], cz + m[1], m[2], m[3], m[4], w_PAL_CITY, zC);
  // жилые кварталы
  w_block(W, cx - 140, cx - 88, cz - 56, cz + 14, 22, w_PAL_CITY, { zone: zW, h: [8, 16] });
  w_block(W, cx - 76, cx + 34, cz - 142, cz - 98, 22, w_PAL_CITY, { zone: zN, h: [10, 20] });
  w_block(W, cx + 46, cx + 138, cz - 92, cz - 28, 22, w_PAL_CITY, { zone: zE, h: [10, 22] });
  w_block(W, cx - 32, cx + 28, cz + 58, cz + 120, 24, w_PAL_CITY, { zone: zS, h: [6, 11] });
  w_block(W, cx + 46, cx + 92, cz + 74, cz + 108, 24, w_PAL_CITY, { zone: zE, h: [7, 12] });
  w_block(W, cx - 140, cx - 96, cz - 96, cz - 62, 22, w_PAL_CITY, { zone: zW, h: [7, 13] });
  // пригород: кольцо частных домов
  const zSub = w_zone(W, 'Пригород', cx + 186, cz + 30);
  w_suburb(W, cx, cz, zSub);
  // высотки в центре
  const towers = [[-30, -70, 18, 18, 74], [14, -78, 20, 16, 88], [56, -56, 16, 16, 52], [-64, -30, 16, 16, 44],
    [-60, 62, 16, 16, 38], [48, 66, 17, 15, 34], [96, -14, 20, 18, 46], [-108, -72, 15, 15, 40]];
  for (const t of towers) w_tower(W, cx + t[0], cz + t[1], t[2], t[3], t[4], w_PAL_CITY, zC);
  // промзона: склады и цистерны
  for (let i = 0; i < 6; i++) {
    const x = cx - 120 + (i % 2) * 44, z = cz + 78 + Math.floor(i / 2) * 28;
    w_bldg(W, x, z, 34, 20, 9, w_PAL_IND, frontTo(x, z, cx, cz), { zone: zI, roofH: 1.6 });
  }
  for (let i = 0; i < 4; i++) {
    const x = cx - 118 + i * 17, z = cz + 122;
    const y = heightAt(x, z);
    w_add(W, GEO.cap, '#9aa0a0', 6.4, 7.5, 6.4, x, y + 3.75, z, 0);
    w_add(W, GEO.cyl, '#7f868a', 3.4, 0.5, 3.4, x, y + 7.6, z, 0);
    W.circles.push({ x, z, r: 3.2 });
  }
  // рынок
  w_bldg(W, cx + 104, cz + 62, 26, 16, 5.5, w_PAL_CITY, frontTo(cx + 104, cz + 62, cx, cz), { zone: zM, roofH: 1.4 });
  for (let i = 0; i < 8; i++) {
    const x = cx + 74 + (i % 4) * 12, z = cz + 88 + Math.floor(i / 4) * 11;
    const y = heightAt(x, z);
    w_add(W, GEO.box, '#c8b98f', 4.4, 1.1, 2.3, x, y + 0.55, z, 0);
    w_add(W, GEO.box, i % 2 ? '#b05f4a' : '#7d8a72', 5.0, 0.16, 2.9, x, y + 2.45, z, 0);
    W.circles.push({ x, z, r: 1.1 });
  }
  // ТЦ, клуб, гараж, автовокзал, таксопарк, больница, офис
  w_bldg(W, cx + 66, cz + 42, 34, 22, 12, w_PAL_CITY, frontTo(cx + 66, cz + 42, cx, cz), { zone: zE, roofH: 1.0 });
  w_bldg(W, cx - 98, cz + 44, 26, 18, 8, w_PAL_CITY, frontTo(cx - 98, cz + 44, cx, cz), { zone: zW, roofH: 1.2 });
  w_bldg(W, cx - 40, cz + 96, 22, 14, 5, w_PAL_IND, frontTo(cx - 40, cz + 96, cx, cz), { zone: zS, roofH: 0.8 });
  w_bldg(W, cx + 70, cz - 120, 24, 14, 7, w_PAL_CITY, frontTo(cx + 70, cz - 120, cx, cz), { zone: zN, roofH: 1.2 });
  w_bldg(W, cx + 120, cz + 40, 18, 12, 5, w_PAL_IND, frontTo(cx + 120, cz + 40, cx, cz), { zone: zE, roofH: 0.8 });
  w_bldg(W, cx - 42, cz + 130, 24, 16, 9, w_PAL_CITY, frontTo(cx - 42, cz + 130, cx, cz), { zone: zS, roofH: 1.0 });
  w_bldg(W, cx - 26, cz - 28, 16, 12, 8, w_PAL_CITY, frontTo(cx - 26, cz - 28, cx, cz), { zone: zC, roofH: 1.0 });
  // спортплощадка
  { const x = cx + 100, z = cz + 20, y = heightAt(x, z);
    w_add(W, GEO.box, '#7d8a72', 34, 0.22, 22, x, y + 0.12, z, 0);
    for (const s of [-1, 1]) { w_add(W, GEO.box, '#f4f1e8', 0.3, 2.4, 0.3, x + s * 16, y + 1.2, z - 10, 0); w_add(W, GEO.box, '#f4f1e8', 0.3, 2.4, 0.3, x + s * 16, y + 1.2, z + 10, 0); }
    s.anchors.push({ kind: 'sport', x, z, r: 14 }); }
  // сквер
  { const x = cx - 100, z = cz + 62, y = heightAt(x, z);
    w_add(W, GEO.box, '#8a9a63', 26, 0.18, 18, x, y + 0.1, z, 0);
    for (let i = 0; i < 4; i++) w_bldg(W, x - 9 + i * 6, z - 7, 3.4, 1.2, 0.9, w_PAL_CITY, 0, { zone: zW });
  }
  // точки мегаполиса
  spot(W, 'square', cx, cz, 4.5);
  spot(W, 'bar', cx + 60, cz + 36, 3.4);
  spot(W, 'club', cx - 98, cz + 44, 3.6);
  spot(W, 'mall', cx + 66, cz + 42, 3.6);
  spot(W, 'slots', cx - 92, cz + 52, 3);
  spot(W, 'dance', cx - 104, cz + 38, 3.2);
  spot(W, 'tv', cx - 92, cz + 38, 3);
  spot(W, 'hookah', cx - 104, cz + 50, 3);
  spot(W, 'darts', cx - 88, cz + 46, 3);
  spot(W, 'pool', cx - 96, cz + 34, 3);
  spot(W, 'shop', cx + 104, cz + 62, 3.4, { shop: 'market' });
  spot(W, 'shop', cx + 96, cz + 58, 3, { shop: 'market' });
  spot(W, 'shop', cx + 112, cz + 58, 3, { shop: 'market' });
  spot(W, 'shop', cx + 66, cz + 34, 3, { shop: 'mall' });
  spot(W, 'garage', cx - 40, cz + 96, 3.4);
  spot(W, 'work', cx - 26, cz - 20, 3.2, { job: 'office' });
  spot(W, 'work', cx + 120, cz + 40, 3.2, { job: 'taxi' });
  spot(W, 'work', cx - 42, cz + 130, 3.2, { job: 'amb' });
  spot(W, 'work', cx + 70, cz - 120, 3.2, { job: 'bus' });
  spot(W, 'darknet', cx - 126, cz + 26, 3);
  spot(W, 'table', cx + 100, cz + 20, 3);
  spot(W, 'door', cx - 30, cz - 70, 2.6);
  spot(W, 'door', cx + 66, cz + 42, 2.6);
  for (let i = 0; i < 6; i++) { const z = -90 + i * 30; spot(W, 'bench', cx + riverX(rv, z) - 21, cz + z, 2.6); }
  s.anchors.push({ kind: 'home', x: cx, z: cz, r: 8 });
  s.anchors.push({ kind: 'market', x: cx + 104, z: cz + 62, r: 6 });
  s.anchors.push({ kind: 'work', x: cx - 26, z: cz - 28, r: 6 });
  s.anchors.push({ kind: 'bench', x: cx + riverX(rv, 0) - 21, z: cz, r: 6 });
  s.anchors.push({ kind: 'sport', x: cx + 100, z: cz + 20, r: 14 });
}
// ===== Сборка поселений =====
function w_buildSettlements(W) {
  W.settlements = [];
  const plan = w_settlePlan(W);
  for (const p of plan) {
    const s = { id: W.id + ':' + p.kind + ':' + W.settlements.length, name: p.name || w_name(), kind: p.kind, x: p.x, z: p.z, r: p.r, pop: w_POP[p.kind] || 320, anchors: [] };
    W.settlements.push(s);
    if (p.kind === 'city') w_megapolis(W, s); else w_small(W, s);
    // дорога от города к поселению
    if (p.kind !== 'city' && Math.hypot(p.x - W.cfg.town.x, p.z - W.cfg.town.z) > 120) {
      const a = Math.atan2(p.z - W.cfg.town.z, p.x - W.cfg.town.x);
      W.paths.push({ x0: W.cfg.town.x, z0: W.cfg.town.z, x1: p.x - Math.cos(a) * (p.r + 4), z1: p.z - Math.sin(a) * (p.r + 4), w: 2.6 });
    }
  }
}
// ===== Постоянные жители: кенты, боссы, продавцы, бармены, вышибалы, мать =====
function w_extraNpc(W) {
  const id = W.id, t = W.cfg.town;
  // кенты — на своих островах
  const kents = { sanych: ['brod', 'Санёк', 'gopnik'], timur: ['brod', 'Тимур', 'biz'], zhenya: ['sad', 'Женя', 'hipster'], mikhail: ['ryzhy', 'Михалыч', 'rybak'], olga: ['palm', 'Ольга', 'hipster'], petr: ['tuman', 'Пётр', 'gopnik'] };
  for (const k in kents) {
    const kk = kents[k]; if (kk[0] !== id) continue;
    const a = rnd() * TAU, d = 26 + rnd() * 16, x = t.x + Math.cos(a) * d, z = t.z + Math.sin(a) * d;
    npc(W, 'kent', kk[2], kk[1], x, z, 6, { kent: k });
  }
  // мать — у своего дома
  if (W.home) npc(W, 'mother', 'mom', 'Мама', W.home.x, W.home.z, 1.4);
  // работодатели
  const bosses = id === 'brod'
    ? [['office', -26, -22, 2], ['taxi', 120, 40, 2], ['amb', -42, 130, 2], ['bus', 70, -120, 2]]
    : [['office', t.x + 22, t.z - 18, 2], ['fish', t.x - 20, t.z + 22, 2]];
  const bnames = { office: 'Начальник', taxi: 'Таксист-начальник', amb: 'Главврач', bus: 'Диспетчер', fish: 'Рыбак-начальник' };
  const btype = { office: 'biz', taxi: 'taxist', amb: 'medic', bus: 'driver', fish: 'rybak' };
  for (const b of bosses) npc(W, 'boss', btype[b[0]], bnames[b[0]], b[1], b[2], 2.4, { job: b[0] });
  // продавцы
  const shopSpots = W.spots.filter(q => q.kind === 'shop' || q.kind === 'market');
  const shopNames = id === 'brod' ? ['market', 'mall', 'fish'] : ['market', 'lavka', 'ryba'];
  for (let i = 0; i < shopNames.length; i++) {
    if (!shopSpots.length) break;
    const sp = shopSpots[i % shopSpots.length];
    npc(W, 'clerk', 'clerk', shopNames[i] === 'market' ? 'Продавец' : 'Продавщица', sp.x, sp.z, 1.6, { shop: shopNames[i] });
  }
  // бармены и вышибалы — рядом с баром и клубом
  const bar = W.spots.find(q => q.kind === 'bar'), club = W.spots.find(q => q.kind === 'club');
  if (bar) npc(W, 'barman', 'barman', 'Бармен', bar.x, bar.z, 2);
  if (club) { npc(W, 'bouncer', 'bouncer', 'Вышибала', club.x - 3, club.z, 2); npc(W, 'barman', 'barman', 'Официант', club.x + 3, club.z, 2); }
  // дед с карманом полным мелочи
  npc(W, 'lender', 'starik', 'Дед Архип', t.x - 14, t.z - 26, 8, { wallet: 2600 });
  // рыбак у причала (если нет базового рыботорговца)
  if (!W.npcs.some(n => n.role === 'fishman') && W.ferry) npc(W, 'fishman', 'fishman', 'Рыботорговец', W.ferry.bx + W.piers[0].uz * 8, W.ferry.bz - W.piers[0].ux * 8, 1.6);
}
// ===== Пасхалки =====
function w_egg(W, x, z, kind, hint) {
  const id = 'egg' + (W.eggs ? W.eggs.length : 0);
  if (!W.eggs) W.eggs = [];
  W.eggs.push(id);
  spot(W, 'egg', x, z, 2.2, { id, kind, hint });
}
// ===== Укрытия от коллекторов (лесные палатки) =====
function w_hideouts(W, n) {
  W.hideouts = [];
  const R = W.cfg.R;
  for (let i = 0; i < n; i++) {
    let x = 0, z = 0, ok = false, tries = 0;
    while (!ok && tries++ < 1400) {
      const a = rnd() * TAU, d = 150 + Math.sqrt(rnd()) * (R - 250);
      x = Math.cos(a) * d; z = Math.sin(a) * d;
      if (heightAt(x, z) < 2.6) continue;
      if (pathMask(x, z) > 0.02) continue;
      if (inBox(x, z, 22)) continue;
      let bad = false;
      for (const h of W.hideouts) if (Math.hypot(x - h.x, z - h.z) < 95) { bad = true; break; }
      for (const s of W.settlements) if (Math.hypot(x - s.x, z - s.z) < s.r + 70) { bad = true; break; }
      if (bad) continue;
      let trees = 0;
      for (const t of W.trees) { if (Math.hypot(t.x - x, t.z - z) < 36) trees++; if (trees > 5) break; }
      if (trees < 3) continue;
      ok = true;
    }
    if (!ok) continue;
    const h = { id: W.id + ':hide' + i, x, z, r: 2.2, alive: true };
    W.hideouts.push(h);
    spot(W, 'hideout', x, z, 2.2, { id: h.id, hideout: h });
    const y = heightAt(x, z);
    w_add(W, GEO.pyr, '#3f5a3a', 2.0, 2.9, 2.0, x, y + 1.45, z, 0.6);
    w_add(W, GEO.box, '#31492f', 1.0, 1.5, 0.08, x + 1.9, y + 0.75, z + 0.2, 0.6);
    w_add(W, GEO.cap, '#7a5a44', 0.44, 1.5, 0.44, x + 2.4, y + 0.24, z - 0.9, 0.9, Math.PI / 2, 0);
    w_add(W, GEO.cap, '#5f6b52', 0.42, 1.2, 0.42, x + 2.5, y + 0.22, z - 2.1, 0.9, Math.PI / 2, 0);
    for (let k = 0; k < 5; k++) { const aa = k * 1.26; w_add(W, GEO.box, '#6b4a2e', 0.14, 0.14, 1.1, x + 2.4 + Math.cos(aa) * 0.3, y + 0.18, z + 1.6 + Math.sin(aa) * 0.3, aa, 0, Math.PI / 2); }
    for (let k = 0; k < 8; k++) { const aa = k * 0.9 + 0.4; w_add(W, GEO.ico0, '#6d5a4a', 0.4, 0.28, 0.4, x + 2.4 + Math.cos(aa) * 0.9, y + 0.11, z + 1.6 + Math.sin(aa) * 0.9, 0); }
    W.emitters.push({ kind: 'fire', x: x + 2.4, y: y + 0.3, z: z + 1.6, t: 0 });
    W.emitters.push({ kind: 'smoke', x: x + 2.4, y: y + 0.95, z: z + 1.6, t: 0, dark: true });
    W.circles.push({ x, z, r: 1.7 });
  }
}
// ===== Общая застройка острова =====
function populate(W) {
  const cfg = W.cfg, t = cfg.town, id = W.id, lm = {};
  W.addRoad = (x, z) => W.paths.push({ x0: t.x, z0: t.z, x1: x, z1: z, w: 1.8 });
  W.sq = { x: t.x, z: t.z, r: t.r }; W.spinners = [];
  W.batch = makeBatch();
  lm.mfo = bMfo(W, t.x + 40, t.z - 14, 0);
  npc(W, 'mfo', 'mfo', 'Дядя Борька', lm.mfo.door[0], lm.mfo.door[1], 1.2);
  lm.buyer = bSimple(W, t.x - 40, t.z + 9, 11, 8, 4.4, id === 'brod' ? '#ffb3c7' : '#b7e4c7', id === 'brod' ? '#ff6b9d' : '#40916c', 1, id === 'brod' ? 'ЦВЕТОЧНАЯ ЛАВКА' : 'СКУПЩИК', { awn: id === 'brod' ? ['#ffffff', '#ff6b9d'] : ['#ffffff', '#40916c'] });
  npc(W, 'buyer', 'florist', id === 'brod' ? 'Флорист' : 'Скупщик', lm.buyer.door[0], lm.buyer.door[1], 1.2);
  lm.hotel = bSimple(W, t.x + 42, t.z + 30, 12, 9, 7, '#ffe8a3', '#e76f51', 3, 'ГОСТИНИЦА');
  npc(W, 'hotel', 'clerk', 'Администратор', lm.hotel.door[0], lm.hotel.door[1], 1.2);
  lm.vendor = bSimple(W, t.x - 15, t.z + 15, 5.5, 4, 3.2, '#ffd166', '#ef476f', 2, 'ЛАВКА ДИМЫ', { chimney: false, roofH: 1.6, awn: ['#ef476f', '#ffffff'], signY: 3.0 });
  npc(W, 'vendor', 'vendor', 'Дима', lm.vendor.door[0], lm.vendor.door[1], 1.2);
  // доска объявлений
  { const x = t.x + 15, z = t.z - 15, g = new THREE.Group(); g.position.set(x, TOWN_Y, z); W.group.add(g);
    for (const s of [-1, 1]) part(GEO.box, M('#8a5a3c'), 0.18, 2.6, 0.18, s * 1.5, 1.3, 0, g, true);
    part(GEO.box, M('#c98f4e'), 3.3, 1.7, 0.12, 0, 1.75, 0, g, true);
    addSign(g, ['ОБЪЯВЛЕНИЯ'], 0, 2.95, 0.08, 0, 3.0, 0.55, { bg: '#fffaf0', color: '#7a1c1c', size: 60, h: 96 });
    for (let i = 0; i < 5; i++) part(GEO.box, M(['#ffffff', '#fff3b0', '#ffd6e0'][i % 3]), 0.5, 0.6, 0.02, -1.2 + i * 0.6, 1.75 + (i % 2) * 0.25 - 0.1, 0.08, g);
    addBox(W, x, z, 3.3, 0.4, 3); spot(W, 'board', x, z + 1.4, 2.4); W.addRoad(x, z + 2); }
  genHouses(W, cfg.houses, HOUSE_PAL[id]);
  lenders(W, id === 'brod' ? { babka: 4, hipster: 3, rybak: 3, gopnik: 3, biz: 1, mayor: 0 } : { babka: 2, hipster: 2, rybak: 2, gopnik: 2, biz: 1, mayor: 1 }, { x: t.x, z: t.z, r0: 34, r1: 74 });
  // причал парома: капитан, рыботорговец, точка ловли
  { const f = W.ferry, p = W.piers[0], lx = p.uz, lz = -p.ux;
    npc(W, 'captain', 'captain', 'Капитан парома', f.x - p.ux * 3, f.z - p.uz * 3, 0.8);
    spot(W, 'ferry', f.x, f.z, 3.2);
    const sx = f.bx + lx * 8, sz = f.bz + lz * 8;
    lm.fish = bSimple(W, sx, sz, 6, 4, 3, '#90e0ef', '#0077b6', frontTo(sx, sz, f.bx, f.bz), 'РЫБНЫЙ ПРИЧАЛ', { chimney: false, roofH: 1.5, awn: ['#0077b6', '#ffffff'], signY: 2.9 });
    npc(W, 'fishman', 'fishman', 'Рыботорговец', lm.fish.door[0], lm.fish.door[1], 1.2);
    spot(W, 'fish', p.x0 + p.ux * (p.len - 10) + lx * 1.2, p.z0 + p.uz * (p.len - 10) + lz * 1.2, 2.6, { water: [p.x0 + p.ux * (p.len + 4) + lx * 3, p.z0 + p.uz * (p.len + 4) + lz * 3] });
    W.keep.push({ x: f.bx, z: f.bz }); }
  // мусорные баки
  for (let i = 0; i < 9; i++) { const a = rnd() * TAU, d = 28 + rnd() * 34, x = t.x + Math.cos(a) * d, z = t.z + Math.sin(a) * d; if (heightAt(x, z) > 1.3 && !inBox(x, z, 1.5) && pathMask(x, z) < 0.3) { W.bins.push({ x, z, cd: 0 }); W.keep.push({ x, z }); } }
  ISLAND_CONTENT[id](W, lm);
  // поселения, дома, зоны, фонари
  w_buildSettlements(W);
  w_extraNpc(W);
}
