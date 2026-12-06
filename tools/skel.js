// ===== Предпросмотр: свободный полёт по острову, физика и эффекты (без игровой логики) =====
function toast() {}
setGfx(true);
initGrass(); initClouds();
const t0 = performance.now();
buildWorld('brod');
const buildMs = performance.now() - t0;
const cam = { x: -40, y: 60, z: 230, yaw: 0, pitch: -0.3, speed: 22 };
window.__dbg = { cam, frames: 0, force: false, buildMs, get W() { return W; }, renderer, G, camera, scene, ENV, U, THREE, PHYS, POST, FX, setGfx, fn: { fbm, heightAt, siteFree, pathMask, near, mulberry32, spawnProp, fxSplash, fxSparks, fxPuff } };
window.addEventListener('resize', resizeAll);
const keys = {};
let hint = null;
function showHint() {
  if (hint) return;
  hint = document.createElement('div');
  hint.style.cssText = 'position:fixed;left:50%;bottom:14px;transform:translateX(-50%);z-index:6;background:rgba(24,30,48,.88);color:#fff;border-radius:14px;padding:9px 16px;font:700 13px/1.5 "Trebuchet MS",sans-serif;text-align:center;max-width:94vw;pointer-events:none';
  hint.textContent = 'WASD — летать · Shift — быстро · Пробел / C — вверх / вниз · 1 — взрыв · 2 — бросить мяч · 3 — бросить бочку · 4 — погода · 5 — время суток · 6 — сезон · G — графика · Esc — курсор';
  document.body.appendChild(hint);
}
function aim(dist) { return [cam.x - Math.sin(cam.yaw) * dist, cam.z - Math.cos(cam.yaw) * dist]; }
function toy(code) {
  const sy = Math.sin(cam.yaw), cy = Math.cos(cam.yaw), cp = Math.cos(cam.pitch), sp = Math.sin(cam.pitch);
  if (code === 'Digit1') { const a = aim(13), y = groundAt(a[0], a[1]) + 1; PHYS.blast(a[0], y, a[1], 14, 13); fxSparks(a[0], y, a[1], 24); fxPuff(a[0], y, a[1], 10, C_DUST, C_DUST2, 1.6, 1.6, 1.5); Snd.bang(); }
  else if (code === 'Digit2' || code === 'Digit3') { const a = aim(2), v = 19; const p = spawnProp(code === 'Digit2' ? 'ball' : 'barrel', a[0], a[1], { y: cam.y - 0.4, vx: -sy * cp * v, vy: sp * v + 4, vz: -cy * cp * v }); p.w.set(rand(-6, 6), rand(-6, 6), rand(-6, 6)); Snd.whoosh(); }
  else if (code === 'Digit4') { const k = ['clear', 'rain', 'storm', 'snow', 'fog', 'cloudy'], i = k.indexOf(G.weather.kind); G.weather.kind = k[(i + 1) % k.length]; G.weather.t = 1e9; }
  else if (code === 'Digit5') G.time += 0.125;
  else if (code === 'Digit6') G.time += 3;
  else if (code === 'KeyG') setGfx(!POST.on);
}
window.addEventListener('keydown', e => { keys[e.code] = true; if (!e.repeat) toy(e.code); if (e.code === 'Space' || e.code === 'Tab') e.preventDefault(); });
window.addEventListener('keyup', e => { keys[e.code] = false; });
window.addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
window.addEventListener('wheel', e => { cam.speed = clamp(cam.speed * (e.deltaY < 0 ? 1.2 : 0.83), 4, 120); }, { passive: true });
canvas.addEventListener('click', () => { if (canvas.requestPointerLock) { const r = canvas.requestPointerLock(); if (r && r.catch) r.catch(() => {}); } });
document.addEventListener('mousemove', e => { if (document.pointerLockElement === canvas || e.buttons) { cam.yaw -= e.movementX * 0.0025; cam.pitch = clamp(cam.pitch - e.movementY * 0.0025, -1.5, 1.5); } });
function start() { document.getElementById('menu').classList.add('hidden'); showHint(); try { Snd.init(); Snd.click(); } catch (e) {} if (canvas.requestPointerLock) { const r = canvas.requestPointerLock(); if (r && r.catch) r.catch(() => {}); } }
document.getElementById('btn-start').addEventListener('click', start);
window.__dbg.start = start;
let last = performance.now();
function frame(now) {
  const dt = clamp((now - last) / 1000, 0, 0.05); last = now;   // метка первого кадра может оказаться раньше запуска скрипта
  U.time.value += dt;
  { const sp = cam.speed * (keys.ShiftLeft || keys.ShiftRight ? 3 : 1) * dt, f = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0), s = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0), sy = Math.sin(cam.yaw), cy = Math.cos(cam.yaw);
    cam.x += (-sy * f + cy * s) * sp; cam.z += (-cy * f - sy * s) * sp; cam.y += ((keys.Space ? 1 : 0) - (keys.KeyC || keys.ControlLeft ? 1 : 0)) * sp;
    cam.y = Math.max(cam.y, groundAt(cam.x, cam.z) + 1.3); }
  U.player.value.set(cam.x, groundAt(cam.x, cam.z), cam.z);
  updateEnv(dt); updateClouds(dt); updateGrass(cam.x, cam.z, __dbg.force); __dbg.force = false; updateFlora(dt); recolorStep(W);
  updatePhysics(dt); updateFx(dt, cam.x, cam.y, cam.z);
  sky.position.copy(camera.position);
  camera.position.set(cam.x, cam.y, cam.z); camera.rotation.set(cam.pitch, cam.yaw, 0, 'YXZ');
  renderFrame();
  __dbg.frames++; if (__dbg.frames === 1) __dbg.firstMs = Math.round(performance.now() - t0);
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
