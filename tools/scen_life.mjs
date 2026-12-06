// Проверка жизни: животные, события, погода, пасхалки, физика.
// Запуск: node tools/cdp.mjs tools/scen_life.mjs
import path from 'node:path';
import { pathToFileURL } from 'node:url';

export default async ({ goto, eval: ev, shot, sleep, press }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 7000));
  console.log('START', await ev('__dbg.start(true); "ok"'));
  await sleep(2500);
  const info = await ev('__dbg.call("faunaInfo")');
  console.log('FAUNA', info.n, JSON.stringify(info.by));
  console.log('WORLD', JSON.stringify(await ev('JSON.stringify({props: __dbg.W.props.length, spots: __dbg.W.spots.length, eggs: __dbg.W.spots.filter(s=>s.kind==="egg").length})')));

  // 1. площадь: куры, коты, собаки, пропсы
  await ev('__dbg.PL.x = 0; __dbg.PL.z = 30; __dbg.CAM.yaw = 0; __dbg.CAM.pitch = -0.18; "ok"');
  await sleep(3000);
  await shot('shots/life_1_town.png');

  // 2. лес: лисы, кабаны, лоси
  await ev('__dbg.PL.x = -196; __dbg.PL.z = -168; __dbg.CAM.yaw = 1.9; __dbg.CAM.pitch = -0.1; "ok"');
  await sleep(3000);
  await shot('shots/life_2_forest.png');

  // 3. ферма: коровы, овцы, свиньи, заборы
  await ev('__dbg.PL.x = -196; __dbg.PL.z = 176; __dbg.CAM.yaw = 0.9; __dbg.CAM.pitch = -0.12; "ok"');
  await sleep(3000);
  await shot('shots/life_3_farm.png');

  // 4. событие: ярмарка на площади
  await ev('__dbg.call("evForce", "fair"); "ok"');
  await sleep(1200);
  await ev('__dbg.PL.x = 0; __dbg.PL.z = 32; __dbg.CAM.yaw = 0; __dbg.CAM.pitch = -0.2; "ok"');
  await sleep(2500);
  await shot('shots/life_4_event.png');
  console.log('EVENT', JSON.stringify(await ev('__dbg.call("evInfo")')));

  // 5. дождь -> лужи -> радуга
  await ev('__dbg.call("evWeather", "rain", 9); "ok"');
  await sleep(5000);
  await shot('shots/life_5_rain.png');
  console.log('WX', JSON.stringify(await ev('JSON.stringify({kind: __dbg.G.weather.kind, rain: +__dbg.ENV.rain.toFixed(2)})')));
  await sleep(7000);
  await shot('shots/life_6_rainbow.png');
  console.log('WX2', JSON.stringify(await ev('JSON.stringify(__dbg.call("evInfo"))')));

  // 6. туман
  await ev('__dbg.call("evWeather", "fog", 30); "ok"');
  await sleep(5000);
  await shot('shots/life_7_fog.png');
  console.log('FOG', JSON.stringify(await ev('JSON.stringify({kind: __dbg.G.weather.kind, fog: +__dbg.ENV.fog.toFixed(2)})')));

  // 7. пасхалка: подойти, нажать E, ответить
  const egg = await ev('(function(){var s=__dbg.W.spots.filter(function(x){return x.kind==="egg";})[0]; if(!s) return "none"; __dbg.PL.x=s.x+1.2; __dbg.PL.z=s.z+1.2; return JSON.stringify({id:s.id, kind:s.eggKind});})()');
  console.log('EGG', egg);
  await sleep(1600);
  console.log('PROMPT', await ev('__dbg.target && __dbg.target.label'));
  await press('KeyE');
  await sleep(900);
  await shot('shots/life_8_egg.png');
  console.log('DLG', await ev('document.getElementById("dialog").classList.contains("hidden") ? "no" : "yes"'));
  console.log('MONEY_BEFORE', await ev('String(__dbg.G.cash)'));
  await press('Digit2');
  await sleep(1200);
  console.log('MONEY_AFTER', await ev('String(__dbg.G.cash)'), 'FLAGS', await ev('JSON.stringify(Object.keys(__dbg.G.flags))'));

  // 8. удар по животным и прпам
  const near = await ev('(function(){var l=__dbg.call("faunaInfo").list; var best=null,bd=1e9; for(var i=0;i<l.length;i++){var d=Math.hypot(l[i][1]-__dbg.PL.x, l[i][2]-__dbg.PL.z); if(d<bd){bd=d;best=l[i];}} return JSON.stringify({a:best,d:Math.round(bd*10)/10});})()');
  console.log('NEAREST', near);
  await ev('(function(){var l=__dbg.call("faunaInfo").list; var best=null,bd=1e9; for(var i=0;i<l.length;i++){var d=Math.hypot(l[i][1]-__dbg.PL.x, l[i][2]-__dbg.PL.z); if(d<bd){bd=d;best=l[i];}} if(best){__dbg.PL.x=best[1]+1.2; __dbg.PL.z=best[2];} return "ok";})()');
  await sleep(1200);
  console.log('KICK', await ev('String(__dbg.call("kickBase", __dbg.PL.x, __dbg.PL.z, 1, 0, 7))'));
  await sleep(900);
  await shot('shots/life_9_kick.png');

  // 9. зимний остров: олени и совы
  await ev('__dbg.travel("ples"); "ok"');
  await sleep(4000);
  console.log('WINTER', JSON.stringify(await ev('JSON.stringify(__dbg.call("faunaInfo").by)')));
  await shot('shots/life_10_winter.png');

  console.log('FINAL', JSON.stringify(await ev('JSON.stringify({fauna: __dbg.call("faunaInfo").n, frames: __dbg.frames, props: __dbg.W.props.length, island: __dbg.G.island})')));
};
