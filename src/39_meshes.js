// ===== Мелкие объекты и общие меши мира =====
let COBBLE = null, GLOW = null;
GEO.hull = new THREE.SphereGeometry(1, 16, 8, 0, TAU, Math.PI / 2, Math.PI / 2);
const GOLD2 = GOLD.clone(); GOLD2.side = THREE.DoubleSide;
function cobbleTex() {
  if (COBBLE) return COBBLE;
  const cv = document.createElement('canvas'); cv.width = cv.height = 256; const g = cv.getContext('2d'), n = 8, s = 256 / n;
  g.fillStyle = '#9c9484'; g.fillRect(0, 0, 256, 256);
  for (let j = 0; j < n; j++) for (let i = -1; i < n; i++) { const v = 190 + hash2((i + n) % n, j) * 45; g.fillStyle = 'rgb(' + (v + 12 | 0) + ',' + (v + 4 | 0) + ',' + (v - 14 | 0) + ')'; rrect(g, i * s + (j % 2) * s / 2 + 2, j * s + 2, s - 4, s - 4, 7); g.fill(); }
  COBBLE = new THREE.CanvasTexture(cv); COBBLE.wrapS = COBBLE.wrapT = THREE.RepeatWrapping; COBBLE.encoding = THREE.sRGBEncoding; COBBLE.anisotropy = 4;
  return COBBLE;
}
function glowTex() {
  if (GLOW) return GLOW;
  const cv = document.createElement('canvas'); cv.width = cv.height = 64; const g = cv.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.25, 'rgba(255,255,255,0.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
  GLOW = new THREE.CanvasTexture(cv); return GLOW;
}
function tent(W, x, z) {
  const g = new THREE.Group(); g.position.set(x, heightAt(x, z), z); g.rotation.y = 0.6; W.group.add(g);
  part(GEO.pyr, M('#f77f00', { flatShading: true }), 2.0, 2.4, 2.0, 0, 1.2, 0, g, true); part(GEO.box, M('#3a2a1a'), 0.9, 1.2, 0.06, 0, 0.6, 1.36, g);
  W.circles.push({ x, z, r: 1.5 });
}
function campfire(W, x, z) {
  const g = new THREE.Group(); g.position.set(x, heightAt(x, z), z); W.group.add(g);
  for (let i = 0; i < 3; i++) part(GEO.cyl, M('#6b3e26'), 0.09, 1.0, 0.09, 0, 0.2, 0, g, true).rotation.set(0, i * Math.PI / 3, Math.PI / 2);
  for (let i = 0; i < 7; i++) part(GEO.ico0, M('#8d99ae', { flatShading: true }), 0.17, 0.13, 0.17, Math.cos(i * 0.9) * 0.62, 0.08, Math.sin(i * 0.9) * 0.62, g);
  W.emitters.push({ kind: 'fire', x, y: heightAt(x, z) + 0.25, z, t: 0 }, { kind: 'smoke', x, y: heightAt(x, z) + 0.9, z, t: 0, dark: true });
  W.circles.push({ x, z, r: 0.75 });
}
function scarecrow(W, x, z) {
  const g = new THREE.Group(); g.position.set(x, heightAt(x, z), z); g.rotation.y = rnd() * TAU; W.group.add(g);
  part(GEO.box, M('#8a5a3c'), 0.12, 2.2, 0.12, 0, 1.1, 0, g, true); part(GEO.box, M('#8a5a3c'), 1.6, 0.1, 0.1, 0, 1.6, 0, g, true);
  part(GEO.box, M('#bc6c25'), 0.7, 0.8, 0.3, 0, 1.35, 0, g, true); part(GEO.sphere, M('#f3d5b5'), 0.24, 0.24, 0.24, 0, 2.05, 0, g, true);
  part(GEO.cone, M('#6f4e37'), 0.42, 0.4, 0.42, 0, 2.42, 0, g, true);
}
function umbrella(W, x, z, col) {
  const g = new THREE.Group(); g.position.set(x, heightAt(x, z), z); W.group.add(g);
  part(GEO.cyl, M('#f4f1e8'), 0.05, 2.6, 0.05, 0, 1.3, 0, g, true); part(GEO.cone, M(col, { flatShading: true }), 1.7, 0.7, 1.7, 0, 2.7, 0, g, true);
  part(GEO.box, M(col), 0.9, 0.04, 1.9, 1.3, 0.05, 0.2, g); W.circles.push({ x, z, r: 0.2 });
}
function itemMesh(kind) {
  const g = new THREE.Group();
  if (kind === 'truffle') { part(GEO.ico0, M('#4a3426', { flatShading: true }), 0.3, 0.22, 0.28, 0, 0.14, 0, g, true); part(GEO.ico0, M('#5a4030', { flatShading: true }), 0.16, 0.14, 0.16, 0.2, 0.12, 0.1, g); }
  else if (kind === 'mushroom') { part(GEO.cyl, M('#f4f1e8'), 0.07, 0.26, 0.07, 0, 0.13, 0, g, true); part(GEO.sphere, M('#c1121f'), 0.22, 0.12, 0.22, 0, 0.3, 0, g, true); }
  else if (kind === 'herb') { for (let i = 0; i < 4; i++) { const a = i * 1.7; part(GEO.cone, M('#2d6a4f'), 0.05, 0.5, 0.05, Math.cos(a) * 0.1, 0.25, Math.sin(a) * 0.1, g); part(GEO.sphere, M('#c77dff'), 0.07, 0.07, 0.07, Math.cos(a) * 0.1, 0.52, Math.sin(a) * 0.1, g); } }
  else if (kind === 'gem') { const m = new THREE.Mesh(GEO.ico0, new THREE.MeshPhongMaterial({ color: C('#4cc9f0'), emissive: C('#1e88e5'), emissiveIntensity: 0.9, shininess: 120, flatShading: true })); m.scale.set(0.22, 0.3, 0.22); m.position.y = 0.3; m.castShadow = true; g.add(m); }
  else if (kind === 'pearl') { part(GEO.sphere, M('#f4f1e8'), 0.3, 0.1, 0.3, 0, 0.05, 0, g); part(GEO.sphere, new THREE.MeshPhongMaterial({ color: C('#ffffff'), emissive: C('#b8c8ff'), emissiveIntensity: 0.5, shininess: 150 }), 0.11, 0.11, 0.11, 0, 0.17, 0, g); }
  else if (kind === 'acorn') { part(GEO.sphere, GOLD, 0.17, 0.22, 0.17, 0, 0.22, 0, g, true); part(GEO.cyl, M('#7f5539'), 0.19, 0.1, 0.19, 0, 0.38, 0, g); part(GEO.cyl, M('#7f5539'), 0.03, 0.12, 0.03, 0, 0.48, 0, g); }
  else if (kind === 'chest') { part(GEO.box, M('#8a5a3c'), 0.9, 0.5, 0.6, 0, 0.25, 0, g, true); part(GEO.box, GOLD, 0.94, 0.12, 0.64, 0, 0.52, 0, g); part(GEO.box, GOLD, 0.16, 0.2, 0.05, 0, 0.4, 0.31, g); }
  return g;
}
function hiveMesh(W, h) {
  const g = new THREE.Group(); g.position.set(h.x, heightAt(h.x, h.z), h.z); W.group.add(g);
  part(GEO.box, M('#fffaf0'), 0.9, 0.5, 0.9, 0, 0.45, 0, g, true); part(GEO.box, M('#fffaf0'), 0.75, 0.45, 0.75, 0, 0.92, 0, g, true); part(GEO.box, M('#fffaf0'), 0.6, 0.4, 0.6, 0, 1.35, 0, g, true);
  part(GEO.pyr, M('#e9c46a', { flatShading: true }), 0.75, 0.35, 0.75, 0, 1.72, 0, g, true); part(GEO.box, M('#3a2a1a'), 0.3, 0.06, 0.02, 0, 0.4, 0.46, g);
  W.circles.push({ x: h.x, z: h.z, r: 0.65 }); h.mesh = g;
}
function nestMesh(W, n) {
  const g = new THREE.Group(); g.position.set(n.x, heightAt(n.x, n.z), n.z); W.group.add(g);
  const t = new THREE.Mesh(new THREE.TorusGeometry(0.3, 0.1, 6, 12), M('#8a5a3c')); t.rotation.x = Math.PI / 2; t.position.y = 0.1; g.add(t);
  for (let i = 0; i < 3; i++) part(GEO.sphere, M('#fffaf0'), 0.09, 0.11, 0.09, Math.cos(i * 2.1) * 0.1, 0.16, Math.sin(i * 2.1) * 0.1, g);
  n.mesh = g;
}
function binMesh(W, b) {
  const g = new THREE.Group(); g.position.set(b.x, heightAt(b.x, b.z), b.z); W.group.add(g);
  part(GEO.cyl, M('#6c757d'), 0.42, 0.95, 0.42, 0, 0.48, 0, g, true); part(GEO.cyl, M('#495057'), 0.47, 0.08, 0.47, 0, 0.98, 0, g, true);
  W.circles.push({ x: b.x, z: b.z, r: 0.5 });
}
function meshSquare(W) {
  const s = W.sq, t = cobbleTex(); t.repeat.set(13, 13);
  const m = new THREE.Mesh(GEO.circle, new THREE.MeshLambertMaterial({ map: t, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }));
  m.scale.set(s.r, 1, s.r); m.position.set(s.x, TOWN_Y + 0.03, s.z); m.receiveShadow = true; W.group.add(m);
}
function meshFountain(W) {
  const s = W.sq, g = new THREE.Group(); g.position.set(s.x, TOWN_Y, s.z); W.group.add(g);
  part(GEO.cyl, M('#d9d2c0'), 3.3, 0.7, 3.3, 0, 0.35, 0, g, true);
  part(GEO.circle, new THREE.MeshBasicMaterial({ color: C('#4cc9f0') }), 2.95, 1, 2.95, 0, 0.72, 0, g);
  part(GEO.cyl, M('#d9d2c0'), 0.5, 2.0, 0.5, 0, 1.0, 0, g, true); part(GEO.cyl, M('#d9d2c0'), 1.2, 0.25, 1.2, 0, 2.0, 0, g, true);
  part(GEO.cyl, GOLD, 0.8, 0.14, 0.8, 0, 3.1, 0, g, true).rotation.x = Math.PI / 2; W.spinners.push(g.children[g.children.length - 1]);
  W.emitters.push({ kind: 'fountain', x: s.x, y: TOWN_Y + 2.2, z: s.z, t: 0 }); W.circles.push({ x: s.x, z: s.z, r: 3.5 });
}
const LAMP_ON = new THREE.Color(2.4, 1.8, 1.0), LAMP_OFF = C('#3a3d44'), LAMP_BROKEN = C('#15161a');
const WIN_DAY = C('#8fa9bd'), WIN_DARK = C('#1b222c'), WIN_LIT = new THREE.Color(1.7, 1.25, 0.7);
const _lc = new THREE.Color(), _lc2 = new THREE.Color();
let lampT = 0, winK = -1, lampSel = 0;
function lampNight() { return 1 - sstep(0.3, 0.62, ENV.day); }
function zoneOf(W, x, z) {
  let best = null, bd = 1e9;
  for (const zn of W.zones) { const cx = zn.c ? zn.c.x : zn.sw.x, cz = zn.c ? zn.c.z : zn.sw.z, r = zn.r || 58, d = Math.hypot(x - cx, z - cz); if (d < r && d < bd) { bd = d; best = zn; } }
  return best;
}
function meshWindows(W) {
  const n = W.win.length; W.winMesh = null; if (!n) return;
  const mesh = inst(GEO.plane, new THREE.MeshBasicMaterial({ color: 0xffffff }), n);
  W.win.forEach((w, i) => {
    _dummy.position.set(w.x, w.y, w.z); _dummy.rotation.set(0, w.ry, 0); _dummy.scale.set(w.sx, w.sy, 1); _dummy.updateMatrix(); mesh.setMatrixAt(i, _dummy.matrix); mesh.setColorAt(i, WIN_DAY);
    w.zone = zoneOf(W, w.x, w.z); w.lit = hash2(w.x * 3.1, w.z * 2.7) < 0.66; w.k = 0.75 + hash2(w.x, w.z * 1.3) * 0.5;
  });
  W.group.add(finishInst(mesh)); W.winMesh = mesh; winK = -1;
}
function meshLamps(W) {
  const L = W.lamps, n = L.length; W.lampFx = null; if (!n) return;
  for (const l of L) { l.on = l.on !== false; l.broken = !!l.broken; if (l.zone && l.zone.lamps && l.zone.lamps.indexOf(l) < 0) l.zone.lamps.push(l); l.y = heightAt(l.x, l.z); l.st = -1; l.g = -1; }
  const metal = M('#4a4f5a');
  const poles = inst(GEO.cyl, metal, n), heads = inst(GEO.rbox, new THREE.MeshBasicMaterial({ color: 0xffffff }), n), caps = inst(GEO.cyl, metal, n);
  const gp = new Float32Array(n * 3), gc = new Float32Array(n * 3);
  L.forEach((l, i) => {
    _dummy.rotation.set(0, 0, 0);
    _dummy.position.set(l.x, l.y + 1.85, l.z); _dummy.scale.set(0.075, 3.7, 0.075); _dummy.updateMatrix(); poles.setMatrixAt(i, _dummy.matrix);
    _dummy.position.set(l.x, l.y + 3.78, l.z); _dummy.scale.set(0.44, 0.52, 0.44); _dummy.updateMatrix(); heads.setMatrixAt(i, _dummy.matrix); heads.setColorAt(i, LAMP_OFF);
    _dummy.position.set(l.x, l.y + 4.08, l.z); _dummy.scale.set(0.3, 0.07, 0.3); _dummy.updateMatrix(); caps.setMatrixAt(i, _dummy.matrix);
    gp[i * 3] = l.x; gp[i * 3 + 1] = l.y + 3.78; gp[i * 3 + 2] = l.z;
    W.circles.push({ x: l.x, z: l.z, r: 0.2 });
  });
  const pg = new THREE.BufferGeometry(); pg.setAttribute('position', new THREE.BufferAttribute(gp, 3)); pg.setAttribute('color', new THREE.BufferAttribute(gc, 3));
  const glow = new THREE.Points(pg, new THREE.PointsMaterial({ map: glowTex(), size: 7.5, sizeAttenuation: true, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, vertexColors: true, opacity: 0.6 }));
  W.group.add(finishInst(poles, true), finishInst(heads), finishInst(caps, true), glow); W.lampFx = { heads, glow, gc };
}
function meshBridge(W, b) {
  const g = new THREE.Group(); W.group.add(g); const n = 30, wood = M('#b07d4f'), dark = M('#8a5a3c'), sl = b.half * 2 / n;
  for (let i = 0; i < n; i++) {
    const t = (i + 0.5) / n * 2 - 1, x = b.x + t * b.half, y = TOWN_Y + 1.5 * (1 - t * t), a = Math.atan(-3 * t / b.half);
    part(GEO.box, i % 2 ? wood : dark, sl + 0.05, 0.22, b.w * 2, x, y - 0.11, b.z, g, true).rotation.z = a;
    if (i % 3 === 1) for (const s of [-1, 1]) { part(GEO.box, dark, 0.16, 1.15, 0.16, x, y + 0.55, b.z + s * (b.w - 0.12), g, true); part(GEO.box, dark, sl * 3 + 0.1, 0.1, 0.12, x + sl, TOWN_Y + 1.5 * (1 - Math.pow(t + 2 / n, 2)) + 1.08, b.z + s * (b.w - 0.12), g).rotation.z = Math.atan(-3 * (t + 2 / n) / b.half); }
  }
  for (const sx of [-5, 5]) part(GEO.cyl, dark, 0.4, 5.4, 0.4, b.x + sx, TOWN_Y - 0.4, b.z, g, true);
}
function meshPier(W, p) {
  const g = new THREE.Group(); g.position.set(p.x0, 0, p.z0); g.rotation.y = Math.atan2(p.ux, p.uz); W.group.add(g);
  const n = Math.floor(p.len / 0.9), wood = M('#b07d4f'), dark = M('#8a5a3c');
  for (let i = 0; i < n; i++) { const s = (i + 0.5) * p.len / n, y = p.y0 + (p.y1 - p.y0) * sstep(0, 7, s); part(GEO.box, i % 2 ? wood : dark, p.w * 2, 0.16, p.len / n + 0.04, 0, y - 0.08, s, g, true); }
  for (let s = 3; s < p.len; s += 4.5) for (const sx of [-1, 1]) part(GEO.cyl, dark, 0.16, 4.6, 0.16, sx * (p.w - 0.1), p.y0 - 2.4, s, g, true);
}
function meshBoat(W, x, z, ry, gold, big) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; W.group.add(g); const k = big ? 1.7 : 1;
  const hull = new THREE.Mesh(GEO.hull, gold ? GOLD2 : M('#b07d4f', { side: THREE.DoubleSide })); hull.scale.set(1.5 * k, 1.0 * k, 3.3 * k); hull.position.y = 0.55 * k; hull.castShadow = true; g.add(hull);
  part(GEO.cyl, M(gold ? '#fff3d6' : '#d9c2a0'), 1.25 * k, 0.08, 2.9 * k, 0, 0.42 * k, 0, g);
  if (big) { part(GEO.box, M('#f4f1e8'), 2.6, 1.5, 3.2, 0, 1.9, -0.6, g, true); part(GEO.box, M('#e63946'), 3.6, 0.25, 9.4, 0, 0.95, 0, g); part(GEO.cyl, M('#e63946'), 0.42, 1.5, 0.42, 0, 3.3, -0.9, g, true); W.emitters.push({ kind: 'smoke', x: x - Math.sin(ry) * -0.9, y: 4.3, z: z - Math.cos(ry) * -0.9, t: 0 }); }
  else { for (const sz of [-1.2, 1.0]) part(GEO.box, M(gold ? '#e63946' : '#8a5a3c'), 2.2, 0.1, 0.5, 0, 0.72, sz, g); part(GEO.cyl, M('#f4f1e8'), 0.04, 2.2, 0.04, 0, 1.5, -2.6, g); part(GEO.box, M('#e63946'), 0.7, 0.4, 0.03, 0.37, 2.35, -2.6, g); }
  W.bobbers.push({ g, x, z, k }); if (gold) W.emitters.push({ kind: 'spark', x, y: 1.2, z, t: 0 });
  return g;
}
function buildTownMeshes(W) {
  W.bobbers = []; W.spinners = W.spinners || [];
  const t = W.cfg.town;
  for (let k = 0; k < 8; k++) { const a = k * TAU / 8 + 0.39; W.lamps.push({ x: t.x + Math.cos(a) * 23.5, z: t.z + Math.sin(a) * 23.5 }); }
  for (const p of W.paths) {
    if (p.w < 2.4) continue; const dx = p.x1 - p.x0, dz = p.z1 - p.z0, len = Math.hypot(dx, dz), ux = dx / len, uz = dz / len; let side = 1, cnt = 0;
    for (let s = 30; s < len - 6 && cnt < 7; s += 26, side = -side) { const x = p.x0 + ux * s - uz * side * (p.w + 1.3), z = p.z0 + uz * s + ux * side * (p.w + 1.3); if (Math.hypot(x - t.x, z - t.z) < 150 && heightAt(x, z) > 1.2 && !inBox(x, z, 1.5) && pathMask(x, z) < 0.2) { W.lamps.push({ x, z }); cnt++; } }
  }
  meshSquare(W); meshFountain(W); meshWindows(W); meshLamps(W);
  for (const b of W.bridges) meshBridge(W, b);
  for (const p of W.piers) meshPier(W, p);
  { const p = W.piers[0], f = W.ferry; if (p && f) meshBoat(W, f.x + p.ux * 7 + p.uz * 4.6, f.z + p.uz * 7 - p.ux * 4.6, Math.atan2(p.ux, p.uz), false, true); }
  if (W.boat) meshBoat(W, W.boat.x, W.boat.z, W.boat.ry, true, false);
  for (const b of W.bins) binMesh(W, b);
  for (const it of W.items) {
    it.mesh = itemMesh(it.kind); it.mesh.position.set(it.x, it.y, it.z); it.mesh.rotation.y = hash2(it.x * 3, it.z * 5) * TAU; W.group.add(it.mesh);
    if (it.kind === 'acorn' || it.kind === 'gem' || it.kind === 'pearl' || it.kind === 'chest') W.emitters.push({ kind: 'spark', x: it.x, y: it.y + 0.5, z: it.z, t: rnd() * 4, item: it });
  }
  for (const h of W.hives) hiveMesh(W, h);
  for (const n of W.nests) nestMesh(W, n);
}
// ===== Фонари: обновление, щитки, поломки =====
function updateLamps(dt) {
  if (!W) return;
  lampT += dt;
  const k = lampNight(), fx = W.lampFx, L = W.lamps;
  if (fx) {
    let dirty = false, gdirty = false;
    for (let i = 0; i < L.length; i++) {
      const l = L[i], lit = l.on && !l.broken && (!l.zone || l.zone.power !== false), st = l.broken ? 2 : lit ? 1 : 0;
      if (l.st !== st) { l.st = st; fx.heads.setColorAt(i, st === 1 ? LAMP_ON : st === 2 ? LAMP_BROKEN : LAMP_OFF); dirty = true; }
      let g = st === 1 ? k : 0;
      if (st === 1 && l.fl > 0) { l.fl -= dt; g *= Math.sin(lampT * 43 + i * 7) > 0 ? 1 : 0.2; gdirty = true; }
      if (l.g !== g) { l.g = g; fx.gc[i * 3] = g; fx.gc[i * 3 + 1] = g * 0.8; fx.gc[i * 3 + 2] = g * 0.5; gdirty = true; }
    }
    if (dirty) fx.heads.instanceColor.needsUpdate = true;
    if (gdirty) fx.glow.geometry.attributes.color.needsUpdate = true;
    if ((lampSel -= dt) <= 0) {      // ближайшие фонари -> шейдер света
      lampSel = 0.2;
      const cx = camera.position.x, cz = camera.position.z, arr = U.lamps.value, N = arr.length, best = [];
      for (let i = 0; i < N; i++) arr[i].w = 0;
      for (let i = 0; i < L.length; i++) { const l = L[i]; if (l.st !== 1) continue; const d2 = (l.x - cx) * (l.x - cx) + (l.z - cz) * (l.z - cz); if (d2 < 150 * 150) best.push([d2, l]); }
      best.sort((a, b) => a[0] - b[0]);
      for (let i = 0; i < Math.min(N, best.length); i++) { const l = best[i][1]; arr[i].set(l.x, l.y + 3.6, l.z, 1.5 * k * (1 - sstep(110, 150, Math.sqrt(best[i][0])))); }
    }
  }
  const wm = W.winMesh;
  if (wm && Math.abs(k - winK) > 0.02) {
    winK = k;
    for (let i = 0; i < W.win.length; i++) { const w = W.win[i], on = w.lit && (!w.zone || w.zone.power !== false); _lc2.copy(on ? WIN_LIT : WIN_DARK).multiplyScalar(on ? w.k : 1); wm.setColorAt(i, _lc.copy(WIN_DAY).lerp(_lc2, k)); }
    wm.instanceColor.needsUpdate = true;
  }
}
function setZonePower(zone, on) {
  if (!zone) return;
  zone.power = !!on;
  for (const l of zone.lamps || []) l.on = zone.power;
  if (zone.power) Snd.click(); else Snd.hiss();
  toast((zone.name ? zone.name + ': ' : '') + (zone.power ? 'электричество включено' : 'электричество выключено'));
  emit('power', zone, zone.power);
}
function breakLamp(lamp) {
  if (!lamp || lamp.broken) return;
  const y = (lamp.y === undefined ? heightAt(lamp.x, lamp.z) : lamp.y) + 3.78;
  lamp.broken = true; lamp.on = false;
  fxSparks(lamp.x, y, lamp.z, 28); fxChunks(lamp.x, y, lamp.z, 10, C('#cfe3ee'), 0.09); Snd.bang();
  emit('lamp', lamp);
}
function hitLamp(lamp, speed) {
  if (!lamp || lamp.broken) return;
  if (speed > 5) { breakLamp(lamp); return; }
  fxSparks(lamp.x, (lamp.y === undefined ? heightAt(lamp.x, lamp.z) : lamp.y) + 3.78, lamp.z, 5); Snd.hit(); lamp.fl = 2.5;
}
reg('setZonePower', setZonePower); reg('breakLamp', breakLamp); reg('hitLamp', hitLamp); reg('updateLamps', updateLamps);

