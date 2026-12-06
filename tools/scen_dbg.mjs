export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto('file:///tmp/chert_test.html');
  await sleep(2500);
  console.log('DBG', await ev('(function(){ const W = __dbg.W, f = __dbg.fn, R = W.cfg.R; const c = {n:0, low:0, path:0, fbmLow:0, keep:0, free:0, tree:0}; let r = f.mulberry32(7); for (let i = 0; i < 4000; i++) { const a = r() * 6.283, d = Math.sqrt(r()) * (R - 55), x = Math.cos(a) * d, z = Math.sin(a) * d; c.n++; if (f.heightAt(x, z) < 1.35) c.low++; if (f.pathMask(x, z) > 0.05) c.path++; if (f.fbm(x * 0.011 + W.cfg.seed, z * 0.011) + W.cfg.forestBias < 0.52) c.fbmLow++; if (f.near(x, z, W.keep, 7)) c.keep++; if (f.siteFree(x, z, 3)) c.free++; if (f.near(x, z, W.trees, 4.2)) c.tree++; } return JSON.stringify({c, keep: W.keep.length, boxes: W.boxes.length, paths: W.paths.length, h0: f.heightAt(100, 100), h1: f.heightAt(-150, 60), h2: f.heightAt(0, 150)}); })()'));
};
