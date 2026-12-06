// ===== Животные: инстансные фигурки, поведение, звуки =====

// --- виды: пропорции, цвета, повадки ---
const LF_SPEC = {
  cow:     { g:'quad', bw:0.92, bh:0.98, bl:1.50, leg:0.78, legR:0.16, head:0.44, neck:0.30, tail:'tuft', ears:'round', horn:'cow',  col:'#f0e9dd', pat:'#4a3c33', head:'#efe7da', muzzle:'#e0b6a2', legc:'#3c3229', tailc:'#3c3229', spots:1, sc:0.78, spd:0.85, run:3.4, fear:5,  sound:'moo',   home:'farm',  sleep:1 },
  sheep:   { g:'quad', bw:0.82, bh:0.85, bl:1.20, leg:0.60, legR:0.11, head:0.30, neck:0.20, tail:'stub', ears:'side',  horn:'none', col:'#efe6d4', pat:'#d9cdb6', head:'#3b332b', muzzle:'#2e2822', legc:'#3b332b', tailc:'#efe6d4', wool:1, sc:0.61, spd:1.00, run:3.8, fear:6,  sound:'bleat', home:'field', sleep:1 },
  pig:     { g:'quad', bw:0.86, bh:0.80, bl:1.30, leg:0.48, legR:0.13, head:0.34, neck:0.14, tail:'stub', ears:'flat',  horn:'none', col:'#e7a49e', pat:'#d78d87', head:'#e7a49e', muzzle:'#d07d76', legc:'#c9756e', tailc:'#e7a49e', sc:0.64, spd:0.90, run:3.2, fear:5,  sound:'oink',  home:'farm',  sleep:1 },
  dog:     { g:'quad', bw:0.42, bh:0.45, bl:0.86, leg:0.44, legR:0.07, head:0.20, neck:0.18, tail:'up',   ears:'flop',  horn:'none', col:'#a9713f', pat:'#7d4f28', head:'#a9713f', muzzle:'#3a2a1c', legc:'#3a2a1c', tailc:'#a9713f', sc:0.57, spd:1.60, run:5.0, fear:0,  sound:'bark',  home:'house', sleep:0, dom:1 },
  cat:     { g:'quad', bw:0.26, bh:0.28, bl:0.60, leg:0.26, legR:0.05, head:0.15, neck:0.10, tail:'long', ears:'point', horn:'none', col:'#8d8a86', pat:'#5f5c58', head:'#8d8a86', muzzle:'#c9a58f', legc:'#5f5c58', tailc:'#8d8a86', sc:0.41, spd:1.40, run:4.6, fear:0,  sound:'meow',  home:'house', sleep:0, dom:1 },
  fox:     { g:'quad', bw:0.36, bh:0.40, bl:0.84, leg:0.36, legR:0.055, head:0.18, neck:0.16, tail:'bushy', ears:'point', horn:'none', col:'#d9772f', pat:'#f2e6d2', head:'#d9772f', muzzle:'#f2e6d2', legc:'#3a2a1c', tailc:'#f2e6d2', sc:0.38, spd:1.30, run:4.8, fear:8,  sound:'snort', home:'forest', sleep:0 },
  hare:    { g:'quad', bw:0.24, bh:0.26, bl:0.52, leg:0.20, legR:0.04, head:0.14, neck:0.08, tail:'stub', ears:'long',  horn:'none', col:'#b09070', pat:'#efe6d8', head:'#b09070', muzzle:'#efe6d8', legc:'#8d7460', tailc:'#efe6d8', sc:0.42, spd:1.50, run:5.2, fear:10, sound:'snort', home:'field', sleep:0 },
  boar:    { g:'quad', bw:0.60, bh:0.66, bl:1.06, leg:0.42, legR:0.09, head:0.30, neck:0.14, tail:'stub', ears:'point', horn:'none', col:'#4e4038', pat:'#332a24', head:'#3d322b', muzzle:'#6b5a4c', legc:'#2b241f', tailc:'#332a24', sc:0.57, spd:1.10, run:4.4, fear:6,  sound:'snort', home:'forest', sleep:0 },
  moose:   { g:'quad', bw:0.86, bh:1.05, bl:1.62, leg:1.05, legR:0.13, head:0.34, neck:0.42, tail:'stub', ears:'side',  horn:'antler', col:'#7a5c3e', pat:'#5d452c', head:'#6b5136', muzzle:'#3f3126', legc:'#4a3a2a', tailc:'#4a3a2a', sc:0.72, spd:1.00, run:4.2, fear:7,  sound:'moo',   home:'forest', sleep:0 },
  deer:    { g:'quad', bw:0.55, bh:0.72, bl:1.26, leg:0.78, legR:0.09, head:0.26, neck:0.28, tail:'stub', ears:'point', horn:'antler', col:'#a8814f', pat:'#c9a06a', head:'#9c7548', muzzle:'#3b2e24', legc:'#7a5c3c', tailc:'#e8dcc4', sc:1.02, spd:1.20, run:5.0, fear:9,  sound:'snort', home:'forest', sleep:0, winter:1 },
  chicken: { g:'bird', bw:0.30, bh:0.30, bl:0.42, leg:0.22, legR:0.035, head:0.14, beak:0.12, col:'#f4f0e6', pat:'#d9b26a', head:'#f4f0e6', beakc:'#e8a33c', wing:'#c98f4e', tailc:'#b57a3d', sc:0.50, spd:0.90, run:3.6, fear:4, sound:'cluck', ground:1, home:'house', sleep:1 },
  goose:   { g:'bird', bw:0.34, bh:0.32, bl:0.52, leg:0.26, legR:0.04, head:0.15, beak:0.14, neck:0.26, col:'#f2efe6', pat:'#ded9cc', head:'#f2efe6', beakc:'#e0a13c', wing:'#cfc9ba', tailc:'#ded9cc', sc:0.70, spd:0.80, run:3.0, fear:4, sound:'quack', ground:1, home:'water', sleep:1 },
  crow:    { g:'bird', bw:0.22, bh:0.20, bl:0.42, leg:0.10, legR:0.025, head:0.11, beak:0.12, col:'#2f2b2b', pat:'#4a4340', head:'#2f2b2b', beakc:'#3a3535', wing:'#262222', tailc:'#262222', sc:0.33, spd:6.0, fear:0, sound:'wing', home:'sky', sleep:0, fly:1 },
  gull:    { g:'bird', bw:0.30, bh:0.28, bl:0.50, leg:0.12, legR:0.03, head:0.13, beak:0.17, col:'#f1eee6', pat:'#c9d3da', head:'#f1eee6', beakc:'#e0a13c', wing:'#d5dde2', tailc:'#d5dde2', sc:0.46, spd:7.0, fear:0, sound:'wing', home:'sky', sleep:0, fly:1 },
  sparrow: { g:'bird', bw:0.16, bh:0.15, bl:0.26, leg:0.07, legR:0.02, head:0.08, beak:0.07, col:'#b08a5e', pat:'#7d5c3a', head:'#8a6640', beakc:'#c9a06a', wing:'#8a6640', tailc:'#7d5c3a', sc:0.26, spd:5.5, fear:0, sound:'wing', home:'sky', sleep:0, fly:1 },
  owl:     { g:'bird', bw:0.30, bh:0.32, bl:0.40, leg:0.10, legR:0.03, head:0.17, beak:0.07, col:'#8a7355', pat:'#5f4c37', head:'#8a7355', beakc:'#e0a13c', wing:'#6b5a44', tailc:'#5f4c37', sc:1.35, spd:3.0, fear:0, sound:'hoot', home:'forest', sleep:0, fly:1, winter:1 },
  heron:   { g:'bird', bw:0.30, bh:0.36, bl:0.60, leg:0.80, legR:0.03, head:0.13, beak:0.30, neck:0.62, col:'#b9c2c8', pat:'#8f9aa2', head:'#e4e9ec', beakc:'#e0a13c', wing:'#a3adb4', tailc:'#8f9aa2', sc:0.54, spd:0.70, run:3.2, fear:5, sound:'wing', home:'water', ground:1, sleep:0 },
  frog:    { g:'frog', bw:0.22, bh:0.15, bl:0.28, col:'#5f8f4a', pat:'#3f6b33', head:'#6f9f57', sc:0.29, spd:0.50, run:2.2, fear:5, sound:'croak', home:'swamp', sleep:1 },
  fish:    { g:'fish', bw:0.16, bh:0.20, bl:0.46, col:'#5b8fb0', pat:'#d9e6ec', sc:0.50, spd:0, fear:0, sound:'splash', home:'water' },
  butterfly:{ g:'fly', bw:0.05, bh:0.05, bl:0.16, col:'#e8a33c', pat:'#7a5cc4', sc:0.36, spd:1.2, fear:0, sound:'wing', home:'flower', day:1 },
  firefly: { g:'fly', bw:0.05, bh:0.05, bl:0.08, col:'#e4f06a', pat:'#e4f06a', sc:1.0, spd:0.6, fear:0, sound:'none', home:'forest', night:1 },
};

// --- состояние фауны ---
const LF = { animals: [], meshes: {}, ready: false, inWorld: false, scanT: 0, sndT: {}, cent: {}, glow: null, buildings: [] };

// ===== Сборка геометрии вида =====
// части: {geo, матрица, цвет, точка качания, тип}
function lf_buildParts(spec) {
  const P = [];
  const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), v = new THREE.Vector3(), s = new THREE.Vector3();
  const cc = h => C(h);
  const patc = cc(spec.pat || spec.col);
  const put = (geo, sx, sy, sz, x, y, z, col, piv, kind, rot, spot) => {
    e.set(rot ? rot[0] : 0, rot ? rot[1] : 0, rot ? rot[2] : 0);
    q.setFromEuler(e); v.set(x, y, z); s.set(sx, sy, sz);
    m4.compose(v, q, s);
    P.push({ geo: geo, m: m4.clone(), col: col, pcol: patc, piv: piv, kind: kind, spot: spot ? 1 : 0 });
  };
  const eye = (hx, hy, hz, r) => {
    for (const sx of [-1, 1]) put(GEO.sphere, r, r, r * 0.8, sx * hx, hy, hz, C('#241f1c'), [0, hy, hz], 1);
  };
  if (spec.g === 'quad') {
    const B = spec.bw, H = spec.bh, L = spec.bl, leg = spec.leg;
    put(GEO.sphere, B, H, L, 0, leg + H * 0.5 - 0.04, 0, cc(spec.col), [0, leg, 0], 0, null, spec.spots);
    if (spec.wool) {
      const o = [[0, 0.3, 0.2, 0.44], [0.36, 0.02, 0.16, 0.34], [-0.32, -0.06, -0.16, 0.33], [0.02, -0.2, -0.32, 0.3]];
      for (const q2 of o) put(GEO.sphere, B * 0.74, H * 0.74, L * 0.5, q2[0], leg + H * 0.55 + q2[1], q2[2], cc(spec.pat), [0, leg, 0], 0);
    }
    put(GEO.sphere, B * 0.6, H * 0.62, L * 0.26, 0, leg + H * 0.95, L * 0.33, cc(spec.col), [0, leg + H * 0.9, L * 0.3], 1, null, spec.spots);
    const hy = leg + H * 1.0 + spec.neck, hz = L * 0.4 + spec.head * 0.5;
    put(GEO.sphere, spec.head * 0.95, spec.head, spec.head * 1.05, 0, hy, hz, cc(spec.head), [0, hy, hz], 1);
    put(GEO.sphere, spec.head * 0.62, spec.head * 0.52, spec.head * 0.62, 0, hy - spec.head * 0.3, hz + spec.head * 0.55, cc(spec.muzzle), [0, hy, hz], 1);
    eye(spec.head * 0.38, hy + spec.head * 0.18, hz + spec.head * 0.34, spec.head * 0.13);
    const eX = B * 0.3;
    if (spec.ears === 'round') for (const sx of [-1, 1]) put(GEO.sphere, spec.head * 0.3, spec.head * 0.3, spec.head * 0.16, sx * eX, hy + spec.head * 0.55, hz - spec.head * 0.05, cc(spec.head), [0, hy, hz], 9);
    else if (spec.ears === 'side') for (const sx of [-1, 1]) put(GEO.sphere, spec.head * 0.34, spec.head * 0.16, spec.head * 0.26, sx * (B * 0.48), hy + spec.head * 0.3, hz - spec.head * 0.14, cc(spec.head), [0, hy, hz], 9);
    else if (spec.ears === 'flat') for (const sx of [-1, 1]) put(GEO.cone, spec.head * 0.3, spec.head * 0.5, spec.head * 0.12, sx * (B * 0.36), hy + spec.head * 0.42, hz - spec.head * 0.2, cc(spec.head), [0, hy, hz], 9, [0.5 * sx, 0, 0]);
    else if (spec.ears === 'point') for (const sx of [-1, 1]) put(GEO.cone, spec.head * 0.28, spec.head * 0.62, spec.head * 0.18, sx * eX, hy + spec.head * 0.66, hz - spec.head * 0.04, cc(spec.head), [0, hy, hz], 9, [-0.18, 0, -0.2 * sx]);
    else if (spec.ears === 'flop') for (const sx of [-1, 1]) put(GEO.sphere, spec.head * 0.2, spec.head * 0.44, spec.head * 0.3, sx * (B * 0.44), hy - spec.head * 0.2, hz - spec.head * 0.08, cc(spec.head), [0, hy, hz], 9);
    else if (spec.ears === 'long') for (const sx of [-1, 1]) put(GEO.sphere, spec.head * 0.2, spec.head * 1.25, spec.head * 0.22, sx * (B * 0.24), hy + spec.head * 0.95, hz - spec.head * 0.08, cc(spec.head), [0, hy, hz], 9, [-0.12, 0, -0.14 * sx]);
    if (spec.horn === 'cow') for (const sx of [-1, 1]) put(GEO.cone, spec.head * 0.16, spec.head * 0.7, spec.head * 0.16, sx * (B * 0.24), hy + spec.head * 0.66, hz - spec.head * 0.04, cc('#c9b79a'), [0, hy, hz], 9, [0, 0, -0.4 * sx]);
    if (spec.horn === 'antler') for (const sx of [-1, 1]) {
      put(GEO.cone, spec.head * 0.13, spec.head * 1.5, spec.head * 0.13, sx * (B * 0.22), hy + spec.head * 1.1, hz - spec.head * 0.05, cc('#d9cdb6'), [0, hy, hz], 9, [-0.25, 0, -0.35 * sx]);
      put(GEO.cone, spec.head * 0.09, spec.head * 0.6, spec.head * 0.09, sx * (B * 0.34), hy + spec.head * 1.4, hz - spec.head * 0.05, cc('#d9cdb6'), [0, hy, hz], 9, [-0.5, 0, -0.9 * sx]);
    }
    const lx = B * 0.33, lz = L * 0.3;
    const legs = [[-lx, lz, 2], [lx, lz, 3], [-lx, -lz, 4], [lx, -lz, 5]];
    for (const lg of legs) {
      put(GEO.cyl, spec.legR, leg, spec.legR, lg[0], leg * 0.5, lg[1], cc(spec.legc), [lg[0], leg, lg[1]], lg[2]);
      put(GEO.sphere, spec.legR * 1.25, spec.legR * 1.1, spec.legR * 1.5, lg[0], spec.legR * 0.8, lg[1] + spec.legR * 0.3, cc(spec.legc), [lg[0], leg, lg[1]], lg[2]);
    }
    const ty = leg + H * 0.82, tz = -L * 0.5;
    if (spec.tail === 'tuft') { put(GEO.cyl, spec.legR * 0.35, H * 0.5, spec.legR * 0.35, 0, ty - H * 0.2, tz - H * 0.1, cc(spec.tailc), [0, ty, tz], 6, [0.7, 0, 0]); put(GEO.sphere, spec.legR * 0.7, spec.legR * 0.9, spec.legR * 0.7, 0, ty - H * 0.42, tz - H * 0.2, cc(spec.tailc), [0, ty, tz], 6); }
    else if (spec.tail === 'stub') put(GEO.sphere, spec.legR * 0.8, spec.legR * 0.9, spec.legR * 0.9, 0, ty, tz - spec.legR, cc(spec.tailc), [0, ty, tz], 6);
    else if (spec.tail === 'long') put(GEO.cyl, spec.legR * 0.32, L * 0.55, spec.legR * 0.32, 0, ty + H * 0.1, tz - L * 0.25, cc(spec.tailc), [0, ty, tz], 6, [1.25, 0, 0]);
    else if (spec.tail === 'bushy') { put(GEO.cyl, spec.legR * 0.9, L * 0.5, spec.legR * 0.9, 0, ty - H * 0.12, tz - L * 0.2, cc(spec.col), [0, ty, tz], 6, [1.15, 0, 0]); put(GEO.sphere, spec.legR * 1.5, spec.legR * 1.5, spec.legR * 1.5, 0, ty - H * 0.3, tz - L * 0.38, cc(spec.pat), [0, ty, tz], 6); }
    else if (spec.tail === 'up') put(GEO.cyl, spec.legR * 0.35, L * 0.42, spec.legR * 0.35, 0, ty + H * 0.18, tz - L * 0.12, cc(spec.tailc), [0, ty, tz], 6, [-0.5, 0, 0]);
  } else if (spec.g === 'bird') {
    const B = spec.bw, H = spec.bh, L = spec.bl, leg = spec.leg;
    put(GEO.sphere, B, H, L, 0, leg + H * 0.5, 0, cc(spec.col), [0, leg, 0], 0);
    const hy = leg + H * 0.85 + (spec.neck || 0), hz = L * 0.3 + spec.head * 0.4;
    if (spec.neck) put(GEO.cyl, B * 0.26, spec.neck * 1.6, B * 0.26, 0, leg + H * 0.9 + (spec.neck || 0) * 0.5, L * 0.22, cc(spec.col), [0, leg + H * 0.9, L * 0.22], 1);
    put(GEO.sphere, spec.head, spec.head, spec.head, 0, hy, hz, cc(spec.head), [0, hy, hz], 1);
    put(GEO.cone, spec.beak * 0.45, spec.beak, spec.beak * 0.45, 0, hy - spec.beak * 0.08, hz + spec.head * 0.6, cc(spec.beakc), [0, hy, hz], 1, [Math.PI / 2, 0, 0]);
    eye(spec.head * 0.4, hy + spec.head * 0.12, hz + spec.head * 0.32, spec.head * 0.16);
    for (const sx of [-1, 1]) put(GEO.sphere, B * 0.44, H * 0.17, L * 0.5, sx * B * 0.5, leg + H * 0.62, 0, cc(spec.wing), [sx * B * 0.42, leg + H * 0.62, 0], sx < 0 ? 7 : 8);
    put(GEO.cone, B * 0.42, L * 0.55, H * 0.14, 0, leg + H * 0.66, -L * 0.58, cc(spec.tailc), [0, leg + H * 0.66, -L * 0.38], 6, [-Math.PI / 2.3, 0, 0]);
    for (const sx of [-1, 1]) {
      put(GEO.cyl, spec.legR, leg, spec.legR, sx * B * 0.26, leg * 0.5, 0, cc(spec.beakc), [sx * B * 0.26, leg, 0], sx < 0 ? 2 : 3);
      put(GEO.box, spec.legR * 2.4, spec.legR * 0.8, spec.legR * 3, sx * B * 0.26, spec.legR * 0.4, spec.legR * 0.8, cc(spec.beakc), [sx * B * 0.26, leg, 0], sx < 0 ? 2 : 3);
    }
  } else if (spec.g === 'fish') {
    const B = spec.bw, H = spec.bh, L = spec.bl;
    put(GEO.sphere, B, H, L, 0, 0, 0, cc(spec.col), [0, 0, 0], 0);
    put(GEO.cone, B * 0.95, H * 1.7, H * 0.14, 0, 0, -L * 0.8, cc(spec.pat), [0, 0, -L * 0.45], 6, [-Math.PI / 2, 0, 0]);
    put(GEO.cone, H * 0.5, H * 0.85, H * 0.12, 0, H * 0.48, 0, cc(spec.pat), [0, 0, 0], 0);
    for (const sx of [-1, 1]) put(GEO.cone, H * 0.4, H * 0.6, H * 0.1, sx * B * 0.8, -H * 0.1, 0, cc(spec.pat), [0, 0, 0], 0, [0, 0, sx * 1.3]);
  } else if (spec.g === 'frog') {
    const B = spec.bw, H = spec.bh, L = spec.bl;
    put(GEO.sphere, B, H, L, 0, H * 0.5, 0, cc(spec.col), [0, 0, 0], 0);
    put(GEO.sphere, B * 0.82, H * 0.85, L * 0.5, 0, H * 0.62, L * 0.34, cc(spec.head), [0, H * 0.62, L * 0.34], 1);
    for (const sx of [-1, 1]) {
      put(GEO.sphere, B * 0.3, B * 0.3, B * 0.3, sx * B * 0.4, H * 1.0, L * 0.34, cc('#f4f0e2'), [0, H * 0.62, L * 0.34], 1);
      put(GEO.sphere, B * 0.15, B * 0.15, B * 0.12, sx * B * 0.42, H * 1.02, L * 0.5, C('#241f1c'), [0, H * 0.62, L * 0.34], 1);
      put(GEO.cyl, B * 0.14, B * 0.5, B * 0.14, sx * B * 0.62, H * 0.24, -L * 0.1, cc(spec.pat), [sx * B * 0.62, H * 0.24, -L * 0.1], sx < 0 ? 4 : 5, [0, 0, sx * 0.9]);
      put(GEO.cyl, B * 0.12, B * 0.42, B * 0.12, sx * B * 0.5, H * 0.2, L * 0.3, cc(spec.pat), [sx * B * 0.5, H * 0.2, L * 0.3], sx < 0 ? 2 : 3, [0, 0, -sx * 0.8]);
    }
  } else if (spec.g === 'fly') {
    if (spec.night) {
      put(GEO.sphere, spec.bw, spec.bw, spec.bw, 0, 0, 0, C('#f4f8b0'), [0, 0, 0], 0);
    } else {
      put(GEO.cyl, 0.026, 0.17, 0.026, 0, 0, 0, cc('#3a2a1c'), [0, 0, 0], 0);
      for (const sx of [-1, 1]) {
        put(GEO.sphere, 0.17, 0.012, 0.12, sx * 0.09, 0.035, 0, cc(spec.col), [0, 0, 0], sx < 0 ? 7 : 8);
        put(GEO.sphere, 0.12, 0.012, 0.09, sx * 0.07, -0.012, -0.035, cc(spec.pat), [0, 0, 0], sx < 0 ? 7 : 8);
        put(GEO.cyl, 0.008, 0.1, 0.008, sx * 0.02, 0.08, 0.03, cc('#3a2a1c'), [0, 0, 0], 0, [0.4, 0, sx * 0.3]);
      }
    }
  }
  return P;
}
function lf_mergeParts(P) {
  const pos = [], nor = [], col = [], piv = [], knd = [];
  const v = new THREE.Vector3(), n = new THREE.Vector3(), nm = new THREE.Matrix3();
  for (const p of P) {
    const g = p.geo.index ? p.geo.toNonIndexed() : p.geo;
    const gp = g.attributes.position, gn = g.attributes.normal;
    nm.getNormalMatrix(p.m);
    for (let i = 0; i < gp.count; i++) {
      v.fromBufferAttribute(gp, i);
      const lx = v.x, ly = v.y, lz = v.z;
      v.applyMatrix4(p.m);
      n.fromBufferAttribute(gn, i).applyMatrix3(nm).normalize();
      pos.push(v.x, v.y, v.z); nor.push(n.x, n.y, n.z);
      let c2 = p.col;
      if (p.spot) {
        const f = Math.sin(lx * 4.3 + lz * 3.1) * Math.cos(ly * 2.9 - lx * 2.1);
        if (f > 0.16) c2 = p.pcol;
      }
      col.push(c2.r, c2.g, c2.b);
      piv.push(p.piv[0], p.piv[1], p.piv[2]); knd.push(p.kind);
    }
    if (g !== p.geo) g.dispose();
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  geo.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  geo.setAttribute('aPivot', new THREE.Float32BufferAttribute(piv, 3));
  geo.setAttribute('aKind', new THREE.Float32BufferAttribute(knd, 1));
  return geo;
}
// анимация ног/головы/хвоста прямо в вершинном шейдере
function lf_patchMaterial(mat) {
  mat.onBeforeCompile = sh => {
    sh.vertexShader = 'attribute vec3 aPivot;\nattribute float aKind;\nattribute vec3 aMotion;\nattribute float aPhase;\n' + sh.vertexShader;
    sh.vertexShader = sh.vertexShader.replace('#include <begin_vertex>', [
      'vec3 transformed = vec3( position );',
      'float lk = aKind;',
      'vec3 lrel = transformed - aPivot;',
      'if ( lk > 1.5 && lk < 5.5 ) {',
      '  float lo = ( lk > 3.5 ) ? 3.14159265 : 0.0;',
      '  float sw = sin( aPhase + lo ) * aMotion.x * 0.8;',
      '  float ca = cos( sw ); float sb = sin( sw );',
      '  lrel = vec3( lrel.x, lrel.y * ca - lrel.z * sb, lrel.y * sb + lrel.z * ca );',
      '} else if ( lk > 0.5 && lk < 1.5 ) {',
      '  float sw = sin( aPhase * 2.0 + 1.1 ) * aMotion.y * 0.24;',
      '  float ca = cos( sw ); float sb = sin( sw );',
      '  lrel = vec3( lrel.x, lrel.y * ca - lrel.z * sb, lrel.y * sb + lrel.z * ca );',
      '} else if ( lk > 5.5 && lk < 6.5 ) {',
      '  float sw = sin( aPhase * 3.0 ) * aMotion.z * 0.65;',
      '  float ca = cos( sw ); float sb = sin( sw );',
      '  lrel = vec3( lrel.x, lrel.y * ca - lrel.z * sb, lrel.y * sb + lrel.z * ca );',
      '} else if ( lk > 6.5 && lk < 8.5 ) {',
      '  float sw = sin( aPhase * 6.0 ) * aMotion.x * 0.9;',
      '  float ca = cos( sw ); float sb = sin( sw );',
      '  lrel = vec3( lrel.x * ca - lrel.y * sb, lrel.x * sb + lrel.y * ca, lrel.z );',
      '}',
      'transformed = aPivot + lrel;'].join('\n'));
  };
  mat.customProgramCacheKey = () => 'lfFauna1';
  return mat;
}

// ===== Звуки животных =====
const LF_SND = {
  moo: () => { Snd.tone(118, 0.75, { type: 'sawtooth', vol: 0.09, to: 86 }); Snd.tone(120, 0.6, { type: 'triangle', vol: 0.05, to: 92, delay: 0.06 }); },
  bleat: () => { Snd.tone(430, 0.34, { type: 'square', vol: 0.06, to: 320 }); Snd.tone(420, 0.28, { type: 'triangle', vol: 0.045, to: 340, delay: 0.13 }); },
  cluck: () => { for (let i = 0; i < 3; i++) Snd.tone(900 + i * 140, 0.06, { type: 'square', vol: 0.05, to: 620, delay: i * 0.09 }); },
  oink: () => { Snd.noise(0.2, { filter: 'bandpass', freq: 420, q: 2, vol: 0.09 }); Snd.tone(180, 0.18, { type: 'sawtooth', vol: 0.045, to: 120 }); },
  quack: () => { Snd.tone(320, 0.16, { type: 'square', vol: 0.07, to: 250 }); Snd.noise(0.1, { filter: 'bandpass', freq: 1100, q: 1.5, vol: 0.04 }); },
  bark: () => { Snd.noise(0.09, { filter: 'bandpass', freq: 720, q: 1.2, vol: 0.15 }); Snd.tone(330, 0.09, { type: 'square', vol: 0.09, to: 180 }); },
  meow: () => { Snd.tone(700, 0.32, { type: 'triangle', vol: 0.08, to: 520 }); Snd.tone(520, 0.24, { type: 'triangle', vol: 0.05, to: 660, delay: 0.26 }); },
  croak: () => { for (let i = 0; i < 3; i++) Snd.tone(190, 0.08, { type: 'square', vol: 0.045, to: 150, delay: i * 0.13 }); },
  snort: () => { Snd.noise(0.2, { filter: 'lowpass', freq: 520, vol: 0.08 }); },
  hoot: () => { Snd.tone(320, 0.45, { type: 'sine', vol: 0.06, to: 280 }); Snd.tone(318, 0.4, { type: 'sine', vol: 0.045, to: 290, delay: 0.55 }); },
  wing: () => { Snd.noise(0.11, { filter: 'highpass', freq: 1700, vol: 0.035 }); },
  splash: () => { Snd.noise(0.22, { filter: 'bandpass', freq: 1800, to: 600, q: 0.9, vol: 0.1 }); },
};
const LF_SND_GAP = { moo: 7, bleat: 6, cluck: 3.5, oink: 6, quack: 5, bark: 1.4, meow: 6, croak: 4, snort: 7, hoot: 9, wing: 5, splash: 3 };

function lf_sound(key, x, z) {
  if (!key || !LF_SND[key]) return;
  const now = U.time.value;
  if (LF.sndT[key] && now < LF.sndT[key]) return;
  const pl = lf_player();
  if (pl && x !== undefined) { const d = Math.hypot(pl.x - x, pl.z - z); if (d > 34) return; }
  LF.sndT[key] = now + (LF_SND_GAP[key] || 5);
  LF_SND[key]();
}
function lf_player() { return (typeof PL !== 'undefined' && PL) ? PL : null; }
function lf_isNight() { return (typeof ENV !== 'undefined' && ENV) ? ENV.night > 0.55 : false; }
function lf_seasonIdx() { return Math.floor(((((typeof ENV !== 'undefined' && ENV) ? ENV.season : 1) % 4) + 4) % 4); }
// состояние погоды (ставит модуль событий)
function lf_weather() {
  const g = G || {}, w = g.wx || {};
  const kind = (g.weather && g.weather.kind) || 'clear';
  const env = (typeof ENV !== 'undefined' && ENV) ? ENV : { rain: 0, snow: 0, storm: 0 };
  const wind = (typeof U !== 'undefined' && U.windStr) ? U.windStr.value : 1;
  return {
    rain: kind === 'rain' || kind === 'storm' || env.rain > 0.35,
    storm: kind === 'storm' || env.storm > 0.4,
    snow: kind === 'snow' || env.snow > 0.35,
    heat: !!w.heat, wind: wind > 1.9, blizzard: (kind === 'snow' || env.snow > 0.35) && wind > 1.7
  };
}

// ===== Размещение =====
function lf_okSpot(x, z) {
  if (heightAt(x, z) < 1.1) return false;
  if (inBox(x, z, 1.1)) return false;
  return true;
}
function lf_pickSpot(W, kind) {
  const cfg = W.cfg, houses = W.houses || [], trees = W.trees || [];
  const rndOk = (x, z) => lf_okSpot(x, z);
  if (kind === 'town') {
    const t = W.cfg.town;
    for (let i = 0; i < 90; i++) {
      const a = rand(0, TAU), d = rand(t.r * 0.45, t.r + 16);
      const x = t.x + Math.cos(a) * d, z = t.z + Math.sin(a) * d;
      if (rndOk(x, z)) return { x: x, z: z };
    }
  }
  if (kind === 'house' && LF.buildings.length) {
    const h = LF.buildings[Math.floor(rand(0, LF.buildings.length))];
    for (let i = 0; i < 40; i++) {
      const a = rand(0, TAU), d = rand(h.r + 2.5, h.r + 9);
      const x = h.x + Math.cos(a) * d, z = h.z + Math.sin(a) * d;
      if (rndOk(x, z)) return { x: x, z: z };
    }
  }
  if (kind === 'farm') {
    const far = LF.buildings.filter(h => Math.hypot(h.x - cfg.town.x, h.z - cfg.town.z) > 55);
    const pool = far.length ? far : LF.buildings;
    if (pool.length) {
      const h = pool[Math.floor(rand(0, pool.length))];
      for (let i = 0; i < 40; i++) {
        const a = rand(0, TAU), d = rand(h.r + 3, h.r + 20);
        const x = h.x + Math.cos(a) * d, z = h.z + Math.sin(a) * d;
        if (rndOk(x, z)) return { x: x, z: z };
      }
    }
    if (cfg.fields && cfg.fields.length) { const f = cfg.fields[0]; const x = rand(f.x0, f.x1), z = rand(f.z0, f.z1); if (rndOk(x, z)) return { x: x, z: z }; }
  }
  if (kind === 'field' && cfg.fields && cfg.fields.length) {
    for (let i = 0; i < 30; i++) {
      const f = cfg.fields[Math.floor(rand(0, cfg.fields.length))];
      const x = rand(f.x0, f.x1), z = rand(f.z0, f.z1);
      if (rndOk(x, z)) return { x: x, z: z };
    }
  }
  if (kind === 'forest' && trees.length) {
    for (let i = 0; i < 30; i++) {
      const t = trees[Math.floor(rand(0, trees.length))];
      const a = rand(0, TAU), d = rand(2.5, 9);
      const x = t.x + Math.cos(a) * d, z = t.z + Math.sin(a) * d;
      if (rndOk(x, z)) return { x: x, z: z };
    }
  }
  if (kind === 'deep') {
    for (let i = 0; i < 320; i++) {
      const a = rand(0, TAU), d = rand(24, W.HALF * 0.95);
      const x = Math.cos(a) * d, z = Math.sin(a) * d;
      const h = heightAt(x, z);
      if (h < -0.5 && h > -3.2 && !inBox(x, z, 1.5)) return { x: x, z: z };
    }
  }
  if (kind === 'water') {
    for (let i = 0; i < 260; i++) {
      const a = rand(0, TAU), d = rand(24, W.HALF * 0.95);
      const x = Math.cos(a) * d, z = Math.sin(a) * d;
      const h = heightAt(x, z);
      if (h > -0.55 && h < 0.45 && !inBox(x, z, 1.5)) return { x: x, z: z };
    }
  }
  if (kind === 'swamp' && cfg.swamp) {
    const s = cfg.swamp;
    for (let i = 0; i < 120; i++) {
      const a = rand(0, TAU), d = rand(6, s.r);
      const x = s.x + Math.cos(a) * d, z = s.z + Math.sin(a) * d;
      const h = heightAt(x, z);
      if (h > -0.3 && h < 1.6 && !inBox(x, z, 1.5)) return { x: x, z: z };
    }
  }
  if (kind === 'flower' && W.flowers && W.flowers.length) {
    for (let i = 0; i < 30; i++) {
      const f = W.flowers[Math.floor(rand(0, W.flowers.length))];
      const a = rand(0, TAU), d = rand(0.5, 3);
      const x = f.x + Math.cos(a) * d, z = f.z + Math.sin(a) * d;
      if (rndOk(x, z)) return { x: x, z: z };
    }
  }
  for (let i = 0; i < 400; i++) {
    const a = rand(0, TAU), d = rand(20, W.HALF * 0.92);
    const x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (rndOk(x, z)) return { x: x, z: z };
  }
  return { x: cfg.town.x + rand(-10, 10), z: cfg.town.z + rand(-10, 10) };
}
function lf_nearestTree(x, z) {
  const T = W && W.trees ? W.trees : [];
  let best = null, bd = 1e9;
  for (const t of T) {
    const d = (t.x - x) * (t.x - x) + (t.z - z) * (t.z - z);
    if (d < bd) { bd = d; best = t; }
  }
  return best;
}
// где в мире стоят дома (W.houses может быть пустым — берём контуры построек и точки жителей)
function lf_buildings() {
  const out = [];
  const H = (typeof W !== 'undefined' && W) ? W : null;
  if (!H) return out;
  if (H.houses && H.houses.length) for (const h of H.houses) out.push({ x: h.x, z: h.z, r: Math.max((h.w || 8) / 2, (h.d || 8) / 2) });
  if (H.boxes) for (const b of H.boxes) {
    const w = b.x1 - b.x0, d = b.z1 - b.z0;
    if (w < 3.5 || d < 3.5 || w > 44 || d > 44) continue;
    out.push({ x: (b.x0 + b.x1) / 2, z: (b.z0 + b.z1) / 2, r: Math.max(w, d) / 2 });
  }
  if (H.npcs) for (const n of H.npcs) if (n.role !== 'lender') out.push({ x: n.x, z: n.z, r: 6 });
  return out;
}
function lf_nearestHouse(x, z) {
  const H = LF.buildings;
  let best = null, bd = 1e9;
  for (const h of H) {
    const d = (h.x - x) * (h.x - x) + (h.z - z) * (h.z - z);
    if (d < bd) { bd = d; best = h; }
  }
  return best;
}

// ===== Создание и постройка инстансов =====
function lf_addAnimal(sp, x, z, extra) {
  const spec = LF_SPEC[sp];
  const a = {
    sp: sp, idx: 0, x: x, z: z, y: groundAt(x, z), ry: rand(0, TAU), vx: 0, vz: 0, ph: rand(0, 6),
    st: 'walk', t: rand(0.5, 5), hx: x, hz: z, tx: x, tz: z, sc: spec.sc || 1,
    gait: 0, head: 0, tail: 0, slide: 0, scared: 0, hide: false, dead: false,
    ang: rand(0, TAU), omega: rand(0.25, 0.7) * (rand(0, 1) < 0.5 ? -1 : 1), rad: rand(4, 12), alt: rand(8, 17),
    biteCd: 0, sndCd: rand(2, 14), perch: false, jump: false, jt: 0, jx0: 0, jz0: 0, jx1: 0, jz1: 0, jh: 0,
    fx: 0, fz: 1, extra: extra || null
  };
  LF.animals.push(a);
  return a;
}
function lf_makeSpecies(sp, list) {
  const spec = LF_SPEC[sp];
  const geo = lf_mergeParts(lf_buildParts(spec));
  const mat = lf_patchMaterial(LM({ vertexColors: true }));
  const mesh = inst(geo, mat, list.length);
  const n = list.length;
  geo.setAttribute('aPhase', new THREE.InstancedBufferAttribute(new Float32Array(n), 1));
  geo.setAttribute('aMotion', new THREE.InstancedBufferAttribute(new Float32Array(n * 3), 3));
  for (let i = 0; i < n; i++) {
    const a = list[i];
    a.idx = i;
    const v = 0.88 + ((i * 37) % 11) * 0.022;
    mesh.setColorAt(i, _c.setRGB(v, v * (0.97 + ((i * 13) % 5) * 0.012), v * (0.95 + ((i * 7) % 4) * 0.014)));
  }
  return { mesh: mesh, geo: geo, mat: mat };
}
function lf_buildMeshes(W) {
  const bySp = {};
  for (const a of LF.animals) { (bySp[a.sp] = bySp[a.sp] || []).push(a); }
  for (const sp in bySp) {
    const m = lf_makeSpecies(sp, bySp[sp]);
    W.group.add(finishInst(m.mesh, true));
    LF.meshes[sp] = m;
  }
}
// пересобрать один вид (например, когда подбежала собака)
function lf_rebuildSpecies(sp, W) {
  const old = LF.meshes[sp];
  if (old) { if (old.mesh.parent) old.mesh.parent.remove(old.mesh); old.geo.dispose(); old.mat.dispose(); }
  const list = LF.animals.filter(a => a.sp === sp);
  if (!list.length) { delete LF.meshes[sp]; return; }
  const m = lf_makeSpecies(sp, list);
  const ww = (typeof W !== 'undefined' && W) ? W : null;
  if (ww) ww.group.add(finishInst(m.mesh, true));
  LF.meshes[sp] = m;
}
function lf_clearMeshes() {
  for (const sp in LF.meshes) {
    const m = LF.meshes[sp];
    if (m.mesh && m.mesh.parent) m.mesh.parent.remove(m.mesh);
    if (m.geo) m.geo.dispose();
    if (m.mat) m.mat.dispose();
  }
  LF.meshes = {};
}

// ===== Поведение =====
function lf_moveTo(a, tx, tz, speed, dt) {
  const dx = tx - a.x, dz = tz - a.z, d = Math.hypot(dx, dz);
  if (d < 0.12) { a.vx = damp(a.vx, 0, 8, dt); a.vz = damp(a.vz, 0, 8, dt); return d; }
  const s = speed / d;
  a.vx = damp(a.vx, dx * s, 6, dt);
  a.vz = damp(a.vz, dz * s, 6, dt);
  return d;
}
function lf_integrate(a, dt) {
  const nx = a.x + a.vx * dt, nz = a.z + a.vz * dt;
  if (lf_okSpot(nx, nz)) { a.x = nx; a.z = nz; }
  else { a.vx *= -0.3; a.vz *= -0.3; a.t = 0; }
  a.y = groundAt(a.x, a.z);
  const sp = Math.hypot(a.vx, a.vz);
  if (sp > 0.12) a.ry = dampAngle(a.ry, Math.atan2(a.vx, a.vz), 8, dt);
  a.gait = clamp(sp / 2.2, 0, 1);
  a.ph += dt * (2.2 + sp * 2.6);
}
function lf_wander(a, dt, spec) {
  if (a.t <= 0) {
    for (let i = 0; i < 10; i++) {
      const ang = rand(0, TAU), d = rand(2, spec.rr || 11);
      const x = a.hx + Math.cos(ang) * d, z = a.hz + Math.sin(ang) * d;
      if (lf_okSpot(x, z)) { a.tx = x; a.tz = z; break; }
    }
    a.t = rand(3.5, 11);
  }
  const d = lf_moveTo(a, a.tx, a.tz, spec.spd, dt);
  if (d < 1.2) { a.head = damp(a.head, 0.85, 3, dt); a.tail = damp(a.tail, 0.15, 3, dt); a.vx = damp(a.vx, 0, 6, dt); a.vz = damp(a.vz, 0, 6, dt); }
  else { a.head = damp(a.head, 0.1, 3, dt); a.tail = damp(a.tail, 0.3, 3, dt); }
}
function lf_shelter(a, spec, wx) {
  // дождь/гроза: к дереву или к дому; жара: в тень; метель: в кучу
  if (wx.blizzard && LF.cent[spec.g]) { a.tx = LF.cent[spec.g].x; a.tz = LF.cent[spec.g].z; return 'huddle'; }
  a.shT = (a.shT || 0) - 1;
  if (a.shT <= 0 || a.shX === undefined) {
    a.shT = 90;
    const wantHouse = spec.sound === 'bark' || spec.sound === 'meow';
    const h = wantHouse ? lf_nearestHouse(a.x, a.z) : lf_nearestTree(a.x, a.z);
    a.shX = h ? h.x : a.x;
    a.shZ = h ? h.z : a.z;
    a.shHouse = wantHouse;
  }
  a.tx = a.shX + (a.shHouse ? 0 : rand(-1, 1));
  a.tz = a.shZ + (a.shHouse ? 0 : rand(-1, 1));
  return 'shelter';
}
function lf_updGround(a, dt, spec, pl, wx, night) {
  const dxp = a.x - pl.x, dzp = a.z - pl.z, dp = Math.hypot(dxp, dzp) || 0.001;
  // сон ночью
  if (spec.sleep && night && a.st !== 'flee' && a.st !== 'attack' && a.st !== 'eat' && !wx.rain && !wx.storm) a.st = 'sleep';
  if (a.st === 'sleep') {
    a.vx = damp(a.vx, 0, 7, dt); a.vz = damp(a.vz, 0, 7, dt);
    a.gait = 0; a.head = 1; a.tail = 0; a.ph += dt * 0.8;
    lf_integrate(a, dt);
    if (!night || wx.rain || wx.storm) a.st = 'walk';
    return;
  }
  // погода: ищут укрытие
  if (wx.rain || wx.storm || wx.heat) {
    const s = lf_shelter(a, spec, wx);
    if (s) {
      const d = lf_moveTo(a, a.tx, a.tz, spec.spd * 1.2, dt);
      a.head = damp(a.head, 0.2, 3, dt);
      if (d < 1.6) { a.vx = damp(a.vx, 0, 6, dt); a.vz = damp(a.vz, 0, 6, dt); }
      lf_integrate(a, dt);
      return;
    }
  }
  // реакция на игрока
  if (spec.fear > 0 && dp < spec.fear && a.st !== 'attack' && a.st !== 'follow') {
    a.st = 'flee'; a.t = rand(1.8, 3.6);
    a.fx = dxp / dp; a.fz = dzp / dp;
    if (spec.sound) lf_sound(spec.sound, a.x, a.z);
  }
  // собака: облаивает, но нападает не каждый раз и только если игрок подошёл близко; после укуса уходит домой
  if (spec.sound === 'bark' && dp < 13 && a.st !== 'flee' && a.st !== 'attack' && a.biteCd <= 0) {
    if (dp < 6 && chance(0.6)) { a.st = 'attack'; a.t = rand(4, 6); a.biteCd = rand(40, 80); }
    else if (a.sndCd <= 0) { a.sndCd = rand(5, 9); lf_sound('bark', a.x, a.z); }
  }
  if (spec.sound === 'meow' && dp < 24 && a.st !== 'flee' && a.st !== 'attack') { a.st = 'follow'; a.t = rand(6, 12); }
  if (a.st === 'flee') {
    lf_moveTo(a, a.x + a.fx * 12, a.z + a.fz * 12, spec.run, dt);
    a.head = damp(a.head, 0.55, 6, dt); a.tail = damp(a.tail, 0.9, 6, dt);
    if (a.t <= 0) a.st = 'walk';
  } else if (a.st === 'attack') {
    const d = lf_moveTo(a, pl.x, pl.z, spec.run, dt);
    a.head = damp(a.head, 0.3, 6, dt);
    if (d < 1.9 && !a.bit) {
      a.bit = true;
      lf_sound('bark', a.x, a.z);
      if (typeof plKnock === 'function') plKnock(a.vx * 0.7, 1.6, a.vz * 0.7, 0.35);
      if (typeof CAM !== 'undefined' && CAM) CAM.shake = Math.max(CAM.shake || 0, 0.5);
      toast('Собака схватила тебя за штанину!', 'bad');
    }
    if (a.t <= 0 || a.bit) { a.st = 'walk'; a.t = rand(4, 8); a.tx = a.hx; a.tz = a.hz; a.bit = false; }
  } else if (a.st === 'follow') {
    const tx = pl.x - (pl.x - a.x) * 0.1, tz = pl.z - (pl.z - a.z) * 0.1;
    lf_moveTo(a, tx, tz, spec.spd * 1.4, dt);
    a.head = damp(a.head, 0.15, 3, dt);
    if (dp < 6) { a.vx = damp(a.vx, 0, 5, dt); a.vz = damp(a.vz, 0, 5, dt); }
    if (a.t <= 0) a.st = 'walk';
    if (a.sndCd <= 0) { a.sndCd = rand(9, 20); lf_sound('meow', a.x, a.z); }
  } else if (a.st === 'eat') {
    const d = lf_moveTo(a, a.tx, a.tz, spec.spd * 1.3, dt);
    a.head = damp(a.head, 0.75, 3, dt);
    if (d < 1.1 || a.t <= 0) { a.st = 'walk'; a.t = rand(2, 5); }
  } else {
    lf_wander(a, dt, spec);
  }
  // скольжение (мыло)
  if (a.slide > 0) { a.vx += rand(-2, 2) * dt * 6; a.vz += rand(-2, 2) * dt * 6; a.ry += rand(-3, 3) * dt * 2; }
  lf_integrate(a, dt);
}
function lf_updBird(a, dt, spec, pl, wx, night) {
  const dxp = a.x - pl.x, dzp = a.z - pl.z, dp = Math.hypot(dxp, dzp) || 0.001;
  if (wx.rain || wx.snow) {
    // прячутся
    if (!a.perch) {
      const t = lf_nearestTree(a.x, a.z);
      if (t) { a.tx = t.x; a.tz = t.z; a.perch = true; a.st = 'perch'; }
    }
    if (a.st === 'perch') {
      const d = lf_moveTo(a, a.tx, a.tz, spec.spd * 0.7, dt);
      const ty = groundAt(a.tx, a.tz) + 2.6;
      a.vx = damp(a.vx, 0, 5, dt); a.vz = damp(a.vz, 0, 5, dt);
      a.x += a.vx * dt; a.z += a.vz * dt;
      a.y = damp(a.y, ty, 3, dt);
      a.gait = d < 1.4 ? 0.12 : 0.7;
      a.head = damp(a.head, 0.3, 3, dt);
      const sp2 = Math.hypot(a.vx, a.vz);
      if (sp2 > 0.15) a.ry = dampAngle(a.ry, Math.atan2(a.vx, a.vz), 7, dt);
      a.ph += dt * (3 + sp2 * 3);
      return;
    }
  }
  if (a.st === 'perch') { a.st = 'fly'; a.perch = false; }
  // летят стаями по кругу
  const flee = dp < 9 ? 1 : 0;
  const dir = (a.extra && a.extra.dir) ? a.extra.dir : 1;
  a.omega = (flee ? 1.15 : 0.45) * dir;
  a.rad = damp(a.rad, flee ? a.rad + dt * 3 : 7 + Math.sin(U.time.value * 0.2 + a.ph) * 3, 1, dt);
  a.ang += dt * a.omega;
  const tx = a.hx + Math.cos(a.ang) * a.rad, tz = a.hz + Math.sin(a.ang) * a.rad;
  const ty = groundAt(tx, tz) + a.alt + (flee ? 6 : 0);
  a.vx = damp(a.vx, (tx - a.x) * 1.6, 4, dt);
  a.vz = damp(a.vz, (tz - a.z) * 1.6, 4, dt);
  a.x += a.vx * dt; a.z += a.vz * dt;
  a.y = damp(a.y, ty, 2.4, dt);
  const sp = Math.hypot(a.vx, a.vz);
  if (sp > 0.2) a.ry = dampAngle(a.ry, Math.atan2(a.vx, a.vz), 6, dt);
  a.gait = clamp(sp / 4, 0.25, 1);
  a.head = damp(a.head, 0.1, 3, dt);
  a.ph += dt * (6 + sp * 1.6);
}
function lf_updFish(a, dt, spec, pl) {
  if (a.jump) {
    a.jt += dt;
    const k = clamp(a.jt / a.jdur, 0, 1);
    a.x = a.jx0 + (a.jx1 - a.jx0) * k;
    a.z = a.jz0 + (a.jz1 - a.jz0) * k;
    a.y = 0.06 + Math.sin(k * Math.PI) * a.jh;
    a.ry = dampAngle(a.ry, Math.atan2(a.jx1 - a.jx0, a.jz1 - a.jz0), 8, dt);
    a.gait = 1; a.ph += dt * 14;
    if (k >= 1) { a.jump = false; fxSplash(a.x, a.z, false); lf_sound('splash', a.x, a.z); }
  } else {
    a.hide = true;
    if (a.t <= 0) {
      a.t = rand(5, 16);
      a.jump = true; a.jt = 0; a.jdur = rand(0.9, 1.5);
      a.jx0 = a.x; a.jz0 = a.z;
      const ang = rand(0, TAU), d = rand(1.5, 4.5);
      a.jx1 = a.x + Math.cos(ang) * d; a.jz1 = a.z + Math.sin(ang) * d;
      a.jh = rand(1.1, 2.6);
      fxSplash(a.x, a.z, false);
    }
  }
}
function lf_updFly(a, dt, spec, pl, wx, night) {
  if ((spec.day && night) || (spec.night && !night)) { a.hide = true; a.gait = 0; return; }
  a.hide = false;
  a.ang += dt * a.omega * 1.4;
  const tx = a.hx + Math.cos(a.ang) * a.rad, tz = a.hz + Math.sin(a.ang) * a.rad;
  a.x = damp(a.x, tx, 1.6, dt);
  a.z = damp(a.z, tz, 1.6, dt);
  const hgt = spec.night ? 1.3 + Math.sin(U.time.value * 1.6 + a.ph) * 0.5 : 0.9 + Math.sin(U.time.value * 2.2 + a.ph) * 0.35;
  a.y = damp(a.y, groundAt(a.x, a.z) + hgt, 2.5, dt);
  const sp = Math.hypot(tx - a.x, tz - a.z);
  a.ry = dampAngle(a.ry, Math.atan2(tx - a.x, tz - a.z), 6, dt);
  a.gait = clamp(sp * 2.2, 0.4, 1);
  a.head = 0;
  a.ph += dt * 18;
}

// ===== Реакции на предметы =====
function lf_scanItems(dt) {
  if (!W || !W.items) return;
  for (const it of W.items) {
    if (it.taken) continue;
    const k = it.kind;
    if (k !== 'cracker' && k !== 'banana' && k !== 'soap') continue;
    for (const a of LF.animals) {
      const spec = LF_SPEC[a.sp];
      if (spec.g === 'fish') continue;
      const d = Math.hypot(a.x - it.x, a.z - it.z);
      if (k === 'cracker') {
        if (d < 28) { a.st = 'flee'; a.t = rand(2.5, 5); a.fx = (a.x - it.x) / (d || 1); a.fz = (a.z - it.z) / (d || 1); }
      } else if (k === 'banana') {
        if (d < 20 && a.st !== 'flee' && spec.g !== 'bird') { a.st = 'eat'; a.tx = it.x; a.tz = it.z; a.t = rand(4, 9); }
      } else if (k === 'soap') {
        if (d < 10) { a.slide = 2.0; a.st = 'flee'; a.t = 2; }
      }
    }
  }
}

// ===== Удар по животным =====
function lf_kick(x, z, dx, dz, power) {
  let hits = 0;
  for (const a of LF.animals) {
    const d = Math.hypot(a.x - x, a.z - z);
    if (d > 2.8) continue;
    hits++;
    a.vx += dx * power * 1.5; a.vz += dz * power * 1.5;
    a.st = 'flee'; a.t = rand(2, 4);
    a.fx = dx; a.fz = dz;
    a.slide = 0.8;
    if (a.sp !== 'dog') lf_sound('snort', a.x, a.z);
  }
  return hits;
}

// реакция на петарду и прочие штуки из инвентаря
on('use', function (kind) {
  if (kind !== 'cracker' && kind !== 'smoke') return;
  const pl = lf_player();
  if (!pl) return;
  for (const a of LF.animals) {
    const d = Math.hypot(a.x - pl.x, a.z - pl.z) || 1;
    a.st = 'flee';
    a.t = rand(2.5, 5);
    a.fx = (a.x - pl.x) / d;
    a.fz = (a.z - pl.z) / d;
  }
});

// ===== Появление и испуг животных (для событий) =====
function lf_spawn(sp, x, z) {
  if (!LF_SPEC[sp] || !LF.ready) return null;
  let px = x, pz = z;
  if (!lf_okSpot(px, pz)) {
    const s = lf_pickSpot(W, 'house');
    if (s) { px = s.x; pz = s.z; }
  }
  const a = lf_addAnimal(sp, px, pz);
  a.hx = px; a.hz = pz;
  lf_rebuildSpecies(sp, W);
  return a;
}
function lf_scare(x, z, r) {
  let n = 0;
  for (const a of LF.animals) {
    const d = Math.hypot(a.x - x, a.z - z);
    if (d > r) continue;
    n++;
    a.st = 'flee';
    a.t = rand(2.5, 5.5);
    a.fx = (a.x - x) / (d || 1);
    a.fz = (a.z - z) / (d || 1);
    if (a.sp !== 'dog') lf_sound('snort', a.x, a.z);
  }
  return n;
}

// ===== Главный цикл фауны =====
function updateFauna(dt) {
  if (!LF.ready || !LF.animals.length) return;
  const pl = lf_player() || { x: 0, z: 0 };
  const wx = lf_weather();
  const night = lf_isNight();
  // центры стай (для сбора в кучу в метель)
  LF.cent = {};
  if (wx.blizzard) {
    const acc = {};
    for (const a of LF.animals) { const s = LF_SPEC[a.sp].g; if (!acc[s]) acc[s] = { x: 0, z: 0, n: 0 }; acc[s].x += a.x; acc[s].z += a.z; acc[s].n++; }
    for (const s in acc) LF.cent[s] = { x: acc[s].x / acc[s].n, z: acc[s].z / acc[s].n };
  }
  for (const a of LF.animals) {
    const spec = LF_SPEC[a.sp];
    a.t -= dt; a.biteCd -= dt; a.sndCd -= dt;
    if (a.slide > 0) a.slide -= dt;
    if (a.scared > 0) a.scared -= dt;
    if (spec.g === 'bird' && !spec.ground) lf_updBird(a, dt, spec, pl, wx, night);
    else if (spec.g === 'bird') lf_updGround(a, dt, spec, pl, wx, night);
    else if (spec.g === 'fish') lf_updFish(a, dt, spec, pl);
    else if (spec.g === 'fly') lf_updFly(a, dt, spec, pl, wx, night);
    else lf_updGround(a, dt, spec, pl, wx, night);
    const m = LF.meshes[a.sp];
    if (!m) continue;
    const s = a.hide ? 0 : (a.sc || 1);
    _dummy.position.set(a.x, a.y, a.z);
    _dummy.rotation.set(0, a.ry, 0);
    _dummy.scale.setScalar(s);
    _dummy.updateMatrix();
    m.mesh.setMatrixAt(a.idx, _dummy.matrix);
    const at = m.geo.attributes;
    at.aPhase.setX(a.idx, a.ph);
    at.aMotion.setXYZ(a.idx, a.gait, a.head, a.tail);
  }
  for (const sp in LF.meshes) {
    const m = LF.meshes[sp];
    m.mesh.instanceMatrix.needsUpdate = true;
    if (m.mesh.instanceColor) m.mesh.instanceColor.needsUpdate = true;
    m.geo.attributes.aPhase.needsUpdate = true;
    m.geo.attributes.aMotion.needsUpdate = true;
  }
  LF.scanT -= dt;
  if (LF.scanT <= 0) { LF.scanT = 0.25; lf_scanItems(dt); }
}

// ===== Вход/выход из мира =====
function lf_place(W) {
  const cfg = W.cfg, biome = cfg.biome || 'meadow';
  const winter = biome === 'winter' || lf_seasonIdx() === 3;
  const plan = [
    ['cow', 6, 'farm'], ['sheep', 8, 'field'], ['pig', 5, 'farm'], ['chicken', 9, 'house'], ['goose', 5, 'water'],
    ['dog', 3, 'house'], ['cat', 3, 'house'], ['chicken', 4, 'town'], ['cat', 1, 'town'], ['dog', 1, 'town'], ['goose', 2, 'town'], ['fox', 4, 'forest'], ['hare', 6, 'field'], ['boar', 3, 'forest'],
    ['moose', 2, 'forest'], ['crow', 6, 'sky'], ['gull', 5, 'sky'], ['sparrow', 7, 'sky'],
    ['heron', 3, 'water'], ['frog', 8, 'swamp'], ['fish', 10, 'water'], ['butterfly', 8, 'flower'], ['firefly', 10, 'forest']
  ];
  if (winter) { plan.push(['deer', 4, 'forest']); plan.push(['owl', 3, 'forest']); }
  for (const p of plan) {
    const sp = p[0], n = p[1], kind = p[2];
    const spec = LF_SPEC[sp];
    if (sp === 'crow' || sp === 'gull' || sp === 'sparrow') {
      // стая: общий центр
      const flocks = Math.ceil(n / 3);
      for (let f = 0; f < flocks; f++) {
        let c = null;
        if (sp === 'gull') c = lf_pickSpot(W, 'water');
        else if (sp === 'crow') c = lf_pickSpot(W, Math.random() < 0.5 ? 'forest' : 'house');
        else c = lf_pickSpot(W, Math.random() < 0.5 ? 'flower' : 'house');
        const dir = Math.random() < 0.5 ? 1 : -1;
        for (let i = 0; i < 3 && f * 3 + i < n; i++) {
          const a = lf_addAnimal(sp, c.x + rand(-6, 6), c.z + rand(-6, 6));
          a.hx = c.x; a.hz = c.z; a.rad = rand(5, 14); a.omega = dir * rand(0.35, 0.7); a.alt = spec.fly ? rand(9, 18) : 6;
          a.extra = { dir: dir };
        }
      }
      continue;
    }
    let placeKind = kind;
    if (sp === 'frog' && !(W.cfg.swamp)) placeKind = 'water';
    for (let i = 0; i < n; i++) {
      const c = lf_pickSpot(W, sp === 'fish' ? 'deep' : placeKind);
      if (!c) continue;
      const a = lf_addAnimal(sp, c.x, c.z);
      a.hx = c.x; a.hz = c.z;
      a.rad = rand(3, 9);
      if (sp === 'fish') a.t = rand(0.5, 14);
    }
  }
}
function lf_setupWorld(world) {
  const W2 = world || W;
  lf_clearMeshes();
  LF.animals = [];
  LF.ready = false;
  if (!W2) return;
  LF.buildings = lf_buildings();
  lf_place(W2);
  lf_buildMeshes(W2);
  LF.ready = true;
}
function lf_onEnterWorld(world) {
  const W2 = world || W;
  if (!W2 || LF.inWorld) return;
  LF.inWorld = true;
  lf_setupWorld(W2);
}
function lf_onLeaveWorld() {
  lf_clearMeshes();
  LF.animals = [];
  LF.ready = false;
  LF.inWorld = false;
  LF.sndT = {};
}
function initFauna() {
  G.fa = { seen: 0, tamed: 0 };
  LF.animals = [];
  LF.ready = false;
  LF.inWorld = false;
  LF.sndT = {};
}

function lf_info() {
  const by = {};
  for (const a of LF.animals) by[a.sp] = (by[a.sp] || 0) + 1;
  const list = LF.animals.map(a => [a.sp, Math.round(a.x * 10) / 10, Math.round(a.z * 10) / 10, a.st, a.hide ? 1 : 0]);
  return { n: LF.animals.length, by: by, ready: LF.ready, meshes: Object.keys(LF.meshes).length, list: list, wx: lf_weather(), envRain: ENV.rain, envSnow: ENV.snow, wkind: G.weather.kind, night: lf_isNight() };
}

// ===== Регистрация =====
reg('initFauna', initFauna);
reg('updateFauna', updateFauna);
lf_onEnterWorld.noInterior = true;
reg('onEnterWorld', lf_onEnterWorld);
reg('onLeaveWorld', lf_onLeaveWorld);
reg('onEnterWorldFauna', lf_onEnterWorld);
reg('onLeaveWorldFauna', lf_onLeaveWorld);
reg('faunaKick', lf_kick);
reg('faunaSpawn', lf_spawn);
reg('faunaScare', lf_scare);
reg('faunaInfo', lf_info);
