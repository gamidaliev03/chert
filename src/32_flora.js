// ===== Текущий мир и выборки с сетки =====
let W = null;
function heightAt(x, z) {
  const HN = W.HN, HA = W.HALF; let fx = (x + HA) / W.HC, fz = (z + HA) / W.HC;
  if (fx < 0) fx = 0; else if (fx > HN - 1.001) fx = HN - 1.001;
  if (fz < 0) fz = 0; else if (fz > HN - 1.001) fz = HN - 1.001;
  const ix = fx | 0, iz = fz | 0, tx = fx - ix, tz = fz - iz, k = iz * HN + ix, H = W.H;
  const a = H[k], b = H[k + 1], c = H[k + HN], d = H[k + HN + 1];
  return (a + (b - a) * tx) * (1 - tz) + (c + (d - c) * tx) * tz;
}
function gridIdx(x, z) { const HN = W.HN; return clamp(Math.round((z + W.HALF) / W.HC), 0, HN - 1) * HN + clamp(Math.round((x + W.HALF) / W.HC), 0, HN - 1); }
function surfAt(x, z) { return W.S[gridIdx(x, z)]; }
function grassAt(x, z) { return W.G[gridIdx(x, z)]; }
function inst(geo, mat, n) { const m = new THREE.InstancedMesh(geo, mat, Math.max(1, n)); m.count = n; m.frustumCulled = false; return m; }
function finishInst(m, shadow) { m.instanceMatrix.needsUpdate = true; if (m.instanceColor) m.instanceColor.needsUpdate = true; m.castShadow = !!shadow; m.receiveShadow = !!shadow; return m; }

// ===== Трава: кольцо вокруг игрока =====
const GRASS = { R: 63, S: 1.5, N: 127 * 127, mesh: null, cells: null, mat: null, hScale: 1 };
function grassGeo(blades, h, w, spread) {
  const pos = [], col = [], nor = [];
  for (let b = 0; b < blades; b++) {
    const a = b / blades * TAU + b * 0.9, r = spread * (0.25 + 0.75 * ((b * 0.37) % 1)), cx = Math.cos(a) * r, cz = Math.sin(a) * r;
    const hh = h * (0.65 + 0.6 * ((b * 0.61) % 1)), lean = 0.28 * hh, tx = cx + Math.cos(a) * lean, tz = cz + Math.sin(a) * lean, px = -Math.sin(a) * w, pz = Math.cos(a) * w;
    pos.push(cx - px, 0, cz - pz, cx + px, 0, cz + pz, tx, hh, tz, cx + px, 0, cz + pz, cx - px, 0, cz - pz, tx, hh, tz);
    for (let k = 0; k < 2; k++) { col.push(0.55, 0.58, 0.45, 0.55, 0.58, 0.45, 1.05, 1.05, 0.9); nor.push(0, 1, 0, 0, 1, 0, 0, 1, 0); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  return g;
}
function initGrass() {
  const mat = LM({ vertexColors: true }); patchNature(mat, { sway: 0.22, push: 0.55, fade: true });
  const mesh = inst(grassGeo(5, 0.62, 0.075, 0.42), mat, GRASS.N); mesh.receiveShadow = true;
  _c.setRGB(1, 1, 1); for (let i = 0; i < GRASS.N; i++) mesh.setColorAt(i, _c);
  scene.add(mesh); GRASS.mesh = mesh; GRASS.mat = mat; GRASS.cells = new Int16Array(GRASS.N * 2).fill(32767);
  U.grassR.value = GRASS.R * GRASS.S;
}
function updateGrass(px, pz, force) {
  const S = GRASS.S, R = GRASS.R, N = GRASS.N, cells = GRASS.cells, mesh = GRASS.mesh, cx = Math.round(px / S), cz = Math.round(pz / S), D = 2 * R + 1, lim = W.HALF - 5;
  let budget = force ? N : 300;
  for (let i = 0; i < N && budget > 0; i++) {
    let gx = cells[i * 2], gz = cells[i * 2 + 1];
    if (gx === 32767) { gx = cx - R + (i % D); gz = cz - R + ((i / D) | 0); }
    else { const dx = gx - cx, dz = gz - cz; if (dx > R) gx -= D; else if (dx < -R) gx += D; else if (dz > R) gz -= D; else if (dz < -R) gz += D; else continue; }
    cells[i * 2] = gx; cells[i * 2 + 1] = gz; budget--;
    const h1 = hash2(gx, gz), wx = (gx + 0.5) * S + (hash2(gx + 71, gz - 13) - 0.5) * S * 1.1, wz = (gz + 0.5) * S + (hash2(gx - 37, gz + 29) - 0.5) * S * 1.1;
    const m = Math.abs(wx) < lim && Math.abs(wz) < lim ? grassAt(wx, wz) : 0;
    if (m < 40) { _dummy.position.set(0, -60, 0); _dummy.scale.setScalar(0.001); }
    else { const sc = (0.75 + h1 * 0.6) * (m / 255); _dummy.position.set(wx, heightAt(wx, wz) - 0.04, wz); _dummy.rotation.set(0, h1 * TAU, 0); _dummy.scale.set(sc, sc * (0.8 + 0.7 * hash2(gx * 3, gz * 7)) * GRASS.hScale, sc); }
    _dummy.updateMatrix(); mesh.setMatrixAt(i, _dummy.matrix);
    const v = 0.8 + hash2(gx - 5, gz + 3) * 0.4; _c.setRGB(v * (0.92 + h1 * 0.2), v, v * (0.8 + hash2(gx + 9, gz - 9) * 0.3)); mesh.setColorAt(i, _c);
  }
  mesh.instanceMatrix.needsUpdate = true; mesh.instanceColor.needsUpdate = true;
}

// ===== Цветы (собираемые) =====
const FLOWER_COL = [C('#ffffff'), C('#ff3b30'), C('#3a86ff')];
function buildFlowers(W) {
  const F = W.flowers, n = F.length; W.fm = null; if (!n) return;
  const stem = new THREE.CylinderGeometry(0.022, 0.03, 0.7, 4); stem.translate(0, 0.35, 0);
  const head = new THREE.CylinderGeometry(0.17, 0.09, 0.08, 6); head.translate(0, 0.74, 0);
  const core = new THREE.OctahedronGeometry(0.075); core.translate(0, 0.79, 0);
  const sm = LM({ color: C('#5f8a45') }); patchNature(sm, { sway: 0.2, push: 0.5 });
  const hm = LM({ flatShading: true }); patchNature(hm, { sway: 0.2, push: 0.5 });
  const cm = LM({ color: C('#ffd23f'), flatShading: true }); patchNature(cm, { sway: 0.2, push: 0.5 });
  const stems = inst(stem, sm, n), heads = inst(head, hm, n), cores = inst(core, cm, n); W.fm = { stems, heads, cores };
  for (let i = 0; i < n; i++) { const f = F[i]; f.idx = i; setFlower(W, f); heads.setColorAt(i, FLOWER_COL[f.type]); }
  W.group.add(finishInst(stems), finishInst(heads), finishInst(cores)); W.fm = { stems, heads, cores };
}
function setFlower(W, f) {
  const s = f.taken ? 0.0001 : f.s; _dummy.position.set(f.x, f.y, f.z); _dummy.rotation.set(0, f.rot, 0); _dummy.scale.set(s, s, s); _dummy.updateMatrix();
  const m = W.fm; m.stems.setMatrixAt(f.idx, _dummy.matrix); m.heads.setMatrixAt(f.idx, _dummy.matrix); m.cores.setMatrixAt(f.idx, _dummy.matrix);
  m.stems.instanceMatrix.needsUpdate = m.heads.instanceMatrix.needsUpdate = m.cores.instanceMatrix.needsUpdate = true;
}

// ===== Высокая трава (укрытие) =====
function buildTalls(W) {
  const P = W.talls; let n = 0; for (const p of P) n += Math.floor(p.r * p.r * 0.8);
  W.tallMesh = null; if (!n) return;
  const mat = LM({ vertexColors: true }); patchNature(mat, { sway: 0.13, push: 0.4 });
  const mesh = inst(grassGeo(6, 1.55, 0.085, 0.45), mat, n); let i = 0;
  for (const p of P) {
    const cnt = Math.floor(p.r * p.r * 0.8);
    for (let k = 0; k < cnt; k++, i++) {
      const a = rnd() * TAU, rad = Math.sqrt(rnd()) * p.r, x = p.x + Math.cos(a) * rad, z = p.z + Math.sin(a) * rad, m = grassAt(x, z);
      if (m < 30) { _dummy.position.set(0, -60, 0); _dummy.scale.setScalar(0.001); }
      else { const s = 0.8 + rnd() * 0.5; _dummy.position.set(x, heightAt(x, z) - 0.05, z); _dummy.rotation.set(0, rnd() * TAU, 0); _dummy.scale.set(s, s * (0.85 + rnd() * 0.4), s); }
      _dummy.updateMatrix(); mesh.setMatrixAt(i, _dummy.matrix);
      const v = 0.85 + rnd() * 0.3; mesh.setColorAt(i, _c.setRGB(v * 0.9, v, v * 0.75));
    }
    W.hides.push({ x: p.x, z: p.z, r: p.r * 0.92, kind: 'tall' });
  }
  W.group.add(mesh); W.tallMesh = mesh;
}

// ===== Кусты (укрытие) =====
function buildBushes(W) {
  const B = W.bushes, n = B.length; W.bushMesh = null; W.dotMesh = null; if (!n) return;
  const mat = LM(); patchNature(mat, { sway: 0.03, flat: true });
  const mesh = inst(GEO.ico, mat, n * 3), dots = inst(GEO.ico0, LM(), n * 4);
  const dotCols = ['#ff6b9d', '#ffd23f', '#ffffff', '#c77dff'].map(C);
  B.forEach((b, i) => {
    b.blobs = [{ dx: 0, dy: 0.9, dz: 0, s: 1.25 }, { dx: 0.9, dy: 0.65, dz: 0.3, s: 0.9 }, { dx: -0.8, dy: 0.7, dz: -0.4, s: 0.95 }];
    b.i0 = i * 3; b.wob = 0; b.y = heightAt(b.x, b.z); b.ci = i % 2;
    for (let k = 0; k < 4; k++) { const a = rnd() * TAU, e = 0.3 + rnd() * 0.9, r = 1.15 * b.s; _dummy.position.set(b.x + Math.cos(a) * Math.cos(e) * r, b.y + 0.8 * b.s + Math.sin(e) * r * 0.8, b.z + Math.sin(a) * Math.cos(e) * r); _dummy.rotation.set(0, 0, 0); _dummy.scale.setScalar(0.11 + rnd() * 0.07); _dummy.updateMatrix(); dots.setMatrixAt(i * 4 + k, _dummy.matrix); dots.setColorAt(i * 4 + k, dotCols[(i + k) % 4]); }
    W.hides.push({ x: b.x, z: b.z, r: 1.75 * b.s, kind: 'bush' });
  });
  W.group.add(mesh, dots); W.bushMesh = mesh; W.dotMesh = dots; placeBushes(W); paintBushes(W);
}
function placeBushes(W) {
  const mesh = W.bushMesh; if (!mesh) return;
  for (const b of W.bushes) {
    const w = b.wob > 0 ? 1 + Math.sin(U.time.value * 28) * 0.1 * b.wob : 1;
    b.blobs.forEach((o, k) => { _dummy.position.set(b.x + o.dx * b.s, b.y + o.dy * b.s, b.z + o.dz * b.s); _dummy.rotation.set(k, b.x, 0); _dummy.scale.set(o.s * b.s * w, o.s * b.s * (2 - w), o.s * b.s * w); _dummy.updateMatrix(); mesh.setMatrixAt(b.i0 + k, _dummy.matrix); });
  }
  mesh.instanceMatrix.needsUpdate = true;
}
function paintBushes(W) {
  const mesh = W.bushMesh; if (!mesh) return;
  for (const b of W.bushes) for (let k = 0; k < 3; k++) { _c.copy(W.pal.bush[b.ci]).multiplyScalar(0.85 + ((b.i0 + k) % 5) * 0.06); mesh.setColorAt(b.i0 + k, _c); }
  mesh.instanceColor.needsUpdate = true;
}

// ===== Деревья =====
// Инстансы по ячейкам 220 м: каждый меш со своей сферой отсечения, общие буферы геометрии
const CHUNK = 220;
function geoShare(src, sphere) { const g = new THREE.BufferGeometry(); for (const k in src.attributes) g.setAttribute(k, src.attributes[k]); g.setIndex(src.index); g.boundingSphere = sphere; return g; }
function chunkInst(geo, mat, mats, shadow) {
  const groups = new Map(), parts = [];
  for (let i = 0; i < mats.length; i++) { const e = mats[i].elements, k = Math.floor(e[12] / CHUNK) + '|' + Math.floor(e[14] / CHUNK); let g = groups.get(k); if (!g) groups.set(k, g = []); g.push(i); }
  for (const g of groups.values()) {
    let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9, z0 = 1e9, z1 = -1e9;
    for (const i of g) { const e = mats[i].elements; x0 = Math.min(x0, e[12]); x1 = Math.max(x1, e[12]); y0 = Math.min(y0, e[13]); y1 = Math.max(y1, e[13]); z0 = Math.min(z0, e[14]); z1 = Math.max(z1, e[14]); }
    const c = new THREE.Vector3((x0 + x1) / 2, (y0 + y1) / 2 + 4, (z0 + z1) / 2), r = Math.hypot(x1 - x0, y1 - y0, z1 - z0) / 2 + 12;
    const mesh = new THREE.InstancedMesh(geoShare(geo, new THREE.Sphere(c, r)), mat, g.length);
    g.forEach((i, j) => mesh.setMatrixAt(j, mats[i]));
    parts.push(finishInst(mesh, shadow));
  }
  return parts;
}
// прокси: плоская нумерация (t.i0 + k) -> (меш, индекс), чтобы перекраска работала как раньше
function instProxy(parts, n) {
  const map = new Array(n); let k = 0; for (const m of parts) for (let j = 0; j < m.count; j++) map[k++] = [m, j];
  return { parts, setColorAt(i, c) { const p = map[i]; if (p) p[0].setColorAt(p[1], c); }, get instanceColor() { return { set needsUpdate(v) { for (const m of parts) if (m.instanceColor) m.instanceColor.needsUpdate = true; } }; } };
}
const TRUNK_COL = [C('#8a5a3c'), C('#7a5236'), C('#6d4a3a'), C('#b08d57'), C('#6b6258')];
function buildTrees(W) {
  const T = W.trees; W.tm = null; if (!T.length) return;
  const trunkGeo = new THREE.CylinderGeometry(0.22, 0.36, 1, 7); trunkGeo.translate(0, 0.5, 0);
  const coneGeo = new THREE.ConeGeometry(1, 1, 12); coneGeo.translate(0, 0.5, 0);
  const frondGeo = new THREE.BoxGeometry(0.75, 0.05, 3.6); frondGeo.translate(0, 0, 1.8);
  const leafMat = LM(); patchNature(leafMat, { sway: 0.06, flat: true });
  const pineMat = LM(); patchNature(pineMat, { sway: 0.035 });
  const palmMat = LM({ side: THREE.DoubleSide }); patchNature(palmMat, { sway: 0.14, flat: true });
  const mT = [], mB = [], mC = [], mF = [];
  let iT = 0, iB = 0, iC = 0, iF = 0;
  for (const t of T) {
    const s = t.s, y = heightAt(t.x, t.z) - 0.12, th = t.type === 1 ? 1.7 * s : t.type === 3 ? 5.4 * s : t.type === 4 ? 3.6 * s : 2.7 * s, tw = t.type === 3 ? 0.7 : 1;
    _dummy.position.set(t.x, y, t.z); _dummy.rotation.set(t.type === 4 ? 0.14 : 0, hash2(t.x * 7, t.z * 3) * TAU, t.type === 4 ? -0.1 : 0); _dummy.scale.set(s * tw, th, s * tw); _dummy.updateMatrix(); mT.push(_dummy.matrix.clone());
    iT++;
    t.i0 = 0; t.ci = t.type === 2 ? 2 + (iT % 2) : (iT % 2);
    if (t.type === 0 || t.type === 2) {
      t.i0 = iB; const b = [[0, 3.7, 0, 2.1], [1.1, 3.1, 0.4, 1.4], [-0.9, 3.3, -0.6, 1.5]];
      for (const q of b) { _dummy.position.set(t.x + q[0] * s, y + q[1] * s, t.z + q[2] * s); _dummy.rotation.set(q[0], q[2] * 2, 0); _dummy.scale.setScalar(q[3] * s); _dummy.updateMatrix(); mB.push(_dummy.matrix.clone()); iB++; }
    } else if (t.type === 1) {
      t.i0 = iC; const c = [[2.1, 1.75, 3.1], [3.7, 1.35, 2.7], [5.0, 0.95, 2.3]];
      for (const q of c) { _dummy.position.set(t.x, y + q[0] * s, t.z); _dummy.rotation.set(0, q[0], 0); _dummy.scale.set(q[1] * s, q[2] * s, q[1] * s); _dummy.updateMatrix(); mC.push(_dummy.matrix.clone()); iC++; }
    } else if (t.type === 3) {
      t.i0 = iF; for (let k = 0; k < 7; k++) { _dummy.position.set(t.x, y + th, t.z); _dummy.rotation.set(0.42 + (k % 2) * 0.2, k * TAU / 7, 0, 'YXZ'); _dummy.scale.set(s, s, s * (0.8 + (k % 3) * 0.12)); _dummy.updateMatrix(); mF.push(_dummy.matrix.clone()); iF++; }
    }
    W.circles.push({ x: t.x, z: t.z, r: 0.42 * s });
  }
  const trunks = instProxy(chunkInst(trunkGeo, LM(), mT, true), mT.length), blobs = instProxy(chunkInst(GEO.ico, leafMat, mB, true), mB.length),
    cones = instProxy(chunkInst(coneGeo, pineMat, mC, true), mC.length), fronds = instProxy(chunkInst(frondGeo, palmMat, mF, false), mF.length);
  W.group.add.apply(W.group, trunks.parts.concat(blobs.parts, cones.parts, fronds.parts));
  W.tm = { trunks, blobs, cones, fronds }; paintTrees(W);
}
function paintTrees(W) {
  const m = W.tm; if (!m) return; const P = W.pal;
  W.trees.forEach((t, i) => m.trunks.setColorAt(i, _c.copy(TRUNK_COL[t.type === 3 ? 3 : t.type === 4 ? 4 : t.type === 2 ? 2 : t.type === 1 ? 1 : 0]).multiplyScalar(0.85 + hash2(t.x, t.z) * 0.3)));
  if (m.trunks.instanceColor) m.trunks.instanceColor.needsUpdate = true;
  for (const t of W.trees) {
    if (t.type === 0 || t.type === 2) for (let k = 0; k < 3; k++) m.blobs.setColorAt(t.i0 + k, _c.copy(P.tree[t.ci]).multiplyScalar(0.88 + k * 0.07));
    else if (t.type === 1) for (let k = 0; k < 3; k++) m.cones.setColorAt(t.i0 + k, _c.copy(P.pine).multiplyScalar(0.85 + k * 0.1));
    else if (t.type === 3) for (let k = 0; k < 7; k++) m.fronds.setColorAt(t.i0 + k, _c.copy(P.tree[0]).multiplyScalar(0.9 + (k % 3) * 0.08));
  }
  if (m.blobs.instanceColor) m.blobs.instanceColor.needsUpdate = true;
  if (m.cones.instanceColor) m.cones.instanceColor.needsUpdate = true;
  if (m.fronds.instanceColor) m.fronds.instanceColor.needsUpdate = true;
}

// ===== Камни, камыши, кувшинки =====
function buildRocks(W) {
  const R = W.rocks; W.rockMesh = null; if (!R.length) return;
  const mesh = inst(GEO.ico0, LM({ flatShading: true }), R.length);
  R.forEach((r, i) => { _dummy.position.set(r.x, heightAt(r.x, r.z) + r.sy * 0.3, r.z); _dummy.rotation.set(r.rx, r.ry, 0); _dummy.scale.set(r.s, r.sy, r.s * r.sz); _dummy.updateMatrix(); mesh.setMatrixAt(i, _dummy.matrix); r.v = 0.75 + ((i * 0.37) % 1) * 0.4; if (r.s > 0.9) W.circles.push({ x: r.x, z: r.z, r: r.s * 0.85 }); });
  W.group.add(finishInst(mesh, true)); W.rockMesh = mesh;
}
function paintRocks(W) {
  const m = W.rockMesh; if (!m) return; const snow = W.pal.rock;
  W.rocks.forEach((r, i) => m.setColorAt(i, _c.copy(snow).multiplyScalar(r.v))); m.instanceColor.needsUpdate = true;
}
function buildShoreLife(W) {
  const reeds = [], lilies = []; let tries = 0;
  while (reeds.length < 900 && tries++ < 60000) {
    const x = (rnd() - 0.5) * W.HALF * 1.9, z = (rnd() - 0.5) * W.HALF * 1.9, h = heightAt(x, z);
    if (h > -0.28 && h < 0.32) reeds.push({ x, z, h });
  }
  if (W.cfg.lake && !W.cfg.frozen) { tries = 0; while (lilies.length < 70 && tries++ < 20000) { const a = rnd() * TAU, d = Math.sqrt(rnd()) * (W.cfg.lake.r - 8), x = W.cfg.lake.x + Math.cos(a) * d, z = W.cfg.lake.z + Math.sin(a) * d, h = heightAt(x, z); if (h < -0.7 && h > -2.3) lilies.push({ x, z, fl: rnd() < 0.3 }); } }
  if (reeds.length) {
    const mesh = inst(grassGeo(4, 1.5, 0.05, 0.22), LM({ vertexColors: true, color: C('#6f8a4a') }), reeds.length);
    reeds.forEach((r, i) => { const s = 0.8 + rnd() * 0.7; _dummy.position.set(r.x, r.h - 0.05, r.z); _dummy.rotation.set(0, rnd() * TAU, 0); _dummy.scale.set(s, s, s); _dummy.updateMatrix(); mesh.setMatrixAt(i, _dummy.matrix); });
    W.group.add(finishInst(mesh));
  }
  if (lilies.length) {
    const mesh = inst(GEO.circle, LM({ color: C('#5f8f55') }), lilies.length);
    lilies.forEach((l, i) => { const s = 0.45 + rnd() * 0.35; _dummy.position.set(l.x, 0.09, l.z); _dummy.rotation.set(0, rnd() * TAU, 0); _dummy.scale.set(s, 1, s); _dummy.updateMatrix(); mesh.setMatrixAt(i, _dummy.matrix); });
    const fl = inst(GEO.ico0, LM({ color: C('#ff8fc7'), flatShading: true }), lilies.filter(l => l.fl).length);
    lilies.filter(l => l.fl).forEach((l, i) => { _dummy.position.set(l.x, 0.2, l.z); _dummy.rotation.set(0, 0, 0); _dummy.scale.set(0.18, 0.14, 0.18); _dummy.updateMatrix(); fl.setMatrixAt(i, _dummy.matrix); });
    W.group.add(finishInst(mesh), finishInst(fl));
  }
}

// ===== Сезонная перекраска флоры =====
function seasonFlora(W) {
  const P = W.pal, wi = Math.floor(((ENV.season % 4) + 4) % 4);
  if (GRASS.mat) GRASS.mat.color.copy(P.grass);
  GRASS.hScale = wi === 3 ? 0.55 : 1;
  if (W.tallMesh) W.tallMesh.material.color.copy(P.grass);
  if (W.fm) { W.fm.stems.material.color.copy(C(wi === 3 ? '#8a7a5a' : '#5f8a45')); W.fm.cores.material.color.copy(C(wi === 3 ? '#b9a37a' : '#ffd23f')); }
  paintTrees(W); paintBushes(W); paintRocks(W);
}
function updateFlora(dt) {
  if (!W) return;
  if (W.wob) { W.wob = false; for (const b of W.bushes) if (b.wob > 0) { b.wob = Math.max(0, b.wob - dt * 2.2); W.wob = true; } placeBushes(W); }
}
