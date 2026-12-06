export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto(process.env.URL || 'file:///tmp/chert_test.html');
  await sleep(5000);
  await ev('__dbg.start(); __dbg.G.time = 0.46;');
  const view = async (name, x, z, up, yaw, pitch, wait) => {
    await ev('(function(){ const c = __dbg.cam; c.x = ' + x + '; c.z = ' + z + '; c.yaw = ' + yaw + '; c.pitch = ' + pitch + '; c.y = __dbg.fn.heightAt(c.x, c.z) + ' + up + '; __dbg.force = true; })()');
    await sleep(wait || 900);
    await shot('shots/' + name + '.png');
  };
  await view('show_2_blast', -13, 37, 5.5, 0.42, -0.24, 1500);
  await ev('__dbg.PHYS.blast(-20, 3, 16, 14, 13)');
  await sleep(380);
  await shot('shots/show_2_blast.png');
  await sleep(4000);
  await ev('(function(){ const p = __dbg.fn.spawnProp("barrel", 82, 9); p.vx = 9; p.vy = 6; const q = __dbg.fn.spawnProp("ball", 84, 12); q.vx = 8; q.vy = 7; })()');
  await view('show_3_river', 70, 16, 6, -1.25, -0.22, 1050);
  console.log('INFO', await ev('JSON.stringify({frames: __dbg.frames, props: __dbg.W.props.length})'));
};
