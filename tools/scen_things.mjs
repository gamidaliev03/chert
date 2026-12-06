// Проверка модулей things: предметы, машины, паром, подработки.
// Запуск: node tools/cdp.mjs tools/scen_things.mjs   (URL=... чтобы проверить другой файл)
import path from 'node:path';
import { pathToFileURL } from 'node:url';

export default async ({ goto, eval: ev, shot, sleep, key, press }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 7000));
  await ev('__dbg.start(true)');
  await sleep(2500);

  // безопасный замер: ошибка не роняет сценарий, а попадает в отчёт
  const J = async (expr) => {
    try { return JSON.parse(await ev('JSON.stringify(' + expr + ')')); }
    catch (e) { return { error: String((e && e.message) || e) }; }
  };
  const pressKey = async (code, letter) => {
    await key(code, 'keyDown', letter);
    await sleep(140);
    await key(code, 'keyUp', letter);
    await sleep(260);
  };
  const dist = (a, b, c, d) => Math.round(Math.hypot(a - c, b - d) * 100) / 100;

  // ===== 1. предметы: выдача =====
  const inv = await J('(function(){ __dbg.G.inv = {}; __dbg.G.slot = 0; __dbg.call("giveItem","socks",3); __dbg.call("giveItem","pie",1); return {inv: __dbg.G.inv, has: __dbg.call("hasItem","socks")}; })()');
  console.log('1 выдача:', JSON.stringify(inv));

  // ===== 2. бросок предмета =====
  const thr = await J('(function(){ var a = __dbg.call("itemCount").proj; __dbg.call("throwItem"); var b = __dbg.call("itemCount").proj; return {before: a, after: b, socks: (__dbg.G.inv.socks||0), log: __dbg.call("itemLog").slice(-1)}; })()');
  console.log('2 бросок:', JSON.stringify(thr));
  await sleep(1400);
  const landed = await J('({proj: __dbg.call("itemCount").proj, log: __dbg.call("itemLog").slice(-2)})');
  console.log('2 после полёта:', JSON.stringify(landed));

  // ===== 3. reaction NPC на попадание =====
  // идём в город: ИИ держит рядом только тех, кто недалеко
  await ev('__dbg.fn.plPlace(__dbg.W.cfg.town.x, __dbg.W.cfg.town.z, 0)');
  await sleep(2500);
  const near = await J('({ npcs: (__dbg.call("npcs") || []).length, world: __dbg.W.npcs.length })');
  console.log('3 NPC рядом:', JSON.stringify(near));
  const aim = await J('(function(){ var L = __dbg.call("npcs") || []; if (!L.length) return { none: true }; var best = null, bd = 1e9; for (var i = 0; i < L.length; i++) { var d = Math.hypot(L[i].x - __dbg.PL.x, L[i].z - __dbg.PL.z); if (d < bd) { bd = d; best = L[i]; } } var dx = best.x - __dbg.PL.x, dz = best.z - __dbg.PL.z, l = Math.hypot(dx, dz) || 1; __dbg.fn.plPlace(best.x - dx / l * 3.5, best.z - dz / l * 3.5, Math.atan2(dx, dz)); __dbg.G.slot = 0; __dbg.call("giveItem","socks",1); __dbg.call("throwItem"); return { name: best.name, role: best.role, type: best.type }; })()');
  console.log('3 выстрел:', JSON.stringify(aim));
  await sleep(1500);
  const hits = await J('__dbg.call("itemLog").filter(function(e){ return e.t === "hit"; })');
  console.log('3 попадания:', JSON.stringify(hits));

  // ===== 4. пинок =====
  const kick = await J('(function(){ var p = __dbg.fn.spawnProp("crate", __dbg.PL.x + 3, __dbg.PL.z); __dbg.fn.plPlace(p.x - 1.6, p.z, Math.PI / 2); var vx0 = p.vx || 0; __dbg.call("kick"); return { vx0: vx0, vx: Math.round((p.vx || 0) * 100) / 100, vz: Math.round((p.vz || 0) * 100) / 100, log: __dbg.call("itemLog").slice(-1) }; })()');
  console.log('4 пинок:', JSON.stringify(kick));
  await sleep(700);
  const kicked = await J('(function(){ var p = null; for (var i = 0; i < __dbg.W.props.length; i++) if (__dbg.W.props[i].type === "crate") p = __dbg.W.props[i]; return p ? { x: Math.round(p.x * 100) / 100, z: Math.round(p.z * 100) / 100, vx: Math.round((p.vx || 0) * 100) / 100 } : null; })()');
  console.log('4 проп после пинка:', JSON.stringify(kicked));

  // ===== 5. машина: спавн, посадка, езда, бензин =====
  const cs = await J('(function(){ __dbg.call("spawnCar","taxi", __dbg.PL.x + 4, __dbg.PL.z, 0); var L = __dbg.call("carList"); return { count: L.length, last: L[L.length - 1] }; })()');
  console.log('5 машины:', JSON.stringify(cs));
  if (cs.last) {
    await ev('__dbg.fn.plPlace(' + (cs.last.x - 2) + ', ' + cs.last.z + ', 1.57)');
    await sleep(300);
    await pressKey('KeyF', 'f');
  }
  const seat = await J('({ inCar: !!__dbg.PL.inCar, kind: __dbg.PL.inCar ? __dbg.PL.inCar.kind : null })');
  console.log('5 посадка:', JSON.stringify(seat));
  const p0 = await J('({ x: __dbg.PL.inCar ? __dbg.PL.inCar.x : 0, z: __dbg.PL.inCar ? __dbg.PL.inCar.z : 0, fuel: __dbg.PL.inCar ? __dbg.PL.inCar.fuel : 0 })');
  await key('KeyW', 'keyDown', 'w');
  await sleep(3000);
  await key('KeyW', 'keyUp', 'w');
  await sleep(400);
  const p1 = await J('({ x: __dbg.PL.inCar ? __dbg.PL.inCar.x : 0, z: __dbg.PL.inCar ? __dbg.PL.inCar.z : 0, fuel: __dbg.PL.inCar ? __dbg.PL.inCar.fuel : 0, speed: __dbg.PL.inCar ? __dbg.PL.inCar.speed : 0 })');
  console.log('5 езда:', JSON.stringify({ before: p0, after: p1, moved: dist(p0.x, p0.z, p1.x, p1.z), fuelSpent: Math.round((p0.fuel - p1.fuel) * 1000) / 1000 }));
  await pressKey('KeyF', 'f');
  const out = await J('({ inCar: !!__dbg.PL.inCar })');
  console.log('5 высадка:', JSON.stringify(out));

  // ===== 6. подработки =====
  const taxi0 = await J('(function(){ __dbg.call("startJob","taxi"); return __dbg.call("jobState"); })()');
  console.log('6 такси: старт', JSON.stringify(taxi0));
  if (taxi0.cx) {
    await ev('__dbg.fn.plPlace(' + (taxi0.cx - 2) + ', ' + taxi0.cz + ', 1.57)');
    await sleep(300);
    await pressKey('KeyF', 'f');
  }
  await sleep(2200);
  const taxi1 = await J('__dbg.call("jobState")');
  console.log('6 такси: клиент', JSON.stringify(taxi1));
  if (taxi1.px) await ev('if(__dbg.PL.inCar){ __dbg.PL.inCar.x = ' + taxi1.px + '; __dbg.PL.inCar.z = ' + taxi1.pz + '; }');
  await sleep(900);
  const taxi2 = await J('__dbg.call("jobState")');
  console.log('6 такси: в машине', JSON.stringify(taxi2));
  if (taxi2.tx) await ev('if(__dbg.PL.inCar){ __dbg.PL.inCar.x = ' + taxi2.tx + '; __dbg.PL.inCar.z = ' + taxi2.tz + '; }');
  await sleep(900);
  const taxi3 = await J('__dbg.call("jobState")');
  console.log('6 такси: оплата', JSON.stringify(taxi3));
  await J('__dbg.call("quitJobShift")');

  const bus0 = await J('(function(){ __dbg.call("startJob","bus"); return __dbg.call("jobState"); })()');
  console.log('6 автобус: старт', JSON.stringify(bus0));
  if (bus0.cx) {
    await ev('__dbg.fn.plPlace(' + (bus0.cx - 2) + ', ' + bus0.cz + ', 1.57)');
    await sleep(300);
    await pressKey('KeyF', 'f');
  }
  await sleep(600);
  const bus1 = await J('__dbg.call("jobState")');
  if (bus1.sx) await ev('if(__dbg.PL.inCar){ __dbg.PL.inCar.x = ' + bus1.sx + '; __dbg.PL.inCar.z = ' + bus1.sz + '; }');
  await sleep(3500);
  const bus2 = await J('__dbg.call("jobState")');
  console.log('6 автобус: оплата', JSON.stringify(bus2));
  await J('__dbg.call("quitJobShift")');

  const amb0 = await J('(function(){ __dbg.call("startJob","amb"); return __dbg.call("jobState"); })()');
  console.log('6 скорая: старт', JSON.stringify(amb0));
  if (amb0.cx) {
    await ev('__dbg.fn.plPlace(' + (amb0.cx - 2) + ', ' + amb0.cz + ', 1.57)');
    await sleep(300);
    await pressKey('KeyF', 'f');
  }
  await sleep(5200);
  const amb1 = await J('__dbg.call("jobState")');
  console.log('6 скорая: вызов', JSON.stringify(amb1));
  if (amb1.tx) await ev('if(__dbg.PL.inCar){ __dbg.PL.inCar.x = ' + amb1.tx + '; __dbg.PL.inCar.z = ' + amb1.tz + '; }');
  await sleep(900);
  const amb2 = await J('__dbg.call("jobState")');
  console.log('6 скорая: оплата', JSON.stringify(amb2));
  await J('__dbg.call("quitJobShift")');

  const fish0 = await J('(function(){ __dbg.call("startJob","fish"); return __dbg.call("jobState"); })()');
  console.log('6 рыбалка: старт', JSON.stringify(fish0));
  const fsp = await J('(function(){ for (var i = 0; i < __dbg.W.spots.length; i++) if (__dbg.W.spots[i].kind === "fish") return __dbg.W.spots[i]; return null; })()');
  if (fsp && fsp.x !== undefined) {
    await ev('__dbg.fn.plPlace(' + fsp.x + ', ' + fsp.z + ', 0)');
    await sleep(400);
    await J('__dbg.call("jobFish")');
  }
  await sleep(11000);
  const fish1 = await J('({ job: __dbg.call("jobState"), fish: (__dbg.G.fish || []).length })');
  console.log('6 рыбалка: улов', JSON.stringify(fish1));
  await J('__dbg.call("quitJobShift")');

  // ===== 6б. объявление с доски =====
  const con0 = await J('(function(){ __dbg.call("jobContract", {id: 99, title: "Разгрузить фуру у причала", pay: 800, need: "силы"}); return __dbg.call("jobContractState"); })()');
  console.log('6 объявление: взято', JSON.stringify(con0));
  const cashBefore = await J('__dbg.G.cash');
  if (con0 && con0.x !== undefined) {
    await ev('__dbg.fn.plPlace(' + con0.x + ', ' + con0.z + ', 0)');
    await sleep(700);
  }
  const con1 = await J('({ state: __dbg.call("jobContractState"), cash: __dbg.G.cash })');
  console.log('6 объявление: оплата', JSON.stringify({ before: cashBefore, after: con1 }));

  // ===== 7. паром =====
  const f0 = await J('({ island: __dbg.G.island, cash: __dbg.G.cash })');
  const fok = await J('__dbg.call("ferryTo","ryzhy")');
  await sleep(4500);
  const f2 = await J('({ island: __dbg.G.island, cash: __dbg.G.cash, cars: __dbg.call("carCount") })');
  console.log('7 паром:', JSON.stringify({ before: f0, call: fok, after: f2 }));

  await shot('shots/things_end.png');
  console.log('ИТОГ: предметы, машина, паром и подработки проверены');
};
