// ===== Ввод =====
const INPUT = { keys: {}, hits: [], lock: false, mdx: 0, mdy: 0, wheel: 0, drag: false };
window.addEventListener('keydown', e => {
  INPUT.keys[e.code] = true;
  if (!e.repeat) INPUT.hits.push(e.code);
  if (e.code === 'Space' || e.code === 'Tab' || e.code.indexOf('Arrow') === 0) e.preventDefault();
});
window.addEventListener('keyup', e => { INPUT.keys[e.code] = false; });
window.addEventListener('blur', () => { for (const k in INPUT.keys) INPUT.keys[k] = false; });
window.addEventListener('wheel', e => { INPUT.wheel += e.deltaY; }, { passive: true });
document.addEventListener('mousemove', e => { if (INPUT.lock || INPUT.drag) { INPUT.mdx += e.movementX || 0; INPUT.mdy += e.movementY || 0; } });
canvas.addEventListener('mousedown', e => { if (e.button === 0) { if (INPUT.lock) INPUT.hits.push('MouseL'); else { INPUT.drag = true; grabMouse(); } } else if (e.button === 2) INPUT.hits.push('MouseR'); });
window.addEventListener('mouseup', () => { INPUT.drag = false; });
canvas.addEventListener('contextmenu', e => e.preventDefault());
document.addEventListener('pointerlockchange', () => { INPUT.lock = document.pointerLockElement === canvas; });
function grabMouse() { if (!INPUT.lock && canvas.requestPointerLock) { try { const r = canvas.requestPointerLock(); if (r && r.catch) r.catch(() => {}); } catch (e) {} } }
function freeMouse() { if (INPUT.lock && document.exitPointerLock) document.exitPointerLock(); }

// ===== Гуманоиды =====
const HUM_STYLE = {
  chert: { skin: '#e9bd94', top: '#9c4a3a', pants: '#4a5f7a', shoe: '#e6e6e6', acc: 'hood', hair: '#2f2620' },
  babka: { skin: '#f0c8a0', top: '#8fa37a', pants: '#6d6875', acc: 'scarf', sc: 0.92 },
  hipster: { skin: '#f0c8a0', top: '#3f8f86', pants: '#3a506b', acc: 'beanie' },
  rybak: { skin: '#dcae7a', top: '#4f7ea3', pants: '#5c677d', acc: 'cap', shoe: '#2d6a4f' },
  gopnik: { skin: '#f0c8a0', top: '#26262a', pants: '#26262a', acc: 'flatcap', shoe: '#e6e6e6' },
  biz: { skin: '#f0c8a0', top: '#2c3e5a', pants: '#2c3e5a', acc: 'tie' },
  mayor: { skin: '#f0c8a0', top: '#4a2a6a', pants: '#2f2440', acc: 'tophat', sc: 1.05 },
  mfo: { skin: '#dcae7a', top: '#c9557e', pants: '#2a2233', acc: 'moustache', fat: 1.3 },
  florist: { skin: '#f0c8a0', top: '#e59aa8', pants: '#6d6875', acc: 'bun' },
  clerk: { skin: '#f0c8a0', top: '#6fb3d9', pants: '#2c3e5a', acc: 'hair' },
  vendor: { skin: '#dcae7a', top: '#2b2b30', pants: '#33364a', acc: 'shades' },
  banker: { skin: '#f0c8a0', top: '#2f5d48', pants: '#1f2f28', acc: 'glasses' },
  master: { skin: '#dcae7a', top: '#e3c069', pants: '#6d6875', acc: 'moustache' },
  captain: { skin: '#dcae7a', top: '#3d6f9e', pants: '#27324f', acc: 'captain' },
  fishman: { skin: '#dcae7a', top: '#8fc7d6', pants: '#495057', acc: 'cap' },
  shuler: { skin: '#f0c8a0', top: '#6a5a8a', pants: '#3a3f55', acc: 'flatcap' },
  witch: { skin: '#c9ada7', top: '#3a3540', pants: '#26262a', acc: 'witch' },
  collector: { skin: '#f0c8a0', top: '#3a3f55', pants: '#26262a', acc: 'bandana' },
  bouncer: { skin: '#dcae7a', top: '#3d434b', pants: '#2a2e35', acc: 'shades', sc: 1.22, fat: 1.25 },
  elite: { skin: '#f0c8a0', top: '#1f2a44', pants: '#1f2a44', acc: 'helmet', sc: 1.08 },
  police: { skin: '#f0c8a0', top: '#2c4a8a', pants: '#233a6b', acc: 'police' },
  kent: { skin: '#f0c8a0', top: '#d98a3a', pants: '#3d405b', acc: 'hair' },
  lawyer: { skin: '#f0c8a0', top: '#33363f', pants: '#33363f', acc: 'tie', hair: '#5a4a3a' },
  barman: { skin: '#f0c8a0', top: '#ece7df', pants: '#2b2b30', acc: 'moustache' },
  medic: { skin: '#f0c8a0', top: '#e9eef2', pants: '#3f6f8f', acc: 'cap' },
  taxist: { skin: '#f0c8a0', top: '#c9a23a', pants: '#3a3f55', acc: 'flatcap' },
  driver: { skin: '#f0c8a0', top: '#4f6f8f', pants: '#33364a', acc: 'cap' },
  girl: { skin: '#f3cfb0', top: '#c98aa0', pants: '#4a5a7a', acc: 'long', sc: 0.95 },
  kid: { skin: '#f3cfb0', top: '#e3b04b', pants: '#4f6f8f', acc: 'hair', sc: 0.68, hair: '#7a5a3a' },
  starik: { skin: '#e3bfa0', top: '#7a6a5a', pants: '#4a4a52', acc: 'flatcap', sc: 0.94 },
  mom: { skin: '#f0c8a0', top: '#9a6a8a', pants: '#4a4a5a', acc: 'bun', hair: '#8a8a8a' },
};
function makeHumanoid(type, o) {
  const st = Object.assign({}, HUM_STYLE[type] || HUM_STYLE.clerk, o || {});
  const g = new THREE.Group(), b = new THREE.Group(); g.add(b);
  const skin = M(st.skin), top = M(st.top), pants = M(st.pants), shoe = M(st.shoe || '#3a2a1a'), dark = M('#1b1b1b'), fat = st.fat || 1;
  part(GEO.cap, top, 0.56 * fat, 0.40, 0.34 * fat, 0, 1.08, 0, b, true);
  part(GEO.cap, pants, 0.50 * fat, 0.17, 0.32 * fat, 0, 0.74, 0, b, true);
  part(GEO.cyl, skin, 0.075, 0.14, 0.075, 0, 1.46, 0, b);
  const head = new THREE.Group(); head.position.set(0, 1.6, 0); b.add(head);
  part(GEO.sphere, skin, 0.2, 0.21, 0.2, 0, 0, 0, head, true);
  const pupL = part(GEO.sphere, dark, 0.03, 0.034, 0.02, -0.075, 0.03, 0.185, head), pupR = part(GEO.sphere, dark, 0.03, 0.034, 0.02, 0.075, 0.03, 0.185, head);
  const limb = (x, y, w, h, mat, foot) => { const grp = new THREE.Group(); grp.position.set(x, y, 0); b.add(grp); part(GEO.cap, mat, w, h / 2, w, 0, -h / 2, 0, grp, true); if (foot) part(GEO.cap, shoe, w + 0.03, 0.14, 0.11, 0, -h + 0.06, 0.05, grp, true).rotation.x = Math.PI / 2; else part(GEO.sphere, skin, 0.085, 0.085, 0.085, 0, -h - 0.02, 0, grp, true); return grp; };
  const armL = limb(-0.35 * fat, 1.36, 0.14, 0.56, top, false), armR = limb(0.35 * fat, 1.36, 0.14, 0.56, top, false);
  const legL = limb(-0.13, 0.76, 0.19, 0.72, pants, true), legR = limb(0.13, 0.76, 0.19, 0.72, pants, true);
  const H = (geo, mat, sx, sy, sz, x, y, z) => part(geo, mat, sx, sy, sz, x, y, z, head, true);
  const a = st.acc;
  if (a === 'hood') { H(GEO.sphere, top, 0.225, 0.215, 0.215, 0, 0.02, -0.045); H(GEO.sphere, M(st.hair || '#2f2620'), 0.19, 0.11, 0.19, 0, 0.13, 0.03); part(GEO.cap, top, 0.3, 0.1, 0.2, 0, 0.84, 0.1, b); }
  else if (a === 'long') { H(GEO.sphere, M(st.hair || '#5a3a2a'), 0.215, 0.2, 0.215, 0, 0.05, -0.03); H(GEO.cap, M(st.hair || '#5a3a2a'), 0.34, 0.22, 0.2, 0, -0.22, -0.08); }
  else if (a === 'scarf') { H(GEO.sphere, M('#e63946'), 0.215, 0.19, 0.215, 0, 0.06, -0.02); H(GEO.sphere, M('#e63946'), 0.09, 0.09, 0.09, 0, -0.14, -0.1); }
  else if (a === 'beanie') H(GEO.sphere, M('#e76f51'), 0.205, 0.15, 0.205, 0, 0.11, 0);
  else if (a === 'cap' || a === 'captain') { H(GEO.sphere, M(a === 'cap' ? '#1d3557' : '#ffffff'), 0.205, 0.12, 0.205, 0, 0.12, 0); H(GEO.box, M(a === 'cap' ? '#1d3557' : '#1b1b1b'), 0.26, 0.03, 0.16, 0, 0.1, 0.2); if (a === 'captain') H(GEO.cyl, M('#ffd166'), 0.207, 0.035, 0.207, 0, 0.09, 0); }
  else if (a === 'flatcap') { H(GEO.sphere, M('#2b2d42'), 0.21, 0.09, 0.22, 0, 0.13, 0.01); H(GEO.box, M('#2b2d42'), 0.24, 0.025, 0.13, 0, 0.1, 0.2); }
  else if (a === 'tie') { part(GEO.box, M('#e63946'), 0.07, 0.3, 0.02, 0, 1.12, 0.15, b); H(GEO.sphere, M('#3a2a1a'), 0.205, 0.17, 0.205, 0, 0.07, -0.02); }
  else if (a === 'tophat') { H(GEO.cyl, M('#1b1b1b'), 0.16, 0.26, 0.16, 0, 0.3, 0); H(GEO.cyl, M('#1b1b1b'), 0.27, 0.03, 0.27, 0, 0.17, 0); H(GEO.cyl, M('#ffd166'), 0.165, 0.05, 0.165, 0, 0.21, 0); }
  else if (a === 'moustache') { for (const s of [-1, 1]) H(GEO.box, dark, 0.11, 0.035, 0.03, s * 0.06, -0.06, 0.195); part(GEO.cyl, M('#ffd166'), 0.17, 0.03, 0.17, 0, 0.86, 0.1, b).rotation.x = Math.PI / 2; }
  else if (a === 'bun') { H(GEO.sphere, M('#7f5539'), 0.205, 0.18, 0.205, 0, 0.06, -0.02); H(GEO.sphere, M('#7f5539'), 0.09, 0.09, 0.09, 0, 0.22, -0.1); }
  else if (a === 'hair') H(GEO.sphere, M(st.hair || '#3a2a1a'), 0.205, 0.17, 0.205, 0, 0.07, -0.02);
  else if (a === 'shades') H(GEO.box, dark, 0.3, 0.07, 0.05, 0, 0.035, 0.175);
  else if (a === 'glasses') { for (const s of [-1, 1]) H(GEO.box, M('#adb5bd'), 0.09, 0.07, 0.02, s * 0.075, 0.03, 0.195); }
  else if (a === 'witch') { H(GEO.cone, M('#5a189a'), 0.2, 0.46, 0.2, 0, 0.4, 0); H(GEO.cyl, M('#5a189a'), 0.36, 0.025, 0.36, 0, 0.17, 0); pupL.material = pupR.material = M('#80ed99'); }
  else if (a === 'bandana') { H(GEO.sphere, M('#c1121f'), 0.207, 0.12, 0.207, 0, 0.1, 0); part(GEO.cyl, M('#8a5a3c'), 0.04, 0.75, 0.04, 0, -0.7, 0.12, armR).rotation.x = 1.2; }
  else if (a === 'helmet') { H(GEO.sphere, M('#1c2541'), 0.225, 0.2, 0.225, 0, 0.06, 0); H(GEO.box, M('#ffd166'), 0.27, 0.07, 0.05, 0, 0.035, 0.18); }
  else if (a === 'police') { H(GEO.cyl, M('#1e3a8a'), 0.2, 0.1, 0.2, 0, 0.2, 0); H(GEO.cyl, M('#c1121f'), 0.205, 0.035, 0.205, 0, 0.15, 0); H(GEO.box, M('#1b1b1b'), 0.26, 0.025, 0.14, 0, 0.14, 0.19); part(GEO.box, M('#ffd166'), 0.07, 0.08, 0.02, 0.13, 1.2, 0.15, b); }
  b.scale.setScalar(st.sc || 1);
  return { g, b, head, armL, armR, legL, legR, pupL, pupR, ph: Math.random() * 6, spd: 0, t: Math.random() * 10, crouch: false, crouchK: 0, lieK: 0, sit: false, sitK: 0, stunT: 0, slipT: 0, blindT: 0, talk: 0, lookYaw: 0, shifty: 0, kickT: 0, throwT: 0, swim: false, hgt: 1.82 * (st.sc || 1) };
}
function poseHumanoid(h, dt) {
  h.t += dt;
  const st = h.stunT > 0 ? 'stun' : h.slipT > 0 ? 'slip' : h.blindT > 0 ? 'blind' : null;
  h.stunT = Math.max(0, h.stunT - dt); h.slipT = Math.max(0, h.slipT - dt); h.blindT = Math.max(0, h.blindT - dt);
  h.crouchK = damp(h.crouchK, h.crouch ? 1 : 0, 12, dt); h.lieK = damp(h.lieK, h.slipT > 0 ? 1 : 0, 14, dt); h.sitK = damp(h.sitK, h.sit ? 1 : 0, 10, dt);
  const amp = clamp(h.spd / 5, 0, 1.2), sw = Math.sin(h.ph) * 0.8 * amp;
  h.ph += dt * (3 + h.spd * 1.55);
  const cr = h.crouchK, lie = h.lieK, sit = h.sitK;
  let aL = -sw * 0.85, aR = sw * 0.85, lL = sw, lR = -sw, by = Math.abs(Math.sin(h.ph)) * 0.05 * amp, rx = h.spd > 6 ? 0.2 : 0, rz = 0, hz = 0;
  if (h.talk > 0) { h.talk -= dt; aR = -0.9 + Math.sin(h.t * 7) * 0.35; }
  if (cr > 0.01) { by -= 0.42 * cr; rx += 0.55 * cr; lL = lL * (1 - cr) - 1.05 * cr; lR = lR * (1 - cr) - 0.7 * cr; aL += 0.5 * cr; aR += 0.5 * cr; }
  if (sit > 0.01) { by -= 0.35 * sit; lL = lL * (1 - sit) - 1.45 * sit; lR = lR * (1 - sit) - 1.45 * sit; aL = aL * (1 - sit) - 1.25 * sit; aR = aR * (1 - sit) - 1.25 * sit; }
  if (st === 'stun') { rz = Math.sin(h.t * 9) * 0.16; hz = Math.sin(h.t * 7) * 0.35; aL = 0.2 + Math.sin(h.t * 11) * 0.2; aR = 0.2 - Math.sin(h.t * 11) * 0.2; rx = 0.12; }
  else if (st === 'blind') { aL = -2.3; aR = -2.3; rx = 0.25; rz = Math.sin(h.t * 5) * 0.08; }
  if (lie > 0.01) { rx = rx * (1 - lie) - 1.5 * lie; by = by * (1 - lie) + 0.22 * lie; aL = aL * (1 - lie) - 2.6 * lie; aR = aR * (1 - lie) - 2.6 * lie; lL = lL * (1 - lie) + 0.4 * lie; lR = lR * (1 - lie) + 0.2 * lie; }
  if (h.swim) { by -= 0.78; rx = 0.85; aL = -1.6 + Math.sin(h.t * 5) * 0.9; aR = -1.6 - Math.sin(h.t * 5) * 0.9; lL = Math.sin(h.t * 6) * 0.5; lR = -lL; }
  if (h.kickT > 0) { h.kickT -= dt; lR = -1.3 * Math.sin(Math.min(1, h.kickT / 0.25) * Math.PI); }
  if (h.throwT > 0) { h.throwT -= dt; aR = -2.7 * Math.sin(Math.min(1, h.throwT / 0.3) * Math.PI * 0.5); }
  h.b.position.y = by; h.b.rotation.x = damp(h.b.rotation.x, rx, 14, dt); h.b.rotation.z = rz;
  h.armL.rotation.x = damp(h.armL.rotation.x, aL, 20, dt); h.armR.rotation.x = damp(h.armR.rotation.x, aR, 20, dt);
  h.legL.rotation.x = damp(h.legL.rotation.x, lL, 24, dt); h.legR.rotation.x = damp(h.legR.rotation.x, lR, 24, dt);
  h.head.rotation.y = damp(h.head.rotation.y, clamp(h.lookYaw, -1.1, 1.1), 8, dt); h.head.rotation.z = hz;
  // зрачки: смотрят на собеседника или бегают у «гнилого» кента
  let px = 0, py = 0;
  if (h.shifty > 0) { if (h.t > (h.dartT || 0)) { h.dartT = h.t + 0.25 + Math.random() * 0.9; h.dartX = (Math.random() - 0.5) * 0.03; h.dartY = (Math.random() - 0.5) * 0.014; } px = h.dartX || 0; py = h.dartY || 0; }
  else px = clamp(h.lookYaw, -1, 1) * 0.012;
  h.pupL.position.x = -0.075 + px; h.pupR.position.x = 0.075 + px; h.pupL.position.y = h.pupR.position.y = 0.03 + py;
}

// ===== Реплики над головой =====
const BUBBLES = [];
function initBubbles() {
  for (let i = 0; i < 8; i++) {
    const cv = document.createElement('canvas'); cv.width = 384; cv.height = 128;
    const tex = new THREE.CanvasTexture(cv); tex.encoding = THREE.sRGBEncoding;
    const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false, depthTest: false, fog: false }));
    sp.scale.set(3.2, 1.07, 1); sp.visible = false; sp.renderOrder = 20; scene.add(sp);
    BUBBLES.push({ sp, cv, tex, t: 0, who: null, dur: 0 });
  }
}
function say(who, text, dur) {
  let b = BUBBLES.find(x => x.who === who && x.t > 0) || BUBBLES.find(x => x.t <= 0) || BUBBLES[0];
  const g = b.cv.getContext('2d'); g.clearRect(0, 0, 384, 128);
  g.font = '800 30px "Trebuchet MS", Arial, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
  const words = text.split(' '), lines = []; let cur = '';
  for (const w of words) { const t = cur ? cur + ' ' + w : w; if (g.measureText(t).width > 340 && cur) { lines.push(cur); cur = w; } else cur = t; }
  if (cur) lines.push(cur);
  const lh = 34, bh = Math.max(56, lines.length * lh + 22), by = 128 - bh - 14, bw = Math.min(376, Math.max(120, Math.max.apply(null, lines.map(l => g.measureText(l).width)) + 36)), bx = (384 - bw) / 2;
  g.fillStyle = 'rgba(255,255,255,0.96)'; g.strokeStyle = '#1d2433'; g.lineWidth = 5;
  g.beginPath(); g.moveTo(bx + 18, by); g.arcTo(bx + bw, by, bx + bw, by + bh, 18); g.arcTo(bx + bw, by + bh, bx, by + bh, 18); g.lineTo(204, by + bh); g.lineTo(192, by + bh + 13); g.lineTo(180, by + bh); g.arcTo(bx, by + bh, bx, by, 18); g.arcTo(bx, by, bx + bw, by, 18); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#1d2433'; lines.forEach((l, i) => g.fillText(l, 192, by + bh / 2 + (i - (lines.length - 1) / 2) * lh));
  b.tex.needsUpdate = true; b.who = who; b.t = b.dur = dur || 2.6; b.sp.visible = true;
  if (who && who.h) who.h.talk = Math.min(1.6, b.dur);
  if (who && who !== PL && !UI.dlg && who.x !== undefined) Snd.bark(who, text);
}
function updateBubbles(dt) {
  for (const b of BUBBLES) {
    if (b.t <= 0) continue;
    b.t -= dt; if (b.t <= 0 || !b.who || !b.who.h) { b.t = 0; b.sp.visible = false; b.who = null; continue; }
    const p = b.who.h.g.position; b.sp.position.set(p.x, p.y + b.who.h.hgt + 0.55 + Math.min(1, b.t * 4) * 0.1, p.z);
    b.sp.material.opacity = Math.min(1, b.t * 3);
  }
}
initBubbles();

// ===== Игрок =====
const PL = { x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, ry: 0, grounded: true, coy: 0, jumpBuf: 0, crouch: false, swim: false, hidden: false, stam: 100, stamDelay: 0, h: null,
  stun: 0, slip: 0, blind: 0, knockT: 0, stepT: 0, inCar: null, sp: 0, landT: 0, kickCd: 0, throwCd: 0, surf: 'dirt' };
const CAM = { yaw: 0, pitch: -0.3, dist: 6.5, d: 6.5, tx: 0, ty: 0, tz: 0, shake: 0, focus: null };
function boxAt(x, z, m) { for (const b of W.boxes) if (x > b.x0 - m && x < b.x1 + m && z > b.z0 - m && z < b.z1 + m) return b; return null; }
function inHide(x, z) { for (const hd of W.hides) { const dx = x - hd.x, dz = z - hd.z; if (dx * dx + dz * dz < hd.r * hd.r) return hd.kind; } return null; }
function plPlace(x, z, ry) { PL.x = x; PL.z = z; PL.y = groundAt(x, z); PL.vx = PL.vy = PL.vz = 0; PL.grounded = true; PL.swim = false; if (ry !== undefined) { PL.ry = ry; CAM.yaw = ry + Math.PI; } CAM.tx = x; CAM.ty = PL.y + 1.45; CAM.tz = z; }
function plKnock(vx, vy, vz, stun) { PL.vx = vx; PL.vy = vy; PL.vz = vz; PL.grounded = false; PL.knockT = 0.5; PL.stun = Math.max(PL.stun, stun || 0); }
function plSlip(sec) { if (PL.slip <= 0) { Snd.slip(); PL.slip = sec || 2.2; PL.vx *= 1.2; PL.vz *= 1.2; } }
function plBlind(sec) { PL.blind = Math.max(PL.blind, sec); }

function updatePlayer(dt) {
  const h = PL.h, k = INPUT.keys;
  if (PL.stun > 0) PL.stun -= dt; if (PL.slip > 0) PL.slip -= dt; if (PL.blind > 0) PL.blind -= dt; if (PL.knockT > 0) PL.knockT -= dt; if (PL.kickCd > 0) PL.kickCd -= dt; if (PL.throwCd > 0) PL.throwCd -= dt;
  if (PL.inCar) { PL.sp = 0; return; }
  const ctl = G.state === 'play' && PL.stun <= 0 && PL.slip <= 0 && PL.knockT <= 0 && !(typeof UI !== 'undefined' && UI.block);
  let ix = 0, iz = 0;
  if (ctl) { ix = (k.KeyD || k.ArrowRight ? 1 : 0) - (k.KeyA || k.ArrowLeft ? 1 : 0); iz = (k.KeyW || k.ArrowUp ? 1 : 0) - (k.KeyS || k.ArrowDown ? 1 : 0); }
  const il = Math.hypot(ix, iz); if (il > 0) { ix /= il; iz /= il; }
  const sy = Math.sin(CAM.yaw), cy = Math.cos(CAM.yaw), wx = -sy * iz + cy * ix, wz = -cy * iz - sy * ix;
  const g0 = groundAt(PL.x, PL.z), s = surfAt(PL.x, PL.z), wet = g0 < 0.02 && deckAt(PL.x, PL.z) < -1e8, ice = onIce(PL.x, PL.z);
  PL.surf = wet ? 'water' : (ice || (s & (S_SQUARE | S_PATH)) || deckAt(PL.x, PL.z) > -1e8) ? 'stone' : 'dirt';
  const sprint = ctl && (k.ShiftLeft || k.ShiftRight) && il > 0 && PL.stam > 1 && !PL.crouch && !PL.swim && PL.energy <= 0;
  let sp = PL.swim ? 2.9 : PL.crouch ? 2.4 : sprint ? 8.4 : 5.1;
  if (!PL.swim && wet && g0 < -0.25) sp *= 0.72;
  if (PL.energy > 0) PL.energy -= dt;
  if (sprint) { PL.stam = Math.max(0, PL.stam - (15 - G.skills.stamina * 0.8) * dt); PL.stamDelay = 0.7; if (PL.stam <= 0.5) Snd.cough(); }
  else { PL.stamDelay -= dt; if (PL.stamDelay <= 0) PL.stam = Math.min(100, PL.stam + (PL.swim ? 9 : 22) * dt); }
  // разгон и торможение
  const tvx = wx * sp, tvz = wz * sp, dvx = tvx - PL.vx, dvz = tvz - PL.vz, dl = Math.hypot(dvx, dvz), acc = PL.grounded ? (ice ? 9 : 48) : 13, rate = (il > 0 ? acc : PL.grounded ? (ice ? 5 : 40) : 3) * dt;
  if (dl <= rate) { PL.vx = tvx; PL.vz = tvz; } else { PL.vx += dvx / dl * rate; PL.vz += dvz / dl * rate; }
  if (il > 0) PL.ry = dampAngle(PL.ry, Math.atan2(wx, wz), 14, dt);
  // прыжок с буфером и «койот-таймом»
  if (PL.grounded) PL.coy = 0.1; else PL.coy -= dt;
  PL.jumpBuf -= dt;
  if (ctl && PL.jumpBuf > 0 && PL.coy > 0 && !PL.swim) { PL.vy = 8.6; PL.grounded = false; PL.coy = 0; PL.jumpBuf = 0; PL.crouch = false; Snd.jump(); }
  PL.vy -= 26 * dt;
  PL.x += PL.vx * dt; PL.z += PL.vz * dt;
  resolveStatic(PL, 0.4);
  { const o = PHYS.ret; pushProps(PL.x, PL.y, PL.z, 0.42, PL.vx, PL.vz, o); PL.x += o.x; PL.z += o.z; }
  // опора: земля, настил или верх пропа
  const g = groundAt(PL.x, PL.z), pt = propTop(PL.x, PL.z, PL.y), onProp = pt > g ? PHYS.top : null, floor = onProp ? pt : g;
  if (isDeep(PL.x, PL.z) && PL.y < 0.15) {
    if (!PL.swim) { PL.swim = true; fxSplash(PL.x, PL.z, true); Snd.splash(true); }
    PL.y = damp(PL.y, waveAt(PL.x, PL.z, U.time.value) - 1.0, 7, dt); PL.vy = 0; PL.grounded = false; PL.crouch = false;
  } else {
    if (PL.swim) { PL.swim = false; fxSplash(PL.x, PL.z, false); }
    if (PL.y <= floor + 0.001 && PL.vy <= 0) {
      if (!PL.grounded) { if (PL.vy < -7) { fxDust(PL.x, floor, PL.z, 6, 0.8); Snd.land(); PL.landT = 0.25; } if (wet) { fxSplash(PL.x, PL.z, false); Snd.splash(false); } }
      PL.y = floor; PL.vy = 0; PL.grounded = true;
      if (onProp && onProp.def.tramp) { PL.vy = onProp.def.tramp * (1 + (PL.jumpBuf > 0 ? 0.25 : 0)); PL.grounded = false; onProp.sq = 0.42; onProp.vy -= 3; wake(onProp); Snd.boing(); fxDust(PL.x, floor, PL.z, 8, 1.2); }
    } else if (PL.grounded && PL.vy <= 0 && PL.y - floor < 0.4) { PL.y = floor; PL.vy = 0; }
    else PL.grounded = false;
  }
  // укрытие
  PL.hidden = PL.crouch && !PL.swim && !!inHide(PL.x, PL.z) && PL.sp < 3.4;
  PL.sp = Math.hypot(PL.vx, PL.vz);
  // шаги
  if (PL.grounded && PL.sp > 1.2) {
    PL.stepT -= dt * PL.sp;
    if (PL.stepT <= 0) {
      PL.stepT = PL.sp > 6 ? 2.5 : 2.0; Snd.step(PL.surf);
      if (PL.surf === 'water') { fxSplash(PL.x, PL.z, false); ripple(PL.x, PL.z, 0.5); }
      else if (PL.sp > 6 && PL.surf === 'dirt') fxDust(PL.x, PL.y, PL.z, 2, 0.45);
      if (PL.hidden) fxLeaves(PL.x, PL.y + 0.3, PL.z, 1, W.pal.leaf);
    }
  }
  if (PL.swim && PL.sp > 1) { PL.stepT -= dt * 2; if (PL.stepT <= 0) { PL.stepT = 1.2; ripple(PL.x, PL.z, 0.6); Snd.step('water'); } }
  if (PL.landT > 0) PL.landT -= dt;
  // поза
  h.g.position.set(PL.x, PL.y - PL.landT * 0.5, PL.z); h.g.rotation.y = PL.ry;
  h.spd = PL.sp; h.crouch = PL.crouch; h.swim = PL.swim; h.stunT = PL.stun > 0 ? 0.1 : 0; h.slipT = PL.slip > 0 ? 0.1 : 0; h.blindT = PL.blind > 0 ? 0.1 : 0;
  U.player.value.set(PL.x, PL.y, PL.z);
}

function updateCamera(dt) {
  const tg = PL.inCar || PL, hgt = PL.inCar ? 1.7 : PL.crouch ? 1.05 : 1.45;
  CAM.yaw -= INPUT.mdx * 0.0026; CAM.pitch = clamp(CAM.pitch - INPUT.mdy * 0.0026, -1.25, 1.05); INPUT.mdx = INPUT.mdy = 0;
  CAM.dist = clamp(CAM.dist * (1 + INPUT.wheel * 0.0011), 2.6, 15); INPUT.wheel = 0;
  CAM.tx = damp(CAM.tx, tg.x, 18, dt); CAM.ty = damp(CAM.ty, tg.y + hgt, 12, dt); CAM.tz = damp(CAM.tz, tg.z, 18, dt);
  const cp = Math.cos(CAM.pitch), dx = Math.sin(CAM.yaw) * cp, dy = -Math.sin(CAM.pitch), dz = Math.cos(CAM.yaw) * cp;
  let d = CAM.dist;
  for (let i = 1; i <= 10; i++) {
    const t = CAM.dist * i / 10, x = CAM.tx + dx * t, y = CAM.ty + dy * t, z = CAM.tz + dz * t, bx = boxAt(x, z, 0.3);
    if (y < groundAt(x, z) + 0.35 || (bx && y < TOWN_Y + bx.h)) { d = Math.max(0.9, t - CAM.dist / 10); break; }
  }
  CAM.d = d < CAM.d ? damp(CAM.d, d, 30, dt) : damp(CAM.d, d, 5, dt);
  let sx = 0, sy2 = 0; if (CAM.shake > 0) { CAM.shake = Math.max(0, CAM.shake - dt * 2.5); sx = (Math.random() - 0.5) * CAM.shake; sy2 = (Math.random() - 0.5) * CAM.shake; }
  const cy = Math.max(CAM.ty + dy * CAM.d, 0.25);
  camera.position.set(CAM.tx + dx * CAM.d + sx, cy + sy2, CAM.tz + dz * CAM.d);
  camera.lookAt(CAM.tx, CAM.ty, CAM.tz);
}
