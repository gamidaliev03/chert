// Быстрая съёмка первой версии: меню, старт, машина рядом, за рулём.
// Запуск: tools/g.sh tools/scen_first.mjs
import fs from 'node:fs';
export default async ({ goto, eval: ev, shot, sleep }) => {
  const dir = 'shots/first';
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
  await ev('(function(){ const p = __dbg.PL; __dbg.call("spawnCar", "taxi", p.x + 5, p.z + 1, 1.2); __dbg.CAM.yaw = 0.6; __dbg.CAM.pitch = -0.25; __dbg.CAM.dist = 11; return "ok"; })()');
  await sleep(1800);
  await shot(dir + '/03_car.png');
  await ev('__dbg.call("carKey"); "ok"');
  await sleep(1800);
  await shot(dir + '/04_drive.png');
  console.log('STATE', await ev('JSON.stringify({ inCar: !!__dbg.PL.inCar, cars: (__dbg.call("carList") || []).length, inv: __dbg.G.inv, frames: __dbg.frames })'));
};
