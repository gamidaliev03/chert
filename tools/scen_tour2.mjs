// Досъёмка: электричество во дворе, разбитый фонарь, убежище, берег.
// Запуск: tools/g.sh tools/scen_tour2.mjs
import fs from 'node:fs';
export default async ({ goto, eval: ev, shot, sleep }) => {
  const dir = 'shots/tour';
  fs.mkdirSync(dir, { recursive: true });
  const url = process.env.URL || 'file://' + process.cwd() + '/chert.html';
  await goto(url);
  let ok = false;
  for (let i = 0; i < 90 && !ok; i++) { await sleep(1000); ok = await ev('typeof __dbg !== "undefined" && !!__dbg.W && __dbg.frames > 5'); }
  if (!ok) { console.log('FAIL: игра не загрузилась'); return; }
  await ev('__dbg.start(true); __dbg.G.weather.kind = "clear"; __dbg.G.weather.t = 9999; "ok"');
  await sleep(3000);

  // --- ночь: выключить электричество в ближайшей зоне ---
  await ev('(function(){ const t = __dbg.W.cfg.town; __dbg.fn.plPlace(t.x + 1, t.z + 30, Math.PI); __dbg.CAM.pitch = -0.16; __dbg.CAM.dist = 10; __dbg.G.time = Math.floor(__dbg.G.time) + 0.96; return "ok"; })()');
  await sleep(6500);
  const zone = await ev('(function(){ const Z = __dbg.W.zones || []; if (!Z.length) return "нет зон"; let b = Z[0], bn = -1; for (const z of Z) { let n = 0; for (const l of (z.lamps || [])) if (Math.hypot(l.x - __dbg.PL.x, l.z - __dbg.PL.z) < 45) n++; if (n > bn) { bn = n; b = z; } } __dbg.call("setZonePower", b, false); return JSON.stringify({ name: b.name, near: bn, power: b.power, lamps: (b.lamps || []).length }); })()');
  console.log('ZONE', zone);
  await sleep(3000);
  console.log('DARK', await ev('JSON.stringify({lit: __dbg.W.lamps.filter(l => l.st === 1).length, all: __dbg.W.lamps.length, night: +__dbg.ENV.night.toFixed(2)})'));
  await shot(dir + '/14_dark.png');
  await ev('(function(){ const Z = __dbg.W.zones || []; let b = Z[0], bn = -1; for (const z of Z) { let n = 0; for (const l of (z.lamps || [])) if (Math.hypot(l.x - __dbg.PL.x, l.z - __dbg.PL.z) < 45) n++; if (n > bn) { bn = n; b = z; } } if (b) __dbg.call("setZonePower", b, true); return "ok"; })()');
  await sleep(2500);

  // --- разбитый фонарь ---
  const lamp = await ev('(function(){ const L = __dbg.W.lamps; if (!L.length) return "нет фонарей"; let b = L[0], bd = 1e9; for (const l of L) { const d = Math.hypot(l.x - __dbg.PL.x, l.z - __dbg.PL.z); if (d < bd) { bd = d; b = l; } } __dbg.call("hitLamp", b, 9); return "broken at " + bd.toFixed(1); })()');
  console.log('LAMP', lamp);
  await sleep(1200);
  await shot(dir + '/15_lamp_broken.png');
  await ev('__dbg.G.time = Math.floor(__dbg.G.time) + 0.5; "ok"');
  await sleep(3000);

  // --- убежище: камера смотрит на палатку ---
  const hide = await ev('(function(){ const hs = __dbg.W.hideouts || []; if (!hs.length) return "нет убежищ"; const h = hs[0]; __dbg.fn.plPlace(h.x + 7, h.z + 7, -2.356); __dbg.CAM.pitch = -0.22; __dbg.CAM.dist = 9; return h.id + " keys=" + Object.keys(h).join(","); })()');
  console.log('HIDE', hide);
  await sleep(2500);
  await shot(dir + '/12_hideout.png');

  // --- берег днём ---
  const beach = JSON.parse(await ev('(function(){ const f = __dbg.fn.heightAt, H = __dbg.W.HALF; let best = null, bn = -1; for (let x = -H + 60; x < H - 60; x += 40) for (let z = -H + 60; z < H - 60; z += 40) { const h = f(x, z); if (h < 0.4 || h > 1.8) continue; let n = 0, wx = 0, wz = 0; for (let k = 0; k < 8; k++) { const a = k * Math.PI / 4, dx = Math.cos(a), dz = Math.sin(a); if (f(x + dx * 45, z + dz * 45) < 0 && f(x + dx * 90, z + dz * 90) < 0) { n++; wx += dx; wz += dz; } } if (n > bn) { bn = n; best = [x, z, wx, wz]; } } return JSON.stringify(best); })()'));
  console.log('BEACH', JSON.stringify(beach));
  if (beach) {
    await ev('__dbg.G.time = Math.floor(__dbg.G.time) + 0.7; "ok"');
    await ev('(function(){ const b = ' + JSON.stringify(beach) + '; const l = Math.hypot(b[2], b[3]) || 1; __dbg.fn.plPlace(b[0], b[1], Math.atan2(b[2] / l, b[3] / l)); __dbg.CAM.pitch = -0.3; __dbg.CAM.dist = 11; return "ok"; })()');
    await sleep(5000);
    await shot(dir + '/13_beach.png');
  }
  console.log('DONE');
};
