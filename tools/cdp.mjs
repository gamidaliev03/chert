// Мини-клиент Chrome DevTools Protocol для проверки игры (без внешних зависимостей).
// Запуск: node tools/cdp.mjs <сценарий.mjs> [url]
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
import net from 'node:net';
const port = await new Promise(res => { const srv = net.createServer(); srv.listen(0, '127.0.0.1', () => { const p = srv.address().port; srv.close(() => res(p)); }); });
const userDir = fs.mkdtempSync('/tmp/chrome-cdp-');
const W = +(process.env.W || 1280), H = +(process.env.H || 800);
const gpu = process.env.GPU || 'metal';
const args = ['--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${userDir}`, '--no-first-run', '--no-default-browser-check', `--window-size=${W},${H}`, '--hide-scrollbars', '--mute-audio', '--autoplay-policy=no-user-gesture-required', '--ignore-gpu-blocklist', '--allow-file-access-from-files', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows'];
if (gpu === 'metal') args.push('--use-angle=metal', '--enable-gpu'); else args.push('--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader');
args.push('about:blank');
const proc = spawn(CHROME, args, { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function getWs() {
  for (let i = 0; i < 100; i++) {
    try { const r = await fetch(`http://127.0.0.1:${port}/json`); const list = await r.json(); const pg = list.find(t => t.type === 'page'); if (pg) return pg.webSocketDebuggerUrl; } catch (e) {}
    await sleep(150);
  }
  throw new Error('Chrome не отвечает');
}

class CDP {
  constructor(ws) { this.ws = ws; this.id = 0; this.pending = new Map(); this.logs = []; this.errors = [];
    ws.addEventListener('message', ev => { const m = JSON.parse(ev.data);
      if (m.id && this.pending.has(m.id)) { const p = this.pending.get(m.id); this.pending.delete(m.id); m.error ? p.rej(new Error(m.error.message)) : p.res(m.result); return; }
      if (m.method === 'Runtime.consoleAPICalled') { const t = m.params.args.map(a => a.value !== undefined ? (typeof a.value === 'object' ? JSON.stringify(a.value) : String(a.value)) : (a.description || a.type)).join(' '); this.logs.push('[' + m.params.type + '] ' + t); if (m.params.type === 'error') this.errors.push(t); }
      if (m.method === 'Runtime.exceptionThrown') { const d = m.params.exceptionDetails; const t = (d.exception && (d.exception.description || d.exception.value)) || d.text; this.errors.push('EXC: ' + t + ' @' + d.lineNumber + ':' + d.columnNumber + (d.stackTrace ? ' | ' + d.stackTrace.callFrames.slice(0, 8).map(f => (f.functionName || '?') + '@' + (f.url.split('/').pop() || 'inline') + ':' + f.lineNumber + ':' + f.columnNumber).join(' < ') : '')); }
      if (m.method === 'Log.entryAdded') { const e = m.params.entry; if (e.level === 'error') this.errors.push('LOG: ' + e.text + ' ' + (e.url || '')); }
    }); }
  send(method, params = {}) { const id = ++this.id; this.ws.send(JSON.stringify({ id, method, params })); return new Promise((res, rej) => this.pending.set(id, { res, rej })); }
}

const wsUrl = await getWs();
const ws = new WebSocket(wsUrl);
await new Promise((res, rej) => { ws.addEventListener('open', res); ws.addEventListener('error', rej); });
const cdp = new CDP(ws);
await cdp.send('Runtime.enable'); await cdp.send('Log.enable'); await cdp.send('Page.enable');
await cdp.send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });

const api = {
  cdp, sleep,
  async goto(url) { await cdp.send('Page.navigate', { url }); },
  async eval(expr) { const r = await cdp.send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error('eval: ' + (r.exceptionDetails.exception?.description || r.exceptionDetails.text)); return r.result.value; },
  async shot(file) { const r = await cdp.send('Page.captureScreenshot', { format: 'png' }); fs.writeFileSync(file, Buffer.from(r.data, 'base64')); return file; },
  async key(code, type = 'keyDown', key) { const k = key || code; await cdp.send('Input.dispatchKeyEvent', { type, code, key: k, windowsVirtualKeyCode: 0, nativeVirtualKeyCode: 0 }); },
  async press(code, ms = 60, key) { await api.key(code, 'keyDown', key); await sleep(ms); await api.key(code, 'keyUp', key); },
  async click(x, y) { await cdp.send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y }); await cdp.send('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', clickCount: 1 }); await cdp.send('Input.dispatchMouseEvent', { type: 'mouseReleased', x, y, button: 'left', clickCount: 1 }); },
  async move(x, y, dx = 0, dy = 0) { await cdp.send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y, button: 'left', buttons: 1 }); },
  logs: cdp.logs, errors: cdp.errors,
};

const scen = process.argv[2];
const url = process.argv[3];
let code = 0;
try {
  const mod = await import(pathToFileURL(path.resolve(scen)).href);
  await mod.default(api, url);
} catch (e) { console.error('SCENARIO ERROR:', e.message); code = 1; }
const errs = cdp.errors;
console.log('--- console (' + cdp.logs.length + ') ---');
for (const l of cdp.logs.slice(-60)) console.log(l);
console.log('--- errors (' + errs.length + ') ---');
for (const l of errs.slice(0, 40)) console.log(l);
ws.close(); proc.kill('SIGKILL');
try { fs.rmSync(userDir, { recursive: true, force: true }); } catch (e) {}
process.exit(code || (errs.length ? 2 : 0));
