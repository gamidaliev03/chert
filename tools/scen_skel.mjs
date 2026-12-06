export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto('file:///tmp/chert_test.html');
  await sleep(5000);
  console.log('INFO', await ev('JSON.stringify((function(){ const W = __dbg.W, r = __dbg.renderer; return {frames: __dbg.frames, buildMs: Math.round(__dbg.buildMs), trees: W.trees.length, bushes: W.bushes.length, flowers: W.flowers.length, npcs: W.npcs.length, items: W.items.length, props: W.props.length, calls: r.info.render.calls, tris: r.info.render.triangles, programs: r.info.programs.length}; })())'));
  const view = async (name, x, z, up, yaw, pitch, wait) => {
    await ev('(function(){ const c = __dbg.cam; c.x = ' + x + '; c.z = ' + z + '; c.yaw = ' + yaw + '; c.pitch = ' + pitch + '; c.y = __dbg.fn.heightAt(c.x, c.z) + ' + up + '; __dbg.force = true; })()');
    await sleep(wait || 900);
    await shot('shots/skel_' + name + '.png');
  };
  await view('a_over', -40, 230, 60, 0, -0.3);
  await view('b_town', 6, 44, 8, 0, -0.18);
  await view('c_river', 62, 24, 7, -1.3, -0.2);
  await view('d_lake', 60, 110, 6, -2.3, -0.2);
  await view('e_camp', -100, -80, 4, 0.6, -0.15);
  await view('f_grass', -60, 120, 1.6, 0.3, -0.06);
  await ev('__dbg.G.time = 0.93; __dbg.G.weather.kind = "clear";');
  await view('g_night', 6, 44, 8, 0, -0.1, 2500);
  await ev('__dbg.G.time = 0.5; __dbg.G.weather.kind = "rain";');
  await view('h_rain', -40, 230, 60, 0, -0.3, 4000);
};
