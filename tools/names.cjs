// Печатает имена верхнего уровня, занятые в src/*.js (кроме файла из аргумента).
const fs = require('fs'), path = require('path');
const skip = process.argv[2] || '';
const out = new Set();
for (const f of fs.readdirSync('src').filter(f => f.endsWith('.js') && f !== skip).sort()) {
  const re = /^(?:function\s+([A-Za-z_$][\w$]*)|(?:const|let|var)\s+([A-Za-z_$][\w$]*)|class\s+([A-Za-z_$][\w$]*))/gm;
  let m; const t = fs.readFileSync(path.join('src', f), 'utf8');
  while ((m = re.exec(t))) out.add(m[1] || m[2] || m[3]);
}
console.log([...out].sort().join(' '));