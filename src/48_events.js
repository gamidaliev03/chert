// ===== Случайные события, погода, пасхалки, видимая физика =====

// --- состояние модуля ---
const EV = {
  cur: null, t: 0, next: 55, n: 0, last: '', ready: false, inWorld: false, patched: false,
  wx: null, pud: [], pudMat: null, rain: null, rainT: 0, dropT: 0, dustT: 0, heat: 0, wind: 0, origEnv: null
};

// ===== Новые типы пропсов (дополняем общие таблицы физики) =====
const EV_PROP_TYPES = {
  fence: { def: { r: 0.55, hh: 0.65, m: 6, rest: 0.1, fric: 0.85, floats: 0, shape: 'box', stable: ['x', 'y', 'z'] }, col: '#a9713f' },
  dummy: { def: { r: 0.4, hh: 1.0, m: 4, rest: 0.2, fric: 0.7, floats: 0, shape: 'box', stable: ['x', 'y', 'z'] }, col: '#bc6c25' },
  snowman: { def: { r: 0.5, hh: 0.72, m: 5, rest: 0.15, fric: 0.85, floats: 0, shape: 'sphere' }, col: '#f7fbff' },
  watermelon: { def: { r: 0.44, hh: 0.42, m: 1.4, rest: 0.5, fric: 0.45, floats: 2, shape: 'sphere', breakAt: 13 }, col: '#3a7d44' },
  bottlebox: { def: { r: 0.5, hh: 0.46, m: 2.2, rest: 0.25, fric: 0.7, floats: 1.6, shape: 'box', stable: ['x', 'y', 'z'] }, col: '#a9713f' },
};
function ev_makePropMesh(type) {
  const g = new THREE.Group(), inner = new THREE.Group(); g.add(inner); g.userData.inner = inner;
  const P = (geo, mat, sx, sy, sz, x, y, z) => part(geo, mat, sx, sy, sz, x, y, z, inner, true);
  if (type === 'fence') {
    P(GEO.box, M('#a9713f'), 1.9, 0.12, 0.1, 0, 0.92, 0);
    P(GEO.box, M('#8a5a3c'), 1.9, 0.1, 0.09, 0, 0.55, 0);
    P(GEO.box, M('#7a4f33'), 0.16, 1.2, 0.14, -0.85, 0.6, 0);
    P(GEO.box, M('#7a4f33'), 0.16, 1.2, 0.14, 0.85, 0.6, 0);
  } else if (type === 'dummy') {
    P(GEO.box, M('#8a5a3c'), 0.14, 1.9, 0.14, 0, 0.95, 0);
    P(GEO.box, M('#bc6c25'), 0.62, 0.72, 0.26, 0, 1.35, 0);
    P(GEO.sphere, M('#f3d5b5'), 0.22, 0.22, 0.22, 0, 1.92, 0);
    P(GEO.box, M('#c9a06a'), 0.62, 0.1, 0.1, 0, 1.6, 0);
  } else if (type === 'snowman') {
    P(GEO.sphere, M('#f7fbff'), 0.52, 0.5, 0.52, 0, 0.25, 0);
    P(GEO.sphere, M('#f7fbff'), 0.38, 0.36, 0.38, 0, 0.68, 0);
    P(GEO.sphere, M('#f7fbff'), 0.26, 0.25, 0.26, 0, 1.0, 0);
    P(GEO.sphere, M('#2b2d42'), 0.05, 0.05, 0.05, -0.09, 1.02, 0.2);
    P(GEO.sphere, M('#2b2d42'), 0.05, 0.05, 0.05, 0.09, 1.02, 0.2);
    P(GEO.cone, M('#e07a3c'), 0.08, 0.28, 0.08, 0, 1.06, 0.14);
  } else if (type === 'watermelon') {
    P(GEO.sphere, M('#3a7d44'), 0.42, 0.4, 0.42, 0, 0, 0);
    P(GEO.cyl, M('#2b5f33'), 0.2, 0.2, 0.06, 0, 0.38, 0);
  } else if (type === 'bottlebox') {
    P(GEO.box, M('#a9713f'), 0.72, 0.5, 0.72, 0, 0, 0);
    for (let i = 0; i < 4; i++) {
      const a = i * 1.6;
      P(GEO.cyl, M('#2d6a4f'), 0.07, 0.09, 0.3, Math.cos(a) * 0.2, 0.34, Math.sin(a) * 0.2);
    }
  }
  return g;
}
if (typeof PROP_DEF !== 'undefined') {
  for (const k in EV_PROP_TYPES) if (!PROP_DEF[k]) PROP_DEF[k] = EV_PROP_TYPES[k].def;
  for (const k in EV_PROP_TYPES) if (typeof PROP_COL !== 'undefined' && !PROP_COL[k]) PROP_COL[k] = EV_PROP_TYPES[k].col;
}
if (typeof makePropMesh === 'function') {
  const ev_origMake = makePropMesh;
  makePropMesh = function (type) { return EV_PROP_TYPES[type] ? ev_makePropMesh(type) : ev_origMake(type); };
}

// ===== Деньги, предметы, навыки =====
function ev_money(n, why) {
  if (n <= 0) return;
  if (typeof earn === 'function') { earn(n, why || 'событие'); return; }
  G.cash = (G.cash || 0) + n;
}
function ev_spend(n, why) {
  if (n <= 0) return true;
  if (typeof pay === 'function') { const ok = pay(n, why || 'событие'); if (ok === false) { toast('Не хватает денег.', 'bad'); Snd.fail(); return false; } return true; }
  if ((G.cash || 0) < n) { toast('Не хватает денег.', 'bad'); Snd.fail(); return false; }
  G.cash -= n; return true;
}
function ev_item(kind, n) {
  if (typeof giveItem === 'function') { giveItem(kind, n); return; }
  G.inv = G.inv || {}; G.inv[kind] = (G.inv[kind] || 0) + n;
}
function ev_bag(kind, n) { G.bag = G.bag || {}; G.bag[kind] = (G.bag[kind] || 0) + n; }
function ev_xp(skill, n) { if (typeof xp === 'function') xp(skill, n); }
function ev_player() { return (typeof PL !== 'undefined' && PL) ? PL : null; }
function ev_seasonIdx() { return Math.floor(((((typeof ENV !== 'undefined' && ENV) ? ENV.season : 1) % 4) + 4) % 4); }

// ===== Мелочи мира =====
function ev_grp(W) { const g = new THREE.Group(); W.group.add(g); return g; }
function ev_box(g, col, sx, sy, sz, x, y, z, ry) { const m = part(GEO.box, M(col), sx, sy, sz, x, y, z, g, true); if (ry) m.rotation.y = ry; return m; }
function ev_sph(g, col, r, x, y, z, sy) { const m = part(GEO.sphere, M(col), r, sy === undefined ? r : r * sy, r, x, y, z, g, true); return m; }
function ev_cyl(g, col, r, h, x, y, z) { return part(GEO.cyl, M(col), r, h, r, x, y, z, g, true); }
function ev_cone(g, col, r, h, x, y, z) { return part(GEO.cone, M(col, { flatShading: true }), r, h, r, x, y, z, g, true); }
function ev_person(g, o) {
  const p = new THREE.Group();
  p.position.set(o.x, o.y || 0, o.z);
  p.rotation.y = o.ry || 0;
  const sc = o.sc || 1;
  part(GEO.box, M(o.top || '#4a5d7a'), 0.42 * sc, 0.62 * sc, 0.26 * sc, 0, 1.06 * sc, 0, p, true);
  part(GEO.sphere, M(o.skin || '#e8bd8f'), 0.19 * sc, 0.2 * sc, 0.19 * sc, 0, 1.56 * sc, 0, p, true);
  for (const s of [-1, 1]) part(GEO.box, M(o.pants || '#2b2d42'), 0.16 * sc, 0.72 * sc, 0.16 * sc, s * 0.12 * sc, 0.38 * sc, 0, p, true);
  for (const s of [-1, 1]) part(GEO.box, M(o.top || '#4a5d7a'), 0.12 * sc, 0.55 * sc, 0.12 * sc, s * 0.28 * sc, 1.05 * sc, 0, p, true);
  g.add(p);
  return p;
}
function ev_spotOpen(W, r0, r1) {
  const pl = ev_player();
  const cx = pl ? pl.x : W.cfg.town.x, cz = pl ? pl.z : W.cfg.town.z;
  for (let i = 0; i < 80; i++) {
    const a = rand(0, TAU), d = rand(r0, r1);
    const x = cx + Math.cos(a) * d, z = cz + Math.sin(a) * d;
    if (heightAt(x, z) > 1.1 && !inBox(x, z, 2)) return { x: x, z: z };
  }
  return { x: W.cfg.town.x + rand(-8, 8), z: W.cfg.town.z + rand(-8, 8) };
}
function ev_spotRoad(W) {
  const paths = W.paths || [];
  for (let i = 0; i < 60; i++) {
    if (!paths.length) break;
    const p = paths[Math.floor(rand(0, paths.length))];
    const t = rand(0.15, 0.85);
    const x = p.x0 + (p.x1 - p.x0) * t, z = p.z0 + (p.z1 - p.z0) * t;
    if (heightAt(x, z) > 1.05) return { x: x, z: z };
  }
  return ev_spotOpen(W, 10, 40);
}
function ev_spotWater(W) {
  const L = W.cfg.lake || W.cfg.swamp;
  for (let i = 0; i < 300; i++) {
    if (L) {
      const a = rand(0, TAU), d = rand(L.r * 0.3, L.r * 0.9);
      const x = L.x + Math.cos(a) * d, z = L.z + Math.sin(a) * d;
      const h = heightAt(x, z);
      if (h < -0.6 && h > -2.6) return { x: x, z: z };
    }
    const a2 = rand(0, TAU), d2 = rand(24, W.HALF * 0.95);
    const x2 = Math.cos(a2) * d2, z2 = Math.sin(a2) * d2;
    if (heightAt(x2, z2) < -0.6) return { x: x2, z: z2 };
  }
  return ev_spotOpen(W, 20, 60);
}
function ev_clean(W, st) {
  if (!st) return;
  if (st.g && st.g.parent) {
    const sharedG = new Set(Object.values(GEO)), sharedM = new Set(Object.values(MATS));
    st.g.traverse(function (o) {
      if (o.geometry && !sharedG.has(o.geometry)) o.geometry.dispose();
      const ms = Array.isArray(o.material) ? o.material : (o.material ? [o.material] : []);
      for (const m of ms) if (!sharedM.has(m)) { if (m.map && m.map !== DETAIL && m.map !== COBBLE) m.map.dispose(); m.dispose(); }
    });
    st.g.parent.remove(st.g);
  }
  if (st.mat && st.mat.dispose) st.mat.dispose();
  if (st.em) { const i = W.emitters.indexOf(st.em); if (i >= 0) W.emitters.splice(i, 1); }
  if (st.em2) { const i = W.emitters.indexOf(st.em2); if (i >= 0) W.emitters.splice(i, 1); }
  if (st.crater && st.crater.parent) st.crater.parent.remove(st.crater);
}

// ===== Погода =====
const EV_HEAT_COL = C('#ffd9a0');
function ev_weatherStart(kind, dur) {
  const prev = (G.weather && G.weather.kind) || 'clear';
  EV.wx = { kind: kind, prev: prev, t: dur };
  G.weather.kind = kind;
  G.weather.t = dur + 60;
  const txt = {
    rain: 'Небо затянуло. Начинается дождь.', storm: 'Гроза! Лучше переждать под крышей.',
    fog: 'На остров наполз туман — видимость никакая.', snow: 'Пошёл снег. Зима наступила всерьёз.',
  };
  if (txt[kind]) notify(kind === 'storm' ? 'Гроза' : kind === 'rain' ? 'Дождь' : kind === 'fog' ? 'Туман' : 'Снег', txt[kind], 'info');
}
function ev_weatherEnd() {
  if (!EV.wx) return;
  const w = EV.wx; EV.wx = null;
  G.weather.kind = (w.prev && w.prev !== w.kind) ? w.prev : 'clear';
  G.weather.t = rand(25, 70);
  if (w.kind === 'rain' || w.kind === 'storm') { ev_makePuddles(); ev_makeRainbow(); }
  if (w.kind === 'snow') ev_clearPuddles();
  G.wx = G.wx || {};
  G.wx.heat = 0; G.wx.wind = 0;
}
function ev_weatherUpdate(dt) {
  G.wx = G.wx || {};
  const kk = EV.wx ? EV.wx.kind : '';
  G.wx.heat = kk === 'heat' ? 1 : 0;
  G.wx.wind = (kk === 'wind' || kk === 'snow') ? 1 : 0;
  if (!EV.wx) return;
  EV.wx.t -= dt;
  if (EV.wx.t <= 0) { ev_weatherEnd(); return; }
  G.weather.t = Math.max(G.weather.t, EV.wx.t + 40);
  const k = EV.wx.kind;
  // капли с крон деревьев во время дождя
  if ((k === 'rain' || k === 'storm') && W && W.trees && W.trees.length) {
    EV.dropT -= dt;
    if (EV.dropT <= 0) {
      EV.dropT = 0.06;
      const pl = ev_player();
      for (let i = 0; i < 4; i++) {
        const t = W.trees[Math.floor(Math.random() * W.trees.length)];
        if (pl && Math.abs(t.x - pl.x) > 26) continue;
        const h = heightAt(t.x, t.z);
        FX.norm.spawn(t.x + rand(-1.4, 1.4), h + 2.4 * (t.s || 1), t.z + rand(-1.4, 1.4), 0, -1.4, 0, 1.4, 0.07, 0.03, [0.72, 0.85, 0.95], null, 0.8, K_DROP, 9.8, 0);
      }
    }
  }
}
function ev_makePuddles() {
  if (!W) return;
  ev_clearPuddles();
  const cv = document.createElement('canvas'); cv.width = cv.height = 128;
  const g2 = cv.getContext('2d');
  const gr = g2.createRadialGradient(64, 64, 4, 64, 64, 62);
  gr.addColorStop(0, 'rgba(46,60,72,0.92)');
  gr.addColorStop(0.62, 'rgba(52,66,78,0.78)');
  gr.addColorStop(1, 'rgba(60,74,86,0)');
  g2.fillStyle = gr; g2.beginPath(); g2.arc(64, 64, 62, 0, TAU); g2.fill();
  g2.fillStyle = 'rgba(210,228,240,0.5)';
  g2.beginPath(); g2.ellipse(46, 44, 17, 8, -0.5, 0, TAU); g2.fill();
  const tex = new THREE.CanvasTexture(cv); tex.encoding = THREE.sRGBEncoding;
  const mat = EV.pudMat = new THREE.MeshBasicMaterial({ map: tex, transparent: true, depthWrite: false, opacity: 0, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 });
  const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
  const paths = W.paths || [];
  for (let i = 0; i < 18; i++) {
    let x = 0, z = 0, ok = false;
    if (paths.length && i % 2 === 0) {
      const p = paths[Math.floor(Math.random() * paths.length)];
      const t = rand(0.05, 0.95), l = rand(-p.w * 0.8, p.w * 0.8);
      const dx = p.x1 - p.x0, dz = p.z1 - p.z0, len = Math.hypot(dx, dz) || 1;
      x = p.x0 + dx * t - dz / len * l; z = p.z0 + dz * t + dx / len * l;
      ok = true;
    } else {
      const a = rand(0, TAU), d = rand(4, sq.r);
      x = sq.x + Math.cos(a) * d; z = sq.z + Math.sin(a) * d;
      ok = true;
    }
    if (!ok) continue;
    const h = groundAt(x, z);
    if (h < 0.3) continue;
    const m = new THREE.Mesh(GEO.circle, mat);
    m.position.set(x, h + 0.09, z);
    m.rotation.y = rand(0, TAU);
    m.scale.set(rand(1.1, 3.4), 1, rand(0.9, 2.6));
    m.renderOrder = 2;
    W.group.add(m);
    EV.pud.push({ m: m, t: 0, life: rand(70, 130) });
  }
}
function ev_clearPuddles() {
  for (const p of EV.pud) if (p.m && p.m.parent) p.m.parent.remove(p.m);
  EV.pud = [];
  if (EV.pudMat) { EV.pudMat.dispose(); EV.pudMat = null; }
}
function ev_updatePuddles(dt) {
  if (!EV.pud.length || !EV.pudMat) return;
  let t = 0;
  for (const p of EV.pud) { p.t += dt; t = Math.max(t, p.t); }
  const a = Math.min(0.62, t * 0.05) * clamp(1 - (t - 70) / 60, 0, 1);
  EV.pudMat.opacity = a;
  if (t > 140) ev_clearPuddles();
}
function ev_makeRainbow() {
  if (EV.rain) return;
  const cv = document.createElement('canvas'); cv.width = cv.height = 256;
  const g2 = cv.getContext('2d');
  const bands = ['#ff8f8f', '#ffc48f', '#ffe98f', '#a8f0a0', '#9fd8f5', '#c4a8f5', '#f5a8d0'];
  const R = 126, w = R / bands.length;
  for (let i = 0; i < bands.length; i++) {
    g2.beginPath(); g2.strokeStyle = bands[i]; g2.lineWidth = w + 1;
    g2.arc(128, 128, R - i * w, Math.PI, 0); g2.stroke();
  }
  const tex = new THREE.CanvasTexture(cv); tex.encoding = THREE.sRGBEncoding;
  const geo = new THREE.RingGeometry(R * 0.16, R, 72, 1, 0, Math.PI);
  const mat = new THREE.MeshBasicMaterial({ map: tex, transparent: true, depthWrite: false, side: THREE.DoubleSide, opacity: 0, fog: false });
  const mesh = new THREE.Mesh(geo, mat);
  mesh.frustumCulled = false;
  mesh.renderOrder = 4;
  scene.add(mesh);
  EV.rain = { mesh: mesh, mat: mat, geo: geo, t: 0, life: 30 };
}
function ev_updateRainbow(dt) {
  const r = EV.rain;
  if (!r) return;
  r.t += dt;
  const a = Math.min(1, r.t / 5) * clamp(1 - (r.t - 18) / 12, 0, 1);
  r.mat.opacity = a * 0.72;
  const dir = new THREE.Vector3(-U.sunDir.value.x, 0, -U.sunDir.value.z);
  if (dir.lengthSq() < 0.001) dir.set(0, 0, 1);
  dir.normalize();
  r.mesh.position.set(camera.position.x + dir.x * 260, camera.position.y - 26, camera.position.z + dir.z * 260);
  r.mesh.rotation.set(0, Math.atan2(-dir.x, -dir.z), 0);
  if (r.t > r.life) { scene.remove(r.mesh); r.geo.dispose(); r.mat.dispose(); EV.rain = null; }
}

// ===== События =====
const EV_DEFS = [
  {
    id: 'wallet', w: 10, dur: 85, title: 'Потерянный кошелёк', text: 'Кто-то обронил кошелёк на виду у всех. Найти бы побыстрее.',
    make: function (W) {
      const p = ev_spotRoad(W), g = ev_grp(W);
      ev_box(g, '#6b4a2f', 0.34, 0.24, 0.09, 0, 0.12, 0, 0.4);
      ev_box(g, '#4a3220', 0.3, 0.06, 0.1, 0, 0.25, 0, 0.4);
      g.position.set(p.x, groundAt(p.x, p.z) + 0.03, p.z);
      const em = { kind: 'spark', x: p.x, y: groundAt(p.x, p.z) + 0.35, z: p.z, t: 0 };
      W.emitters.push(em);
      return { g: g, em: em, x: p.x, z: p.z, done: false, val: 900 + ri(0, 1800) };
    },
    update: function (dt, st) {
      const pl = ev_player();
      if (!st.done && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 2.0) {
        st.done = true;
        ev_money(st.val, 'найденный кошелёк');
        toast('Ты подобрал чужой кошелёк. Деньги есть, совести нет.', 'gold');
        Snd.coin();
        fxBurst(FX.add, st.x, groundAt(st.x, st.z) + 0.5, st.z, 14, { r: 0.2, jv: 2, vy: [1, 3], life: [0.4, 0.9], s: [0.18, 0.05], c0: [2.2, 1.6, 0.5], a: 1, kind: K_SPARK, grav: 6 });
        if (st.g && st.g.parent) st.g.parent.remove(st.g);
      }
    }
  },
  {
    id: 'meteor', w: 8, dur: 90, title: 'Упавший метеорит', text: 'Что-то упало с неба и оставило дыру в земле. Редкая удача.',
    make: function (W) {
      const p = ev_spotOpen(W, 22, 60), g = ev_grp(W);
      const rock = ev_sph(g, '#3a2a22', 1.15, 0, 0, 0);
      const mat = new THREE.MeshBasicMaterial({ color: C('#ffb14d'), transparent: true, opacity: 0.55, fog: false });
      const glow = new THREE.Mesh(GEO.sphere, mat);
      glow.scale.setScalar(1.7); g.add(glow);
      g.position.set(p.x, groundAt(p.x, p.z) + 70, p.z);
      return { g: g, mat: mat, x: p.x, z: p.z, y0: groundAt(p.x, p.z), fall: 0, hit: false, done: false };
    },
    update: function (dt, st) {
      if (!st.hit) {
        st.fall += dt * 30;
        const k = Math.min(1, st.fall / 70);
        st.g.position.y = st.y0 + 70 - k * 70;
        st.g.rotation.y += dt * 2;
        if (k >= 1) {
          st.hit = true;
          st.g.position.y = st.y0 + 1.1;
          fxSparks(st.x, st.y0 + 1, st.z, 26, [2.4, 1.4, 0.4], [1.2, 0.3, 0.05]);
          fxDust(st.x, st.y0, st.z, 16, 1.8);
          Snd.bang();
          if (typeof CAM !== 'undefined' && CAM) CAM.shake = Math.max(CAM.shake || 0, 1.2);
          const cr = new THREE.Mesh(GEO.circle, new THREE.MeshBasicMaterial({ color: C('#3b3128'), transparent: true, opacity: 0.75, depthWrite: false }));
          cr.position.set(st.x, st.y0 + 0.05, st.z);
          cr.scale.set(3.4, 1, 3.4);
          W.group.add(cr);
          st.crater = cr;
          const em = { kind: 'fire', x: st.x, y: st.y0 + 1.4, z: st.z, t: 0 };
          W.emitters.push(em);
          st.em = em;
          notify('Метеорит!', 'Земля содрогнулась. Похоже, кто-то с небес прилетел.', 'gold');
        }
      } else {
        const pl = ev_player();
        if (!st.done && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 3.2) {
          st.done = true;
          ev_money(6000, 'метеорит');
          ev_xp('luck', 3);
          toast('Ты забрал метеорит. Такие вещи потом долго вспоминают.', 'gold');
          Snd.coinBig();
          if (st.crater && st.crater.parent) st.crater.parent.remove(st.crater);
          st.crater = null;
          if (st.g && st.g.parent) st.g.parent.remove(st.g);
        }
      }
    }
  },
  {
    id: 'ufo', w: 6, dur: 70, title: 'НЛО', text: 'Над островом зависла тарелка. Свет сверху — и все разбежались.',
    make: function (W) {
      const pl = ev_player();
      const cx = pl ? pl.x : W.cfg.town.x, cz = pl ? pl.z : W.cfg.town.z;
      const g = ev_grp(W);
      const dish = part(GEO.sphere, M('#8d99ae', { flatShading: true }), 6, 1.6, 6, 0, 0, 0, g, true);
      const dome = part(GEO.sphere, M('#4cc9f0', { flatShading: true }), 2.2, 1.2, 2.2, 0, 1.1, 0, g, true);
      const ring = part(new THREE.TorusGeometry(6.4, 0.28, 6, 24), M('#e9c46a'), 1, 1, 1, 0, 0.2, 0, g, true);
      ring.rotation.x = Math.PI / 2;
      const bmat = new THREE.MeshBasicMaterial({ color: C('#fff3c4'), transparent: true, opacity: 0.16, depthWrite: false, side: THREE.DoubleSide, fog: false });
      const beam = new THREE.Mesh(GEO.cone, bmat);
      beam.scale.set(4.5, 26, 4.5);
      beam.position.y = -13;
      g.add(beam);
      g.position.set(cx, groundAt(cx, cz) + 34, cz);
      const em = { kind: 'spark', x: cx, y: groundAt(cx, cz) + 34, z: cz, t: 0 };
      W.emitters.push(em);
      return { g: g, mat: bmat, em: em, ring: ring, dish: dish, dome: dome, beam: beam, x: cx, z: cz, t: 0, y0: groundAt(cx, cz) + 34 };
    },
    update: function (dt, st) {
      st.t += dt;
      st.g.position.y = st.y0 + Math.sin(st.t * 0.9) * 1.6;
      st.ring.rotation.z += dt * 1.4;
      const k = clamp((st.t - 8) / 6, 0, 1);
      st.beam.scale.set(4.5 * k, 26, 4.5 * k);
      st.mat.opacity = 0.16 * k;
      if (st.t > 12 && st.t < 22) {
        if (!st.scaredT || st.t - st.scaredT > 0.6) { st.scaredT = st.t; call('faunaScare', st.x, st.z, 16); }
        if (Math.random() < 0.25) Snd.whoosh();
      }
      if (st.t > 30 && !st.gone) {
        st.gone = true;
        ev_money(1500, 'НЛО');
        toast('НЛО улетело, оставив на земле монету. Странно, но деньги настоящие.', 'gold');
        Snd.coin();
      }
    }
  },
  {
    id: 'wedding', w: 7, dur: 80, title: 'Свадьба', text: 'У площади шумит свадьба. Невеста плачет, жених пьёт.',
    make: function (W) {
      const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
      const g = ev_grp(W);
      const x = sq.x + rand(-6, 6), z = sq.z + rand(-6, 6), y = groundAt(x, z);
      ev_person(g, { x: x - 1, z: z, y: y, top: '#f8f4ff', pants: '#f8f4ff', sc: 1.02 });
      ev_person(g, { x: x + 1, z: z, y: y, top: '#3b4a6b', pants: '#2b2d42' });
      ev_box(g, '#c1121f', 0.16, 2.4, 0.16, x - 3, y + 1.2, z);
      ev_box(g, '#c1121f', 0.16, 2.4, 0.16, x + 3, y + 1.2, z);
      ev_box(g, '#ffd166', 6.4, 0.5, 0.12, x, y + 2.3, z);
      const g2 = ev_grp(W);
      for (let i = 0; i < 6; i++) {
        const a = rand(0, TAU), d = rand(3, 10);
        ev_person(g2, { x: x + Math.cos(a) * d, z: z + Math.sin(a) * d, y: groundAt(x + Math.cos(a) * d, z + Math.sin(a) * d), top: pick(['#7a9cc6', '#c9a0dc', '#8fbf9f']), pants: '#3a3a44', ry: rand(0, TAU) });
      }
      return { g: g, g2: g2, x: x, z: z, t: 0 };
    },
    update: function (dt, st) {
      st.t += dt;
      if (Math.random() < dt * 6) fxConfetti(st.x, groundAt(st.x, st.z) + 2.6, st.z, 6);
      if (Math.random() < dt * 1.2) Snd.tone(523 + Math.floor(rand(0, 4)) * 80, 0.3, { type: 'triangle', vol: 0.07 });
      const pl = ev_player();
      if (pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 6 && !st.paid) {
        st.paid = true;
        ev_money(700, 'свадебный подарок');
        toast('Гости свадьбы сунули тебе конверт. Свадьба — дело не только их.', 'gold');
        Snd.coin();
      }
    }
  },
  {
    id: 'barfight', w: 8, dur: 70, title: 'Драка у бара', text: 'У бара началась драка. Все вокруг делают вид, что не в курсе.',
    make: function (W) {
      let x = W.cfg.town.x, z = W.cfg.town.z;
      for (const s of W.spots) if (s.kind === 'bar' || s.kind === 'club') { x = s.x; z = s.z; break; }
      const g = ev_grp(W);
      const y = groundAt(x, z);
      const pp = [];
      for (let i = 0; i < 4; i++) {
        const a = i / 4 * TAU;
        const px = x + Math.cos(a) * 1.6, pz = z + Math.sin(a) * 1.6;
        pp.push(ev_person(g, { x: px, z: pz, y: groundAt(px, pz), top: pick(['#6b6b6b', '#7a3b3b', '#3b5a7a']), pants: '#2b2d42', ry: a + Math.PI }));
      }
      const em = { kind: 'smoke', x: x, y: y + 1.4, z: z, t: 0, dark: true };
      W.emitters.push(em);
      return { g: g, em: em, pp: pp, x: x, z: z, t: 0 };
    },
    update: function (dt, st) {
      st.t += dt;
      if (Math.random() < dt * 2.2) { Snd.hit(); if (typeof CAM !== 'undefined' && CAM) CAM.shake = Math.max(CAM.shake || 0, 0.4); }
      for (let i = 0; i < st.pp.length; i++) {
        const p = st.pp[i];
        p.rotation.z = Math.sin(st.t * 6 + i) * 0.12;
        p.position.x = st.x + Math.cos(i / 4 * TAU) * (1.5 + Math.sin(st.t * 2 + i) * 0.3);
      }
      const pl = ev_player();
      if (pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 7 && !st.joined) {
        st.joined = true;
        ev_money(1200, 'помощь в драке');
        ev_spend(200, 'выпивка после драки');
        toast('Ты вписался в драку. Получил за это и по рямке, и по голове.', 'gold');
        Snd.hit();
      }
    }
  },
  {
    id: 'collector', w: 9, dur: 95, title: 'Приехал инкассатор', text: 'Инкассатор вылез из машины и идёт прямо к тебе. Ну, это он не знает.',
    make: function (W) {
      const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
      const pl = ev_player();
      const x = pl ? pl.x + rand(-6, 6) : sq.x, z = pl ? pl.z + rand(-6, 6) : sq.z;
      const g = ev_grp(W);
      const y = groundAt(x, z);
      const p = ev_person(g, { x: x, z: z, y: y, top: '#2b2d42', pants: '#1b1b2b', ry: rand(0, TAU) });
      ev_box(g, '#6b4a2f', 0.5, 0.34, 0.16, 0.36, 0.8, 0, 0);
      return { g: g, p: p, x: x, z: z, y: y, t: 0, asked: false };
    },
    update: function (dt, st) {
      st.t += dt;
      const pl = ev_player();
      if (!st.asked && st.t > 7 && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 9) {
        st.asked = true;
        dialog({
          name: 'Инкассатор', text: 'Здравствуйте! Тут какая-то задолженность образовалась. Четыре тысячи, и вопрос решён.',
          opts: [
            { t: 'Отдать 4 000 ₽', fn: function () { if (ev_spend(4000, 'инкассатор')) { toast('Инкассатор забрал деньги и ушёл. Ты теперь спокоен.', 'good'); ev_xp('charisma', 1); } dialog(null); } },
            { t: 'Послать его', fn: function () { toast('Инкассатор ушёл. Но запомнил твоё лицо.', 'bad'); G.known = (G.known || 0) + 1; Snd.fail(); dialog(null); } }
          ]
        });
      }
      if (st.t > 40 && !st.left) { st.left = true; if (st.g && st.g.parent) st.g.parent.remove(st.g); }
    }
  },
  {
    id: 'hayfire', w: 8, dur: 75, title: 'Горит стог сена', text: 'Кто-то поджёг стог. Ветер несёт огонь. Животные в панике.',
    make: function (W) {
      let best = null, bd = 1e9;
      const pl = ev_player();
      for (const p of W.props) {
        if (p.dead || p.type !== 'hay') continue;
        const d = Math.hypot(p.x - (pl ? pl.x : 0), p.z - (pl ? pl.z : 0));
        if (d < bd) { bd = d; best = p; }
      }
      if (!best) {
        const s = ev_spotOpen(W, 10, 30);
        best = prop(W, 'hay', s.x, s.z);
      }
      const em = { kind: 'fire', x: best.x, y: best.y + 0.6, z: best.z, t: 0 };
      const em2 = { kind: 'smoke', x: best.x, y: best.y + 1.6, z: best.z, t: 0, dark: true };
      W.emitters.push(em); W.emitters.push(em2);
      call('faunaScare', best.x, best.z, 22);
      return { g: null, em: em, em2: em2, x: best.x, z: best.z, t: 0, hay: best, done: false };
    },
    update: function (dt, st) {
      st.t += dt;
      if (Math.random() < dt * 8) fxSparks(st.x, st.y || (st.hay ? st.hay.y : 0) + 0.8, st.z, 3, [2.4, 1.3, 0.3], [1.1, 0.2, 0.02]);
      const pl = ev_player();
      if (!st.done && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 3.4) {
        st.done = true;
        ev_money(400, 'потушенный стог');
        ev_xp('luck', 1);
        toast('Ты залил стог. Фермер не узнает, кто его поджёг.', 'good');
        Snd.hiss();
        if (st.em) { const i = W.emitters.indexOf(st.em); if (i >= 0) W.emitters.splice(i, 1); }
        if (st.em2) { const i = W.emitters.indexOf(st.em2); if (i >= 0) W.emitters.splice(i, 1); }
      }
    }
  },
  {
    id: 'musician', w: 9, dur: 85, title: 'Бродячий музыкант', text: 'На скамейке сидит гитарист и поёт печальную песню про бухту.',
    make: function (W) {
      const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
      const x = sq.x + rand(-8, 8), z = sq.z + rand(-8, 8), y = groundAt(x, z);
      const g = ev_grp(W);
      const p = ev_person(g, { x: x, z: z, y: y, top: '#8a5a3c', pants: '#3a3a44', ry: rand(0, TAU) });
      ev_box(g, '#c98f4e', 0.42, 0.52, 0.1, 0, 1.1, 0.2, 0.3);
      ev_cyl(g, '#6b4a2f', 0.05, 0.3, 0.2, 0, 0.9, 0.24);
      ev_box(g, '#8a5a3c', 0.5, 0.12, 0.34, 0.7, 0.06, 0.3);
      return { g: g, p: p, x: x, z: z, y: y, t: 0, tip: false };
    },
    update: function (dt, st) {
      st.t += dt;
      if (st.t - (st.last || 0) > 1.4) {
        st.last = st.t;
        const n = [196, 233, 262, 294, 330, 392][Math.floor(rand(0, 6))];
        Snd.tone(n, 0.5, { type: 'triangle', vol: 0.08 });
        Snd.tone(n * 1.5, 0.35, { type: 'sine', vol: 0.04, delay: 0.05 });
      }
      const pl = ev_player();
      if (!st.tip && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 3.6) {
        st.tip = true;
        dialog({
          name: 'Музыкант', text: 'Сыграю для вас, только монетку не помешает. Всего двести рублей.',
          opts: [
            { t: 'Дать 200 ₽', fn: function () { if (ev_spend(200, 'музыканту')) { ev_xp('charisma', 2); toast('Музыкант вдохновился и спел что-то душевное.', 'good'); Snd.coin(); fxConfetti(st.x, st.y + 1.6, st.z, 8); } dialog(null); } },
            { t: 'Слушать бесплатно', fn: function () { toast('Музыкант посмотрел на тебя с уважением. Или без.', 'info'); dialog(null); } }
          ]
        });
      }
    }
  },
  {
    id: 'dogpack', w: 7, dur: 60, title: 'Стая собак', text: 'Из-за угла выбежала стая. Они злые и голодные.',
    make: function (W) {
      const pl = ev_player();
      const x = pl ? pl.x : W.cfg.town.x, z = pl ? pl.z : W.cfg.town.z;
      const dogs = [];
      for (let i = 0; i < 4; i++) {
        const a = rand(0, TAU), d = rand(9, 16);
        const dx = x + Math.cos(a) * d, dz = z + Math.sin(a) * d;
        const d1 = call('faunaSpawn', 'dog', dx, dz);
        if (d1) { d1.st = 'attack'; d1.t = 14; dogs.push(d1); }
      }
      return { g: null, x: x, z: z, t: 0, dogs: dogs, hit: 0 };
    },
    update: function (dt, st) {
      st.t += dt;
      const pl = ev_player();
      if (pl && st.dogs.length) {
        for (const d of st.dogs) {
          if (d.dead) continue;
          const dd = Math.hypot(pl.x - d.x, pl.z - d.z);
          if (dd < 1.6 && !st.bit) { st.bit = true; ev_spend(700, 'собаки отжали кошелёк'); toast('Собаки отжали часть кошелька. Не они первые.', 'bad'); }
        }
      }
      if (st.t > 34 && !st.gone) { st.gone = true; for (const d of st.dogs) d.st = 'walk'; }
    }
  },
  {
    id: 'fair', w: 7, dur: 90, title: 'Ярмарка', text: 'На площади развернулась ярмарка. Пряники, гирьки и подозрительные лотки.',
    make: function (W) {
      const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
      const g = ev_grp(W);
      const cx = sq.x, cz = sq.z;
      const cols = ['#c1121f', '#2a9d8f', '#e9c46a', '#6b7fd7'];
      for (let i = 0; i < 4; i++) {
        const a = i / 4 * TAU + 0.4, d = sq.r * 0.55;
        const x = cx + Math.cos(a) * d, z = cz + Math.sin(a) * d, y = groundAt(x, z);
        const st = ev_grp(W);
        ev_box(st, '#a9713f', 3, 0.9, 1.6, x, y + 0.45, z, a + Math.PI / 2);
        ev_box(st, cols[i], 3.4, 0.16, 2, x, y + 2.5, z, a + Math.PI / 2);
        for (const sx of [-1, 1]) ev_cyl(st, '#7a4f33', 0.07, 2.5, x + Math.cos(a + Math.PI / 2) * sx * 1.5, y + 1.25, z + Math.sin(a + Math.PI / 2) * sx * 1.5);
      }
      for (let i = 0; i < 5; i++) {
        const a = rand(0, TAU), d = rand(3, sq.r * 0.8);
        const x = cx + Math.cos(a) * d, z = cz + Math.sin(a) * d;
        ev_person(g, { x: x, z: z, y: groundAt(x, z), top: pick(['#c9a0dc', '#7a9cc6', '#8fbf9f', '#d9a05b']), pants: '#3a3a44', ry: rand(0, TAU) });
      }
      return { g: g, x: cx, z: cz, t: 0, bought: false };
    },
    update: function (dt, st) {
      st.t += dt;
      if (Math.random() < dt * 1.4) Snd.tone(392 + Math.floor(rand(0, 5)) * 60, 0.25, { type: 'triangle', vol: 0.05 });
      const pl = ev_player();
      if (!st.bought && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 7) {
        st.bought = true;
        dialog({
          name: 'Лоток', text: 'Билет на колесо обозрения! Стоит пятьсот рублей. Выигрыш — три тысячи, честно.',
          opts: [
            { t: 'Купить билет (500 ₽)', fn: function () { if (ev_spend(500, 'ярмарка')) { ev_money(3000, 'ярмарка'); ev_xp('luck', 2); toast('Колесо обозрения: немного укачало, зато выиграл.', 'gold'); Snd.coinBig(); } dialog(null); } },
            { t: 'Не, я мимо', fn: function () { dialog(null); } }
          ]
        });
      }
    }
  },
  {
    id: 'crash', w: 8, dur: 85, title: 'Авария на дороге', text: 'Машина влетела в отбойник. Водитель, кажется, жив.',
    make: function (W) {
      const p = ev_spotRoad(W), g = ev_grp(W), y = groundAt(p.x, p.z);
      ev_box(g, '#7a8b99', 2.1, 0.8, 4.2, 0, 0.55, 0, 0.6);
      ev_box(g, '#4a5d6b', 1.8, 0.7, 2.0, 0, 1.2, -0.4, 0.6);
      ev_box(g, '#2b2d42', 1.9, 0.3, 0.3, 0, 0.6, 2.1, 0.6);
      for (const sx of [-1, 1]) ev_sph(g, '#2b2d42', 0.42, sx * 1.0, 0.42, 1.3, 1);
      const em = { kind: 'smoke', x: p.x, y: y + 1.4, z: p.z, t: 0, dark: true };
      W.emitters.push(em);
      const em2 = { kind: 'spark', x: p.x, y: y + 0.8, z: p.z, t: 0 };
      W.emitters.push(em2);
      g.position.set(p.x, y, p.z);
      return { g: g, em: em, em2: em2, x: p.x, z: p.z, t: 0, done: false };
    },
    update: function (dt, st) {
      st.t += dt;
      if (Math.random() < dt * 3) fxSparks(st.x, groundAt(st.x, st.z) + 0.7, st.z, 4, [2.2, 1.2, 0.3], [1, 0.2, 0.02]);
      const pl = ev_player();
      if (!st.done && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 3.4) {
        st.done = true;
        ev_money(2600, 'находка в аварии');
        ev_bag('gem', 1);
        toast('Ты обшарил разбитую машину. Нашлось немного, но хватило.', 'gold');
        Snd.coin();
      }
    }
  },
  {
    id: 'goldfish', w: 6, dur: 80, title: 'Золотая рыбка в озере', text: 'В озере мелькнуло что-то золотое. Рыбка? Из золота?',
    make: function (W) {
      const p = ev_spotWater(W), g = ev_grp(W);
      const mat = new THREE.MeshBasicMaterial({ color: C('#ffd166'), fog: false });
      const fish = new THREE.Mesh(GEO.sphere, mat);
      fish.scale.set(0.35, 0.22, 0.7);
      g.add(fish);
      const tail = new THREE.Mesh(GEO.cone, mat);
      tail.scale.set(0.3, 0.5, 0.1); tail.rotation.x = -Math.PI / 2; tail.position.z = -0.45;
      g.add(tail);
      g.position.set(p.x, 0.1, p.z);
      const em = { kind: 'spark', x: p.x, y: 0.4, z: p.z, t: 0 };
      W.emitters.push(em);
      return { g: g, mat: mat, em: em, x: p.x, z: p.z, t: 0, done: false };
    },
    update: function (dt, st) {
      st.t += dt;
      const r = 2.4;
      st.g.position.set(st.x + Math.cos(st.t * 0.9) * r, 0.1 + Math.sin(st.t * 1.4) * 0.12, st.z + Math.sin(st.t * 0.9) * r);
      st.g.rotation.y = -st.t * 0.9 + Math.PI / 2;
      const pl = ev_player();
      if (!st.done && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 4.5) {
        st.done = true;
        ev_money(9000, 'золотая рыбка');
        ev_xp('luck', 5);
        toast('Ты выудил золотую рыбку. Она даже желание спросила. Исполнено.', 'gold');
        Snd.coinBig();
        fxBurst(FX.add, st.x, 0.8, st.z, 24, { r: 0.4, jv: 2.5, vy: [2, 5], life: [0.6, 1.2], s: [0.2, 0.05], c0: [2.4, 1.8, 0.5], a: 1, kind: K_SPARK, grav: 5 });
        if (st.g && st.g.parent) st.g.parent.remove(st.g);
      }
    }
  },
  {
    id: 'balloon', w: 7, dur: 90, title: 'Воздушный шар', text: 'Над островом проплыл воздушный шар. Кажется, он к чему-то привязан.',
    make: function (W) {
      const g = ev_grp(W);
      const pl = ev_player();
      const x = (pl ? pl.x : W.cfg.town.x) + rand(-40, 40), z = (pl ? pl.z : W.cfg.town.z) + rand(-40, 40);
      const y = groundAt(x, z) + rand(16, 26);
      const env = part(GEO.sphere, M('#d9772f', { flatShading: true }), 5.2, 6.2, 5.2, 0, 0, 0, g, true);
      const env2 = part(GEO.sphere, M('#f4f1e8', { flatShading: true }), 5.3, 2.6, 5.3, 0, 0, 0, g, true);
      ev_box(g, '#7a4f33', 1.6, 1.2, 1.6, 0, -6.6, 0);
      for (const sx of [-1, 1]) ev_box(g, '#d9cdb6', 0.06, 4.4, 0.06, sx * 1.1, -3.4, 0);
      g.position.set(x, y, z);
      return { g: g, env: env, x: x, z: z, y: y, t: 0, done: false };
    },
    update: function (dt, st) {
      st.t += dt;
      st.x += dt * 1.1; st.z += dt * 0.6;
      st.g.position.set(st.x, st.y + Math.sin(st.t * 0.5) * 1.2, st.z);
      const pl = ev_player();
      if (!st.done && pl && Math.hypot(pl.x - st.x, pl.z - st.z) < 7) {
        st.done = true;
        ev_money(2000, 'воздушный шар');
        toast('Ты поймал шар и нашёл в корзине конверт. Странный воздушный шар.', 'gold');
        Snd.coin();
      }
    }
  },
  {
    id: 'fireworks', w: 8, dur: 60, title: 'Фейерверк', text: 'Над площадью запустили фейерверк. Осторожно: уши.',
    make: function (W) {
      const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
      return { g: null, x: sq.x, z: sq.z, t: 0, next: 0.6 };
    },
    update: function (dt, st) {
      st.t += dt;
      st.next -= dt;
      if (st.next <= 0) {
        st.next = rand(0.9, 1.8);
        const x = st.x + rand(-12, 12), z = st.z + rand(-12, 12);
        const c = pick([[2.2, 0.6, 0.5], [0.6, 1.8, 0.9], [0.7, 0.9, 2.2], [2.0, 1.6, 0.5], [1.8, 0.6, 2.0]]);
        fxBurst(FX.add, x, groundAt(x, z) + rand(12, 20), z, 26, { r: 0.6, jv: 5, vy: [0, 2], life: [0.9, 1.7], s: [0.26, 0.06], c0: c, a: 1, kind: K_SPARK, grav: 3.4, drag: 0.6 });
        Snd.bang();
        if (typeof CAM !== 'undefined' && CAM) CAM.shake = Math.max(CAM.shake || 0, 0.35);
      }
    }
  },
  // ===== Погода как событие =====
  {
    id: 'wx_rain', w: 9, dur: 95, title: 'Внезапный дождь', text: 'Небо хмурится и начинает капать. А через минуту — лить как из ведра.',
    only: function () { return true; },
    make: function () { ev_weatherStart('rain', 95); return {}; },
    update: function (dt, st) { if (EV.wx) EV.wx.t = Math.min(EV.wx.t, st.dur - dt); }
  },
  {
    id: 'wx_storm', w: 7, dur: 75, title: 'Гроза', text: 'Загрохотало. Молнии бьют, ветер срывает крыши.',
    only: function () { return true; },
    make: function () { ev_weatherStart('storm', 75); return {}; },
    update: function (dt, st) { if (EV.wx) EV.wx.t = Math.min(EV.wx.t, st.dur - dt); }
  },
  {
    id: 'wx_fog', w: 8, dur: 110, title: 'Туман', text: 'На остров наполз туман. В двух шагах ничего не видно.',
    only: function () { return true; },
    make: function () { ev_weatherStart('fog', 110); return {}; },
    update: function (dt, st) { if (EV.wx) EV.wx.t = Math.min(EV.wx.t, st.dur - dt); }
  },
  {
    id: 'wx_snow', w: 9, dur: 115, title: 'Снегопад', text: 'Повалил снег. Метель, ветер, и никого не видно.',
    only: function () { const s = ev_seasonIdx(); return s === 3 || s === 2; },
    make: function () { ev_weatherStart('snow', 115); G.wx = G.wx || {}; G.wx.wind = 1; return {}; },
    update: function (dt, st) {
      if (EV.wx) EV.wx.t = Math.min(EV.wx.t, st.dur - dt);
      if (Math.random() < dt * 22 && W) {
        const pl = ev_player();
        const x = pl ? pl.x + rand(-22, 22) : 0, z = pl ? pl.z + rand(-22, 22) : 0;
        FX.norm.spawn(x, groundAt(x, z) + rand(8, 16), z, rand(-3, -1), -1.2, rand(-3, 3), 2.4, 0.09, 0.05, [1, 1, 1], null, 0.9, K_DROP, 1.6, 0.5);
      }
    }
  },
  {
    id: 'wx_wind', w: 8, dur: 60, title: 'Сильный ветер', text: 'Поднялся ветер. Пыль, листья и мусор — всё в воздухе.',
    only: function () { return true; },
    make: function () { G.wx = G.wx || {}; G.wx.wind = 1; EV.wx = { kind: 'wind', prev: (G.weather && G.weather.kind) || 'clear', t: 60 }; return {}; },
    update: function (dt, st) {
      if (EV.wx) EV.wx.t = Math.min(EV.wx.t, st.dur - dt);
      if (Math.random() < dt * 14) {
        const pl = ev_player();
        const x = pl ? pl.x + rand(-16, 16) : 0, z = pl ? pl.z + rand(-16, 16) : 0;
        FX.norm.spawn(x, groundAt(x, z) + rand(0.2, 4), z, rand(4, 9), rand(0.4, 1.6), rand(-3, 3), 1.6, 0.14, 0.1, [0.62, 0.56, 0.44], null, 0.6, K_SMOKE, -0.2, 1.6);
      }
    }
  },
  {
    id: 'wx_heat', w: 7, dur: 90, title: 'Жара', text: 'Пекло. Солнце плавит, в воздухе пыль.',
    only: function () { return ev_seasonIdx() === 1; },
    make: function () { G.wx = G.wx || {}; G.wx.heat = 1; EV.wx = { kind: 'heat', prev: (G.weather && G.weather.kind) || 'clear', t: 90 }; return {}; },
    update: function (dt, st) {
      if (EV.wx) EV.wx.t = Math.min(EV.wx.t, st.dur - dt);
      if (Math.random() < dt * 12) {
        const pl = ev_player();
        const x = pl ? pl.x + rand(-14, 14) : 0, z = pl ? pl.z + rand(-14, 14) : 0;
        FX.norm.spawn(x, groundAt(x, z) + rand(0.3, 3), z, rand(-0.6, 0.6), rand(0.2, 0.9), rand(-0.6, 0.6), 2.2, 0.1, 0.06, [0.85, 0.76, 0.6], null, 0.4, K_SMOKE, -0.1, 1.2);
      }
    }
  },
];

// ===== Пасхалки =====
const EV_EGGS = {
  riddle_sun: { name: 'Солнечная монетка', q: 'Что это?', hint: 'Всё из чего свет, и не имеет дней.', opts: ['Луна', 'Солнце', 'Звезда'], ok: 1, cash: 1200, xp: 'luck' },
  riddle_cow: { name: 'Рогатый вопрос', q: 'Кто это?', hint: 'Ходит по лугу, мычит и даёт молоко.', opts: ['Лошадь', 'Коза', 'Корова'], ok: 2, cash: 900 },
  riddle_hare: { name: 'Длинные уши', q: 'Кто это?', hint: 'Ушки длинные, хвост короткий, в лесу живёт, но не волк.', opts: ['Ёж', 'Заяц', 'Бобр'], ok: 1, cash: 1100, xp: 'luck' },
  riddle_moon: { name: 'Ночная лампа', q: 'Что это?', hint: 'Светит, но не греет. В небе висит, а не летит.', opts: ['Солнце', 'Комета', 'Луна'], ok: 2, cash: 1000 },
  riddle_honey: { name: 'Сладкий ответ', q: 'Что это?', hint: 'Пчёлы делают, мужики воруют, а дети в рот берут.', opts: ['Варенье', 'Мёд', 'Каша'], ok: 1, cash: 1300 },
  riddle_fish: { name: 'Хвост без ног', q: 'Кто это?', hint: 'Хвост есть, а ног нет. Живёт в воде, а не птица.', opts: ['Утка', 'Рыба', 'Черепаха'], ok: 1, cash: 1000 },
  riddle_mirror: { name: 'Зеркальный вопрос', q: 'Что это?', hint: 'Не в шляпе, не в кармане, а в доме живёт, но не в реке.', opts: ['Зеркало', 'Кошелёк', 'Окно'], ok: 0, cash: 1400 },
  riddle_snow: { name: 'Холодный вопрос', q: 'Что это?', hint: 'Белый, лёгкий, падает с неба и не тает, пока не потеплеет.', opts: ['Снег', 'Пух', 'Соль'], ok: 0, cash: 1000 },
  secret: { name: 'Тайник', hint: 'Кто-то закопал под мхом. Дёрни за ветку — и найдёшь.', cash: 2500, xp: 'luck' },
  surprise: { name: 'Сюрприз', hint: 'Ящик с надписью «не открывать». Ну, кто устоит?', cash: 700, msg: 'Внутри прыгает курица. Она орёт. Ты орёшь.' },
  coin: { name: 'Монетка', hint: 'Монетка на дороге. Копейка рубль бережёт.', cash: 300 },
  photo: { name: 'Старый фотоаппарат', hint: 'Кто-то забыл фотоаппарат. Плёнка, похоже, ещё живая.', cash: 900, xp: 'luck', msg: 'Аппарат у тебя. Плёнка — вопрос к специалисту.' },
  letter: { name: 'Письмо без адреса', hint: 'Конверт. Почерк размашистый, но видно, что пишут от души.', cash: 600, known: 1, msg: 'В письме поздравление с днём рождения. Твоим? Не твоим.' },
  lucky: { name: 'Счастливый клевер', hint: 'Четыре листа — редкость. Носить в кармане полезно.', cash: 1500, xp: 'luck' },
  golden_egg: { name: 'Золотое яйцо', hint: 'Лежит в траве и тяжелее, чем кажется.', cash: 6000, xp: 'luck' },
};
function ev_isEgg(sp) {
  if (!sp) return false;
  if (sp.kind === 'egg') return true;
  if (sp.eggKind) return true;
  if (EV_EGGS[sp.kind]) return true;
  return false;
}
function ev_eggKind(sp) {
  if (!sp) return null;
  if (sp.eggKind) return sp.eggKind;
  if (EV_EGGS[sp.kind]) return sp.kind;
  return null;
}
function ev_eggFound(sp, def) {
  const id = sp.id || ev_eggKind(sp) || 'egg';
  if (G.flags['egg:' + id]) { toast('Тут уже пусто: кто-то побывал раньше.', 'info'); dialog(null); return; }
  G.flags['egg:' + id] = 1;
  // убрать точку из мира
  if (W && W.spots) { const i = W.spots.indexOf(sp); if (i >= 0) W.spots.splice(i, 1); }
  if (W && W.emitters) {
    for (let i = W.emitters.length - 1; i >= 0; i--) {
      const e = W.emitters[i];
      if (e.kind === 'spark' && Math.abs(e.x - sp.x) < 0.6 && Math.abs(e.z - sp.z) < 0.6) W.emitters.splice(i, 1);
    }
  }
  if (def) {
    if (def.cash) ev_money(def.cash, 'пасхалка');
    if (def.item) ev_item(def.item, 1);
    if (def.xp) ev_xp(def.xp, 2);
    if (def.known) G.known = (G.known || 0) + def.known;
    toast(def.msg || ('Пасхалка: ' + def.name + '. Награда получена.'), 'gold');
  } else {
    ev_money(500 + ri(0, 900), 'пасхалка');
    toast('Пасхалка найдена! Но что именно — уже никто не вспомнит.', 'gold');
  }
  Snd.coinBig();
  if (def && def.name === 'golden_egg') fxBurst(FX.add, sp.x, groundAt(sp.x, sp.z) + 0.6, sp.z, 20, { r: 0.3, jv: 2, vy: [2, 4], life: [0.6, 1.1], s: [0.2, 0.05], c0: [2.4, 1.8, 0.5], a: 1, kind: K_SPARK, grav: 5 });
  dialog(null);
}
function ev_eggInteract(sp) {
  const kind = ev_eggKind(sp);
  const def = kind ? EV_EGGS[kind] : null;
  const id = sp.id || kind || 'egg';
  if (G.flags['egg:' + id]) { toast('Тут уже пусто: кто-то побывал раньше.', 'info'); return; }
  if (!def) { ev_eggFound(sp, null); return; }
  if (def.q) {
    const opts = [];
    for (let i = 0; i < def.opts.length; i++) {
      const idx = i;
      opts.push({
        t: def.opts[i], fn: function () {
          if (idx === def.ok) ev_eggFound(sp, def);
          else { toast('Не то. Подумай ещё раз.', 'bad'); Snd.fail(); dialog(null); }
        }
      });
    }
    opts.push({ t: 'Уйти не отвечая', fn: function () { dialog(null); } });
    dialog({ name: 'Пасхалка: ' + def.name, text: def.hint + '\n' + def.q, opts: opts });
  } else {
    dialog({
      name: 'Пасхалка: ' + def.name, text: def.hint,
      opts: [
        { t: 'Забрать', fn: function () { ev_eggFound(sp, def); } },
        { t: 'Оставить', fn: function () { dialog(null); } }
      ]
    });
  }
}
function ev_placeEggs(W) {
  let has = false;
  for (const s of W.spots) if (ev_isEgg(s)) { has = true; break; }
  if (has) return 0;
  const anchors = [];
  const kinds = ['board', 'ferry', 'fish', 'camp', 'home', 'square', 'bench', 'beach', 'forest', 'lake', 'bar', 'shop', 'work', 'dock'];
  for (const s of W.spots) if (kinds.indexOf(s.kind) >= 0) anchors.push({ x: s.x, z: s.z });
  for (const h of ev_buildings(W)) anchors.push({ x: h.x, z: h.z });
  const list = Object.keys(EV_EGGS);
  let placed = 0;
  for (let i = 0; i < list.length; i++) {
    let x = 0, z = 0, ok = false;
    for (let k = 0; k < 70 && !ok; k++) {
      if (anchors.length && Math.random() < 0.8) {
        const an = anchors[Math.floor(Math.random() * anchors.length)];
        x = an.x + rand(-8, 8); z = an.z + rand(-8, 8);
      } else {
        const a = rand(0, TAU), d = rand(30, W.HALF * 0.85);
        x = Math.cos(a) * d; z = Math.sin(a) * d;
      }
      if (heightAt(x, z) > 1.25 && !inBox(x, z, 2.5)) ok = true;
    }
    if (!ok) continue;
    const k = list[i];
    spot(W, 'egg', x, z, 2.6, { id: 'egg_' + k, eggKind: k, hint: EV_EGGS[k].hint, kind: 'egg' });
    W.emitters.push({ kind: 'spark', x: x, y: groundAt(x, z) + 0.45, z: z, t: 0 });
    placed++;
  }
  return placed;
}

// ===== Видимая физика: расстановка пропсов =====
function ev_propOk(x, z) {
  if (heightAt(x, z) < 0.9 && groundAt(x, z) < 0.9) return false;
  if (inBox(x, z, 0.9)) return false;
  return true;
}
// дома острова (W.hours может быть пустым — берём контуры построек и точки жителей)
function ev_buildings(W) {
  const out = [];
  if (!W) return out;
  if (W.houses && W.houses.length) for (const h of W.houses) out.push({ x: h.x, z: h.z, r: Math.max((h.w || 8) / 2, (h.d || 8) / 2) });
  if (W.boxes) for (const b of W.boxes) {
    const w = b.x1 - b.x0, d = b.z1 - b.z0;
    if (w < 3.5 || d < 3.5 || w > 44 || d > 44) continue;
    out.push({ x: (b.x0 + b.x1) / 2, z: (b.z0 + b.z1) / 2, r: Math.max(w, d) / 2 });
  }
  if (W.npcs) for (const n of W.npcs) if (n.role !== 'lender') out.push({ x: n.x, z: n.z, r: 6 });
  return out;
}
function ev_scatterProps(W) {
  let left = Math.min(95, Math.max(0, 235 - (W.props ? W.props.length : 0)));
  EV.tries = 0; EV.ok = 0; EV.bad = 0;
  const put = (type, x, z) => {
    if (left <= 0) return;
    EV.tries++;
    if (!ev_propOk(x, z)) { EV.bad++; return; }
    try { prop(W, type, x, z); left--; EV.ok++; } catch (e) { EV.bad++; }
  };
  const houses = ev_buildings(W);
  for (const h of houses) {
    if (left <= 0) break;
    const n = ri(1, 3);
    for (let i = 0; i < n && left > 0; i++) {
      const a = rand(0, TAU), d = rand(h.r + 2, h.r + 9);
      put(pick(['crate', 'barrel', 'can', 'bottlebox', 'dummy', 'melon', 'watermelon', 'log']), h.x + Math.cos(a) * d, h.z + Math.sin(a) * d);
    }
  }
  const sq = W.sq || { x: W.cfg.town.x, z: W.cfg.town.z, r: W.cfg.town.r };
  for (let i = 0; i < 26 && left > 0; i++) {
    const a = rand(0, TAU), d = rand(6, Math.max(7, sq.r - 3));
    put(pick(['crate', 'barrel', 'melon', 'watermelon', 'ball', 'cone', 'can', 'tire', 'bottlebox']), sq.x + Math.cos(a) * d, sq.z + Math.sin(a) * d);
  }
  for (const p of (W.piers || [])) {
    for (let i = 0; i < 7 && left > 0; i++) {
      const s = rand(3, Math.max(4, p.len - 3)), l = rand(-1.1, 1.1);
      put(pick(['crate', 'barrel', 'can', 'bottlebox', 'log']), p.x0 + p.ux * s + p.uz * l, p.z0 + p.uz * s - p.ux * l);
    }
  }
  // ферма: заборы, снеговики, манекены подальше от города
  const far = houses.filter(h => Math.hypot(h.x - sq.x, h.z - sq.z) > 45);
  for (const h of far) {
    for (let i = 0; i < 8 && left > 0; i++) {
      const a = rand(0, TAU), d = rand(7, 15);
      const x = h.x + Math.cos(a) * d, z = h.z + Math.sin(a) * d;
      put(pick(['fence', 'dummy', 'hay', 'watermelon', 'bottlebox']), x, z);
    }
  }
  if (W.cfg.biome === 'winter') {
    for (let i = 0; i < 14 && left > 0; i++) {
      const a = rand(0, TAU), d = rand(14, 60);
      const x = sq.x + Math.cos(a) * d, z = sq.z + Math.sin(a) * d;
      put('snowman', x, z);
    }
  }
  return left;
}

// ===== Удар по прпам, NPC и животным =====
function kickBase(x, z, dx, dz, power) {
  const p = power || 4;
  const y = (typeof PL !== 'undefined' && PL) ? PL.y + 0.9 : groundAt(x, z) + 0.8;
  if (typeof PHYS !== 'undefined' && PHYS && PHYS.kick) PHYS.kick(x, y, z, dx, dz, p, 2.7);
  const hits = call('faunaKick', x, z, dx, dz, p) || 0;
  const list = call('npcs');
  if (list) {
    for (const n of list) {
      if (!n || n.dead) continue;
      const d = Math.hypot((n.x || 0) - x, (n.z || 0) - z);
      if (d > 2.6) continue;
      if (typeof n.vx === 'number') { n.vx += dx * p * 0.55; n.vz += dz * p * 0.55; }
      if (typeof npcReact === 'function') npcReact(n, 'hit', p, 'kick');
      if (typeof CAM !== 'undefined' && CAM) CAM.shake = Math.max(CAM.shake || 0, 0.4);
      Snd.hit();
    }
  }
  return hits;
}

// ===== Запуск и остановка событий =====
function ev_force(id) {
  if (!EV.ready) return false;
  EV.forceId = id;
  EV.next = 0.01;
  return true;
}
function ev_forceWeather(kind, dur) {
  if (!EV.ready) return false;
  EV.wx = { kind: kind, prev: (G.weather && G.weather.kind) || 'clear', t: dur || 60 };
  G.weather.kind = kind;
  G.weather.t = (dur || 60) + 60;
  return true;
}
function ev_info() {
  return { n: EV.n, cur: EV.cur ? EV.cur.def.id : null, next: Math.round(EV.next), wx: EV.wx ? EV.wx.kind : null, pud: EV.pud.length, rainbow: !!EV.rain, eggs: W && W.spots ? W.spots.filter(s => s.kind === 'egg').length : 0, props: W && W.props ? W.props.length : 0, tries: EV.tries, ok: EV.ok, bad: EV.bad };
}
function ev_startEvent() {
  if (!EV.ready) return;
  let forced = null;
  if (EV.forceId) {
    for (const d of EV_DEFS) if (d.id === EV.forceId) forced = d;
    EV.forceId = null;
  }
  const pool = [];
  for (const d of EV_DEFS) {
    if (d.id === EV.last) continue;
    let ok = true;
    if (d.only) { try { ok = !!d.only(); } catch (e) { ok = false; } }
    if (!ok) continue;
    for (let i = 0; i < (d.w || 5); i++) pool.push(d);
  }
  if (forced) { const d0 = forced; EV.forceId = null; ev_beginEvent(d0); return; }
  if (!pool.length) { EV.next = 120; return; }
  const d = pool[Math.floor(Math.random() * pool.length)];
  ev_beginEvent(d);
}
function ev_beginEvent(d) {
  const st = { def: d, t: 0, W: W };
  try { Object.assign(st, d.make(W) || {}); } catch (e) { console.warn('Событие не удалось:', d.id, e); }
  EV.cur = st;
  EV.last = d.id;
  EV.n++;
  if (G.ev) G.ev.n = EV.n;
  notify(d.title, d.text, d.id.indexOf('wx_') === 0 ? 'info' : 'gold');
  Snd.horn();
}
function ev_endEvent() {
  const st = EV.cur;
  EV.cur = null;
  if (!st) return;
  try { if (st.def && st.def.end) st.def.end(st, st.W || W); } catch (e) { }
  ev_clean(st.W || W, st);
  if (st.def && st.def.id && st.def.id.indexOf('wx_') === 0) ev_weatherEnd();
  EV.next = rand(120, 300);
}
function updateEvents(dt) {
  if (!EV.ready) return;
  if (EV.cur) {
    EV.cur.t += dt;
    const d = EV.cur.def;
    if (d.update) { try { d.update(dt, EV.cur, EV.cur.W || W); } catch (e) { console.warn('Событие сбой:', d.id, e); } }
    if (EV.cur.t >= d.dur) ev_endEvent();
  } else {
    EV.next -= dt;
    if (EV.next <= 0) ev_startEvent();
  }
  ev_weatherUpdate(dt);
  ev_updateRainbow(dt);
  ev_updatePuddles(dt);
  // пыль и жара
  EV.dustT -= dt;
  if (EV.dustT <= 0 && G.wx && G.wx.heat) {
    EV.dustT = 0.09;
    const pl = ev_player();
    const x = pl ? pl.x + rand(-12, 12) : 0, z = pl ? pl.z + rand(-12, 12) : 0;
    FX.norm.spawn(x, groundAt(x, z) + rand(0.2, 2.4), z, rand(-0.5, 0.5), rand(0.1, 0.7), rand(-0.5, 0.5), 2.4, 0.1, 0.07, [0.88, 0.78, 0.6], null, 0.35, K_SMOKE, -0.1, 1.1);
  }
}

// ===== Погода: подкрутка после базового updateEnv =====
function ev_afterEnv(dt) {
  const w = G.wx || {};
  if (w.heat) {
    sun.intensity *= 1.22;
    U.light.value = Math.min(1.5, U.light.value * 1.07);
    ENV.fog = Math.max(ENV.fog, 0.42);
    scene.fog.color.lerp(EV_HEAT_COL, 0.38);
  }
  if (w.wind) U.windStr.value = 2.85;
}
if (typeof updateEnv === 'function') {
  const ev_origEnv = updateEnv;
  updateEnv = function (dt) { ev_origEnv(dt); ev_afterEnv(dt); };
}

// ===== Хуки мира =====
function ev_patchUseSpot() {
  if (EV.patched) return;
  EV.patched = true;
  const orig = MODS.useSpot;
  reg('useSpot', function (sp) {
    if (ev_isEgg(sp)) { ev_eggInteract(sp); return; }
    if (orig) return orig(sp);
    return undefined;
  });
}
function ev_setupWorld(world) {
  const W2 = world || W;
  if (!W2) return;
  if (typeof SPOT_LABEL !== 'undefined') {
    SPOT_LABEL.egg = 'пасхалка';
    for (const k in EV_EGGS) SPOT_LABEL[k] = 'пасхалка';
  }
  ev_patchUseSpot();
  ev_scatterProps(W2);
  ev_placeEggs(W2);
}
function ev_clearWorld() {
  if (EV.cur) { try { if (EV.cur.def && EV.cur.def.end) EV.cur.def.end(EV.cur, W); } catch (e) { } EV.cur = null; }
  ev_clearPuddles();
  if (EV.rain) { scene.remove(EV.rain.mesh); EV.rain.geo.dispose(); EV.rain.mat.dispose(); EV.rain = null; }
  EV.wx = null;
  EV.next = 55;
  EV.last = '';
  G.wx = { heat: 0, wind: 0 };
}
function ev_onEnterWorld(world) {
  const W2 = world || W;
  if (!W2 || EV.inWorld) return;
  EV.inWorld = true;
  ev_setupWorld(W2);
}
function ev_onLeaveWorld() {
  ev_clearWorld();
  EV.inWorld = false;
}
function initEvents() {
  G.ev = { n: 0, last: '' };
  G.wx = { heat: 0, wind: 0 };
  EV.cur = null;
  EV.next = rand(40, 80);
  EV.last = '';
  EV.n = 0;
  EV.ready = true;
}

// ===== Регистрация =====
reg('initEvents', initEvents);
reg('updateEvents', updateEvents);
reg('spotCustom', ev_eggInteract);
reg('kickBase', kickBase);
ev_onEnterWorld.noInterior = true;
reg('onEnterWorld', ev_onEnterWorld);
reg('onLeaveWorld', ev_onLeaveWorld);
reg('onEnterWorldEvents', ev_setupWorld);
reg('onLeaveWorldEvents', ev_clearWorld);
reg('evForce', ev_force);
reg('evWeather', ev_forceWeather);
reg('evInfo', ev_info);
reg('evEnd', ev_endEvent);
