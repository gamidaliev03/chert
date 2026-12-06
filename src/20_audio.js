// ===== Звук: процедурные эффекты + встроенные голоса, музыка и эмбиент =====
// ASSETS.a — mp3 в base64 (05_assets.js), VOX — раскладка голосов по интентам, ASSETS.i — картинки
const mtof = m => 440 * Math.pow(2, (m - 69) / 12);
const CH_D = [[48, 52, 55], [45, 48, 52], [41, 45, 48], [43, 47, 50], [48, 52, 55], [40, 43, 47], [41, 45, 48], [43, 47, 50]];
const CH_N = [[45, 48, 52], [41, 45, 48], [48, 52, 55], [43, 47, 50], [45, 48, 52], [38, 41, 45], [40, 44, 47], [45, 48, 52]];
const HAS_ASSETS = typeof ASSETS !== 'undefined' && !!ASSETS.a;
const AMB_KEYS = ['amb_forest', 'amb_night', 'amb_sea', 'amb_city', 'amb_fire'];

function voxHash(s) { let h = 2166136261; s = String(s || ''); for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }
function b64bytes(b64) { const bin = atob(b64), n = bin.length, u = new Uint8Array(n); for (let i = 0; i < n; i++) u[i] = bin.charCodeAt(i); return u; }

// --- голоса: типаж -> тембр, роль -> тембр, кент -> тембр ---
const VOX_TYPE = { babka: 'granny', hipster: 'friend', rybak: 'man', gopnik: 'tough', biz: 'guy', mayor: 'gent', mfo: 'boss', florist: 'girl', clerk: 'bizw', vendor: 'comic',
  banker: 'man', master: 'deep', captain: 'deep', fishman: 'man', shuler: 'comic', witch: 'crazy', collector: 'boss', bouncer: 'deep', elite: 'gent', police: 'deep', kent: 'guy',
  mother: 'granny', lawyer: 'lawyer', barman: 'comic', medic: 'bizw', taxist: 'boy', driver: 'man', girl: 'playful', kid: 'teen', starik: 'deep', mom: 'granny', woman: 'bizw' };
const VOX_ALT = { hipster: ['friend', 'guy', 'playful'], rybak: ['man', 'deep', 'gent'], gopnik: ['tough', 'boy'], biz: ['guy', 'gent', 'man'], florist: ['girl', 'playful'], clerk: ['bizw', 'girl'],
  banker: ['man', 'gent'], master: ['deep', 'man'], captain: ['deep', 'man'], fishman: ['man', 'tough'], shuler: ['comic', 'crazy'], collector: ['boss', 'boy', 'deep'], elite: ['gent', 'boss'],
  police: ['deep', 'man'], kent: ['guy', 'boy', 'friend', 'tough'], lawyer: ['lawyer', 'gent'], barman: ['comic', 'man'], taxist: ['boy', 'tough'], girl: ['playful', 'girl', 'sadgirl'],
  starik: ['deep', 'gent'], woman: ['bizw', 'girl', 'sadgirl', 'playful', 'granny'], babka: ['granny', 'crazy'] };
const VOX_ROLE = { mother: 'granny', police: 'deep', collector: 'boss', bouncer: 'deep', lawyer: 'lawyer', barman: 'comic', bank: 'man', mfo: 'boss', captain: 'deep', shuler: 'comic', witch: 'crazy',
  vendor: 'comic', medic: 'bizw', clerk: 'bizw', boss: 'man', fishman: 'man', buyer: 'girl' };
const VOX_KENT = { sanych: 'boy', timur: 'guy', zhenya: 'friend', mikhail: 'man', olga: 'playful', petr: 'tough' };
const VOX_F = ['bizw', 'girl', 'sadgirl', 'crazy', 'granny', 'playful', 'lawyer', 'whisper'];
const VOX_M = ['guy', 'boy', 'friend', 'man', 'deep', 'teen', 'comic', 'boss', 'gent', 'tough'];
const VOX_MALE_A = /^(никита|илья|саша|миша|паша|коля|петя|ваня|вася|алеша|лева|дима|вова|рома|гена|юра|толя|боря|сеня|женя|митя|федя|кузя|лука|данила|гаврила|макар|аника|кузьма|фома|лукьян|даня|захар|кирюша|миша|моисей|яков|лев|леон|антон|арсен|арсений|аким|адам|абрам|исаак|сила|тит|фока|лука|эраст|юлиан)$/;
function voxFemale(name) { const w = String(name || '').trim().split(/\s+/)[0].toLowerCase().replace(/ё/g, 'е'); if (!w) return false; if (VOX_MALE_A.test(w)) return false; return /[ая]$/.test(w); }

// --- интент реплики по тексту ---
const INTENT_RX = [
  ['debt', /долг|деньг|срок|верни|плати|задолж|кредит|займ/],
  ['police', /полици|стоять|документ|арест|руки за спину|не двигаться/],
  ['threat', /пожале|запомн|угрож|убью|влом|последний раз|считаю до|прокляну|помнить меня|плохо будет|будет хуже/],
  ['angry', /офигел|бессмертн|достал|творишь|смеете|стыдно|возмутит|недопустим|границ|с ума сош|убирайся|обман|да как/],
  ['scared', /помогите|мамочк|страшно|батюшки|пусти|кто здесь|спасите/],
  ['thanks', /спасибо|благодар/],
  ['bye', /пока|до встречи|до скорого|до свидания|счастливо|всего доброго|всего хорошего|прощай|прощайте|заходите|свободен|вали|иди отсюда|уходи|иди с богом|иди, работай/],
  ['mom', /сынок|поешь|поел|на кого ты|так и знала/],
  ['greet', /привет|здоров|добрый день|здравствуй|здравствуйте|рад тебя|рада тебя|какие люди|добро пожаловать|наконец-то/],
  ['pain', /(^|[^а-яa-z])(ай|ох|ой|больно)/],
  ['refuse', /(^|[^а-яa-z])(нет|не могу|не хочу|не сегодня|отойди|отвали|отстань|не лезь|не проси|исключено|невозможно|закрыт|нельзя|точка|не-а)/],
  ['agree', /договорил|ладно|хорошо|согласен|согласна|без проблем|конечно|давай|по рукам|разумеется|решаемо|катит|берусь/],
  ['happy', /(^|[^а-яa-z])(ха|ура|класс|супер|круто|отлично|здорово|нормально)|красавчик|от души|красота|поздравляю|удача|нравится|смешно|смешной|насмешил|даешь|выдал/],
  ['surprise', /ого|ничего себе|серьезно|вот это|любопытно|неожиданно|че\?/],
  ['sad', /эх|жаль|ничего не выходит|как обычно|все равно|ну и ладно|горе|за что мне|не повезло/],
  ['drunk', /ик|спою|спеть/],
  ['wait', /подожди|подождите|минуточку|минуту|жди здесь|терпения/],
  ['shout', /(^|[^а-яa-z])(эй|сюда|осторожно|пожар|быстро)|держи вора/],
  ['ask', /че надо|ты кто|что вам|чем могу|слушаю|как дела|что нового|как сам|зачем|куда идешь|что случилось|ты че|кто такой|что тебе нужно|что скажешь|что будете|сыграем|готовы|рассказывайте|откуда/],
];
function intentOf(text) {
  const t = String(text || '').toLowerCase().replace(/ё/g, 'е');
  for (const p of INTENT_RX) if (p[1].test(t)) return p[0];
  return 'ask';
}

// --- эффекты: имя -> встроенный сэмпл или процедурная функция ---
const SFX_FALLBACK = { sfx_dog: 'dog', sfx_cat: 'cat', sfx_glass: 'glass', sfx_knock: 'knock', sfx_horn: 'horn' };
const SFX_MAP = { knock: 'knock', glass: 'glass', dog: 'dog', bark: 'dog', cat: 'cat', meow: 'cat', horn: 'horn', door: 'door', cash: 'cash', slot: 'slot', dice: 'dice',
  gulp: 'gulp', drink: 'gulp', applause: 'applause', heartbeat: 'heartbeat', ferry: 'ferry' };

const Snd = {
  ctx: null, on: true, musicOn: true, sirenT: 0, sirenPh: 0, nextNote: 0, step16: 0, mel: [],
  bufs: {}, dec: {}, vk: [], mk: [], ak: [], ambs: {}, ambBusy: {}, curMus: null, musNode: null, active: 0, lastBark: -9, duckT: 0, eng: null,
  init() {
    if (this.ctx) { if (this.ctx.state === 'suspended') this.ctx.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
    let ctx; try { ctx = new AC({ sampleRate: 32000, latencyHint: 'interactive' }); } catch (e) { try { ctx = new AC(); } catch (e2) { return; } }
    this.ctx = ctx;
    this.master = ctx.createGain(); this.master.gain.value = this.on ? 0.8 : 0;
    const comp = ctx.createDynamicsCompressor(); this.master.connect(comp); comp.connect(ctx.destination);
    this.sfx = ctx.createGain(); this.sfx.gain.value = 0.9; this.sfx.connect(this.master);
    this.vox = ctx.createGain(); this.vox.gain.value = 1.0; this.vox.connect(this.master);
    this.mus = ctx.createGain(); this.mus.gain.value = 0; this.mus.connect(this.master);
    this.amb = ctx.createGain(); this.amb.gain.value = 0.75; this.amb.connect(this.master);
    const len = ctx.sampleRate * 2, buf = ctx.createBuffer(1, len, ctx.sampleRate), d = buf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    this.noiseBuf = buf;
    const rs = ctx.createBufferSource(); rs.buffer = buf; rs.loop = true;
    const rf = ctx.createBiquadFilter(); rf.type = 'bandpass'; rf.frequency.value = 1500; rf.Q.value = 0.4;
    this.rainGain = ctx.createGain(); this.rainGain.gain.value = 0;
    rs.connect(rf); rf.connect(this.rainGain); this.rainGain.connect(this.master); rs.start();
    const r = mulberry32(77), sc = [0, 2, 4, 7, 9, 12, 14, 16]; let cur = 3; this.mel = [];
    for (let b = 0; b < 8; b++) { const bar = []; for (let s = 0; s < 16; s++) { if (r() < (s % 4 === 0 ? 0.75 : s % 2 === 0 ? 0.45 : 0.12)) { cur = clamp(cur + Math.floor(r() * 5) - 2, 0, sc.length - 1); bar.push(sc[cur]); } else bar.push(-1); } this.mel.push(bar); }
    this.nextNote = ctx.currentTime + 0.3;
  },
  setOn(v) { this.on = v; if (this.master) this.master.gain.setTargetAtTime(v ? 0.8 : 0, this.ctx.currentTime, 0.05); },
  tone(f, dur, o = {}) {
    const ctx = this.ctx; if (!ctx) return; const t = ctx.currentTime + (o.delay || 0);
    const osc = ctx.createOscillator(); osc.type = o.type || 'sine'; osc.frequency.setValueAtTime(f, t);
    if (o.to) osc.frequency.exponentialRampToValueAtTime(o.to, t + dur);
    const g = ctx.createGain(), v = o.vol === undefined ? 0.25 : o.vol;
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(v, t + (o.attack || 0.008)); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    osc.connect(g); g.connect(o.dest || this.sfxOut || this.sfx); osc.start(t); osc.stop(t + dur + 0.03);
  },
  noise(dur, o = {}) {
    const ctx = this.ctx; if (!ctx) return; const t = ctx.currentTime + (o.delay || 0);
    const src = ctx.createBufferSource(); src.buffer = this.noiseBuf; src.loop = true;
    const f = ctx.createBiquadFilter(); f.type = o.filter || 'lowpass'; f.frequency.setValueAtTime(o.freq || 800, t);
    if (o.to) f.frequency.exponentialRampToValueAtTime(o.to, t + dur); f.Q.value = o.q || 0.8;
    const g = ctx.createGain(), v = o.vol === undefined ? 0.3 : o.vol;
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(v, t + (o.attack || 0.005)); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    src.connect(f); f.connect(g); g.connect(o.dest || this.sfxOut || this.sfx); src.start(t, Math.random() * 1.5); src.stop(t + dur + 0.03);
  },
  coin() { this.tone(1318, 0.09, { type: 'square', vol: 0.11 }); this.tone(1760, 0.22, { type: 'square', vol: 0.11, delay: 0.07 }); },
  coinBig() { [1047, 1319, 1568, 2093].forEach((f, i) => this.tone(f, 0.16, { type: 'triangle', vol: 0.17, delay: i * 0.06 })); },
  pay() { this.tone(880, 0.08, { type: 'triangle', vol: 0.15 }); this.tone(659, 0.14, { type: 'triangle', vol: 0.15, delay: 0.07 }); },
  ring() { [784, 988, 1175, 988, 1319, 1175].forEach((f, i) => this.tone(f, 0.13, { type: 'square', vol: 0.1, delay: i * 0.12 })); },
  pickup() { this.tone(660, 0.07, { type: 'sine', vol: 0.2, to: 990 }); },
  jump() { this.tone(300, 0.16, { type: 'sine', vol: 0.15, to: 620 }); },
  land() { this.noise(0.1, { freq: 300, vol: 0.18 }); },
  step(s) { if (s === 'water') this.noise(0.12, { filter: 'bandpass', freq: 1800, q: 1.2, vol: 0.1 }); else if (s === 'stone') this.noise(0.04, { filter: 'highpass', freq: 2200, vol: 0.045 }); else if (s === 'snow') this.noise(0.09, { filter: 'bandpass', freq: 3200, q: 0.6, vol: 0.05 }); else this.noise(0.06, { filter: 'bandpass', freq: 900, q: 0.7, vol: 0.04 }); },
  splash(big) { this.noise(big ? 0.6 : 0.3, { filter: 'bandpass', freq: 2400, to: 500, q: 0.9, vol: big ? 0.4 : 0.2 }); this.tone(big ? 140 : 200, 0.2, { type: 'sine', vol: 0.12, to: 70 }); },
  boing() { this.tone(220, 0.3, { type: 'sine', vol: 0.25, to: 880 }); },
  fail() { this.tone(330, 0.16, { type: 'sawtooth', vol: 0.11, to: 220 }); this.tone(220, 0.3, { type: 'sawtooth', vol: 0.11, to: 130, delay: 0.15 }); },
  success() { [523, 659, 784, 1047].forEach((f, i) => this.tone(f, 0.14, { type: 'triangle', vol: 0.15, delay: i * 0.07 })); },
  levelup() { [659, 784, 988, 1319].forEach((f, i) => this.tone(f, 0.18, { type: 'triangle', vol: 0.16, delay: i * 0.09 })); },
  click() { this.tone(900, 0.04, { type: 'square', vol: 0.06 }); },
  alarm() { for (let i = 0; i < 3; i++) this.tone(i % 2 ? 880 : 660, 0.18, { type: 'square', vol: 0.09, delay: i * 0.18 }); },
  caught() { this.tone(520, 0.5, { type: 'sawtooth', vol: 0.17, to: 90 }); this.noise(0.3, { freq: 500, vol: 0.25 }); },
  hit() { this.noise(0.12, { freq: 400, vol: 0.3 }); this.tone(160, 0.12, { type: 'square', vol: 0.12, to: 80 }); },
  win() { [523, 659, 784, 1047, 1319, 1568].forEach((f, i) => this.tone(f, 0.3, { type: 'triangle', vol: 0.2, delay: i * 0.12 })); },
  eat() { for (let i = 0; i < 3; i++) this.noise(0.07, { filter: 'bandpass', freq: 1200, q: 2, vol: 0.14, delay: i * 0.13 }); },
  wash() { this.noise(0.9, { filter: 'highpass', freq: 3000, vol: 0.12 }); },
  burp() { this.tone(140, 0.3, { type: 'sawtooth', vol: 0.12, to: 80 }); },
  slip() { this.tone(900, 0.35, { type: 'sine', vol: 0.2, to: 1800 }); this.tone(120, 0.2, { type: 'sine', vol: 0.3, to: 50, delay: 0.35 }); },
  bang() { this.noise(0.5, { freq: 3000, to: 200, vol: 0.55 }); this.tone(90, 0.3, { type: 'square', vol: 0.2, to: 40 }); },
  cough() { this.noise(0.12, { filter: 'bandpass', freq: 700, q: 1.5, vol: 0.22 }); this.noise(0.1, { filter: 'bandpass', freq: 600, q: 1.5, vol: 0.18, delay: 0.2 }); },
  hiss() { this.noise(0.5, { filter: 'highpass', freq: 4000, vol: 0.2 }); },
  thunder() { this.noise(1.8, { freq: 180, to: 60, vol: 0.6 }); this.noise(0.25, { freq: 900, vol: 0.3 }); },
  plop() { this.tone(420, 0.12, { type: 'sine', vol: 0.2, to: 160 }); },
  pop() { this.noise(0.06, { filter: 'highpass', freq: 1500, vol: 0.25 }); this.tone(700, 0.05, { type: 'sine', vol: 0.15, to: 300 }); },
  whoosh() { this.noise(0.25, { filter: 'bandpass', freq: 500, to: 1800, q: 0.8, vol: 0.15 }); },
  horn() { this.tone(196, 0.9, { type: 'sawtooth', vol: 0.12 }); this.tone(247, 0.9, { type: 'sawtooth', vol: 0.1 }); },
  knock() { for (let i = 0; i < 3; i++) { this.tone(150, 0.07, { type: 'sine', vol: 0.3, to: 90, delay: i * 0.17 }); this.noise(0.04, { freq: 700, vol: 0.18, delay: i * 0.17 }); } },
  door() { this.noise(0.18, { freq: 500, to: 200, vol: 0.2 }); this.tone(110, 0.14, { type: 'triangle', vol: 0.2, to: 70, delay: 0.05 }); },
  glass() { this.noise(0.35, { filter: 'highpass', freq: 3500, vol: 0.35 }); for (let i = 0; i < 5; i++) this.tone(2200 + Math.random() * 2600, 0.08, { type: 'triangle', vol: 0.07, delay: 0.03 + i * 0.045 }); },
  cash() { this.tone(1047, 0.07, { type: 'square', vol: 0.09 }); this.tone(1319, 0.07, { type: 'square', vol: 0.09, delay: 0.07 }); this.noise(0.12, { filter: 'highpass', freq: 5000, vol: 0.1, delay: 0.14 }); },
  slot() { for (let i = 0; i < 6; i++) this.tone(520 + (i % 3) * 130, 0.06, { type: 'square', vol: 0.07, delay: i * 0.09 }); },
  dice() { for (let i = 0; i < 4; i++) this.noise(0.03, { filter: 'highpass', freq: 2500, vol: 0.12, delay: i * 0.08 + Math.random() * 0.03 }); },
  gulp() { this.tone(180, 0.09, { type: 'sine', vol: 0.2, to: 90 }); this.tone(170, 0.09, { type: 'sine', vol: 0.18, to: 85, delay: 0.22 }); },
  applause() { for (let i = 0; i < 14; i++) this.noise(0.05, { filter: 'bandpass', freq: 1400 + Math.random() * 900, q: 1.2, vol: 0.09, delay: i * 0.06 + Math.random() * 0.03 }); },
  heartbeat() { this.tone(60, 0.1, { type: 'sine', vol: 0.35, to: 40 }); this.tone(55, 0.1, { type: 'sine', vol: 0.28, to: 38, delay: 0.2 }); },
  ferry() { this.tone(98, 1.6, { type: 'sawtooth', vol: 0.16 }); this.tone(147, 1.6, { type: 'sawtooth', vol: 0.1 }); },
  dog() { this.tone(320, 0.09, { type: 'sawtooth', vol: 0.2, to: 180 }); this.tone(300, 0.1, { type: 'sawtooth', vol: 0.2, to: 160, delay: 0.16 }); },
  cat() { this.tone(620, 0.4, { type: 'triangle', vol: 0.16, to: 880 }); this.tone(880, 0.3, { type: 'triangle', vol: 0.12, to: 560, delay: 0.38 }); },

  // --- встроенные сэмплы: ленивое декодирование, кэш с ограничением ---
  decode(key) {
    if (this.dec[key]) return this.dec[key];
    if (!HAS_ASSETS || !ASSETS.a[key] || !this.ctx) return Promise.resolve(null);
    let ab; try { ab = b64bytes(ASSETS.a[key]).buffer; } catch (e) { return Promise.resolve(null); }
    const pr = new Promise(res => {
      let done = false;
      const ok = b => { if (done) return; done = true; this.bufs[key] = b; this.trim(key); res(b); };
      const bad = () => { if (done) return; done = true; res(null); };
      try { const p = this.ctx.decodeAudioData(ab, ok, bad); if (p && p.then) p.then(ok, bad); } catch (e) { bad(); }
    });
    this.dec[key] = pr; return pr;
  },
  trim(key) {
    const c = key.charCodeAt(0);
    const list = c === 109 ? this.mk : c === 97 ? this.ak : this.vk, cap = c === 109 ? 2 : c === 97 ? 4 : 70;
    if (list.indexOf(key) < 0) list.push(key);
    while (list.length > cap) { const k = list.shift(); if (k !== this.curMus && !this.ambs[k]) { delete this.bufs[k]; delete this.dec[k]; } else list.push(k); }
  },
  play(key, o) {
    const ctx = this.ctx; if (!ctx || !this.on || !HAS_ASSETS || !ASSETS.a[key]) return;
    o = o || {}; const t0 = ctx.currentTime;
    const go = b => { if (b && ctx.state !== 'closed' && (!o.wait || ctx.currentTime - t0 < o.wait)) this._start(b, o); };
    const b = this.bufs[key]; if (b) { go(b); return; }
    this.decode(key).then(go);
  },
  _start(buf, o) {
    const ctx = this.ctx, t = ctx.currentTime + (o.delay || 0), src = ctx.createBufferSource();
    src.buffer = buf; src.playbackRate.value = o.rate || 1;
    let node = src;
    if (o.lp) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = o.lp; node.connect(f); node = f; }
    if (o.pan && ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = clamp(o.pan, -1, 1); node.connect(p); node = p; }
    const g = ctx.createGain(); g.gain.value = o.vol === undefined ? 1 : o.vol;
    node.connect(g); g.connect(o.dest || this.vox);
    this.active++; src.onended = () => { this.active--; if (o.onEnd) o.onEnd(); };
    src.start(t);
    if (o.duck) this.duckT = Math.max(this.duckT, buf.duration / (o.rate || 1) + 0.3);
  },
  // позиция источника относительно игрока: громкость, панорама, приглушение
  spatial(x, z, max) {
    const pl = typeof PL !== 'undefined' ? PL : null; if (!pl || x === undefined || x === null) return { d: 0, vol: 1, pan: 0, lp: 0 };
    const dx = x - pl.x, dz = z - pl.z, d = Math.hypot(dx, dz), m = max || 26;
    if (d > m) return null;
    const yaw = typeof CAM !== 'undefined' ? CAM.yaw : 0, k = d > 0.01 ? 1 / d : 0;
    return { d, vol: Math.pow(1 - d / m, 1.5), pan: clamp((dx * Math.cos(yaw) - dz * Math.sin(yaw)) * k, -1, 1) * 0.75, lp: d < 4 ? 0 : Math.max(2600, 15000 - d * 520) };
  },
  // голос в точке мира
  voice(key, x, z, o) {
    o = o || {}; if (!this.ctx || !this.on) return;
    const sp = this.spatial(x, z, o.max || 26); if (!sp) return;
    if (this.active >= 7 && !o.force) return;
    this.play(key, { vol: (o.vol === undefined ? 1 : o.vol) * sp.vol, rate: o.rate || 1, pan: sp.pan, lp: sp.lp, dest: this.vox, wait: 0.5, duck: o.duck });
  },
  // тембр персонажа: роль/тип/кент + небольшой сдвиг высоты и темпа, чтобы каждый звучал по-своему
  voiceProfile(n) {
    const rt = !!(n.h || n.mesh || n.g);
    if (rt && n._vox) return n._vox;
    const nm = n.name || (n.def && n.def.name) || (n.person && n.person.name) || '';
    let key = VOX_ROLE[n.role];
    if (!key && n.role === 'kent') key = VOX_KENT[n.kent || (n.def && n.def.kent)];
    if (!key) {
      const t = n.type || (n.def && n.def.type) || (n.person && n.person.type), alt = VOX_ALT[t];
      key = alt ? alt[voxHash(nm + t) % alt.length] : VOX_TYPE[t];
    }
    if (!key) { const all = voxFemale(nm) ? VOX_F : VOX_M; key = all[voxHash(nm) % all.length]; }
    const h = voxHash(nm + '|' + key + '|' + (n.id || ''));
    const p = { v: key, rate: Math.pow(2, ((h % 9) - 4) * 0.045) * (0.97 + ((h >>> 4) % 8) * 0.01), vol: 0.82 + ((h >>> 8) % 5) * 0.05, last: -9, n: 0 };
    if (rt) n._vox = p;
    return p;
  },
  // реплика персонажа: подбор клипа по смыслу текста
  bark(n, text, o) {
    if (!this.ctx || !this.on || !HAS_ASSETS || typeof VOX === 'undefined' || !n) return;
    const p = this.voiceProfile(n); if (!p) return;
    const now = this.ctx.currentTime; o = o || {};
    if (now - p.last < (o.dlg ? 0.75 : 2.2) || (!o.dlg && now - this.lastBark < 0.4)) return;
    const v = VOX[p.v]; if (!v) return;
    const h = voxHash(text) + p.n++;
    let list = v[intentOf(text)] || v.ask || v.greet; if (!list) { const ks = Object.keys(v); list = v[ks[h % ks.length]]; }
    const key = list[h % list.length];
    p.last = now; this.lastBark = now;
    this.voice(key, n.x, n.z, { rate: p.rate * (o.rate || 1), vol: p.vol * (o.vol || 1), force: !!o.dlg, duck: !!o.dlg });
  },
  // голос рассказчика (не в пространстве)
  narr(key) { if (!this.ctx || !this.on) return; this.play('narr_' + key, { vol: 1.1, dest: this.vox, duck: true, wait: 0.8 }); },
  // звуковой эффект по имени в точке мира (процедурный, с затуханием по расстоянию)
  sample(key, x, z, o) { this.effect(SFX_FALLBACK[key] || key, x, z, o); },
  effect(name, x, z, o) {
    const f = SFX_MAP[name]; if (!f || !this.ctx || !this.on) return;
    let vol = (o && o.vol) || 1, pan = 0;
    if (x !== undefined && x !== null) { const sp = this.spatial(x, z, (o && o.max) || 45); if (!sp) return; vol *= sp.vol; pan = sp.pan; }
    const ctx = this.ctx, g = ctx.createGain(); g.gain.value = vol;
    let out = g; if (pan && ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = pan; g.connect(p); out = p; }
    out.connect(this.sfx);
    const prev = this.sfxOut; this.sfxOut = g;
    try { this[f](); } finally { this.sfxOut = prev; }
  },
  // музыка: плавный переход между дорожками
  music(name) {
    if (!HAS_ASSETS || !this.ctx) return;
    if (name === this.curMus) return;
    this.curMus = name; const ctx = this.ctx, now = ctx.currentTime, old = this.musNode; this.musNode = null;
    if (old) { old.g.gain.cancelScheduledValues(now); old.g.gain.setTargetAtTime(0, now, 0.7); try { old.src.stop(now + 4); } catch (e) {} }
    if (!name || !this.musicOn) return;
    this.decode(name).then(buf => {
      if (!buf || this.curMus !== name || !this.ctx) return;
      const c = this.ctx, t = c.currentTime, src = c.createBufferSource(), g = c.createGain();
      src.buffer = buf; src.loop = true; g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(1, t + 2.2);
      src.connect(g); g.connect(this.mus); src.start(t);
      this.musNode = { src, g };
    });
  },
  // эмбиент: громкость 0..1 — синтез (шумовые подложки + случайные события)
  ambInit() {
    const ctx = this.ctx; this.ambG = {}; this.ambV = {};
    for (const k of AMB_KEYS) { const g = ctx.createGain(); g.gain.value = 0; g.connect(this.amb); this.ambG[k] = g; this.ambV[k] = 0; }
    const bed = (k, type, freq, q, vol) => {
      const s = ctx.createBufferSource(); s.buffer = this.noiseBuf; s.loop = true;
      const f = ctx.createBiquadFilter(); f.type = type; f.frequency.value = freq; f.Q.value = q;
      const g = ctx.createGain(); g.gain.value = vol; s.connect(f); f.connect(g); g.connect(this.ambG[k]); s.start(0, Math.random());
      return { f, g };
    };
    this.ambBed = { amb_forest: bed('amb_forest', 'lowpass', 520, 0.3, 0.045), amb_sea: bed('amb_sea', 'bandpass', 700, 0.5, 0.1), amb_city: bed('amb_city', 'lowpass', 210, 0.4, 0.15), amb_fire: bed('amb_fire', 'lowpass', 280, 0.5, 0.1) };
  },
  setAmb(key, v) {
    if (!this.ambG) this.ambInit();
    this.ambV[key] = v; this.ambG[key].gain.setTargetAtTime(v, this.ctx.currentTime, 0.5);
  },
  ambTick(dt) {
    if (!this.ambG) return;
    const g = this.ambG, r = Math.random, now = this.ctx.currentTime;
    // лес: птицы
    if (this.ambV.amb_forest > 0.03 && r() < dt * 1.5) { const f = 2100 + r() * 2700, n = 2 + Math.floor(r() * 4), v = 0.025 + r() * 0.035; for (let i = 0; i < n; i++) this.tone(f * (0.9 + r() * 0.2), 0.07, { type: 'sine', vol: v, delay: i * (0.09 + r() * 0.05), to: f * (0.8 + r() * 0.45), dest: g.amb_forest }); }
    // ночь: сверчки, лягушки, сова
    if (this.ambV.amb_night > 0.03) {
      this.crT = (this.crT || 0) - dt;
      if (this.crT <= 0) { this.crT = 0.45 + r() * 1.3; const f = 4100 + r() * 1000, n = 3 + Math.floor(r() * 5); for (let i = 0; i < n; i++) this.tone(f, 0.035, { type: 'sine', vol: 0.016, delay: i * 0.06, dest: g.amb_night }); }
      if (r() < dt * 0.3) { const f = 150 + r() * 70, n = 2 + Math.floor(r() * 3); for (let i = 0; i < n; i++) this.tone(f, 0.09, { type: 'sawtooth', vol: 0.022, delay: i * 0.17, to: f * 0.7, dest: g.amb_night }); }
      if (r() < dt * 0.05) { this.tone(340, 0.35, { vol: 0.04, to: 300, dest: g.amb_night }); this.tone(300, 0.5, { vol: 0.035, delay: 0.5, to: 270, dest: g.amb_night }); }
    }
    // море: прибой и чайки
    if (this.ambV.amb_sea > 0.03) {
      const b = this.ambBed.amb_sea, w = 0.5 + 0.5 * Math.sin(now * 0.75), w2 = 0.5 + 0.5 * Math.sin(now * 0.31 + 1.3);
      b.g.gain.setTargetAtTime(0.04 + 0.2 * w * (0.6 + 0.4 * w2), now, 0.3); b.f.frequency.setTargetAtTime(450 + 900 * w, now, 0.4);
      if (r() < dt * 0.07) for (let i = 0; i < 3; i++) this.tone(1500, 0.22, { type: 'triangle', vol: 0.03, delay: i * 0.3, to: 950, dest: g.amb_sea });
    }
    // город: далёкие машины и гудки
    if (this.ambV.amb_city > 0.03) { if (r() < dt * 0.3) this.noise(2.5, { filter: 'bandpass', freq: 300, to: 180, q: 0.6, vol: 0.045, attack: 1.0, dest: g.amb_city }); if (r() < dt * 0.04) this.tone(330 + r() * 120, 0.35, { type: 'sawtooth', vol: 0.01, dest: g.amb_city }); }
    // костёр: треск
    if (this.ambV.amb_fire > 0.03 && r() < dt * 9) this.noise(0.02 + r() * 0.03, { filter: 'highpass', freq: 1800 + r() * 2500, vol: 0.05 + r() * 0.1, delay: r() * 0.1, dest: g.amb_fire });
  },
  // двигатель машины: rpm 0..1
  engine(on, rpm) {
    const ctx = this.ctx; if (!ctx) return;
    if (!this.eng) {
      if (!on) return;
      const o = ctx.createOscillator(), o2 = ctx.createOscillator(), f = ctx.createBiquadFilter(), g = ctx.createGain();
      o.type = 'sawtooth'; o2.type = 'square'; f.type = 'lowpass'; f.frequency.value = 300; g.gain.value = 0;
      o.connect(f); o2.connect(f); f.connect(g); g.connect(this.sfx); o.start(); o2.start(); this.eng = { o, o2, f, g };
    }
    const e = this.eng, t = ctx.currentTime; rpm = clamp(rpm || 0, 0, 1);
    if (!on) { e.g.gain.setTargetAtTime(0, t, 0.15); return; }
    const f0 = 38 + rpm * 95;
    e.o.frequency.setTargetAtTime(f0, t, 0.08); e.o2.frequency.setTargetAtTime(f0 * 0.5, t, 0.08);
    e.f.frequency.setTargetAtTime(260 + rpm * 900, t, 0.1); e.g.gain.setTargetAtTime(0.05 + rpm * 0.06, t, 0.1);
  },
  update(dt, st) {
    const ctx = this.ctx; if (!ctx) return; const now = ctx.currentTime;
    if (st.chase) { this.sirenT -= dt; if (this.sirenT <= 0) { this.sirenT = st.police ? 0.55 : 0.42; this.sirenPh ^= 1; this.tone(st.police ? (this.sirenPh ? 620 : 780) : (this.sirenPh ? 740 : 587), 0.4, { type: 'sawtooth', vol: 0.07 }); } } else this.sirenT = 0;
    this.rainGain.gain.setTargetAtTime((st.rain || 0) * 0.2, now, 0.3);
    if (this.duckT > 0) this.duckT -= dt;
    if (HAS_ASSETS) {
      this.music(this.musicOn ? (st.music || null) : null);
      this.mus.gain.setTargetAtTime(this.musicOn ? (st.musVol === undefined ? 0.5 : st.musVol) * (this.duckT > 0 ? 0.35 : 1) : 0, now, 0.3);
      const a = st.amb || {}; for (const k of AMB_KEYS) this.setAmb(k, this.on ? (a[k] || 0) : 0);
      this.ambTick(dt);
      return;
    }
    this.mus.gain.setTargetAtTime(this.musicOn ? (st.night ? 0.15 : 0.19) : 0, now, 0.4);
    if (!this.musicOn) { this.nextNote = now + 0.1; return; }
    if (this.nextNote < now - 0.3) this.nextNote = now + 0.05;
    const spb = st.night ? 0.19 : 0.155;
    while (this.nextNote < now + 0.2) { this.playStep(this.step16, this.nextNote, st.night); this.nextNote += spb; this.step16 = (this.step16 + 1) % 128; }
  },
  playStep(s, t, night) {
    const bar = (s >> 4) & 7, st = s & 15, ch = (night ? CH_N : CH_D)[bar], d = Math.max(0, t - this.ctx.currentTime), dest = this.mus;
    if (st === 0 || st === 6 || st === 8 || st === 14) this.tone(mtof(ch[0] - 12), 0.2, { type: 'triangle', vol: night ? 0.15 : 0.2, delay: d, dest });
    if (st % 4 === 2) for (const n of ch) this.tone(mtof(n + 12), 0.1, { type: 'sine', vol: 0.045, delay: d, dest });
    const m = this.mel[bar][st];
    if (m >= 0 && (!night || st % 2 === 0)) this.tone(mtof(72 + m), night ? 0.3 : 0.14, { type: 'square', vol: night ? 0.028 : 0.032, delay: d, dest, attack: 0.01 });
    if (!night && st % 2 === 0) this.noise(0.03, { filter: 'highpass', freq: 7000, vol: 0.02, delay: d, dest });
    if (st === 0 || st === 8) this.tone(110, 0.12, { type: 'sine', vol: night ? 0.1 : 0.2, to: 45, delay: d, dest });
  },
};
