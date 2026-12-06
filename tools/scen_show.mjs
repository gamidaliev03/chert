export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto(process.env.URL || 'file:///tmp/chert_test.html');
  await sleep(5000);
  await ev('__dbg.start(); __dbg.G.time = 0.46;');
  const view = async (name, x, z, up, yaw, pitch, wait) => {
    await ev('(function(){ const c = __dbg.cam; c.x = ' + x + '; c.z = ' + z + '; c.yaw = ' + yaw + '; c.pitch = ' + pitch + '; c.y = __dbg.fn.heightAt(c.x, c.z) + ' + up + '; __dbg.force = true; })()');
    await sleep(wait || 900);
    await shot('shots/' + name + '.png');
  };
  await view('show_1_town', -6, 46, 7, 0.25, -0.2, 1500);
  await ev('__dbg.PHYS.blast(-20, 3, 16, 14, 13)');
  await view('show_2_blast', -6, 46, 7, 0.25, -0.2, 450);
  await ev('(function(){ const p = __dbg.fn.spawnProp("barrel", 78, 0); p.vx = 13; p.vy = 7; const q = __dbg.fn.spawnProp("ball", 80, 3); q.vx = 11; q.vy = 8; })()');
  await view('show_3_river', 70, 16, 6, -1.25, -0.22, 1300);
  await view('show_4_lake', 62, 96, 4.5, -2.54, -0.18, 1200);
  await ev('__dbg.G.time = 0.94; __dbg.G.weather.kind = "clear";');
  await view('show_5_night', -104, -90, 3, 0.75, -0.12, 3000);
  await ev('__dbg.G.time = 0.45; __dbg.G.weather.kind = "rain";');
  await view('show_6_rain', 6, 44, 7, 0, -0.12, 4500);
  console.log('INFO', await ev('JSON.stringify({frames: __dbg.frames, firstMs: __dbg.firstMs, post: __dbg.POST.on, props: __dbg.W.props.length})'));
};
