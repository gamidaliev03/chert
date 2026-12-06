// Обзорная съёмка полной игры: меню, старт, город, разговор, телефон, дождь, ночь, панорамы.
// Запуск: tools/g.sh tools/scen_tour.mjs
import fs from 'node:fs';
export default async ({ goto, eval: ev, shot, sleep, press }) => {
  const dir = 'shots/tour';
  fs.mkdirSync(dir, { recursive: true });
  const url = process.env.URL || 'file://' + process.cwd() + '/chert.html';
  await goto(url);
  let ok = false;
  for (let i = 0; i < 90 && !ok; i++) { await sleep(1000); ok = await ev('typeof __dbg !== "undefined" && !!__dbg.W && __dbg.frames > 5'); }
  if (!ok) { console.log('FAIL: игра не загрузилась'); return; }
  await sleep(2500);
  await shot(dir + '/01_menu.png');

  await ev('__dbg.start(true); __dbg.G.weather.kind = "clear"; __dbg.G.weather.t = 9999; "ok"');
  await sleep(3500);
  await shot(dir + '/02_start.png');

  // свободная камера для панорам (только на время съёмки)
  await ev('(function(){ const cam = __dbg.camera, P = cam.position, set0 = P.set.bind(P), look0 = cam.lookAt.bind(cam); window.__ov = null; P.set = function(x, y, z){ const o = window.__ov; if (o) { P.x = o[0]; P.y = o[1]; P.z = o[2]; return P; } return set0(x, y, z); }; cam.lookAt = function(a, b, c){ const o = window.__ov; if (o) { if (o.length > 3) look0(o[3], o[4], o[5]); return; } return look0(a, b, c); }; return "ok"; })()');
  const view = async (name, arr, wait) => { await ev('window.__ov = ' + JSON.stringify(arr) + '; "ok"'); await sleep(wait || 1800); await shot(dir + '/' + name + '.png'); };
  const closeDlg = () => ev('__dbg.UI.dlg = null; document.getElementById("dialog").classList.add("hidden"); "ok"');

  // --- город: улица и толпа ---
  await ev('(function(){ const t = __dbg.W.cfg.town; __dbg.fn.plPlace(t.x + 1, t.z + 30, Math.PI); __dbg.CAM.pitch = -0.16; __dbg.CAM.dist = 10; return "ok"; })()');
  await sleep(3200);
  const f0 = await ev('__dbg.frames'); await sleep(4000); const f1 = await ev('__dbg.frames');
  console.log('FPS city ~ ' + ((f1 - f0) / 4).toFixed(1));
  await shot(dir + '/03_city.png');

  // --- разговор с жителем ---
  const talk = await ev('(function(){ const ns = __dbg.call("npcs") || []; let b = null, bd = 1e9; for (const n of ns) { const d = Math.hypot(n.x - __dbg.PL.x, n.z - __dbg.PL.z); if (d < bd && n.role !== "mother") { bd = d; b = n; } } if (!b) return "нет никого"; __dbg.call("talkTo", b); return b.name + " (" + b.role + ") d=" + bd.toFixed(1); })()');
  console.log('TALK', talk);
  await sleep(1000);
  await shot(dir + '/04_talk.png');
  await closeDlg();
  await sleep(300);

  // --- телефон ---
  await press('Tab');
  await sleep(1000);
  await shot(dir + '/05_phone.png');
  await press('Tab');
  await sleep(400);

  // --- дождь: зонты у половины ---
  await ev('__dbg.G.weather.kind = "rain"; __dbg.G.weather.t = 9999; "ok"');
  await sleep(4500);
  console.log('RAIN', await ev('JSON.stringify({rain: +__dbg.ENV.rain.toFixed(2), umb: (__dbg.W.people || []).filter(p => p.umb).length, all: (__dbg.W.people || []).length})'));
  await shot(dir + '/06_rain.png');
  await ev('__dbg.G.weather.kind = "clear"; __dbg.G.weather.t = 9999; "ok"');
  await sleep(2000);

  // --- ночь: фонари ---
  await ev('__dbg.G.time = Math.floor(__dbg.G.time) + 0.96; "ok"');
  await sleep(6500);
  console.log('NIGHT', await ev('JSON.stringify({night: +__dbg.ENV.night.toFixed(2), lamps: __dbg.W.lamps.length, lit: __dbg.W.lamps.filter(l => l.st === 1).length})'));
  await shot(dir + '/07_night.png');
  await ev('__dbg.G.time = Math.floor(__dbg.G.time) + 0.5; "ok"');
  await sleep(3000);

  // --- панорамы ---
  const town = JSON.parse(await ev('JSON.stringify([__dbg.W.cfg.town.x, __dbg.W.cfg.town.z])'));
  await view('08_city_air.png', [town[0] + 20, 150, town[1] + 300, town[0], 4, town[1]], 2200);
  const vil = JSON.parse(await ev('(function(){ const s = __dbg.W.settlements.filter(q => q.kind === "village")[0] || __dbg.W.settlements[1]; return JSON.stringify([s.x, s.z, s.name]); })()'));
  console.log('VILLAGE', vil[2]);
  await view('09_village.png', [vil[0] + 30, 40, vil[1] + 34, vil[0], 2, vil[1]], 2200);
  const peak = JSON.parse(await ev('(function(){ const f = __dbg.fn.heightAt, H = __dbg.W.HALF; let best = [0, -1e9, 0]; for (let x = -H + 40; x < H - 40; x += 24) for (let z = -H + 40; z < H - 40; z += 24) { const h = f(x, z); if (h > best[1]) best = [x, h, z]; } return JSON.stringify(best); })()'));
  console.log('PEAK', JSON.stringify(peak));
  await view('10_mountains.png', [peak[0] + 150, peak[1] * 0.75 + 30, peak[2] + 190, peak[0], peak[1] * 0.6, peak[2]], 2500);
  const forest = JSON.parse(await ev('(function(){ const T = __dbg.W.trees || []; if (!T.length) return "[0,0,0]"; let best = T[0], bn = -1; const step = Math.max(1, Math.floor(T.length / 500)); for (let i = 0; i < T.length; i += step) { const a = T[i]; let n = 0; for (let j = 0; j < T.length; j += step) { const b = T[j]; if (Math.abs(a.x - b.x) < 50 && Math.abs(a.z - b.z) < 50) n++; } if (n > bn) { bn = n; best = a; } } return JSON.stringify([best.x, best.z, bn]); })()'));
  const fy = await ev('__dbg.fn.heightAt(' + forest[0] + ',' + forest[1] + ')');
  await view('11_forest.png', [forest[0] + 30, fy + 22, forest[1] + 36, forest[0], fy + 4, forest[1]], 2200);
  await ev('window.__ov = null; "ok"');

  // --- убежище ---
  const hide = await ev('(function(){ const hs = __dbg.W.hideouts || []; if (!hs.length) return "нет убежищ"; const h = hs[0]; __dbg.fn.plPlace(h.x + 7, h.z + 7, 2.4); __dbg.CAM.pitch = -0.2; __dbg.CAM.dist = 9; return h.id; })()');
  console.log('HIDE', hide);
  await sleep(2200);
  await shot(dir + '/12_hideout.png');

  // --- берег вечером ---
  const beach = JSON.parse(await ev('(function(){ const f = __dbg.fn.heightAt, H = __dbg.W.HALF; let best = null, bn = -1; for (let x = -H + 60; x < H - 60; x += 40) for (let z = -H + 60; z < H - 60; z += 40) { const h = f(x, z); if (h < 0.4 || h > 1.8) continue; let n = 0, wx = 0, wz = 0; for (let k = 0; k < 8; k++) { const a = k * Math.PI / 4, dx = Math.cos(a), dz = Math.sin(a); if (f(x + dx * 45, z + dz * 45) < 0 && f(x + dx * 90, z + dz * 90) < 0) { n++; wx += dx; wz += dz; } } if (n > bn) { bn = n; best = [x, z, wx, wz]; } } return JSON.stringify(best); })()'));
  console.log('BEACH', JSON.stringify(beach));
  if (beach) {
    await ev('__dbg.G.time = Math.floor(__dbg.G.time) + 0.79; "ok"');
    await ev('(function(){ const b = ' + JSON.stringify(beach) + '; const l = Math.hypot(b[2], b[3]) || 1; __dbg.fn.plPlace(b[0], b[1], Math.atan2(b[2] / l, b[3] / l)); __dbg.CAM.pitch = -0.1; __dbg.CAM.dist = 8; return "ok"; })()');
    await sleep(5000);
    await shot(dir + '/13_beach.png');
  }
  console.log('DONE');
};
