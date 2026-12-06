// Проверка картинки: ясный день, город, ночь с фонарями, разбитый фонарь.
import path from 'node:path';
import { pathToFileURL } from 'node:url';
export default async ({ goto, eval: ev, shot, sleep }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 7000));
  await ev('__dbg.start(true); __dbg.G.weather.kind = "clear"; __dbg.G.weather.t = 9999; "ok"');
  await sleep(3000);
  await shot('shots/look_1_day.png');
  await ev('(function(){ const d = __dbg; d.fn.plPlace(6, 36, Math.PI); d.CAM.yaw = 0; d.CAM.pitch = -0.2; return "ok"; })()');
  await sleep(2500);
  await shot('shots/look_2_town.png');
  await ev('__dbg.G.time = Math.floor(__dbg.G.time) + 0.96; __dbg.G.weather.kind = "clear"; "ok"');
  await sleep(6000);
  await shot('shots/look_3_night.png');
  console.log('LAMPS', await ev('JSON.stringify({lamps: __dbg.W.lamps.length, zones: __dbg.W.zones.length, lit: __dbg.W.lamps.filter(l => l.st === 1).length, night: +__dbg.ENV.night.toFixed(2), day: +__dbg.ENV.day.toFixed(2), calls: __dbg.renderer.info.render.calls, tris: __dbg.renderer.info.render.triangles, scale: __dbg.POST.scale})'));
  console.log('BREAK', await ev('(function(){ const L = __dbg.W.lamps; if (!L.length) return "no lamps"; let b = L[0], bd = 1e9; for (const l of L) { const d = Math.hypot(l.x - __dbg.PL.x, l.z - __dbg.PL.z); if (d < bd) { bd = d; b = l; } } __dbg.call("hitLamp", b, 9); return "broken at " + bd.toFixed(1); })()'));
  await sleep(900);
  await shot('shots/look_4_lamp.png');
};
