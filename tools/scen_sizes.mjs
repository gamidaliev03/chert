// Размеры животных (габариты геометрии с учётом масштаба вида).
// Запуск: tools/g.sh tools/scen_sizes.mjs
export default async ({ goto, eval: ev, sleep }) => {
  const url = process.env.URL || 'file://' + process.cwd() + '/chert.html';
  await goto(url);
  let ok = false;
  for (let i = 0; i < 90 && !ok; i++) { await sleep(1000); ok = await ev('typeof __dbg !== "undefined" && !!__dbg.W && __dbg.frames > 5'); }
  if (!ok) { console.log('FAIL: игра не загрузилась'); return; }
  await ev('__dbg.start(true); "ok"');
  await sleep(1500);
  const r = await ev('(function(){ const LF = __dbg.LF; if (!LF) return "нет LF"; const out = []; for (const sp in LF.meshes) { const g = LF.meshes[sp].geo; g.computeBoundingBox(); const b = g.boundingBox, a = LF.animals.find(q => q.sp === sp); const sc = a ? a.sc : 1; out.push(sp + ": w=" + ((b.max.x - b.min.x) * sc).toFixed(2) + " h=" + ((b.max.y - b.min.y) * sc).toFixed(2) + " l=" + ((b.max.z - b.min.z) * sc).toFixed(2) + " n=" + LF.animals.filter(q => q.sp === sp).length); } return out.join(" | "); })()');
  console.log('SIZES', r);
};
