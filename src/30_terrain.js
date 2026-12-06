// ===== Рендерер, сцена, свет =====
const canvas = document.getElementById('view');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
renderer.outputEncoding = THREE.sRGBEncoding;
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(58, 1, 0.3, 2600);
scene.fog = new THREE.Fog(0xffffff, 100, 520);
const hemi = new THREE.HemisphereLight(0xcfe8ff, 0x6fae4a, 0.5); scene.add(hemi);
const sun = new THREE.DirectionalLight(0xffffff, 0.75); sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048);
{ const c = sun.shadow.camera; c.left = -62; c.right = 62; c.top = 62; c.bottom = -62; c.near = 1; c.far = 280; }
sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.5; scene.add(sun); scene.add(sun.target);

// ===== Текстуры-шумы =====
function makeNoise() {
  const S = 128, data = new Uint8Array(S * S * 4);
  const chan = seed => {
    const r = mulberry32(seed), oct = [];
    for (let o = 0; o < 4; o++) { const n = 4 << o, g = new Float32Array(n * n); for (let i = 0; i < n * n; i++) g[i] = r(); oct.push({ n, g }); }
    return (u, v) => { let s = 0, a = 0.5, tot = 0; for (const { n, g } of oct) { const x = u * n, y = v * n, x0 = Math.floor(x), y0 = Math.floor(y), fx = x - x0, fy = y - y0, sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy); const xa = x0 % n, xb = (x0 + 1) % n, ya = y0 % n, yb = (y0 + 1) % n; s += a * lerp(lerp(g[ya * n + xa], g[ya * n + xb], sx), lerp(g[yb * n + xa], g[yb * n + xb], sx), sy); tot += a; a *= 0.5; } return clamp((s / tot - 0.5) * 2.1 + 0.5, 0, 1); };
  };
  const ch = [chan(11), chan(23), chan(37)];
  for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const k = (j * S + i) * 4, u = i / S, v = j / S; data[k] = ch[0](u, v) * 255; data[k + 1] = ch[1](u, v) * 255; data[k + 2] = ch[2](u, v) * 255; data[k + 3] = 255; }
  const t = new THREE.DataTexture(data, S, S, THREE.RGBAFormat);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.needsUpdate = true;
  return t;
}
U.noise.value = makeNoise();
function makeDetailTex() {
  const S = 512, cv = document.createElement('canvas'); cv.width = cv.height = S; const g = cv.getContext('2d'), r = mulberry32(5);
  g.fillStyle = 'rgb(128,128,128)'; g.fillRect(0, 0, S, S);
  const blob = (x, y, rx, ry, rot, a, c) => { g.fillStyle = 'rgba(' + c + ',' + c + ',' + c + ',' + a + ')'; for (const ox of [-S, 0, S]) for (const oy of [-S, 0, S]) { g.beginPath(); g.ellipse(x + ox, y + oy, rx, ry, rot, 0, TAU); g.fill(); } };
  for (let i = 0; i < 900; i++) blob(r() * S, r() * S, 3 + r() * 16, 2 + r() * 9, r() * 3, 0.03 + r() * 0.05, r() < 0.5 ? 255 : 0);
  for (let i = 0; i < 5000; i++) blob(r() * S, r() * S, 0.6 + r() * 1.6, 0.6 + r() * 1.6, 0, 0.06 + r() * 0.1, r() < 0.5 ? 255 : 0);
  const t = new THREE.CanvasTexture(cv); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4;
  return t;
}
const DETAIL = makeDetailTex(); U.detail.value = DETAIL;

// ===== Патч материалов природы: ветер, приминание травы игроком, тени облаков =====
function patchNature(mat, o = {}) {
  const sway = (o.sway || 0).toFixed(3), push = (o.push || 0).toFixed(3), fade = !!o.fade, has = (o.sway || 0) > 0, hgtL = o.flat ? 'float hgt = 1.0;' : 'float hgt = max( position.y, 0.0 );';
  mat.onBeforeCompile = sh => {
    sh.uniforms.uTime = U.time; sh.uniforms.uPlayer = U.player; sh.uniforms.uNoise = U.noise; sh.uniforms.uCloud = U.cloud;
    sh.uniforms.uWind = U.wind; sh.uniforms.uWindStr = U.windStr; sh.uniforms.uGrassR = U.grassR; sh.uniforms.uDetail = U.detail; sh.uniforms.uWet = U.wet;
    sh.vertexShader = 'uniform float uTime; uniform vec3 uPlayer; uniform vec2 uWind; uniform float uWindStr; uniform float uGrassR; varying vec3 vWPos;\n' +
      sh.vertexShader.replace('#include <project_vertex>', [
        'vec4 mvPosition = vec4( transformed, 1.0 );',
        '#ifdef USE_INSTANCING',
        '  mvPosition = instanceMatrix * mvPosition;',
        '  vec4 iPos = instanceMatrix * vec4( 0.0, 0.0, 0.0, 1.0 );',
        '#else',
        '  vec4 iPos = modelMatrix * vec4( 0.0, 0.0, 0.0, 1.0 );',
        '#endif',
        'vWPos = mvPosition.xyz;',
        has ? hgtL : '',
        has ? 'float ph = iPos.x * 0.31 + iPos.z * 0.23;' : '',
        has ? 'float sw = ( sin( uTime * 1.7 + ph ) * 0.6 + sin( uTime * 2.9 + ph * 1.9 ) * 0.3 ) * uWindStr;' : '',
        has ? 'vec2 off = uWind * sw * ' + sway + ' * hgt;' : '',
        has ? 'vec2 away = iPos.xz - uPlayer.xz; float pd = length( away );' : '',
        has ? 'off += away / ( pd + 0.001 ) * ( 1.0 - smoothstep( 0.3, 1.8, pd ) ) * ' + push + ' * hgt;' : '',
        has ? 'mvPosition.xz += off;' : '',
        has && fade ? 'float gf = 1.0 - smoothstep( uGrassR * 0.68, uGrassR * 0.97, distance( iPos.xz, uPlayer.xz ) ); mvPosition.xyz = mix( iPos.xyz, mvPosition.xyz, gf );' : '',
        'mvPosition = modelViewMatrix * mvPosition;',
        'gl_Position = projectionMatrix * mvPosition;'].join('\n'));
    sh.fragmentShader = 'uniform sampler2D uNoise; uniform sampler2D uDetail; uniform float uCloud; uniform float uTime; uniform float uWet; varying vec3 vWPos;\n' +
      sh.fragmentShader.replace('#include <color_fragment>', [
        '#include <color_fragment>',
        o.ground ? 'float d1 = texture2D( uDetail, vWPos.xz * 0.19 ).g; float d2 = texture2D( uDetail, vWPos.xz * 0.031 + 0.37 ).g; float mac = texture2D( uNoise, vWPos.xz * 0.0047 ).r;' : 'float mac = texture2D( uNoise, vWPos.xz * 0.021 ).g;',
        o.ground ? 'diffuseColor.rgb *= ( 0.62 + 0.76 * d1 ) * ( 0.82 + 0.36 * d2 ) * ( 0.9 + 0.2 * mac );' : 'diffuseColor.rgb *= 0.88 + 0.24 * mac;',
        'diffuseColor.rgb *= 1.0 - uWet * 0.22;',
        'vec2 cuv = vWPos.xz * 0.0042 + uTime * vec2( 0.0065, 0.0035 );',
        'float cn = texture2D( uNoise, cuv ).r * 0.65 + texture2D( uNoise, cuv * 2.7 + 0.37 ).g * 0.35;',
        'diffuseColor.rgb *= 1.0 - smoothstep( 0.5, 0.66, cn ) * uCloud;'].join('\n'));
    patchLampLight(sh);
  };
  mat.customProgramCacheKey = () => 'nat' + sway + push + fade + (o.flat ? 1 : 0) + (o.ground ? 1 : 0);
}
// Свет фонарей: до 16 ближайших фонарей светят на землю, траву, дома и людей (плавно, без «плоских кругов»)
const LAMP_MAX = 16;
for (let i = 0; i < LAMP_MAX; i++) U.lamps.value.push(new THREE.Vector4(0, 0, 0, 0));
function patchLampLight(sh) {
  if (sh.__lamp) return; sh.__lamp = true;
  sh.uniforms.uLamps = U.lamps; sh.uniforms.uLampCol = U.lampCol;
  if (sh.vertexShader.indexOf('varying vec3 vWPos') < 0) {
    sh.vertexShader = 'varying vec3 vWPos;\n' + sh.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n\tvWPos = cameraPosition + mvPosition.xyz * mat3( viewMatrix );');
  }
  if (sh.fragmentShader.indexOf('varying vec3 vWPos') < 0) sh.fragmentShader = 'varying vec3 vWPos;\n' + sh.fragmentShader;
  sh.fragmentShader = 'uniform vec4 uLamps[ ' + LAMP_MAX + ' ]; uniform vec3 uLampCol;\n' + sh.fragmentShader;
  sh.fragmentShader = sh.fragmentShader.replace('#include <fog_fragment>', [
    'vec3 lampL = vec3( 0.0 );',
    'for ( int i = 0; i < ' + LAMP_MAX + '; i ++ ) {',
    '  vec4 lp = uLamps[ i ];',
    '  if ( lp.w > 0.0 ) {',
    '    vec3 dv = lp.xyz - vWPos; float d2 = dot( dv, dv ); float f = max( 0.0, 1.0 - d2 * 0.011 );',
    '    lampL += lp.w * f * f / ( 1.0 + d2 * 0.05 );',
    '  }',
    '}',
    'gl_FragColor.rgb += diffuseColor.rgb * uLampCol * lampL;',
    '#include <fog_fragment>'].join('\n'));
}

// ===== Небо =====
const skyMat = new THREE.ShaderMaterial({
  side: THREE.BackSide, depthWrite: false, depthTest: false, fog: false,
  uniforms: { uTop: U.skyTop, uHor: U.skyHor, uFog: U.fogColor, uSunDir: U.sunDir, uSunCol: U.sunColor, uMoonDir: { value: new THREE.Vector3(0, 1, 0) }, uNight: U.night, uTime: U.time, uFlash: { value: 0 }, uAurora: { value: 0 }, uGamma: U.outGamma, uNoise: U.noise, uCover: { value: 0.3 } },
  vertexShader: ['varying vec3 vDir;', 'void main(){', '  vDir = position;', '  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);', '}'].join('\n'),
  fragmentShader: [
    'precision highp float;',
    'uniform vec3 uTop, uHor, uFog, uSunDir, uSunCol, uMoonDir;',
    'uniform float uNight, uTime, uFlash, uAurora, uGamma, uCover;',
    'uniform sampler2D uNoise;',
    'varying vec3 vDir;',
    'float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }',
    'float fbmC(vec2 p){ float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * texture2D(uNoise, p).r; p = p * 2.03 + vec2(0.17, 0.31); a *= 0.5; } return s / 0.9375; }',
    'vec3 planet(vec3 d, vec3 dir, float size, vec3 col, float ring){',
    '  float c = dot(d, dir);',
    '  float disc = smoothstep(1.0 - size, 1.0 - size * 0.82, c);',
    '  vec3 r = normalize(cross(dir, vec3(0.0, 1.0, 0.0))); vec3 u = cross(r, dir);',
    '  vec2 q = vec2(dot(d, r), dot(d, u)) / sqrt(size * 2.0);',
    '  float shade = clamp(0.5 + 0.6 * dot(normalize(vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))))), normalize(vec3(-0.6, 0.5, 0.6))), 0.0, 1.0);',
    '  float ringM = ring * smoothstep(0.07, 0.0, abs(q.y + q.x * 0.35) - 0.1) * step(1.15, length(q)) * step(length(q), 2.1);',
    '  return col * (disc * shade + ringM * 0.5);',
    '}',
    'void main(){',
    '  vec3 d = normalize(vDir);',
    '  float h = clamp(d.y, 0.0, 1.0);',
    '  vec3 col = mix(uHor, uTop, pow(h, 0.55));',
    '  col = mix(col, uFog, smoothstep(0.03, -0.03, d.y));',
    '  float s = max(dot(d, uSunDir), 0.0);',
    '  col += uSunCol * (pow(s, 10.0) * 0.14 + pow(s, 90.0) * 0.3);',
    '  float m = max(dot(d, uMoonDir), 0.0);',
    '  vec2 sp = vec2(atan(d.z, d.x) * 120.0, d.y * 190.0);',
    '  vec2 cell = floor(sp); vec2 f = fract(sp) - 0.5;',
    '  float rnd = hash(cell);',
    '  float star = step(0.955, rnd) * smoothstep(0.17, 0.0, length(f)) * step(0.03, d.y);',
    '  vec3 night = vec3(star) * uNight * (0.55 + 0.45 * sin(uTime * 2.5 + rnd * 90.0)) * (0.55 + 0.45 * fract(rnd * 57.0));',
    '  night += planet(d, normalize(vec3(0.55, 0.42, -0.72)), 0.00006, vec3(1.0, 0.86, 0.66), 0.0) * 1.5 * uNight;',
    '  night += planet(d, normalize(vec3(-0.74, 0.3, 0.6)), 0.00012, vec3(0.86, 0.62, 0.48), 0.0) * uNight;',
    '  night += planet(d, normalize(vec3(0.1, 0.62, 0.78)), 0.00026, vec3(0.8, 0.76, 0.62), 1.0) * uNight;',
    '  night += vec3(0.9, 0.93, 1.0) * smoothstep(0.9990, 0.9994, m) * (0.7 + 0.3 * texture2D(uNoise, d.xy * 30.0).r) * 1.1 * uNight;',
    '  night += vec3(0.5, 0.6, 0.85) * pow(m, 180.0) * 0.25 * uNight;',
    '  col += night;',
    '  float cover = 0.0;',
    '  if (d.y > 0.0) {',
    '    vec2 uv = d.xz / (d.y + 0.14) * 0.085 + uTime * vec2(0.0028, 0.0016);',
    '    float n = fbmC(uv);',
    '    float th = mix(0.66, 0.36, uCover);',
    '    cover = smoothstep(th, th + 0.2, n) * smoothstep(0.015, 0.2, d.y);',
    '    float lit = fbmC(uv + uSunDir.xz * 0.03 + 0.11);',
    '    vec3 cc = mix(vec3(0.62, 0.68, 0.78), vec3(1.0), smoothstep(0.35, 0.75, lit));',
    '    cc *= uHor * 0.6 + uTop * 0.4 + uSunCol * 0.22 + vec3(0.012, 0.014, 0.02);',
    '    col = mix(col, cc, cover * 0.92);',
    '  }',
    '  col += uSunCol * smoothstep(0.99925, 0.9996, s) * 2.2 * (1.0 - cover * 0.85);',
    '  // звёзды и планеты — под облаками',
    '  if (uAurora > 0.0) {',
    '    float a = sin(d.x * 6.0 + uTime * 0.3 + sin(d.z * 4.0 + uTime * 0.2) * 2.0);',
    '    float band = smoothstep(0.12, 0.45, d.y) * smoothstep(0.95, 0.5, d.y);',
    '    col += vec3(0.15, 0.95, 0.55) * (0.5 + 0.5 * a) * band * uAurora * uNight * 0.55;',
    '  }',
    '  col += vec3(uFlash);',
    '  gl_FragColor = vec4(pow(max(col, vec3(0.0)), vec3(uGamma)), 1.0);',
    '}'].join('\n'),
});
const sky = new THREE.Mesh(new THREE.SphereGeometry(1350, 32, 16), skyMat); sky.renderOrder = -10; sky.frustumCulled = false; scene.add(sky);

// ===== Облака =====
const CLOUDS = []; let cloudMesh;
function initClouds() {
  const r = mulberry32(99); let total = 0;
  for (let c = 0; c < 20; c++) {
    const s = 11 + r() * 15, n = 5 + Math.floor(r() * 5), cl = { x: (r() - 0.5) * 1700, z: (r() - 0.5) * 1700, y: 100 + r() * 70, s, sp: 1.2 + r() * 1.8, puffs: [] };
    for (let i = 0; i < n; i++) cl.puffs.push({ dx: (i - n / 2) * s * 0.55 + (r() - 0.5) * s * 0.4, dy: (r() - 0.3) * s * 0.25, dz: (r() - 0.5) * s * 0.9, s: s * (0.55 + r() * 0.6) * (1 - Math.abs(i - n / 2) / n * 0.6) });
    CLOUDS.push(cl); total += n;
  }
  cloudMesh = new THREE.InstancedMesh(new THREE.IcosahedronGeometry(1, 2), new THREE.MeshLambertMaterial({ color: 0xffffff, fog: false }), total);
  cloudMesh.frustumCulled = false; cloudMesh.visible = false; scene.add(cloudMesh);   // облака теперь рисует шейдер неба
}
const _dummy = new THREE.Object3D();
function updateClouds(dt) {
  let i = 0; const wx = U.wind.value.x, wz = U.wind.value.y, k = 2.2 * U.windStr.value;
  for (const cl of CLOUDS) {
    cl.x += wx * cl.sp * k * dt; cl.z += wz * cl.sp * k * dt;
    if (cl.x > 850) cl.x -= 1700; else if (cl.x < -850) cl.x += 1700; if (cl.z > 850) cl.z -= 1700; else if (cl.z < -850) cl.z += 1700;
    for (const p of cl.puffs) { _dummy.position.set(cl.x + p.dx, cl.y + p.dy, cl.z + p.dz); _dummy.scale.set(p.s, p.s * 0.6, p.s); _dummy.rotation.set(0, 0, 0); _dummy.updateMatrix(); cloudMesh.setMatrixAt(i++, _dummy.matrix); }
  }
  cloudMesh.instanceMatrix.needsUpdate = true;
}

// ===== Палитры времён года =====
const PALS = [
  { gA: '#789a52', gB: '#96b264', gC: '#bccb80', sand: '#dccfa6', wet: '#b9a880', deep: '#4a7478', dirt: '#a98a62', forest: '#55794a', rock: '#92979c', field: '#8c6c4c', mud: '#6d644a', top: '#6aa0d4', hor: '#cfe2ee', topN: '#0c1330', horN: '#1c2648', grass: '#86a856', tree: ['#6f9a5c', '#86ad68', '#e6b5c6', '#eecbd6'], pine: '#44705a', bush: ['#67924f', '#7fa45c'], watS: '#5aa39b', watD: '#35688a', leaf: '#e6b5c6', cloud: 0.2 },
  { gA: '#6a8c4a', gB: '#86a55a', gC: '#b2bf72', sand: '#dccfa6', wet: '#b5a37a', deep: '#46707a', dirt: '#a8885f', forest: '#4a6c3e', rock: '#8f9499', field: '#8a6a4a', mud: '#6b6248', top: '#5c96d0', hor: '#c6dcea', topN: '#0a1030', horN: '#161d42', grass: '#7da052', tree: ['#4f7a48', '#5f8a50', '#6e9a58', '#487344'], pine: '#3f6b4f', bush: ['#557f48', '#6a9152'], watS: '#4f9a94', watD: '#2f6585', leaf: '#6e9a58', cloud: 0.22 },
  { gA: '#8a8a48', gB: '#ad9a4a', gC: '#c6a85a', sand: '#d6c59c', wet: '#b39c6c', deep: '#4c7a7c', dirt: '#a5825a', forest: '#7a6238', rock: '#8d8f96', field: '#7a5a3e', mud: '#5f593c', top: '#6f93bf', hor: '#e2d6c0', topN: '#0d1028', horN: '#1d1f40', grass: '#a8963f', tree: ['#c0703a', '#d08a3a', '#d9b04a', '#a84a3a'], pine: '#3f6a50', bush: ['#b85f35', '#cf8a3a'], watS: '#5a9a94', watD: '#35607c', leaf: '#d08a3a', cloud: 0.26 },
  { gA: '#e1e9f0', gB: '#f6f9fc', gC: '#d3e0ec', sand: '#eef2f6', wet: '#c6d2de', deep: '#7fa6c4', dirt: '#c2ccd8', forest: '#9cb2c6', rock: '#a8b2be', field: '#b7c2ce', mud: '#abb8c5', top: '#7aa5d4', hor: '#e2ebf3', topN: '#0c1436', horN: '#1c2850', grass: '#e9f0f6', tree: ['#dbe5ee', '#c3d3e2', '#a7bccf', '#e9f0f6'], pine: '#4a7a6c', bush: ['#cedbe6', '#e3ebf2'], watS: '#9ccfe2', watD: '#4179a8', leaf: '#ffffff', cloud: 0.16 },
].map(p => { const o = {}; for (const k in p) o[k] = Array.isArray(p[k]) ? p[k].map(C) : (typeof p[k] === 'string' ? C(p[k]) : p[k]); return o; });
const PAL_KEYS = ['gA', 'gB', 'gC', 'sand', 'wet', 'deep', 'dirt', 'forest', 'rock', 'field', 'mud', 'top', 'hor', 'topN', 'horN', 'grass', 'pine', 'watS', 'watD', 'leaf'];
function mixPal(a, b, t) {
  const o = { tree: [], bush: [], cloud: lerp(a.cloud, b.cloud, t) };
  for (const k of PAL_KEYS) o[k] = a[k].clone().lerp(b[k], t);
  for (let i = 0; i < 4; i++) { o.tree.push(a.tree[i].clone().lerp(b.tree[i], t)); o.bush.push(a.bush[i % 2].clone().lerp(b.bush[i % 2], t)); }
  return o;
}

// ===== Ландшафт =====
const S_PATH = 1, S_ROCK = 2, S_MUD = 4, S_SQUARE = 8, S_FIELD = 16, S_SAND = 32;
const _c = new THREE.Color();
function terrainColor(x, z, h, P, out, s) {
  const n1 = fbm(x * 0.035, z * 0.035), n2 = vnoise(x * 0.16 + 11, z * 0.16 + 5);
  out.copy(P.gA).lerp(P.gB, sstep(0.3, 0.7, n1)).lerp(P.gC, sstep(0.55, 0.95, n2) * 0.45);
  out.lerp(P.gC, sstep(5, 16, h) * 0.3);
  if (s & S_FIELD) out.lerp(P.field, 0.85 * (0.7 + 0.3 * Math.sin(x * 1.6)));
  if (s & S_ROCK) out.lerp(P.rock, 0.8);
  if (s & S_MUD) out.lerp(P.mud, 0.75);
  if (s & S_PATH) out.lerp(P.dirt, 0.92);
  if (s & S_SAND) out.lerp(P.sand, 0.9);
  if (h < 1.0) { _c.copy(P.sand); if (h < 0) _c.lerp(P.wet, sstep(0, -0.5, h)).lerp(P.deep, sstep(-0.6, -2.4, h)); out.lerp(_c, 1 - sstep(0.15, 1.0, h)); }
}
function buildTerrain(W) {
  const HN = W.HN, geo = new THREE.PlaneGeometry(W.HALF * 2, W.HALF * 2, HN - 1, HN - 1); geo.rotateX(-Math.PI / 2);
  const pos = geo.attributes.position, n = pos.count, col = new Float32Array(n * 3), c = new THREE.Color();
  for (let i = 0; i < n; i++) { const x = pos.getX(i), z = pos.getZ(i), h = W.H[i]; pos.setY(i, h); terrainColor(x, z, h, W.pal, c, W.S[i]); col[i * 3] = c.r; col[i * 3 + 1] = c.g; col[i * 3 + 2] = c.b; }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.computeVertexNormals();
  const mat = LM({ vertexColors: true }); patchNature(mat, { ground: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.receiveShadow = true; mesh.frustumCulled = false; W.group.add(mesh);
  W.terrain = mesh; W.rc = null;
}
// Постепенная перекраска ландшафта при смене сезона (по строкам, чтобы не было рывков)
function recolorTerrain(W) { W.rc = { row: 0 }; }
function recolorStep(W) {
  if (!W.rc || !W.terrain) return;
  const HN = W.HN, col = W.terrain.geometry.attributes.color, arr = col.array, pos = W.terrain.geometry.attributes.position, c = new THREE.Color();
  const r1 = Math.min(HN, W.rc.row + 20);
  for (let j = W.rc.row; j < r1; j++) for (let i = 0; i < HN; i++) { const k = j * HN + i, x = pos.getX(k), z = pos.getZ(k); terrainColor(x, z, W.H[k], W.pal, c, W.S[k]); arr[k * 3] = c.r; arr[k * 3 + 1] = c.g; arr[k * 3 + 2] = c.b; }
  col.needsUpdate = true; W.rc.row = r1; if (r1 >= HN) W.rc = null;
}

// ===== Вода =====
const waterMat = new THREE.ShaderMaterial({
  transparent: true, depthWrite: false, fog: false,
  uniforms: {
    uTime: U.time, uHeightTex: { value: null }, uHalf: { value: 380 }, uNoise: U.noise, uSunDir: U.sunDir, uSunCol: U.sunColor,
    uTop: U.skyTop, uHor: U.skyHor, uFog: U.fogColor, uFogNear: U.fogNear, uFogFar: U.fogFar, uLight: U.light,
    uRipples: { value: [] }, uShallow: { value: new THREE.Color() }, uDeep: { value: new THREE.Color() }, uIce: { value: 0 }, uRain: { value: 0 }, uGamma: U.outGamma,
  },
  vertexShader: [
    'uniform float uTime;', 'varying vec3 vWorld;',
    'void main(){',
    '  vec4 wp = modelMatrix * vec4(position, 1.0);',
    '  wp.y += sin(wp.x * 0.11 + wp.z * 0.05 + uTime * 1.1) * 0.10 + sin(wp.z * 0.14 - wp.x * 0.07 + uTime * 1.6) * 0.06;',
    '  vWorld = wp.xyz;',
    '  gl_Position = projectionMatrix * viewMatrix * wp;',
    '}'].join('\n'),
  fragmentShader: [
    'precision highp float;',
    'uniform float uTime, uLight, uFogNear, uFogFar, uHalf, uIce, uRain, uGamma;',
    'uniform sampler2D uHeightTex, uNoise;',
    'uniform vec3 uSunDir, uSunCol, uTop, uHor, uFog, uShallow, uDeep;',
    'uniform vec4 uRipples[8];',
    'varying vec3 vWorld;',
    'void main(){',
    '  vec2 p = vWorld.xz;',
    '  float th = texture2D(uHeightTex, p / (uHalf * 2.0) + 0.5).r * 6.0 - 3.0;',
    '  float depth = -th;',
    '  if (depth < -0.03) discard;',
    '  vec2 g = vec2(',
    '    cos(p.x * 0.11 + p.y * 0.05 + uTime * 1.1) * 0.011 - cos(p.y * 0.14 - p.x * 0.07 + uTime * 1.6) * 0.0042,',
    '    cos(p.x * 0.11 + p.y * 0.05 + uTime * 1.1) * 0.005 + cos(p.y * 0.14 - p.x * 0.07 + uTime * 1.6) * 0.0084);',
    '  vec2 n1 = texture2D(uNoise, p * 0.05 + uTime * vec2(0.013, 0.008)).rg - 0.5;',
    '  vec2 n2 = texture2D(uNoise, p * 0.13 - uTime * vec2(0.017, 0.012)).gb - 0.5;',
    '  vec2 n3 = texture2D(uNoise, p * 0.9 + uTime * vec2(0.05, -0.04)).rb - 0.5;',
    '  vec3 N = normalize(vec3(-g.x - (n1.x + n2.x) * 0.5 - n3.x * uRain * 0.5, 1.0, -g.y - (n1.y + n2.y) * 0.5 - n3.y * uRain * 0.5));',
    '  float foam = 0.0;',
    '  for (int i = 0; i < 8; i++) {',
    '    vec4 r = uRipples[i];',
    '    float age = uTime - r.z;',
    '    if (r.w > 0.0 && age >= 0.0 && age < 3.5) {',
    '      vec2 dv = p - r.xy; float d = length(dv);',
    '      float ring = d - age * 3.2;',
    '      float env = exp(-ring * ring * 1.6) * r.w * (1.0 - age / 3.5);',
    '      N.xz += dv / (d + 0.001) * sin(ring * 5.0) * env * 0.7;',
    '      foam += env * 0.6;',
    '    }',
    '  }',
    '  N = normalize(N);',
    '  vec3 V = normalize(cameraPosition - vWorld);',
    '  float fres = pow(1.0 - max(dot(N, V), 0.0), 3.0);',
    '  float df = smoothstep(0.0, 2.3, depth);',
    '  vec3 body = mix(uShallow, uDeep, df);',
    '  float ca = min(texture2D(uNoise, p * 0.085 + uTime * vec2(0.021, 0.013)).r, texture2D(uNoise, p * 0.11 - uTime * vec2(0.016, 0.019)).g);',
    '  body += smoothstep(0.40, 0.28, ca) * (1.0 - df) * vec3(0.5, 0.9, 0.8) * 0.55;',
    '  vec3 R = reflect(-V, N);',
    '  vec3 refl = mix(uHor, uTop, clamp(R.y * 1.5, 0.0, 1.0));',
    '  vec3 col = mix(body, refl, clamp(fres * 0.6 + 0.06, 0.0, 1.0));',
    '  vec3 Hh = normalize(uSunDir + V);',
    '  float nh = max(dot(N, Hh), 0.0);',
    '  float spec = pow(nh, 260.0);',
    '  float glint = smoothstep(0.84, 0.97, texture2D(uNoise, p * 0.42 + uTime * vec2(0.03, -0.025)).b) * pow(nh, 14.0);',
    '  col += uSunCol * (spec * 2.2 + glint * 0.45);',
    '  col *= uLight;',
    '  float fn = texture2D(uNoise, p * 0.06 + uTime * vec2(0.012, 0.006)).r;',
    '  float edge = depth - (0.16 + 0.16 * sin(uTime * 1.1 + fn * 6.283) + fn * 0.14);',
    '  float shore = 1.0 - smoothstep(0.0, 0.12, edge);',
    '  foam = clamp(foam + shore, 0.0, 1.0);',
    '  col = mix(col, vec3(1.0) * uLight, foam * 0.92);',
    '  float alpha = mix(0.5, 0.93, df);',
    '  alpha = max(alpha, max(foam, fres * 0.8));',
    '  if (uIce > 0.0) {',
    '    float crack = smoothstep(0.035, 0.0, abs(texture2D(uNoise, p * 0.03).r - 0.5)) + smoothstep(0.03, 0.0, abs(texture2D(uNoise, p * 0.11 + 0.3).g - 0.5)) * 0.6;',
    '    vec3 ice = mix(vec3(0.72, 0.86, 0.95), vec3(0.93, 0.97, 1.0), texture2D(uNoise, p * 0.02).b) * uLight;',
    '    ice = mix(ice, vec3(1.0) * uLight, clamp(crack, 0.0, 1.0) * 0.7);',
    '    ice += uSunCol * pow(nh, 90.0) * 0.6;',
    '    col = mix(col, ice, uIce); alpha = mix(alpha, 0.96, uIce);',
    '  }',
    '  alpha *= smoothstep(-0.03, 0.06, depth);',
    '  float fd = length(cameraPosition - vWorld);',
    '  col = mix(col, uFog, smoothstep(uFogNear, uFogFar, fd));',
    '  gl_FragColor = vec4(pow(max(col, vec3(0.0)), vec3(uGamma)), alpha);',
    '}'].join('\n'),
});
for (let i = 0; i < 8; i++) waterMat.uniforms.uRipples.value.push(new THREE.Vector4(0, 0, -100, 0));
const water = new THREE.Mesh(new THREE.PlaneGeometry(3600, 3600, 180, 180).rotateX(-Math.PI / 2), waterMat);
water.renderOrder = 1; water.frustumCulled = false; scene.add(water);
function waveAt(x, z, t) { return Math.sin(x * 0.11 + z * 0.05 + t * 1.1) * 0.10 + Math.sin(z * 0.14 - x * 0.07 + t * 1.6) * 0.06 + Math.sin(x * 1.3 + z * 1.7 + t * 3.1) * 0.02; }
let rippleIdx = 0;
function ripple(x, z, s) { const r = waterMat.uniforms.uRipples.value[rippleIdx]; r.set(x, z, U.time.value, s === undefined ? 1 : s); rippleIdx = (rippleIdx + 1) % 8; }

// ===== Окружение: сутки, погода, сезоны =====
const ENV = { day: 1, dusk: 0, night: 0, rain: 0, snow: 0, fog: 0, storm: 0, cloud: 0, flash: 0, flashT: 6, season: 1 };
const DUSK_TOP = C('#5a4a8a'), DUSK_HOR = C('#ff9a5c'), GRAY_TOP = C('#6f7c8c'), GRAY_HOR = C('#9aa5b1'), WHITE = C('#fff4d6'), ORANGE = C('#ff8a3c'), MOON = C('#9db4ff');
const _c2 = new THREE.Color(), _c3 = new THREE.Color();
function localTime() { return (G.time + (W ? W.cfg.tz / 24 : 0)) % 1; }
function updateEnv(dt) {
  const t = localTime(), ang = (t - 0.25) * TAU, el = Math.sin(ang), az = Math.cos(ang);
  ENV.day = sstep(-0.12, 0.22, el); ENV.dusk = Math.exp(-el * el / 0.035); ENV.night = 1 - ENV.day;
  if (W.interior) { ENV.day = 0; ENV.dusk = 0; ENV.night = 1; }
  const sd = U.sunDir.value.set(az * 0.8, el, 0.35 + az * 0.25).normalize();
  const wk = G.weather.kind;
  ENV.rain = damp(ENV.rain, wk === 'rain' || wk === 'storm' ? 1 : 0, 0.5, dt);
  ENV.snow = damp(ENV.snow, wk === 'snow' ? 1 : 0, 0.5, dt);
  ENV.fog = damp(ENV.fog, wk === 'fog' ? 1 : 0, 0.4, dt);
  ENV.storm = damp(ENV.storm, wk === 'storm' ? 1 : 0, 0.5, dt);
  ENV.cloud = damp(ENV.cloud, wk === 'cloudy' ? 0.55 : wk === 'rain' || wk === 'snow' ? 0.8 : wk === 'storm' ? 1 : wk === 'fog' ? 0.5 : 0, 0.4, dt);
  U.windStr.value = damp(U.windStr.value, 1 + ENV.storm * 1.7 + ENV.rain * 0.5, 0.5, dt);
  if (W.interior) { ENV.rain = 0; ENV.snow = 0; ENV.fog = 0; ENV.storm = 0; ENV.cloud = 0; }
  // молнии
  if (ENV.storm > 0.5) { ENV.flashT -= dt; if (ENV.flashT <= 0) { ENV.flashT = 3 + Math.random() * 7; ENV.flash = 0.9; Snd.thunder(); } }
  ENV.flash = Math.max(0, ENV.flash - dt * 3.5);
  // сезон
  let sv = W.cfg.season + (W.cfg.cycle ? G.time / SEASON_DAYS : 0); sv = ((sv % 4) + 4) % 4;
  const si = Math.floor(sv), sf = sv - si, st = sstep(0.82, 1, sf);
  ENV.season = sv;
  if (!W.pal || Math.abs(sv - W.palAt) > 0.015) { W.palAt = sv; W.pal = mixPal(PALS[si], PALS[(si + 1) % 4], st); recolorTerrain(W); seasonFlora(W); }
  const P = W.pal, k = ENV.cloud * 0.75;
  U.skyTop.value.copy(P.topN).lerp(P.top, ENV.day).lerp(DUSK_TOP, ENV.dusk * 0.45).lerp(GRAY_TOP, k * (0.25 + 0.75 * ENV.day));
  U.skyHor.value.copy(P.horN).lerp(P.hor, ENV.day).lerp(DUSK_HOR, ENV.dusk * 0.8).lerp(GRAY_HOR, k * (0.25 + 0.75 * ENV.day));
  U.fogColor.value.copy(U.skyHor.value);
  U.night.value = ENV.night; U.light.value = 0.22 + 0.78 * ENV.day * (1 - 0.3 * ENV.cloud);
  skyMat.uniforms.uCover.value = damp(skyMat.uniforms.uCover.value, 0.2 + ENV.cloud * 0.8, 0.5, dt);
  U.wet.value = damp(U.wet.value, ENV.rain > 0.3 ? 1 : 0, 0.25, dt);
  U.cloud.value = P.cloud * ENV.day * (1 - ENV.cloud * 0.8);
  U.sunColor.value.copy(WHITE).lerp(ORANGE, ENV.dusk).multiplyScalar(ENV.day * (1 - 0.7 * ENV.cloud));
  skyMat.uniforms.uFlash.value = ENV.flash * 0.5;
  skyMat.uniforms.uAurora.value = W.cfg.aurora ? 1 : 0;
  skyMat.uniforms.uMoonDir.value.set(-sd.x, Math.max(0.35, -sd.y), -sd.z).normalize();
  scene.fog.color.copy(U.fogColor.value);
  const fogK = Math.max(ENV.fog * 0.8, ENV.rain * 0.3, ENV.snow * 0.45);
  U.fogNear.value = lerp(lerp(130, 230, ENV.day), 30, fogK); U.fogFar.value = lerp(lerp(720, 1500, ENV.day), 190, fogK);
  scene.fog.near = U.fogNear.value; scene.fog.far = U.fogFar.value;
  // интерьер: без неба и солнца, тёплый рассеянный свет, короткий туман
  const INT = W.interior;
  sky.visible = !INT; water.visible = !INT; if (cloudMesh) cloudMesh.visible = !INT;
  if (INT) {
    U.night.value = 1; U.light.value = 1; U.wet.value = 0;
    U.fogColor.value.set(INT.fog || '#15100c'); scene.fog.color.copy(U.fogColor.value);
    U.fogNear.value = 30; U.fogFar.value = 110; scene.fog.near = 30; scene.fog.far = 110;
    sun.intensity = 0; hemi.intensity = INT.amb === undefined ? 0.55 : INT.amb;
    hemi.color.set(INT.hemi || '#ffe3c6'); hemi.groundColor.set(INT.ground || '#4a3a2e');
    return;
  }
  // свет
  const moon = ENV.day < 0.06, ld = moon ? skyMat.uniforms.uMoonDir.value : sd;
  const inten = moon ? 0.26 : 0.98 * ENV.day * (1 - 0.4 * ENV.dusk) * (1 - 0.6 * ENV.cloud);
  sun.color.copy(moon ? MOON : U.sunColor.value); sun.intensity = inten + ENV.flash * 1.2;
  const pp = U.player.value; sun.position.set(pp.x + ld.x * 130, pp.y + ld.y * 130, pp.z + ld.z * 130); sun.target.position.set(pp.x, pp.y, pp.z);
  hemi.intensity = lerp(0.32, 0.72, ENV.day) + ENV.flash * 0.5;
  hemi.color.copy(_c2.setRGB(0.35, 0.42, 0.7)).lerp(_c3.setRGB(0.81, 0.91, 1), ENV.day).lerp(GRAY_HOR, ENV.cloud * 0.5);
  hemi.groundColor.copy(_c2.setRGB(0.1, 0.14, 0.2)).lerp(_c3.copy(P.gA).lerp(_c2.setRGB(0.42, 0.4, 0.36), 0.55), ENV.day * 0.8);
  // вода
  waterMat.uniforms.uShallow.value.copy(P.watS); waterMat.uniforms.uDeep.value.copy(P.watD);
  waterMat.uniforms.uIce.value = damp(waterMat.uniforms.uIce.value, W.cfg.frozen ? 1 : 0, 0.8, dt);
  waterMat.uniforms.uRain.value = ENV.rain;
  if (cloudMesh) { const cm = cloudMesh.material; cm.color.copy(_c2.setRGB(1, 1, 1)).lerp(_c3.setRGB(0.45, 0.5, 0.58), ENV.cloud * 0.8); cm.emissive.copy(_c2.setRGB(0.5, 0.53, 0.6)).multiplyScalar((0.2 + 0.8 * ENV.day) * (1 - ENV.cloud * 0.45)); }
}
