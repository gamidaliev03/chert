// Кадр стенда: node tools/cdp.mjs tools/scen_shot.mjs shots/name.png
// Переменные: URL, WAIT (мс), EXPR_FILE (выражение, выполняется перед кадром), AFTER (мс после выражения)
import fs from 'node:fs';
export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto(process.env.URL || 'file:///tmp/chert_test.html');
  await sleep(+(process.env.WAIT || 6000));
  if (process.env.EXPR_FILE) { console.log('EVAL', await ev(fs.readFileSync(process.env.EXPR_FILE, 'utf8'))); await sleep(+(process.env.AFTER || 1200)); }
  const file = process.argv[2] || process.env.SHOT || 'shots/shot.png';
  await shot(file); console.log('SHOT', file);
};
