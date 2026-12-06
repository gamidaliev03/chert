// ===== Физика пропсов =====
const G_ACC = 20;
const PHYS = { fast: [], sndT: 0, top: null, aw: [], ret: { x: 0, z: 0 } };
const Yv = new THREE.Vector3(0, 1, 0);
const AXES = { x: new THREE.Vector3(1, 0, 0), y: new THREE.Vector3(0, 1, 0), z: new THREE.Vector3(0, 0, 1) };
const _q = new THREE.Quaternion(), _q2 = new THREE.Quaternion(), _v = new THREE.Vector3(), _v2 = new THREE.Vector3(), _v3 = new THREE.Vector3(), _vb = new THREE.Vector3(), _m = new THREE.Matrix4();

// r — радиус для столкновений, hh — полувысота, floats — плавучесть (1 / доля погружения), axis — ось качения
const PROP_DEF = {
  crate:   { r: 0.62, hh: 0.5,  m: 2.2, rest: 0.25, fric: 0.75, floats: 1.7, shape: 'box', stable: ['x', 'y', 'z'] },
  barrel:  { r: 0.47, hh: 0.53, m: 2.6, rest: 0.3,  fric: 0.5,  floats: 1.8, shape: 'cyl', axis: 'y', stable: ['y'] },
  hay:     { r: 1.25, hh: 0.65, m: 7,   rest: 0.05, fric: 0.95, floats: 1.6, shape: 'cyl', stable: ['y'], tramp: 13 },
  boulder: { r: 1.1,  hh: 0.9,  m: 12,  rest: 0.15, fric: 0.9,  floats: 0,   shape: 'sphere' },
  boat:    { r: 1.2,  hh: 0.34, m: 4,   rest: 0.1,  fric: 0.8,  floats: 3,   shape: 'box', stable: ['y'] },
  melon:   { r: 0.34, hh: 0.3,  m: 0.6, rest: 0.55, fric: 0.4,  floats: 2,   shape: 'sphere', breakAt: 12 },
  cone:    { r: 0.3,  hh: 0.33, m: 0.5, rest: 0.3,  fric: 0.6,  floats: 2,   shape: 'cone', stable: ['y'] },
  can:     { r: 0.14, hh: 0.16, m: 0.15, rest: 0.45, fric: 0.3, floats: 2.4, shape: 'cyl', axis: 'y', stable: ['y'] },
  ball:    { r: 0.42, hh: 0.42, m: 0.5, rest: 0.8,  fric: 0.25, floats: 2,   shape: 'sphere' },
  tire:    { r: 0.5,  hh: 0.51, m: 1.2, rest: 0.6,  fric: 0.3,  floats: 2.2, shape: 'cyl', axis: 'z', stable: [] },
  log:     { r: 0.55, hh: 0.34, m: 3,   rest: 0.2,  fric: 0.5,  floats: 2,   shape: 'cyl', axis: 'x', stable: [] },
};
const PROP_COL = { crate: '#c98f4e', barrel: '#9c6644', hay: '#e9c46a', boulder: '#8d99ae', boat: '#b07d4f', melon: '#2d6a4f', cone: '#ff7b00', can: '#e63946', ball: '#ff595e', tire: '#2b2d42', log: '#7f5539' };
GEO.tire = new THREE.TorusGeometry(0.36, 0.15, 8, 16);
GEO.ball = (() => {
  const g = new THREE.IcosahedronGeometry(1, 2), n = g.attributes.position.count, col = new Float32Array(n * 3), cs = [C('#ff595e'), C('#ffffff'), C('#4cc9f0'), C('#ffffff'), C('#ffd166'), C('#ffffff')];
  for (let i = 0; i < n; i += 3) {
    let cx = 0, cz = 0; for (let k = 0; k < 3; k++) { cx += g.attributes.position.getX(i + k); cz += g.attributes.position.getZ(i + k); }
    const c = cs[Math.floor((Math.atan2(cz, cx) / TAU + 0.5) * 6) % 6];
    for (let k = 0; k < 3; k++) { col[(i + k) * 3] = c.r; col[(i + k) * 3 + 1] = c.g; col[(i + k) * 3 + 2] = c.b; }
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); return g;
})();
const BALL_MAT = LM({ vertexColors: true });

function makePropMesh(type) {
  const g = new THREE.Group(), inner = new THREE.Group(); g.add(inner); g.userData.inner = inner;
  const P = (geo, mat, sx, sy, sz, x, y, z, sh) => part(geo, mat, sx, sy, sz, x, y, z, inner, sh);
  if (type === 'crate') { P(GEO.box, M('#c98f4e'), 1, 1, 1, 0, 0, 0, true); P(GEO.box, M('#8a5a3c'), 1.04, 0.13, 1.04, 0, 0.34, 0); P(GEO.box, M('#8a5a3c'), 1.04, 0.13, 1.04, 0, -0.34, 0); }
  else if (type === 'barrel') { P(GEO.cyl, M('#9c6644'), 0.45, 1.05, 0.45, 0, 0, 0, true); for (const y of [-0.3, 0.3]) P(GEO.cyl, M('#495057'), 0.47, 0.07, 0.47, 0, y, 0); }
  else if (type === 'hay') { P(GEO.cyl, M('#e9c46a', { flatShading: true }), 1.25, 1.3, 1.25, 0, 0, 0, true); P(GEO.cyl, M('#d4a373'), 0.85, 0.05, 0.85, 0, 0.66, 0); P(GEO.cyl, M('#d4a373'), 0.45, 0.05, 0.45, 0, 0.68, 0); }
  else if (type === 'boulder') { P(GEO.ico0, M('#8d99ae', { flatShading: true }), 1.1, 0.9, 1.0, 0, 0, 0, true); P(GEO.ico0, M('#7d8597', { flatShading: true }), 0.6, 0.5, 0.6, 0.6, -0.3, 0.3, true); }
  else if (type === 'boat') { const h = new THREE.Mesh(GEO.hull, M('#b07d4f', { side: THREE.DoubleSide })); h.scale.set(0.85, 0.55, 1.8); h.position.y = 0.16; h.castShadow = true; inner.add(h); P(GEO.box, M('#8a5a3c'), 1.3, 0.07, 0.34, 0, 0.05, -0.5); P(GEO.box, M('#8a5a3c'), 1.3, 0.07, 0.34, 0, 0.05, 0.6); }
  else if (type === 'melon') { P(GEO.sphere, M('#2d6a4f'), 0.34, 0.3, 0.34, 0, 0, 0, true); P(GEO.cyl, M('#1b4332'), 0.345, 0.06, 0.345, 0, 0, 0); }
  else if (type === 'cone') { P(GEO.cone, M('#ff7b00'), 0.26, 0.62, 0.26, 0, 0.03, 0, true); P(GEO.box, M('#ff7b00'), 0.56, 0.05, 0.56, 0, -0.3, 0, true); P(GEO.cyl, M('#ffffff'), 0.17, 0.1, 0.17, 0, 0.04, 0); }
  else if (type === 'can') { P(GEO.cyl, M('#e63946'), 0.13, 0.3, 0.13, 0, 0, 0, true); P(GEO.cyl, M('#ced4da'), 0.132, 0.04, 0.132, 0, 0.14, 0); P(GEO.cyl, M('#ced4da'), 0.132, 0.04, 0.132, 0, -0.14, 0); }
  else if (type === 'ball') { const m = new THREE.Mesh(GEO.ball, BALL_MAT); m.scale.setScalar(0.42); m.castShadow = true; inner.add(m); }
  else if (type === 'tire') { const m = new THREE.Mesh(GEO.tire, M('#2b2d42')); m.castShadow = true; inner.add(m); }
  else if (type === 'log') { P(GEO.cyl, M('#7f5539'), 0.34, 2.4, 0.34, 0, 0, 0, true).rotation.z = Math.PI / 2; P(GEO.cyl, M('#ddb892'), 0.29, 2.42, 0.29, 0, 0, 0).rotation.z = Math.PI / 2; }
  return g;
}

function spawnBody(type, x, y, z, def, mesh, extra) {
  const p = { type, def, mesh, inner: mesh.userData.inner, x, y, z, vx: 0, vy: 0, vz: 0, q: new THREE.Quaternion(), w: new THREE.Vector3(), spin: Math.random() * TAU, hh: def.hh, r: def.r, m: def.m,
    sleep: false, restT: 0, grounded: false, afloat: false, wet: false, tum: false, sq: 0, sup: null, dead: false, hitDone: false, life: undefined, onHit: null, onExpire: null };
  if (extra) Object.assign(p, extra);
  mesh.position.set(x, y, z); scene.add(mesh); W.props.push(p); return p;
}
function spawnProp(type, x, z, extra) {
  const def = PROP_DEF[type];
  if (type !== 'boat' && !(extra && extra.y !== undefined)) { let k = 0; while (heightAt(x, z) < 0.9 && k++ < 40) { const a = k * 2.4, d = 2 + k * 0.9; x += Math.cos(a) * d; z += Math.sin(a) * d; } }   // не ставим посреди воды
  const y = extra && extra.y !== undefined ? extra.y : groundAt(x, z) + def.hh;
  return spawnBody(type, x, y, z, def, makePropMesh(type), extra);
}
function wake(p) { if (p.dead) return; p.sleep = false; p.restT = 0; for (const c of W.props) if (c.sup === p) { c.sleep = false; c.restT = 0; } }
function breakProp(p) {
  if (p.dead) return; p.dead = true;
  fxChunks(p.x, p.y, p.z, p.type === 'melon' ? 14 : 9, C(p.type === 'melon' ? '#e63946' : (PROP_COL[p.type] || '#c98f4e')), p.r * 0.8);
  if (p.type === 'melon') fxBurst(FX.norm, p.x, p.y, p.z, 10, { r: 0.2, jv: 3, vy: [1, 4], life: [0.4, 0.8], s: [0.16, 0.05], c0: [0.85, 0.15, 0.2], a: 0.9, kind: K_DROP, grav: 9.8 });
  if (PHYS.sndT <= 0) { PHYS.sndT = 0.08; Snd.pop(); }
  for (const c of W.props) if (c.sup === p) { c.sleep = false; c.restT = 0; }
}
function impactFx(p, v) {
  p.sq = Math.min(0.42, v * 0.035);
  if (p.afloat || p.wet) return;
  if (PHYS.sndT <= 0) { PHYS.sndT = 0.07; if (p.m > 1.5) Snd.land(); else Snd.pop(); }
  if (v > 4) fxDust(p.x, p.y - p.hh, p.z, Math.min(9, 2 + ((v * p.m * 0.3) | 0)), 0.5 + p.r * 0.5);
  if (p.def.breakAt && v > p.def.breakAt) breakProp(p);
}

function stepBody(p, h) {
  const def = p.def;
  p.vy -= G_ACC * h;
  const g0 = groundAt(p.x, p.z), water = !onIce(p.x, p.z) && g0 < -0.05;
  p.afloat = false;
  if (water && def.floats > 0) {
    const sub = clamp((waveAt(p.x, p.z, U.time.value) - (p.y - p.hh)) / (2 * p.hh), 0, 1);
    if (sub > 0) {
      p.vy += G_ACC * def.floats * sub * h;
      const k = Math.max(0, 1 - 2.4 * sub * h), kv = Math.max(0, 1 - 5 * sub * h);
      p.vx *= k; p.vz *= k; p.vy *= kv; p.afloat = true;
      if (!p.wet) { p.wet = true; if (p.vy < -2.5 || p.m > 1.5) { fxSplash(p.x, p.z, p.m > 1.5); if (PHYS.sndT <= 0) { PHYS.sndT = 0.08; Snd.splash(p.m > 1.5); } } }
    }
  }
  if (!p.afloat) p.wet = false;
  const ox = p.x, oz = p.z;
  p.x += p.vx * h; p.y += p.vy * h; p.z += p.vz * h;
  resolveStatic(p, p.r);
  { const dx = p.x - ox, dz = p.z - oz;
    if (dx !== 0 || dz !== 0) {
      const l = Math.hypot(dx, dz), nx = dx / l, nz = dz / l, vn = p.vx * nx + p.vz * nz;
      if (vn < 0) { p.vx -= (1 + def.rest) * vn * nx; p.vz -= (1 + def.rest) * vn * nz; if (vn < -3) { impactFx(p, -vn); if (p.onHit && !p.hitDone) { p.hitDone = true; p.onHit(p, -vn); } } }
    } }
  const g = groundAt(p.x, p.z);
  p.grounded = false;
  if (p.y - p.hh <= g) {
    const e = 0.5, nx = groundAt(p.x - e, p.z) - groundAt(p.x + e, p.z), nz = groundAt(p.x, p.z - e) - groundAt(p.x, p.z + e), ny = 2 * e, nl = Math.hypot(nx, ny, nz);
    const vn = (p.vx * nx + p.vy * ny + p.vz * nz) / nl;
    if (vn < 0) {
      const j = -(1 + (vn < -1.5 ? def.rest : 0)) * vn;
      p.vx += nx / nl * j; p.vy += ny / nl * j; p.vz += nz / nl * j;
      if (vn < -2.5) impactFx(p, -vn);
      if (p.onHit && !p.hitDone) { p.hitDone = true; p.onHit(p, -vn); }
    }
    p.y = g + p.hh; if (p.vy < 0) p.vy = 0;
    const hs = Math.hypot(p.vx, p.vz);
    if (def.fric >= 0.5 && hs < 0.7 && !p.afloat) { p.vx = 0; p.vz = 0; }
    else {
      const k = Math.max(0, 1 - def.fric * 5 * h); p.vx *= k; p.vz *= k;
      // сопротивление качению: круглые тела останавливаются на пологих склонах
      if (def.shape === 'sphere' || def.axis) { const h2 = Math.hypot(p.vx, p.vz), dec = Math.max(0.9 * h, 1e-6); if (h2 <= dec) { p.vx = 0; p.vz = 0; } else { const kk = (h2 - dec) / h2; p.vx *= kk; p.vz *= kk; } }
    }
    p.grounded = true;
  }
  if (p.life !== undefined) { p.life -= h; if (p.life <= 0) { p.dead = true; if (p.onExpire) p.onExpire(p); } }
}

function collideBodies() {
  const P = W.props, A = PHYS.aw; A.length = 0;
  for (let i = 0; i < P.length; i++) { const p = P[i]; if (!p.sleep && !p.dead) A.push(p); }
  for (let i = 0; i < A.length; i++) {
    const a = A[i];
    for (let j = 0; j < P.length; j++) {
      const b = P[j]; if (b === a || b.dead) continue;
      const dx = b.x - a.x, dz = b.z - a.z, rs = a.r + b.r, d2 = dx * dx + dz * dz;
      if (d2 > rs * rs) continue;
      const dy = b.y - a.y, hs = a.hh + b.hh;
      if (dy <= -hs + 0.3) {
        // a стоит на b
        if (dy < -hs - 0.02 || d2 > Math.max(a.r, b.r) * Math.max(a.r, b.r) * 0.62 || a.vy > 0.5) continue;
        const v = -a.vy;
        a.y = b.y + hs; a.vy = 0; a.grounded = true; a.sup = b;
        if (v > 2.5) { impactFx(a, v); if (a.onHit && !a.hitDone) { a.hitDone = true; a.onHit(a, v); } }
        b.vy -= v * a.m / b.m * 0.35; if (v > 1) wake(b);
        continue;
      }
      if (dy >= hs || dy <= -hs) continue;
      const d = Math.sqrt(d2) || 0.001, nx = dx / d, nz = dz / d, ov = rs - d, ma = a.m, mb = b.m, ka = mb / (ma + mb), kb = ma / (ma + mb);
      a.x -= nx * ov * ka; a.z -= nz * ov * ka; b.x += nx * ov * kb; b.z += nz * ov * kb;
      const rvn = (a.vx - b.vx) * nx + (a.vz - b.vz) * nz;
      if (rvn > 0) {
        const e = Math.min(a.def.rest, b.def.rest), j2 = (1 + e) * rvn / (1 / ma + 1 / mb);
        a.vx -= nx * j2 / ma; a.vz -= nz * j2 / ma; b.vx += nx * j2 / mb; b.vz += nz * j2 / mb;
        if (rvn > 2.5) { impactFx(a, rvn * ka); impactFx(b, rvn * kb); if (a.onHit && !a.hitDone) { a.hitDone = true; a.onHit(a, rvn); } if (b.onHit && !b.hitDone) { b.hitDone = true; b.onHit(b, rvn); } }
        if (rvn > 0.2 || ov > 0.02) wake(b);
      }
    }
  }
}

// A — мировая ось тела (горизонтальная): строим ориентацию «лёжа на боку»
function rollBasis(p, A, out) {
  const ax = p.def.axis;
  if (ax === 'y') { _v2.crossVectors(A, Yv).normalize(); _v3.crossVectors(A, _v2); _m.makeBasis(_v3, A, _v2); }
  else { _v2.copy(Yv).multiplyScalar(_v3.copy(AXES.y).applyQuaternion(p.q).y >= 0 ? 1 : -1); if (ax === 'x') { _v3.crossVectors(A, _v2); _m.makeBasis(A, _v2, _v3); } else { _v3.crossVectors(_v2, A); _m.makeBasis(_v3, _v2, A); } }
  return out.setFromRotationMatrix(_m);
}
function orientBody(p, dt) {
  const def = p.def, hs = Math.hypot(p.vx, p.vz);
  if (def.shape === 'sphere') {
    if (p.grounded || p.afloat) p.w.set(p.vz / p.r, 0, -p.vx / p.r);
    const ang = p.w.length() * dt; if (ang > 1e-5) { _q.setFromAxisAngle(_v.copy(p.w).normalize(), ang); p.q.premultiply(_q); }
    return;
  }
  if (def.axis) {
    _v.copy(AXES[def.axis]).applyQuaternion(p.q);
    const lying = def.axis !== 'y' || Math.abs(_v.y) < 0.72;
    p.hh = damp(p.hh, lying ? def.r : def.hh, 12, dt);
    if (hs > 1.1) { _v2.set(p.vz, 0, -p.vx).normalize(); rollBasis(p, _v2, _q2); p.q.slerp(_q2, 1 - Math.exp(-8 * dt)); p.spin += hs / def.r * dt; }
    else if (!lying) { _v2.set(0, _v.y > 0 ? 1 : -1, 0); _q2.setFromUnitVectors(_v, _v2).multiply(p.q); p.q.slerp(_q2, 1 - Math.exp(-9 * dt)); }
    else if (Math.abs(_v.y) > 0.02) { _v.y = 0; if (_v.lengthSq() > 1e-6) { _v.normalize(); rollBasis(p, _v, _q2); p.q.slerp(_q2, 1 - Math.exp(-9 * dt)); } }
    p.inner.rotation[def.axis] = p.spin;
    return;
  }
  // коробки, конусы, стога: кувыркаются на скорости, на месте встают ровно
  if (p.grounded && hs > 1.5) { p.tum = true; p.w.set(p.vz / p.hh, 0, -p.vx / p.hh); }
  if (p.tum) {
    const ang = p.w.length() * dt;
    if (ang > 1e-5) { _q.setFromAxisAngle(_v.copy(p.w).normalize(), ang); p.q.premultiply(_q); }
    if (p.grounded && hs <= 1.5) {
      let best = -1;
      for (const k of def.stable) { _v.copy(AXES[k]).applyQuaternion(p.q); if (Math.abs(_v.y) > best) { best = Math.abs(_v.y); _vb.copy(_v); } }
      if (best > 0.9995) p.tum = false;
      else { _v2.copy(_vb); _v3.set(0, _vb.y > 0 ? 1 : -1, 0); _q2.setFromUnitVectors(_v2, _v3).multiply(p.q); p.q.slerp(_q2, 1 - Math.exp(-10 * dt)); }
    }
  }
}
function syncBody(p, dt) {
  if (p.sq > 0) p.sq = Math.max(0, p.sq - dt * 3.5);
  p.mesh.position.set(p.x, p.y, p.z); p.mesh.quaternion.copy(p.q);
  const s = p.sq; p.inner.scale.set(1 + s * 0.45, 1 - s, 1 + s * 0.45);
}
function updatePhysics(dt) {
  const P = W.props; if (!P) return;
  PHYS.sndT -= dt;
  const n = dt > 0.022 ? 2 : 1, h = dt / n;
  for (let s = 0; s < n; s++) {
    for (let i = 0; i < P.length; i++) { const p = P[i]; if (!p.sleep && !p.dead) stepBody(p, h); }
    collideBodies();
  }
  const F = PHYS.fast; F.length = 0;
  for (let i = P.length - 1; i >= 0; i--) {
    const p = P[i];
    if (p.dead) { scene.remove(p.mesh); P.splice(i, 1); continue; }
    if (p.sleep && p.sq <= 0) continue;
    if (!p.sleep) {
      if (p.grounded && !p.afloat && p.life === undefined) {
        if (p.vx * p.vx + p.vy * p.vy + p.vz * p.vz < 0.02) { p.restT += dt; if (p.restT > 0.5) { p.sleep = true; p.vx = p.vy = p.vz = 0; p.w.set(0, 0, 0); } } else p.restT = 0;
      } else if (!p.afloat) p.restT = 0;
      orientBody(p, dt);
      if (p.vx * p.vx + p.vy * p.vy + p.vz * p.vz > 12) F.push(p);
    }
    syncBody(p, dt);
  }
}

// ===== Взаимодействие с игроком и взрывами =====
PHYS.kick = function (x, y, z, dx, dz, power, reach) {
  let best = null, bd = 1e9;
  for (const p of W.props) {
    if (p.dead) continue;
    const ex = p.x - x, ez = p.z - z, d = Math.hypot(ex, ez);
    if (d > (reach || 2.2) + p.r || Math.abs(p.y - y) > 1.6) continue;
    if (d > 0.01 && (ex * dx + ez * dz) / d < 0.25) continue;
    const k = power / (0.6 + p.m * 0.35);
    p.vx += dx * k; p.vz += dz * k; p.vy += k * 0.28;
    p.w.set(rand(-1, 1), rand(-1, 1), rand(-1, 1)).multiplyScalar(k * 0.8);
    wake(p);
    if (d < bd) { bd = d; best = p; }
  }
  return best;
};
PHYS.blast = function (x, y, z, R, power) {
  for (const p of W.props) {
    if (p.dead) continue;
    const ex = p.x - x, ey = p.y - y, ez = p.z - z, d = Math.hypot(ex, ey, ez);
    if (d > R + p.r) continue;
    const k = power * (1 - d / (R + p.r)) / (0.6 + p.m * 0.3), l = d || 1;
    p.vx += ex / l * k; p.vy += Math.abs(ey / l) * k + k * 0.5; p.vz += ez / l * k;
    p.w.set(rand(-1, 1), rand(-1, 1), rand(-1, 1)).multiplyScalar(k);
    wake(p);
  }
};
// игрок расталкивает пропы; out — на сколько сдвинуть самого игрока
function pushProps(px, feet, pz, pr, vx, vz, out) {
  out.x = 0; out.z = 0;
  for (const p of W.props) {
    if (p.dead) continue;
    const dx = p.x - px, dz = p.z - pz, rs = p.r + pr, d2 = dx * dx + dz * dz;
    if (d2 > rs * rs) continue;
    if (feet > p.y + p.hh - 0.3 || feet + 1.6 < p.y - p.hh) continue;
    const d = Math.sqrt(d2) || 0.001, nx = dx / d, nz = dz / d, ov = rs - d, kp = p.m / (p.m + 2.5);
    p.x += nx * ov * kp; p.z += nz * ov * kp; out.x -= nx * ov * (1 - kp); out.z -= nz * ov * (1 - kp);
    const vn = vx * nx + vz * nz, pv = p.vx * nx + p.vz * nz;
    if (vn > pv) { const k = (vn - pv) * 0.9 / (0.6 + p.m * 0.12); p.vx += nx * k; p.vz += nz * k; if (k > 0.25) wake(p); }
  }
}
// верх самого высокого пропа под ногами (для прыжков и батутов)
function propTop(px, pz, feet) {
  let best = -1e9; PHYS.top = null;
  for (const p of W.props) {
    if (p.dead) continue;
    const dx = p.x - px, dz = p.z - pz; if (dx * dx + dz * dz > p.r * p.r * 0.92) continue;
    const top = p.y + p.hh; if (feet > top - 0.6 && top > best) { best = top; PHYS.top = p; }
  }
  return best;
}
