// Проверка звука: декодирование, голоса, музыка, эмбиент, уровень сигнала.
import path from 'node:path';
import { pathToFileURL } from 'node:url';
export default async ({ goto, eval: ev, sleep }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 6000));
  await ev('__dbg.start(true); "ok"');
  await sleep(800);
  const r = await ev('(async () => {' +
    'const S = __dbg.Snd, out = {};' +
    'try { await S.ctx.resume(); } catch (e) {}' +
    'out.state = S.ctx && S.ctx.state; out.sr = S.ctx && S.ctx.sampleRate;' +
    'const A = __dbg.ASSETS, V = __dbg.VOX; out.assets = A ? Object.keys(A.a).length : 0; out.vox = V ? Object.keys(V).length : 0;' +
    'const b = await S.decode("guy_greet_1"); out.voice = b ? +b.duration.toFixed(2) : null;' +
    'const m = await S.decode("mus_menu"); out.music = m ? +m.duration.toFixed(2) : null;' +
    'out.intents = ["Привет, братан!", "Ты чё, офигел?", "Спасибо!", "Долг верни.", "Отойди.", "Пока!", "Ого!", "Сынок, поешь горячего"].map(t => __dbg.fn.intentOf(t)).join(",");' +
    'const npcs = __dbg.call("npcs") || []; out.npcs = npcs.length;' +
    'const profs = {}; for (const n of npcs) { const p = S.voiceProfile(n); profs[p.v] = (profs[p.v] || 0) + 1; } out.profs = JSON.stringify(profs);' +
    'if (npcs[0]) { const p = S.voiceProfile(npcs[0]); out.prof = p.v + " x" + p.rate.toFixed(3); S.bark(npcs[0], "Привет, братан!"); }' +
    'out.active = S.active;' +
    'S.music("mus_menu"); S.setAmb("amb_forest", 0.5); S.narr("prologue"); S.effect("knock", 0, 0); S.sample("sfx_dog", 1, 1); S.engine(true, 0.5);' +
    'const an = S.ctx.createAnalyser(); an.fftSize = 2048; S.master.connect(an); const buf = new Float32Array(2048); let peak = 0, rms = 0, cnt = 0;' +
    'for (let i = 0; i < 12; i++) { await new Promise(r => setTimeout(r, 250)); an.getFloatTimeDomainData(buf); let s = 0; for (const v of buf) { s += v * v; if (Math.abs(v) > peak) peak = Math.abs(v); } rms += Math.sqrt(s / buf.length); cnt++; }' +
    'S.engine(false, 0);' +
    'out.musNode = !!S.musNode; out.ambNode = !!S.ambs.amb_forest; out.active2 = S.active; out.bufs = Object.keys(S.bufs).length;' +
    'out.peak = +peak.toFixed(3); out.rms = +(rms / cnt).toFixed(4);' +
    'return JSON.stringify(out);' +
  '})()');
  console.log('AUDIO', r);
};
