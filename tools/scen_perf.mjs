// Замер нагрузки: треугольники и draw calls по объектам сцены.
import path from 'node:path';
import { pathToFileURL } from 'node:url';
export default async ({ goto, eval: ev, sleep }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 6000));
  await ev('__dbg.start(true); __dbg.G.weather.kind = "clear"; __dbg.G.weather.t = 9999; "ok"');
  await sleep(2500);
  const r = await ev('(function(){' +
    'const d = __dbg, T = d.THREE, out = {};' +
    'const t = d.W.cfg.town; d.fn.plPlace(t.x, t.z, 0); d.CAM.yaw = 0.6; d.CAM.pitch = -0.15;' +
    'd.renderer.render(d.scene, d.camera);' +
    'out.total = { calls: d.renderer.info.render.calls, tris: d.renderer.info.render.triangles };' +
    'const rows = [];' +
    'd.scene.traverseVisible(o => { if (!o.isMesh && !o.isPoints && !o.isLine) return; const g = o.geometry; if (!g) return; const base = (g.index ? g.index.count : (g.attributes.position ? g.attributes.position.count : 0)) / 3;' +
    'const n = o.isInstancedMesh ? o.count : 1; let par = o.parent, depth = 0; while (par && par !== d.scene) { depth++; par = par.parent; }' +
    'rows.push({ tris: Math.round(base * n), n, per: Math.round(base), kind: o.isInstancedMesh ? "inst" : o.isPoints ? "points" : "mesh", geo: g.type, name: o.name || (o.parent && o.parent.name) || "", shadow: !!o.castShadow, depth }); });' +
    'rows.sort((a, b) => b.tris - a.tris); out.top = rows.slice(0, 16);' +
    'const sum = {}; for (const x of rows) { const k = x.kind + (x.shadow ? "+shadow" : ""); sum[k] = (sum[k] || 0) + x.tris; } out.sum = sum; out.objects = rows.length;' +
    'return JSON.stringify(out);' +
  '})()');
  console.log('PERF', r);
};
