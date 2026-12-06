// Проверка полной игры: меню, старт, ходьба, телефон.
// Запуск: node tools/cdp.mjs tools/scen_game.mjs   (URL=... чтобы проверить другой файл)
import path from 'node:path';
import { pathToFileURL } from 'node:url';
export default async ({ goto, eval: ev, shot, sleep, key, press }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 7000));
  await shot('shots/game_1_menu.png');
  console.log('START', await ev('__dbg.start(true); "ok"'));
  await sleep(2500);
  await shot('shots/game_2_start.png');
  await key('KeyW', 'keyDown', 'w'); await sleep(3000); await key('KeyW', 'keyUp', 'w');
  await sleep(400);
  await shot('shots/game_3_walk.png');
  console.log('INFO', await ev('JSON.stringify({frames: __dbg.frames, state: __dbg.G.state, x: +__dbg.PL.x.toFixed(1), z: +__dbg.PL.z.toFixed(1), y: +__dbg.PL.y.toFixed(2), time: +__dbg.G.time.toFixed(4), post: __dbg.POST.on, npcs: __dbg.W.npcs.length, boxes: __dbg.W.boxes.length, spots: __dbg.W.spots.length, target: __dbg.target && __dbg.target.label})'));
  await press('Tab'); await sleep(900);
  await shot('shots/game_4_phone.png');
};