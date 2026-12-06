// Облёт мира: сборка, кадры мегаполиса, пригорода, деревни, гор, леса, берега.
export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto(process.env.URL || 'file:///tmp/chert_test.html');
  let ok = false;
  for (let i = 0; i < 90 && !ok; i++) { await sleep(1000); ok = await ev('typeof __dbg !== "undefined" && !!__dbg.W'); }
  if (!ok) { console.log('FAIL: __dbg не появился'); return; }
  await ev('__dbg.start(); "ok"');
  const view = async (name, x, y, z, yaw, pitch, wait) => {
    await ev('(function(){ const c = __dbg.cam; c.x = ' + x + '; c.z = ' + z + '; c.y = ' + y + '; c.yaw = ' + yaw + '; c.pitch = ' + pitch + '; __dbg.force = true; })()');
    await sleep(wait || 1000);
    await shot('shots/' + name + '.png');
  };
  const info = await ev('JSON.stringify({ buildMs: Math.round(__dbg.buildMs || 0), half: __dbg.W.HALF, hc: __dbg.W.HC, hn: __dbg.W.HN, settlements: __dbg.W.settlements.length, houses: __dbg.W.houses.length, npcs: __dbg.W.npcs.length, spots: __dbg.W.spots.length, lamps: __dbg.W.lamps.length, zones: __dbg.W.zones.length, hideouts: __dbg.W.hideouts.length, trees: __dbg.W.trees.length, flowers: __dbg.W.flowers.length, boxes: __dbg.W.boxes.length, paths: __dbg.W.paths.length, names: __dbg.W.settlements.map(function(s){ return s.kind + ":" + s.name + ":" + s.pop; }).join(" | ") })');
  console.log('WORLD', info);
  await view('w1_city_air', 20, 150, 300, 0.05, -0.32, 1600);
  await view('w2_city_street', -30, 5, -14, -1.57, -0.02, 1200);
  await view('w3_towers', 40, 40, -40, 0.15, -0.15, 1200);
  const vil = await ev('(function(){ var s = __dbg.W.settlements.filter(function(q){ return q.kind === "village"; })[0]; return s ? [Math.round(s.x), Math.round(s.z)] : [0, 0]; })()');
  await view('w4_village', vil[0] + 30, 40, vil[1] + 34, 0.72, -0.22, 1400);
  await view('w5_mountains', 250, 130, 30, 0.05, -0.05, 1400);
  await view('w6_forest', -330, 60, -300, 2.2, -0.12, 1400);
  await view('w7_river', 240, 12, 60, 0.0, -0.05, 1200);
  await view('w8_lake', 120, 14, 372, 0.0, -0.07, 1200);
  await view('w9_suburb', 186, 16, 60, 1.57, -0.05, 1200);
  const hd = await ev('(function(){ var h = __dbg.W.hideouts[0]; return h ? [Math.round(h.x), Math.round(h.z)] : [0, 0]; })()');
  await view('w10_hideout', hd[0] + 7, 8, hd[1] + 7, 0.785, -0.18, 1200);
  await ev('__dbg.setGfx(false); "off"');
  await sleep(800);
  console.log('DRAW', await ev('JSON.stringify({ calls: __dbg.renderer.info.render.calls, tris: __dbg.renderer.info.render.triangles, frames: __dbg.frames })'));
  await view('w11_city_draw', 20, 60, 120, 0.05, -0.25, 1200);
  console.log('DRAW_CITY', await ev('JSON.stringify({ calls: __dbg.renderer.info.render.calls, tris: __dbg.renderer.info.render.triangles })'));
  await ev('__dbg.setGfx(true); "on"');
};
