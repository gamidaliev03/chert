// Восстановление модулей плоского мира из собранного предпросмотра chert_preview.html.
// Запуск: node tools/restore_flat.js   (пишет src/10_core.js, src/30_terrain.js, src/34_islands.js, src/39_meshes.js)
const fs = require('fs');
const h = fs.readFileSync('chert_preview.html', 'utf8');
const a = h.lastIndexOf('<script>'), b = h.indexOf('</script>', a);
const L = h.slice(a + 8, b).split('\n');
const parts = [
  ['src/10_core.js', 4, 135, '// ===== Звук: всё синтезируется через Web Audio API ====='],
  ['src/30_terrain.js', 230, 552, '// ===== Текущий мир и выборки с сетки ====='],
  ['src/34_islands.js', 766, 991, '// ===== Постройки ====='],
  ['src/39_meshes.js', 1316, 1463, '// ===== Частицы, осадки, пост-обработка ====='],
];
for (const [file, from, to, nextMarker] of parts) {
  if (L[to] !== nextMarker) throw new Error('граница не совпала: ' + file + ' -> ' + JSON.stringify(L[to]));
  if (L[from - 1].indexOf('// =====') !== 0) throw new Error('плохое начало: ' + file + ' -> ' + JSON.stringify(L[from - 1]));
  fs.writeFileSync(file, L.slice(from - 1, to).join('\n') + '\n');
  console.log(file, 'строк', to - from + 1, 'байт', fs.statSync(file).size, '| до:', JSON.stringify(L[from - 2].slice(0, 60)), '| после:', JSON.stringify(L[to].slice(0, 60)));
}
// проверка: склейка модулей должна совпасть с предпросмотром (кроме новой строки в физике)
const order = ['10_core.js', '20_audio.js', '30_terrain.js', '32_flora.js', '34_islands.js', '36_town.js', '38_islands.js', '39_meshes.js', '40_fx.js', '42_physics.js'];
const cat = order.map(f => fs.readFileSync('src/' + f, 'utf8').replace(/\n+$/, '')).join('\n').split('\n');
const ref = L.slice(3, 2036);
let diff = 0; for (let i = 0; i < Math.max(cat.length, ref.length); i++) if (cat[i] !== ref[i]) { diff++; console.log('  расхождение на строке', i + 4, JSON.stringify((cat[i] || '').slice(0, 90)), '|', JSON.stringify((ref[i] || '').slice(0, 90))); }
console.log('склейка:', cat.length, 'строк, расхождений', diff);