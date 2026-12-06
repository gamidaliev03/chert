// Универсальный отладочный сценарий: выражение берётся из файла EXPR_FILE или переменной EXPR.
import fs from 'node:fs';
export default async ({ goto, eval: ev, sleep }) => {
  await goto(process.env.URL || 'file:///tmp/chert_test.html');
  await sleep(+(process.env.WAIT || 6000));
  const ex = process.env.EXPR_FILE ? fs.readFileSync(process.env.EXPR_FILE, 'utf8') : (process.env.EXPR || 'JSON.stringify({frames: __dbg.frames, firstMs: __dbg.firstMs})');
  console.log('EVAL', await ev(ex));
  if (process.env.EXPR_FILE2) console.log('EVAL2', await ev(fs.readFileSync(process.env.EXPR_FILE2, 'utf8')));
};
