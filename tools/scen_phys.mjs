export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto('file:///tmp/chert_test.html');
  await sleep(4000);
  const stat = 'JSON.stringify((function(){ const W = __dbg.W, r = __dbg.renderer; let sl = 0, fl = 0, bad = 0, mx = 0; for (const p of W.props) { if (p.sleep) sl++; if (p.afloat) fl++; if (!isFinite(p.x + p.y + p.z)) bad++; mx = Math.max(mx, Math.hypot(p.vx, p.vy, p.vz)); } return {frames: __dbg.frames, post: __dbg.POST.on, props: W.props.length, sleep: sl, afloat: fl, bad, maxSpeed: +mx.toFixed(2), particles: __dbg.FX.norm.n + __dbg.FX.add.n, calls: r.info.render.calls, tris: r.info.render.triangles}; })())';
  console.log('INFO', await ev(stat));
  const view = async (name, x, z, up, yaw, pitch, wait) => {
    await ev('(function(){ const c = __dbg.cam; c.x = ' + x + '; c.z = ' + z + '; c.yaw = ' + yaw + '; c.pitch = ' + pitch + '; c.y = __dbg.fn.heightAt(c.x, c.z) + ' + up + '; __dbg.force = true; })()');
    await sleep(wait || 900);
    await shot('shots/phys_' + name + '.png');
  };
  await view('a_town', -6, 46, 7, 0.25, -0.2);
  await ev('__dbg.PHYS.blast(-20, 3, 16, 14, 13)');
  await view('b_blast', -6, 46, 7, 0.25, -0.2, 450);
  console.log('AFTER BLAST', await ev(stat));
  await sleep(5000);
  console.log('SETTLED', await ev(stat));
  await view('c_settled', -6, 46, 7, 0.25, -0.2, 600);
  await ev('(function(){ const p = __dbg.fn.spawnProp("barrel", 78, 0); p.vx = 13; p.vy = 7; const q = __dbg.fn.spawnProp("ball", 80, 3); q.vx = 11; q.vy = 8; })()');
  await view('d_river', 70, 16, 6, -1.25, -0.22, 1300);
  console.log('RIVER', await ev(stat));
  await ev('__dbg.G.time = 0.94; __dbg.G.weather.kind = "clear";');
  await view('e_fire', -104, -90, 3, 0.75, -0.12, 3000);
  await ev('__dbg.G.time = 0.45; __dbg.G.weather.kind = "rain";');
  await view('f_rain', 6, 44, 7, 0, -0.12, 4500);
  console.log('END', await ev(stat));
};
