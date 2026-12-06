// ===== Частицы, осадки, пост-обработка =====
const FX = { scale: { value: 600 }, leafT: 0, flyT: 0, ripT: 0, add: null, norm: null };
const K_SMOKE = 0, K_SPARK = 1, K_DROP = 2, K_LEAF = 3;
const C_DUST = [0.62, 0.55, 0.42], C_DUST2 = [0.74, 0.68, 0.56], C_SMOKE = [0.82, 0.82, 0.85], C_SMOKE2 = [0.58, 0.58, 0.62];
const C_DARK = [0.1, 0.1, 0.11], C_DARK2 = [0.3, 0.3, 0.32], C_FIRE0 = [2.6, 1.25, 0.3], C_FIRE1 = [1.4, 0.12, 0.02], C_GOLD = [2.2, 1.6, 0.5], C_WATER = [0.82, 0.93, 1.0], C_FLY = [1.3, 2.0, 0.4];
const CONFETTI = [[2, 0.3, 0.3], [0.3, 1.4, 2], [2, 1.6, 0.3], [0.5, 2, 0.5], [2, 0.6, 1.6], [2, 2, 2]];

function FxPool(max, additive) {
  this.max = max; this.n = 0; this.d = new Float32Array(max * 22);
  this.pos = new Float32Array(max * 3); this.col = new Float32Array(max * 4); this.siz = new Float32Array(max); this.knd = new Float32Array(max);
  const g = this.geo = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage));
  g.setAttribute('aCol', new THREE.BufferAttribute(this.col, 4).setUsage(THREE.DynamicDrawUsage));
  g.setAttribute('aSize', new THREE.BufferAttribute(this.siz, 1).setUsage(THREE.DynamicDrawUsage));
  g.setAttribute('aKind', new THREE.BufferAttribute(this.knd, 1).setUsage(THREE.DynamicDrawUsage));
  g.setDrawRange(0, 0);
  this.mat = new THREE.ShaderMaterial({
    uniforms: { uScale: FX.scale, uGamma: U.outGamma, uFogNear: U.fogNear, uFogFar: U.fogFar },
    vertexShader: [
      'attribute vec4 aCol; attribute float aSize; attribute float aKind;',
      'uniform float uScale;',
      'varying vec4 vCol; varying float vKind; varying float vDist;',
      'void main(){',
      '  vec4 mv = modelViewMatrix * vec4(position, 1.0);',
      '  gl_Position = projectionMatrix * mv;',
      '  vDist = -mv.z;',
      '  gl_PointSize = min(aSize * uScale / max(0.2, vDist), 700.0);',
      '  vCol = aCol; vKind = aKind;',
      '}'].join('\n'),
    fragmentShader: [
      'uniform float uGamma, uFogNear, uFogFar;',
      'varying vec4 vCol; varying float vKind; varying float vDist;',
      'void main(){',
      '  vec2 c = gl_PointCoord - 0.5;',
      '  float k = floor(vKind + 0.01); if (k > 3.5) k = 3.0;',
      '  float a;',
      '  if (k < 0.5) { float r = length(c) * 2.0; a = smoothstep(1.0, 0.0, r); a *= a; }',
      '  else if (k < 1.5) { float r = length(c) * 2.0; a = smoothstep(1.0, 0.0, r); a = a * a * a + smoothstep(0.4, 0.0, r); }',
      '  else if (k < 2.5) { float r = length(c) * 2.0; a = smoothstep(1.0, 0.6, r); }',
      '  else { float ang = fract(vKind) * 6.2832; float cs = cos(ang), sn = sin(ang); vec2 q = vec2(c.x * cs - c.y * sn, c.x * sn + c.y * cs); a = 1.0 - smoothstep(0.75, 1.0, length(q * vec2(2.0, 4.4))); }',
      '  a *= vCol.a * (1.0 - smoothstep(uFogNear, uFogFar, vDist));',
      '  if (a < 0.003) discard;',
      '  gl_FragColor = vec4(pow(max(vCol.rgb, vec3(0.0)), vec3(uGamma)), a);',
      '}'].join('\n'),
    transparent: true, depthWrite: false, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending });
  this.pts = new THREE.Points(g, this.mat); this.pts.frustumCulled = false; this.pts.renderOrder = additive ? 6 : 5; scene.add(this.pts);
}
// x,y,z, vx,vy,vz, life, size0, size1, color0[r,g,b], color1, alpha, kind(+rot), gravity, drag, rot, vrot
FxPool.prototype.spawn = function (x, y, z, vx, vy, vz, life, s0, s1, c0, c1, a, kind, grav, drag, rot, vrot) {
  if (this.n >= this.max) return;
  const o = this.n++ * 22, d = this.d;
  d[o] = x; d[o + 1] = y; d[o + 2] = z; d[o + 3] = vx; d[o + 4] = vy; d[o + 5] = vz; d[o + 6] = 0; d[o + 7] = life; d[o + 8] = s0; d[o + 9] = s1;
  d[o + 10] = c0[0]; d[o + 11] = c0[1]; d[o + 12] = c0[2]; d[o + 13] = a; d[o + 14] = grav || 0; d[o + 15] = drag || 0; d[o + 16] = (kind || 0) + (rot || 0); d[o + 17] = 0; d[o + 18] = vrot || 0;
  d[o + 19] = c1 ? c1[0] : c0[0]; d[o + 20] = c1 ? c1[1] : c0[1]; d[o + 21] = c1 ? c1[2] : c0[2];
};
FxPool.prototype.update = function (dt) {
  const d = this.d, pos = this.pos, col = this.col, siz = this.siz, knd = this.knd, wx = U.wind.value.x * 2.4 * U.windStr.value, wz = U.wind.value.y * 2.4 * U.windStr.value;
  let n = this.n;
  for (let i = 0; i < n; i++) {
    const o = i * 22, age = d[o + 6] + dt;
    if (age >= d[o + 7]) { n--; if (i !== n) d.copyWithin(o, n * 22, n * 22 + 22); i--; continue; }
    d[o + 6] = age;
    const dr = d[o + 15];
    if (dr > 0) { const k = Math.min(1, dr * dt); d[o + 3] += (wx - d[o + 3]) * k; d[o + 5] += (wz - d[o + 5]) * k; d[o + 4] *= 1 - k * 0.6; }
    d[o + 4] -= d[o + 14] * dt;
    d[o] += d[o + 3] * dt; d[o + 1] += d[o + 4] * dt; d[o + 2] += d[o + 5] * dt;
    if (d[o + 16] >= 3) { let r = d[o + 16] + d[o + 18] * dt; if (r >= 4) r -= 1; d[o + 16] = r; }
    const t = age / d[o + 7], it = 1 - t, j = i * 3, c = i * 4;
    pos[j] = d[o]; pos[j + 1] = d[o + 1]; pos[j + 2] = d[o + 2];
    col[c] = d[o + 10] + (d[o + 19] - d[o + 10]) * t; col[c + 1] = d[o + 11] + (d[o + 20] - d[o + 11]) * t; col[c + 2] = d[o + 12] + (d[o + 21] - d[o + 12]) * t;
    col[c + 3] = d[o + 13] * Math.min(1, t * 10) * it;
    siz[i] = d[o + 8] + (d[o + 9] - d[o + 8]) * t;
    knd[i] = d[o + 16];
  }
  this.n = n;
  const g = this.geo, at = g.attributes; g.setDrawRange(0, n);
  at.position.needsUpdate = at.aCol.needsUpdate = at.aSize.needsUpdate = at.aKind.needsUpdate = true;
};
FX.norm = new FxPool(4500, false); FX.add = new FxPool(2600, true);

// o: { r, v:[x,y,z], jv, vy:[a,b], life:[a,b], s:[a,b], c0, c1, a, kind, grav, drag, vrot }
function fxBurst(pool, x, y, z, n, o) {
  const r = o.r || 0, v = o.v || [0, 0, 0], jv = o.jv || 0;
  for (let i = 0; i < n; i++) pool.spawn(x + rand(-r, r), y + rand(-r, r) * 0.5, z + rand(-r, r), v[0] + rand(-jv, jv), o.vy ? rand(o.vy[0], o.vy[1]) : v[1] + rand(-jv, jv), v[2] + rand(-jv, jv),
    rand(o.life[0], o.life[1]), o.s[0], o.s[1], o.c0, o.c1 || o.c0, o.a === undefined ? 1 : o.a, o.kind || 0, o.grav || 0, o.drag || 0, o.kind === K_LEAF ? Math.random() : 0, o.vrot || 0);
}
function fxDust(x, y, z, n, s) { fxBurst(FX.norm, x, y + 0.1, z, n, { r: 0.25 * s, jv: 1.1 * s, vy: [0.3 * s, 1.3 * s], life: [0.45, 0.95], s: [0.4 * s, 1.3 * s], c0: C_DUST, c1: C_DUST2, a: 0.5, kind: K_SMOKE, grav: -0.2, drag: 2.8 }); }
function fxSplash(x, z, big) {
  const k = big ? 1.6 : 1;
  fxBurst(FX.norm, x, 0.05, z, big ? 26 : 11, { r: 0.3 * k, jv: 1.7 * k, vy: [2.2 * k, 5.4 * k], life: [0.5, 0.95], s: [0.22 * k, 0.07], c0: C_WATER, a: 0.85, kind: K_DROP, grav: 9.8, drag: 0.15 });
  fxBurst(FX.norm, x, 0.1, z, big ? 8 : 4, { r: 0.4 * k, jv: 0.8 * k, vy: [0.2, 0.6], life: [0.5, 0.9], s: [0.5 * k, 1.6 * k], c0: C_WATER, a: 0.45, kind: K_SMOKE, grav: 0, drag: 3 });
  ripple(x, z, big ? 1.4 : 0.7);
}
function fxSparks(x, y, z, n, c0, c1) { fxBurst(FX.add, x, y, z, n, { r: 0.15, jv: 4, vy: [1, 5], life: [0.3, 0.75], s: [0.2, 0.03], c0: c0 || C_GOLD, c1: c1 || C_FIRE1, a: 1, kind: K_SPARK, grav: 9, drag: 0.6 }); }
function fxPuff(x, y, z, n, c0, c1, size, life, spread) { fxBurst(FX.norm, x, y, z, n, { r: spread || 0.5, jv: 0.9, vy: [0.1, 0.9], life: [life * 0.7, life], s: [size, size * 2.6], c0, c1: c1 || c0, a: 0.6, kind: K_SMOKE, grav: -0.1, drag: 1.2 }); }
function fxChunks(x, y, z, n, col, s) { const c = [col.r, col.g, col.b]; fxBurst(FX.norm, x, y, z, n, { r: 0.3, jv: 3.5, vy: [1.5, 6], life: [0.7, 1.4], s: [s, s * 0.7], c0: c, a: 1, kind: K_LEAF, grav: 12, drag: 0.5, vrot: 3 }); }
function fxLeaves(x, y, z, n, col) { const c = [col.r * 0.8, col.g * 0.8, col.b * 0.8]; fxBurst(FX.norm, x, y, z, n, { r: 1, jv: 1.2, vy: [0.3, 1.8], life: [3.5, 6.5], s: [0.24, 0.2], c0: c, a: 0.95, kind: K_LEAF, grav: 0.9, drag: 1.5, vrot: 0.5 }); }
function fxConfetti(x, y, z, n) { for (let i = 0; i < n; i++) fxBurst(FX.norm, x, y, z, 1, { r: 0.2, jv: 3, vy: [3, 7.5], life: [1.2, 2.2], s: [0.2, 0.16], c0: CONFETTI[i % CONFETTI.length], a: 1, kind: K_LEAF, grav: 7, drag: 1.6, vrot: 4 }); }
function fxRing(x, y, z, n, c0, rad) { const s = rad || 3; for (let i = 0; i < n; i++) { const a = i / n * TAU; FX.add.spawn(x, y, z, Math.cos(a) * s, 0.4, Math.sin(a) * s, 0.55, 0.28, 0.04, c0 || C_GOLD, C_FIRE1, 1, K_SPARK, 0, 1.5); } }

// ===== Постоянные источники: дым из труб, костёр, искры, фонтан =====
const EMIT_RATE = { smoke: 5, fire: 26, spark: 2.2, fountain: 34 };
const fireLight = new THREE.PointLight(0xff8a3c, 0, 15, 2); scene.add(fireLight);
function emitOne(e) {
  const x = e.x, y = e.y, z = e.z;
  if (e.kind === 'smoke') {
    const c0 = e.dark ? C_DARK : C_SMOKE, c1 = e.dark ? C_DARK2 : C_SMOKE2, k = 0.3 + 0.7 * ENV.day;
    FX.norm.spawn(x + rand(-0.12, 0.12), y, z + rand(-0.12, 0.12), rand(-0.2, 0.2), rand(0.9, 1.5), rand(-0.2, 0.2), rand(3.2, 5), 0.45, rand(1.9, 2.8), [c0[0] * k, c0[1] * k, c0[2] * k], [c1[0] * k, c1[1] * k, c1[2] * k], 0.5, K_SMOKE, -0.12, 0.45);
  } else if (e.kind === 'fire') {
    FX.add.spawn(x + rand(-0.25, 0.25), y + rand(0, 0.15), z + rand(-0.25, 0.25), rand(-0.25, 0.25), rand(1.4, 2.6), rand(-0.25, 0.25), rand(0.35, 0.7), rand(0.5, 0.75), 0.08, C_FIRE0, C_FIRE1, 0.85, K_SPARK, -1.0, 0.6);
    if (Math.random() < 0.1) FX.add.spawn(x, y + 0.3, z, rand(-0.6, 0.6), rand(2.5, 4), rand(-0.6, 0.6), rand(1.2, 2.2), 0.09, 0.03, C_FIRE0, C_FIRE1, 1, K_SPARK, -0.6, 0.5);
  } else if (e.kind === 'spark') {
    if (e.item && e.item.taken) return;
    FX.add.spawn(x + rand(-0.45, 0.45), y + rand(-0.25, 0.45), z + rand(-0.45, 0.45), 0, rand(0.3, 0.9), 0, rand(0.5, 1.0), 0.2, 0.02, C_GOLD, C_GOLD, 0.9, K_SPARK, 0, 0);
  } else if (e.kind === 'fountain') {
    const a = Math.random() * TAU, s = rand(0.7, 1.3);
    FX.norm.spawn(x, y, z, Math.cos(a) * s, rand(4.0, 5.0), Math.sin(a) * s, 0.95, 0.17, 0.1, C_WATER, C_WATER, 0.8, K_DROP, 9.8, 0);
  }
}

// ===== Осадки целиком на GPU =====
let rain = null, snow = null, rainMat = null, snowMat = null;
(function initWeatherFx() {
  const mk = (n, mat) => {
    const seed = new Float32Array(n * 2 * 3), end = new Float32Array(n * 2);
    for (let i = 0; i < n; i++) { const a = Math.random(), b = Math.random(), c = Math.random(); for (let k = 0; k < 2; k++) { seed[(i * 2 + k) * 3] = a; seed[(i * 2 + k) * 3 + 1] = b; seed[(i * 2 + k) * 3 + 2] = c; end[i * 2 + k] = k; } }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(n * 2 * 3), 3));
    g.setAttribute('aSeed', new THREE.BufferAttribute(seed, 3)); g.setAttribute('aEnd', new THREE.BufferAttribute(end, 1));
    return g;
  };
  rainMat = new THREE.ShaderMaterial({
    uniforms: { uTime: U.time, uRain: { value: 0 }, uCam: { value: new THREE.Vector3() }, uWind: U.wind, uWindStr: U.windStr, uGamma: U.outGamma },
    vertexShader: [
      'attribute vec3 aSeed; attribute float aEnd;',
      'uniform float uTime, uRain, uWindStr; uniform vec3 uCam; uniform vec2 uWind;',
      'varying float vA;',
      'void main(){',
      '  const vec3 B = vec3(56.0, 34.0, 56.0);',
      '  float sp = 20.0 + fract(aSeed.x * 13.7) * 9.0;',
      '  float fy = fract(aSeed.y - uTime * sp / B.y);',
      '  vec3 p;',
      '  p.xz = mod(aSeed.xz * B.xz - uCam.xz, B.xz) - 0.5 * B.xz + uCam.xz;',
      '  p.y = uCam.y + (fy - 0.5) * B.y;',
      '  vec3 vel = normalize(vec3(uWind.x * 4.0 * uWindStr, -sp, uWind.y * 4.0 * uWindStr));',
      '  p -= vel * aEnd * (0.55 + fract(aSeed.z * 7.1) * 0.5);',
      '  vec4 mv = viewMatrix * vec4(p, 1.0);',
      '  gl_Position = projectionMatrix * mv;',
      '  vA = uRain * (1.0 - smoothstep(16.0, 28.0, -mv.z)) * (0.35 + 0.65 * fract(aSeed.z * 3.3));',
      '}'].join('\n'),
    fragmentShader: [
      'uniform float uGamma; varying float vA;',
      'void main(){ gl_FragColor = vec4(pow(vec3(0.78, 0.85, 0.97), vec3(uGamma)), vA * 0.42); }'].join('\n'),
    transparent: true, depthWrite: false });
  rain = new THREE.LineSegments(mk(1600, rainMat), rainMat); rain.frustumCulled = false; rain.renderOrder = 7; rain.visible = false; scene.add(rain);
  snowMat = new THREE.ShaderMaterial({
    uniforms: { uTime: U.time, uSnow: { value: 0 }, uCam: { value: new THREE.Vector3() }, uWind: U.wind, uWindStr: U.windStr, uScale: FX.scale, uGamma: U.outGamma },
    vertexShader: [
      'attribute vec3 aSeed;',
      'uniform float uTime, uSnow, uWindStr, uScale; uniform vec3 uCam; uniform vec2 uWind;',
      'varying float vA;',
      'void main(){',
      '  const vec3 B = vec3(48.0, 26.0, 48.0);',
      '  float sp = 1.6 + fract(aSeed.x * 13.7) * 1.6;',
      '  float fy = fract(aSeed.y - uTime * sp / B.y);',
      '  vec3 p;',
      '  p.xz = mod(aSeed.xz * B.xz - uCam.xz + uWind * uTime * 1.5 * uWindStr, B.xz) - 0.5 * B.xz + uCam.xz;',
      '  p.y = uCam.y + (fy - 0.5) * B.y;',
      '  p.x += sin(uTime * 1.3 + aSeed.z * 40.0) * 0.5; p.z += cos(uTime * 1.1 + aSeed.x * 31.0) * 0.5;',
      '  vec4 mv = viewMatrix * vec4(p, 1.0);',
      '  gl_Position = projectionMatrix * mv;',
      '  float d = max(0.3, -mv.z);',
      '  gl_PointSize = min((0.07 + fract(aSeed.z * 5.3) * 0.07) * uScale / d, 40.0);',
      '  vA = uSnow * (1.0 - smoothstep(16.0, 24.0, d));',
      '}'].join('\n'),
    fragmentShader: [
      'uniform float uGamma; varying float vA;',
      'void main(){ float r = length(gl_PointCoord - 0.5) * 2.0; float a = smoothstep(1.0, 0.15, r) * vA; if (a < 0.01) discard; gl_FragColor = vec4(pow(vec3(1.0), vec3(uGamma)), a * 0.9); }'].join('\n'),
    transparent: true, depthWrite: false });
  snow = new THREE.Points(mk(2200, snowMat), snowMat); snow.frustumCulled = false; snow.renderOrder = 7; snow.visible = false; scene.add(snow);
})();
function updateWeatherFx(dt, cx, cy, cz) {
  rain.visible = ENV.rain > 0.02; snow.visible = ENV.snow > 0.02;
  if (rain.visible) { rainMat.uniforms.uRain.value = ENV.rain; rainMat.uniforms.uCam.value.set(cx, cy, cz); }
  if (snow.visible) { snowMat.uniforms.uSnow.value = ENV.snow; snowMat.uniforms.uCam.value.set(cx, cy, cz); }
  if (ENV.rain > 0.3) { FX.ripT -= dt; if (FX.ripT <= 0) { FX.ripT = 0.1; const x = cx + rand(-24, 24), z = cz + rand(-24, 24); if (heightAt(x, z) < -0.05 && !onIce(x, z)) ripple(x, z, 0.4); } }
}

function updateFx(dt, cx, cy, cz) {
  FX.add.update(dt); FX.norm.update(dt);
  let best = 1e9, bf = null;
  for (const e of W.emitters) {
    const dx = e.x - cx, dz = e.z - cz, d2 = dx * dx + dz * dz;
    if (d2 > 95 * 95) continue;
    if (e.kind === 'fire' && d2 < best) { best = d2; bf = e; }
    e.acc = (e.acc || 0) + dt * EMIT_RATE[e.kind] * (e.kind === 'fire' && ENV.rain > 0.6 ? 0.3 : 1);
    while (e.acc >= 1) { e.acc -= 1; emitOne(e); }
  }
  if (bf) { fireLight.position.set(bf.x, bf.y + 0.5, bf.z); fireLight.intensity = (2.2 + Math.random()) * (1 - 0.5 * ENV.day); } else fireLight.intensity = 0;
  updateWeatherFx(dt, cx, cy, cz);
  // листья и лепестки летят по ветру
  FX.leafT -= dt;
  if (FX.leafT <= 0 && W.trees.length) {
    FX.leafT = 0.16 / (0.5 + U.windStr.value);
    const T = W.trees, lc = W.pal.leaf;
    for (let k = 0; k < 6; k++) {
      const t = T[(Math.random() * T.length) | 0];
      if (Math.abs(t.x - cx) < 42 && Math.abs(t.z - cz) < 42) { const v = 0.7 + Math.random() * 0.5; FX.norm.spawn(t.x + rand(-1.6, 1.6), heightAt(t.x, t.z) + (2.6 + rand(0, 2.2)) * t.s, t.z + rand(-1.6, 1.6), rand(-0.6, 0.6), rand(-0.3, 0.5), rand(-0.6, 0.6), rand(4, 7), 0.24, 0.2, [lc.r * v, lc.g * v, lc.b * v], null, 0.95, K_LEAF, 0.8, 1.4, Math.random(), 0.45); break; }
    }
  }
  // светлячки
  FX.flyT -= dt;
  if (FX.flyT <= 0) {
    FX.flyT = 0.28;
    if (ENV.night > 0.55 && ENV.rain < 0.3 && W.cfg.biome !== 'winter') { const x = cx + rand(-24, 24), z = cz + rand(-24, 24), h = heightAt(x, z); if (h > 1.2) FX.add.spawn(x, h + rand(0.4, 1.8), z, rand(-0.35, 0.35), rand(-0.1, 0.1), rand(-0.35, 0.35), rand(3, 5.5), 0.2, 0.2, C_FLY, C_FLY, 0.9, K_SPARK, 0, 0); }
  }
}

// ===== Пост-обработка: MSAA + bloom + тональная компрессия =====
const POST = { on: false, ok: false, rt: null, a: null, b: null, c: null, scale: 1, cal: 0, calAcc: 0 };
const postScene = new THREE.Scene(), postCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
let postQuad = null, brightMat = null, blurMat = null, compMat = null, fxaaMat = null;
const VS_POST = ['varying vec2 vUv;', 'void main(){', '  vUv = uv;', '  gl_Position = vec4(position.xy, 0.0, 1.0);', '}'].join('\n');
function initPost() {
  POST.ok = renderer.capabilities.isWebGL2 && !!renderer.extensions.get('EXT_color_buffer_float');
  if (!POST.ok) return;
  const mk = (w, h, o) => new THREE.WebGLRenderTarget(w, h, Object.assign({ type: THREE.HalfFloatType, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, depthBuffer: false }, o));
  POST.rt = mk(4, 4, { depthBuffer: true, samples: 4 }); POST.a = mk(2, 2); POST.b = mk(2, 2); POST.c = mk(2, 2, { type: THREE.UnsignedByteType });
  brightMat = new THREE.ShaderMaterial({
    uniforms: { tMap: { value: null }, uTexel: { value: new THREE.Vector2() }, uThr: { value: 1.0 } }, vertexShader: VS_POST, depthTest: false, depthWrite: false,
    fragmentShader: [
      'uniform sampler2D tMap; uniform vec2 uTexel; uniform float uThr; varying vec2 vUv;',
      'void main(){',
      '  vec3 c = texture2D(tMap, vUv + uTexel * vec2(-1.0, -1.0)).rgb + texture2D(tMap, vUv + uTexel * vec2(1.0, -1.0)).rgb + texture2D(tMap, vUv + uTexel * vec2(-1.0, 1.0)).rgb + texture2D(tMap, vUv + uTexel * vec2(1.0, 1.0)).rgb;',
      '  c *= 0.25;',
      '  float l = max(c.r, max(c.g, c.b));',
      '  gl_FragColor = vec4(c * smoothstep(uThr, uThr + 0.7, l), 1.0);',
      '}'].join('\n') });
  blurMat = new THREE.ShaderMaterial({
    uniforms: { tMap: { value: null }, uDir: { value: new THREE.Vector2() } }, vertexShader: VS_POST, depthTest: false, depthWrite: false,
    fragmentShader: [
      'uniform sampler2D tMap; uniform vec2 uDir; varying vec2 vUv;',
      'void main(){',
      '  vec3 c = texture2D(tMap, vUv).rgb * 0.2270270270;',
      '  c += texture2D(tMap, vUv + uDir * 1.3846153846).rgb * 0.3162162162;',
      '  c += texture2D(tMap, vUv - uDir * 1.3846153846).rgb * 0.3162162162;',
      '  c += texture2D(tMap, vUv + uDir * 3.2307692308).rgb * 0.0702702703;',
      '  c += texture2D(tMap, vUv - uDir * 3.2307692308).rgb * 0.0702702703;',
      '  gl_FragColor = vec4(c, 1.0);',
      '}'].join('\n') });
  compMat = new THREE.ShaderMaterial({
    uniforms: { tScene: { value: null }, tBloom: { value: null }, uBloom: { value: 0.5 }, uExposure: { value: 1.4 }, uSat: { value: 0.96 }, uVig: { value: 0.42 }, uSplit: { value: 1 }, uTime: U.time },
    vertexShader: VS_POST, depthTest: false, depthWrite: false,
    fragmentShader: [
      'uniform sampler2D tScene, tBloom; uniform float uBloom, uExposure, uSat, uVig, uSplit, uTime; varying vec2 vUv;',
      'float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }',
      'void main(){',
      '  vec3 c = texture2D(tScene, vUv).rgb + texture2D(tBloom, vUv).rgb * uBloom;',
      '  c *= uExposure;',
      '  c = c * (1.0 + c / 6.25) / (1.0 + c);',                       // мягкое плечо: без пересвета
      '  float l = dot(c, vec3(0.2126, 0.7152, 0.0722));',
      '  c = mix(vec3(l), c, uSat);',
      '  c = mix(c, c * c * (3.0 - 2.0 * c), 0.2);',
      '  c += (vec3(-0.010, 0.000, 0.016) * (1.0 - l) + vec3(0.016, 0.006, -0.014) * l) * uSplit;',   // тени холоднее, света теплее
      '  vec2 q = vUv - 0.5; c *= 1.0 - dot(q, q) * uVig;',
      '  c = pow(clamp(c, 0.0, 1.0), vec3(0.4545));',
      '  c += (hash(gl_FragCoord.xy + fract(uTime) * 91.0) - 0.5) * 0.012;',
      '  gl_FragColor = vec4(c, 1.0);',
      '}'].join('\n') });
  // FXAA — сглаживание тонких линий и кромок после тональной компрессии
  fxaaMat = new THREE.ShaderMaterial({
    uniforms: { tMap: { value: null }, uTexel: { value: new THREE.Vector2() } }, vertexShader: VS_POST, depthTest: false, depthWrite: false,
    fragmentShader: [
      'uniform sampler2D tMap; uniform vec2 uTexel; varying vec2 vUv;',
      'float lum(vec3 c){ return dot(c, vec3(0.299, 0.587, 0.114)); }',
      'void main(){',
      '  vec3 nw = texture2D(tMap, vUv + vec2(-1.0, -1.0) * uTexel).rgb, ne = texture2D(tMap, vUv + vec2(1.0, -1.0) * uTexel).rgb;',
      '  vec3 sw = texture2D(tMap, vUv + vec2(-1.0, 1.0) * uTexel).rgb, se = texture2D(tMap, vUv + vec2(1.0, 1.0) * uTexel).rgb, mm = texture2D(tMap, vUv).rgb;',
      '  float lnw = lum(nw), lne = lum(ne), lsw = lum(sw), lse = lum(se), lm = lum(mm);',
      '  float lmin = min(lm, min(min(lnw, lne), min(lsw, lse))), lmax = max(lm, max(max(lnw, lne), max(lsw, lse)));',
      '  vec2 dir = vec2(-((lnw + lne) - (lsw + lse)), ((lnw + lsw) - (lne + lse)));',
      '  float red = max((lnw + lne + lsw + lse) * 0.03125, 0.0078125);',
      '  dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + red), vec2(-8.0), vec2(8.0)) * uTexel;',
      '  vec3 a = 0.5 * (texture2D(tMap, vUv + dir * (1.0 / 3.0 - 0.5)).rgb + texture2D(tMap, vUv + dir * (2.0 / 3.0 - 0.5)).rgb);',
      '  vec3 b = a * 0.5 + 0.25 * (texture2D(tMap, vUv - dir * 0.5).rgb + texture2D(tMap, vUv + dir * 0.5).rgb);',
      '  float lb = lum(b);',
      '  gl_FragColor = vec4((lb < lmin || lb > lmax) ? a : b, 1.0);',
      '}'].join('\n') });
  postQuad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), compMat); postQuad.frustumCulled = false; postScene.add(postQuad);
}
function setGfx(high) {
  POST.on = !!high && POST.ok;
  U.outGamma.value = POST.on ? 1 : 0.4545;
  const dpr = window.devicePixelRatio || 1;
  renderer.setPixelRatio(POST.on ? Math.min(dpr, 1.5) * POST.scale : Math.min(dpr, 1.25));
  resizeAll();
}
function resizeAll() {
  const w = window.innerWidth, h = window.innerHeight, pr = renderer.getPixelRatio();
  renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix();
  const pw = Math.max(2, Math.floor(w * pr)), ph = Math.max(2, Math.floor(h * pr));
  if (POST.on) { POST.rt.setSize(pw, ph); POST.a.setSize(Math.max(2, pw >> 2), Math.max(2, ph >> 2)); POST.b.setSize(Math.max(2, pw >> 2), Math.max(2, ph >> 2)); brightMat.uniforms.uTexel.value.set(1 / pw, 1 / ph); POST.c.setSize(pw, ph); fxaaMat.uniforms.uTexel.value.set(1 / pw, 1 / ph); }
  FX.scale.value = ph / (2 * Math.tan(camera.fov * Math.PI / 360));
}
function postPass(mat, target) { postQuad.material = mat; renderer.setRenderTarget(target); renderer.render(postScene, postCam); }
function renderFrame() {
  if (!POST.on) { renderer.setRenderTarget(null); renderer.render(scene, camera); return; }
  renderer.setRenderTarget(POST.rt); renderer.render(scene, camera);
  brightMat.uniforms.tMap.value = POST.rt.texture; postPass(brightMat, POST.a);
  const aw = POST.a.width, ah = POST.a.height;
  blurMat.uniforms.tMap.value = POST.a.texture; blurMat.uniforms.uDir.value.set(1 / aw, 0); postPass(blurMat, POST.b);
  blurMat.uniforms.tMap.value = POST.b.texture; blurMat.uniforms.uDir.value.set(0, 1 / ah); postPass(blurMat, POST.a);
  blurMat.uniforms.tMap.value = POST.a.texture; blurMat.uniforms.uDir.value.set(2.4 / aw, 0); postPass(blurMat, POST.b);
  blurMat.uniforms.tMap.value = POST.b.texture; blurMat.uniforms.uDir.value.set(0, 2.4 / ah); postPass(blurMat, POST.a);
  compMat.uniforms.tScene.value = POST.rt.texture; compMat.uniforms.tBloom.value = POST.a.texture;
  postPass(compMat, POST.c);
  fxaaMat.uniforms.tMap.value = POST.c.texture; postPass(fxaaMat, null);
  calTick();
}
// Подстройка разрешения под видеокарту: меряем 40 кадров с gl.finish() и выбираем масштаб
function gfxCalibrate() { POST.cal = 40; POST.calAcc = 0; }
function calTick() {
  if (POST.cal <= 0 || !POST.on) return;
  const gl = renderer.getContext(), t0 = performance.now();
  gl.finish(); POST.calAcc += performance.now() - t0; POST.cal--;
  if (POST.cal > 0) return;
  const ms = POST.calAcc / 40, s = ms < 5 ? 1.5 : ms < 8 ? 1.25 : ms < 13 ? 1 : ms < 20 ? 0.85 : 0.7;
  if (s !== POST.scale) { POST.scale = s; setGfx(true); }
}
initPost();
