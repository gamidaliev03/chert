// Проверка ИИ-режима: выключенный режим, окно настроек, запросы к DeepSeek и Gemini, кэш, ошибки.
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const NPC1 = { id: 'n1', name: 'Санёк', role: 'lender', type: 'gopnik', x: 0, z: 0 };
const NPC2 = { id: 'n2', name: 'Михалыч', role: 'fishman', type: 'rybak', x: 0, z: 0 };
const NPC3 = { id: 'n3', name: 'Дядя Борька', role: 'mfo', type: 'mfo', x: 0, z: 0 };

// подмена window.fetch: пишем запросы в window.__llmLog и отдаём заготовку
const STUB = [
  'window.__llmLog = [];',
  'window.__llmMode = ' + JSON.stringify('deepseek') + ';',
  'window.fetch = function (url, opts) {',
  '  var rec = { url: url, method: opts && opts.method, headers: (opts && opts.headers) || {}, body: opts && opts.body, signal: opts && opts.signal };',
  '  window.__llmLog.push(rec);',
  '  var mode = window.__llmMode;',
  '  if (mode === ' + JSON.stringify('hang') + ') return new Promise(function (res, rej) { if (rec.signal) rec.signal.addEventListener(' + JSON.stringify('abort') + ', function () { rej(new Error(' + JSON.stringify('abort') + ')); }); });',
  '  if (mode === ' + JSON.stringify('fail') + ') return Promise.reject(new Error(' + JSON.stringify('network down') + '));',
  '  if (mode === ' + JSON.stringify('auth') + ') return Promise.resolve({ ok: false, status: 401, json: function () { return Promise.resolve({}); } });',
  '  var text = ' + JSON.stringify('Добрый день, братан.') + ';',
  '  var payload = mode === ' + JSON.stringify('gemini') + ' ? { candidates: [{ content: { parts: [{ text: text }] } }] } : { choices: [{ message: { content: text } }] };',
  '  return Promise.resolve({ ok: true, status: 200, json: function () { return Promise.resolve(payload); } });',
  '};',
].join(' ');

export default async ({ goto, eval: ev, shot, sleep }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 7000));

  const bad = [];
  const ck = (name, cond, extra) => {
    if (!cond) bad.push(name + (extra ? ' -> ' + extra : ''));
    console.log((cond ? 'OK   ' : 'FAIL ') + name + (extra ? ' -> ' + extra : ''));
  };
  const say = (npc, text, intent) => ev('__dbg.call("llmSay", ' + JSON.stringify(npc) + ', ' + JSON.stringify(text) + ', ' + JSON.stringify(intent) + ')');
  const setCfg = (cfg) => ev('__dbg.call("llmSet", ' + JSON.stringify(cfg) + ')');

  console.log('START', await ev('__dbg.start(true); "ok"'));
  await sleep(2500);

  // 1. режим выключен: say -> null, диалог показывает заготовленный текст
  await setCfg({ key: '', on: false });
  const st0 = await ev('__dbg.call("llmState")');
  ck('режим выключен', st0.on === false, JSON.stringify(st0));
  const off = await say(NPC1, 'Привет', 'greet');
  ck('say при выключенном режиме -> null', off === null, String(off));
  await ev('__dbg.call("llmDlg", ' + JSON.stringify(NPC1) + ', ' + JSON.stringify('Привет') + ', ' + JSON.stringify('greet') + ', ' + JSON.stringify('Заготовленный текст') + ')');
  await sleep(400);
  const dlgOff = await ev('document.getElementById("dlg-text").textContent');
  ck('диалог показывает заготовку', dlgOff === 'Заготовленный текст', dlgOff);

  // 2. окно настроек: открыть, поля, закрыть
  await ev('__dbg.call("llmOpen")');
  const win = await ev('(function(){ var w = document.getElementById("llm-win"); if (!w || w.classList.contains("hidden")) return "нет окна"; var k = document.getElementById("llm-key"); return [w.classList.contains("hidden") ? "hidden" : "shown", k ? k.getAttribute("type") : "нет поля", !!document.getElementById("llm-p-deepseek"), !!document.getElementById("llm-p-gemini"), !!document.getElementById("llm-test"), !!document.getElementById("llm-toggle"), !!document.getElementById("llm-del"), !!document.getElementById("llm-cancel")].join("|"); })()');
  ck('окно настроек открылось', win === 'shown|password|true|true|true|true|true|true', win);
  await ev('document.getElementById("llm-cancel").click()');
  await sleep(200);
  const winClosed = await ev('document.getElementById("llm-win").classList.contains("hidden")');
  ck('окно настроек закрылось', winClosed === true, String(winClosed));

  // 3. подменяем fetch
  console.log('STUB', await ev(STUB + '; "ok"'));

  // 4. DeepSeek: правильный URL, заголовок с ключом, модель, системный промпт
  await setCfg({ provider: 'deepseek', key: 'sk-test-123', model: 'deepseek-chat', on: true });
  const ds = await say(NPC1, 'Привет, как дела?', 'greet');
  ck('DeepSeek: ответ подставлен', ds === 'Добрый день, братан.', String(ds));
  const l1 = JSON.parse(await ev('JSON.stringify(window.__llmLog[0] || null)'));
  ck('DeepSeek: URL', l1 && l1.url === 'https://api.deepseek.com/chat/completions', l1 && l1.url);
  ck('DeepSeek: ключ в заголовке', l1 && l1.headers.Authorization === 'Bearer sk-test-123', l1 && JSON.stringify(l1.headers));
  const b1 = l1 ? JSON.parse(l1.body) : {};
  ck('DeepSeek: модель', b1.model === 'deepseek-chat', b1.model);
  ck('DeepSeek: системный промпт', !!(b1.messages && b1.messages[0] && b1.messages[0].role === 'system'), JSON.stringify(b1.messages && b1.messages[0] && b1.messages[0].role));
  const sys1 = (b1.messages && b1.messages[0] && b1.messages[0].content) || '';
  ck('DeepSeek: в промпте имя и роль', sys1.indexOf('Санёк') >= 0 && sys1.indexOf('lender') >= 0, sys1.slice(0, 120));
  ck('DeepSeek: в промпте нет ключа', sys1.indexOf('sk-test-123') < 0, 'ключ в промпте');

  // 5. кэш: повторный вызов не делает второй запрос
  const n1 = await ev('window.__llmLog.length');
  const ds2 = await say(NPC1, 'Привет, как дела?', 'greet');
  const n2 = await ev('window.__llmLog.length');
  ck('кэш: повтор не ходит в сеть', n1 === 1 && n2 === 1, n1 + ' -> ' + n2);
  ck('кэш: тот же ответ', ds2 === ds, String(ds2));

  // 6. ответ модели подставляется в текст диалога
  await ev('__dbg.call("llmDlg", ' + JSON.stringify(NPC3) + ', ' + JSON.stringify('Здорово') + ', ' + JSON.stringify('greet') + ', ' + JSON.stringify('Заготовленный текст') + ')');
  await sleep(2600);
  const dlgOn = await ev('document.getElementById("dlg-text").textContent');
  ck('диалог получил ответ модели', dlgOn === 'Добрый день, братан.', dlgOn);

  // 7. Gemini: свой URL, заголовок x-goog-api-key, модель в адресе, system_instruction
  await ev('window.__llmMode = "gemini"');
  await setCfg({ provider: 'gemini', key: 'gem-key-999', model: 'gemini-2.0-flash', on: true });
  const gm = await say(NPC2, 'Здорово, как рыбка?', 'greet');
  ck('Gemini: ответ подставлен', gm === 'Добрый день, братан.', String(gm));
  const l2 = JSON.parse(await ev('JSON.stringify(window.__llmLog[window.__llmLog.length - 1] || null)'));
  ck('Gemini: URL', l2 && l2.url === 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent', l2 && l2.url);
  ck('Gemini: ключ в заголовке', l2 && l2.headers['x-goog-api-key'] === 'gem-key-999', l2 && JSON.stringify(l2.headers));
  const b2 = l2 ? JSON.parse(l2.body) : {};
  const sys2 = (b2.system_instruction && b2.system_instruction.parts && b2.system_instruction.parts[0] && b2.system_instruction.parts[0].text) || '';
  ck('Gemini: системный промпт', sys2.indexOf('Михалыч') >= 0 && sys2.indexOf('fishman') >= 0, sys2.slice(0, 120));
  ck('Gemini: запрос к пользователю', !!(b2.contents && b2.contents[0] && b2.contents[0].parts && b2.contents[0].parts[0].text), JSON.stringify(b2.contents));

  // 8. ошибка сети -> null
  await ev('window.__llmMode = "fail"');
  const fail = await say({ id: 'n4', name: 'Фишмен', role: 'fishman', type: 'fishman' }, 'Сколько стоит пиво?', 'ask');
  ck('ошибка сети -> null', fail === null, String(fail));

  // 9. таймаут -> null
  await ev('window.__llmMode = "hang"');
  await setCfg({ timeout: 700 });
  const hang = await say({ id: 'n5', name: 'Бармен', role: 'barman', type: 'barman' }, 'Что есть?', 'ask');
  ck('таймаут -> null', hang === null, String(hang));

  // 10. 401 -> режим выключается
  await ev('window.__llmMode = "auth"');
  const auth = await say({ id: 'n6', name: 'Полицейский', role: 'police', type: 'police' }, 'Документы есть?', 'police');
  const st1 = await ev('__dbg.call("llmState")');
  ck('401 -> null', auth === null, String(auth));
  ck('401 -> режим выключен', st1.on === false, JSON.stringify(st1));

  // 11. вкладка телефона «ИИ»
  await ev('document.getElementById("ph-mini").click()');
  await sleep(600);
  const tabs = await ev('Array.prototype.map.call(document.querySelectorAll("#ph-full .ph-tabs button"), function (b) { return b.textContent; }).join(",")');
  ck('вкладка телефона «ИИ» есть', String(tabs).indexOf('ИИ') >= 0, String(tabs));
  await ev('(function(){ var all = document.querySelectorAll("#ph-full .ph-tabs button"); for (var i = 0; i < all.length; i++) if (all[i].textContent === "ИИ") { all[i].click(); return 1; } return 0; })()');
  await sleep(500);
  const tabTxt = await ev('(document.getElementById("ph-body") ? document.getElementById("ph-body").textContent : "")');
  ck('вкладка «ИИ» показывает настройки', String(tabTxt).indexOf('Настройки ИИ') >= 0, String(tabTxt).slice(0, 90));
  try { fs.mkdirSync('shots', { recursive: true }); } catch (e) {}
  await shot('shots/llm_scene.png');
  console.log('ИТОГ: проверок провалено ' + bad.length + (bad.length ? ': ' + bad.join('; ') : ''));
  if (bad.length) throw new Error('провалено проверок: ' + bad.length);
};
