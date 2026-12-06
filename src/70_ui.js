// ===== Интерфейс: HUD, диалоги, Чёртофон, звонки, экраны =====
// Игра общается с игроком только через эти функции (см. CONTRACT.md): toast, notify, setPrompt, dialog, ask,
// addPhoneTab, openPhone, closePhone, phoneBadge, callIncoming, fade, showMap, settingsOpen, gameOverScreen, winScreen.
const UI = { block: false, over: false, dlg: null, call: null, phoneOpen: false, tab: 'me', tabs: [], prompt: '', hudT: 0, mapT: 0, map: null, mapWorld: null, chipHtml: '', invHtml: '', sound: true, music: true, gfx: true };
const $ = id => document.getElementById(id);
const esc = s => String(s === undefined || s === null ? '' : s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const pad2 = n => (n < 10 ? '0' : '') + n;
const WEATHER_ICO = { clear: '☀️', cloudy: '⛅', rain: '🌧️', storm: '⛈️', snow: '🌨️', fog: '🌫️' };
const SPOT_LABEL = { board: 'доска объявлений', ferry: 'паром', fish: 'рыбачить', camp: 'костёр', home: 'дом', boat: 'катер', bar: 'бар', club: 'клуб', mall: 'ТЦ', bath: 'баня', slots: 'игровые автоматы', square: 'площадь', bench: 'отдохнуть', beach: 'пляж', forest: 'лес', lake: 'озеро', work: 'работа', switch: 'щиток', shop: 'магазин', garage: 'гараж', lawyer: 'адвокат', door: 'постучать в дверь', hideout: 'укрытие', bank: 'банк', sport: 'спортплощадка', market: 'рынок', table: 'стол', dance: 'танцпол', pool: 'бильярд', darts: 'дартс', hookah: 'кальян', tv: 'телевизор', egg: 'пасхалка', darknet: 'даркнет-терминал', event: 'событие', animal: 'животное' };
const JOB_NAME = { office: 'офис', taxi: 'такси', fish: 'рыбалка', amb: 'скорая', bus: 'автобус' };

function toast(text, kind) {
  const box = $('toasts'); if (!box) return;
  // одинаковое сообщение не дублируется, пока висит на экране
  for (const c of box.children) if (c.textContent === text) return;
  const el = document.createElement('div'); el.className = 'toast ' + (kind || ''); el.textContent = text;
  box.appendChild(el); while (box.children.length > 5) box.removeChild(box.firstChild);
  setTimeout(() => { el.classList.add('out'); setTimeout(() => { if (el.parentNode) el.parentNode.removeChild(el); }, 420); }, 3800);
}
function notify(title, text, kind) {
  const el = document.createElement('div'); el.className = 'banner ' + (kind || ''); el.innerHTML = '<b></b><span></span>';
  el.firstChild.textContent = title; el.lastChild.textContent = text || '';
  document.body.appendChild(el);
  setTimeout(() => { el.classList.add('out'); setTimeout(() => { if (el.parentNode) el.parentNode.removeChild(el); }, 520); }, 2800);
  if (kind === 'bad') Snd.fail(); else if (kind === 'good') Snd.success(); else Snd.click();
}
function setPrompt(text) {
  text = text || ''; if (text === UI.prompt) return; UI.prompt = text;
  const p = $('prompt'); if (!p) return; p.classList.toggle('hidden', !text); if (text) p.textContent = text;
}
function syncBlock() {
  const help = $('help');
  UI.block = !!(UI.dlg || UI.call || UI.phoneOpen || UI.over || (help && !help.classList.contains('hidden')));
  if (UI.block) freeMouse(); else grabMouse();
}

// ===== Диалоги =====
function dialog(o) {
  const box = $('dialog'); if (!box) return;
  if (!o) { box.classList.add('hidden'); UI.dlg = null; syncBlock(); return; }
  UI.dlg = o; o.opts = o.opts || [];
  $('dlg-name').textContent = o.name || ''; $('dlg-text').textContent = o.text || '';
  const opts = $('dlg-opts'); opts.innerHTML = '';
  o.opts.forEach((op, i) => {
    const b = document.createElement('button'); b.innerHTML = '<b>' + (i + 1) + '</b><span></span>'; b.lastChild.textContent = op.t;
    if (op.dis) { b.classList.add('dis'); if (op.tip) b.title = op.tip; }
    b.addEventListener('click', () => dlgKey(i));
    opts.appendChild(b);
  });
  box.classList.remove('hidden'); syncBlock();
  if (o.npc && o.text) Snd.bark(o.npc, o.text, { dlg: true });
  // ИИ-режим: ответ персонажа приходит из модели и заменяет заготовленный текст
  if (o.ai && o.npc && typeof LLM !== 'undefined' && LLM.on && typeof LLM.say === 'function') {
    const d = o, base = o.text || '';
    LLM.say(o.npc, o.ai.player || '', o.ai.intent || 'talk').then(reply => {
      if (UI.dlg !== d) return;
      if (reply) { d.text = reply; $('dlg-text').textContent = reply; } else $('dlg-text').textContent = base;
    }).catch(() => {});
  }
}
function ask(title, text, opts) { dialog({ name: title, text, opts: opts || [{ t: 'Понятно', fn: () => dialog(null) }] }); }
function dlgKey(i) {
  const o = UI.dlg; if (!o || !o.opts || !o.opts[i]) return false;
  const op = o.opts[i]; if (op.dis) { Snd.fail(); return true; }
  Snd.click(); if (op.fn) op.fn(); return true;
}

// ===== Чёртофон =====
function addPhoneTab(id, name, render) {
  const t = UI.tabs.find(x => x.id === id);
  if (t) { t.name = name; t.render = render; } else UI.tabs.push({ id, name, render });
}
function renderPhone() {
  const tabs = document.querySelector('#ph-full .ph-tabs'); if (!tabs) return;
  tabs.innerHTML = '';
  if (!UI.tabs.some(t => t.id === UI.tab)) UI.tab = UI.tabs.length ? UI.tabs[0].id : '';
  UI.tabs.forEach(t => {
    const b = document.createElement('button'); b.textContent = t.name; if (t.id === UI.tab) b.className = 'on';
    b.addEventListener('click', () => { UI.tab = t.id; Snd.click(); renderPhone(); });
    tabs.appendChild(b);
  });
  const body = $('ph-body'); body.innerHTML = '';
  const t = UI.tabs.find(x => x.id === UI.tab);
  if (t) { try { t.render(body); } catch (e) { body.textContent = 'Ошибка вкладки: ' + e.message; console.error(e); } }
}
function openPhone(tab) {
  if (UI.over) return;
  if (tab) UI.tab = tab;
  UI.phoneOpen = true; $('phone').classList.remove('mini'); Snd.click(); renderPhone(); syncBlock();
}
function closePhone() { UI.phoneOpen = false; $('phone').classList.add('mini'); syncBlock(); }
function phoneBadge(n) { const b = $('ph-badge'); if (!b) return; b.textContent = n; b.classList.toggle('zero', !n); }
function showMap() { openPhone('map'); }
function settingsOpen() { openPhone('set'); }

// ===== Звонок =====
function callIncoming(o) {
  const box = $('call'); if (!box || UI.over) return;
  if (UI.call) callEnd();
  UI.call = o; o.max = o.timer || 20; o.t = o.max;
  $('call-name').textContent = o.name || 'Звонок'; $('call-sum').textContent = o.text || '';
  const btns = box.querySelector('.call-btns'); btns.innerHTML = '';
  (o.opts || []).forEach((op, i) => {
    const b = document.createElement('button'); b.innerHTML = '<b>' + (i + 1) + '</b><span></span>'; b.lastChild.textContent = op.t;
    b.addEventListener('click', () => callPick(i)); btns.appendChild(b);
  });
  box.classList.remove('hidden'); $('phone').classList.add('ring'); Snd.ring(); syncBlock();
}
function callPick(i) {
  const o = UI.call; if (!o || !o.opts || !o.opts[i]) return false;
  const fn = o.opts[i].fn; callEnd(); Snd.click(); if (fn) fn(); return true;
}
function callEnd(missed) {
  const o = UI.call; if (!o) return;
  UI.call = null; $('call').classList.add('hidden'); $('phone').classList.remove('ring'); syncBlock();
  if (missed && o.onMiss) o.onMiss();
}

// ===== Экраны конца и затемнение =====
function showEnd(title, text, stats, over) {
  UI.over = true;
  if (UI.dlg) dialog(null);
  if (UI.call) callEnd();
  if (UI.phoneOpen) closePhone();
  $('win-title').textContent = title; $('win-text').textContent = text;
  const st = $('win-stats'); st.innerHTML = '';
  for (const k in (stats || {})) { const d = document.createElement('div'); d.innerHTML = '<b></b><span></span>'; d.firstChild.textContent = stats[k]; d.lastChild.textContent = k; st.appendChild(d); }
  $('btn-continue').classList.toggle('hidden', !!over); $('btn-again').textContent = over ? 'Начать заново' : 'Сыграть ещё раз';
  $('win').classList.remove('hidden'); syncBlock();
}
function gameOverScreen(title, text, stats) { showEnd(title, text, stats, true); Snd.fail(); UI.musOver = 'mus_sad'; }
function winScreen(title, text, stats) { showEnd(title, text, stats, false); Snd.win(); UI.musOver = 'mus_win'; }
function fade(on, cb) {
  const f = $('fade'); if (f) f.style.opacity = on ? 1 : 0;
  if (on) setTimeout(() => { if (cb) cb(); }, 650); else if (cb) cb();
}

// ===== HUD =====
function setText(id, v) { const el = $(id); if (el && el.textContent !== String(v)) el.textContent = v; }
function clockText() { const lt = localTime(), hh = Math.floor(lt * 24) % 24, mm = Math.floor(lt * 1440) % 60; return pad2(hh) + ':' + pad2(mm); }
function hudRefresh() {
  if (G.state !== 'play') return;
  const bal = typeof balance === 'function' ? balance() : G.cash + (G.bank || 0), debt = typeof totalDebt === 'function' ? totalDebt() : 0;
  const sm = Math.round(typeof smell === 'function' ? smell() : Math.max(G.odor || 0, G.hang || 0));
  setText('h-cash', fmt(bal)); setText('h-debt', fmt(debt)); setText('h-devil', Math.round(G.devil || 0)); setText('h-human', Math.round(G.human || 0));
  setText('h-known', G.known || 0); setText('h-smell', sm); setText('h-day', 'День ' + dayOf()); setText('h-time', clockText()); setText('h-weather', WEATHER_ICO[G.weather.kind] || '');
  setText('ph-clock', clockText());
  const smEl = $('h-smell'); if (smEl && smEl.parentNode) smEl.parentNode.classList.toggle('bad', sm >= 60);
  const st = $('h-stam'); if (st) { st.style.width = clamp(PL.stam, 0, 100) + '%'; st.classList.toggle('low', PL.stam < 20); }
  const chips = [];
  if (PL.hidden) chips.push(['green', 'Спрятался']);
  if (PL.swim) chips.push(['blue', 'Плыву']);
  if (PL.crouch) chips.push(['', 'Присел']);
  if (sm >= 60) chips.push(['red', 'От тебя воняет']); else if (sm >= 30) chips.push(['gold', 'Запашок']);
  if (G.job) chips.push(['blue', 'Работа: ' + (JOB_NAME[G.job] || G.job)]);
  if (G.wanted > 0) chips.push(['red', 'Погоня!']);
  const html = chips.map(c => '<span class="chip ' + c[0] + '">' + esc(c[1]) + '</span>').join('');
  if (html !== UI.chipHtml) { UI.chipHtml = html; $('h-status').innerHTML = html; }
  const inv = HOTBAR.map((k, i) => { const it = ITEMS[k], n = (G.inv && G.inv[k]) || 0; return '<span class="inv" style="' + (i === G.slot ? 'outline:2px solid #4cc9f0;' : '') + (n ? '' : 'opacity:.45') + '">' + (i + 1) + ' ' + it.icon + (n > 1 ? ' ×' + n : '') + '</span>'; }).join('');
  if (inv !== UI.invHtml) { UI.invHtml = inv; $('h-inv').innerHTML = inv; }
  const heat = $('h-heat'); if (heat) heat.classList.toggle('hidden', !(G.wanted > 0));
}

// ===== Карта острова: рисуется один раз при сборке мира =====
function buildMapCanvas() {
  const N = 256, cv = document.createElement('canvas'); cv.width = cv.height = N;
  const g = cv.getContext('2d'), img = g.createImageData(N, N), d = img.data, half = W.HALF;
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
    const x = -half + (i + 0.5) / N * half * 2, z = -half + (j + 0.5) / N * half * 2, h = heightAt(x, z), s = surfAt(x, z);
    let r, gg, b;
    if (h < -0.05) { const k = clamp(-h / 6, 0, 1); r = 126 - 60 * k; gg = 200 - 70 * k; b = 227 - 50 * k; if (onIce(x, z)) { r = 222; gg = 238; b = 246; } }
    else if (s & S_SAND) { r = 226; gg = 208; b = 160; }
    else if (s & (S_PATH | S_SQUARE)) { r = 198; gg = 174; b = 134; }
    else if (s & S_ROCK) { r = 150; gg = 146; b = 140; }
    else if (s & S_FIELD) { r = 214; gg = 190; b = 96; }
    else { const k = clamp((h - 1) / 30, 0, 1); r = 122 + 56 * k; gg = 174 - 18 * k; b = 94 + 40 * k; if (s & S_MUD) { r = 112; gg = 122; b = 92; } }
    const o = (j * N + i) * 4; d[o] = r; d[o + 1] = gg; d[o + 2] = b; d[o + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  const k = N / (half * 2);
  g.fillStyle = '#a85a2a';
  for (const b of W.boxes) g.fillRect((b.x0 + half) * k, (b.z0 + half) * k, Math.max(1.5, (b.x1 - b.x0) * k), Math.max(1.5, (b.z1 - b.z0) * k));
  UI.map = cv; UI.mapWorld = W;
}
function mapMarkers(g, sc, cx, cz) {   // cx, cz — мировые координаты центра карты на холсте
  const put = (x, z, col, r) => { g.fillStyle = col; g.beginPath(); g.arc(cx + (x - PL.x) * sc, cz + (z - PL.z) * sc, r, 0, TAU); g.fill(); };
  for (const n of W.npcs) put(n.x, n.z, n.role === 'lender' ? '#ffd166' : '#4cc9f0', 2.2);
  const npcs = call('npcs'); if (npcs) for (const n of npcs) if (!n.def) put(n.x, n.z, '#ffffff', 1.6);
  for (const s of W.spots) if (s.kind === 'ferry' || s.kind === 'home' || s.kind === 'camp') put(s.x, s.z, s.kind === 'ferry' ? '#1e88e5' : s.kind === 'home' ? '#2bb673' : '#ff8a3c', 3);
}
function drawMinimap() {
  const cv = $('minimap'); if (!cv || !UI.map || UI.mapWorld !== W) return;
  const g = cv.getContext('2d'), S = cv.width, R = S / 2, half = W.HALF, N = UI.map.width, sc = R / 85, f = sc * 2 * half / N;
  g.save(); g.clearRect(0, 0, S, S); g.beginPath(); g.arc(R, R, R, 0, TAU); g.clip();
  g.fillStyle = '#7ec8e3'; g.fillRect(0, 0, S, S);
  g.translate(R, R); g.rotate(CAM.yaw);
  g.drawImage(UI.map, -(PL.x + half) * sc, -(PL.z + half) * sc, N * f, N * f);
  mapMarkers(g, sc, 0, 0);
  g.restore();
  g.fillStyle = '#c1121f'; g.strokeStyle = '#fff'; g.lineWidth = 2;
  g.beginPath(); g.moveTo(R, R - 8); g.lineTo(R + 6, R + 6); g.lineTo(R, R + 2); g.lineTo(R - 6, R + 6); g.closePath(); g.fill(); g.stroke();
}
function drawFullMap(cv) {
  const g = cv.getContext('2d'), S = cv.width, half = W.HALF, N = UI.map.width, k = S / (half * 2), sc = S / (half * 2);
  g.drawImage(UI.map, 0, 0, S, S);
  g.save(); g.translate((PL.x + half) * k, (PL.z + half) * k); mapMarkers(g, sc, 0, 0); g.restore();
  g.fillStyle = '#c1121f'; g.strokeStyle = '#fff'; g.lineWidth = 2;
  g.beginPath(); g.arc((PL.x + half) * k, (PL.z + half) * k, 5, 0, TAU); g.fill(); g.stroke();
}

function updateUI(dt) {
  if (UI.call) {
    const o = UI.call; o.t -= dt;
    const bar = document.querySelector('#call-timer div'); if (bar) bar.style.width = clamp(o.t / o.max, 0, 1) * 100 + '%';
    if (o.t <= 0) callEnd(true);
  }
  UI.hudT -= dt; if (UI.hudT <= 0) { UI.hudT = 0.2; hudRefresh(); }
  UI.mapT -= dt; if (UI.mapT <= 0) { UI.mapT = 0.1; if (G.state === 'play') drawMinimap(); }
}

// ===== Кнопки и встроенные вкладки =====
function initUI() {
  const on = (id, fn) => { const el = $(id); if (el) el.addEventListener('click', () => { Snd.click(); fn(); }); };
  on('btn-sound', () => { UI.sound = !UI.sound; Snd.setOn(UI.sound); $('btn-sound').classList.toggle('off', !UI.sound); });
  on('btn-music', () => { UI.music = !UI.music; Snd.musicOn = UI.music; $('btn-music').classList.toggle('off', !UI.music); });
  on('btn-gfx', () => { UI.gfx = !UI.gfx; setGfx(UI.gfx); $('btn-gfx').classList.toggle('off', !UI.gfx); });
  on('btn-help', () => { $('help').classList.remove('hidden'); syncBlock(); });
  on('btn-help-close', () => { $('help').classList.add('hidden'); syncBlock(); });
  on('btn-again', () => { if (typeof wipeSave === 'function') wipeSave(); location.reload(); });
  on('btn-continue', () => { $('win').classList.add('hidden'); UI.over = false; syncBlock(); });
  on('ph-mini', () => openPhone());
  on('btn-start', () => { if (typeof startGame === 'function') startGame(); });
}
addPhoneTab('me', 'Профиль', body => {
  const bal = typeof balance === 'function' ? balance() : G.cash + (G.bank || 0), debt = typeof totalDebt === 'function' ? totalDebt() : 0;
  const sm = typeof smell === 'function' ? smell() : Math.max(G.odor || 0, G.hang || 0);
  const rows = [['Деньги', fmt(bal)], ['Долг', fmt(debt)], ['Чёртовость', Math.round(G.devil || 0)], ['Человечность', Math.round(G.human || 0)], ['Запах', Math.round(sm) + ' / 100'], ['Тебя знают', (G.known || 0) + ' чел.'], ['Работа', JOB_NAME[G.job] || 'нет'], ['День', dayOf()]];
  body.innerHTML = rows.map(r => '<div class="shop-item" style="margin-bottom:5px"><span>' + esc(r[0]) + '</span><b>' + esc(r[1]) + '</b></div>').join('');
  const sk = document.createElement('div'); sk.style.cssText = 'margin-top:8px;font-size:12px;color:#5b6478;font-weight:700';
  sk.textContent = Object.keys(SKILLS).map(k => SKILLS[k].icon + ' ' + SKILLS[k].name + ' ' + G.skills[k]).join(' · '); body.appendChild(sk);
  const st = document.createElement('div'); st.style.cssText = 'margin-top:8px;font-size:12px;color:#5b6478';
  st.textContent = 'Взято в долг: ' + fmt(G.stats.borrowed || 0) + ' · Возвращено: ' + fmt(G.stats.repaid || 0) + ' · Пойман: ' + (G.stats.caught || 0); body.appendChild(st);
  if (typeof profileExtra === 'function') profileExtra(body);
});
addPhoneTab('map', 'Карта', body => {
  if (UI.map) { const cv = document.createElement('canvas'); cv.width = cv.height = 280; cv.style.cssText = 'display:block;margin:0 auto 8px;border-radius:14px;width:100%;height:auto'; body.appendChild(cv); drawFullMap(cv); }
  for (const id of ISLAND_ORDER) {
    const row = document.createElement('div'); row.className = 'shop-item'; row.style.marginBottom = '5px';
    const sp = document.createElement('span'); sp.textContent = ISLANDS[id].name + (id === G.island ? ' — ты здесь' : ''); row.appendChild(sp);
    if (id !== G.island) {
      const b = document.createElement('button'); b.textContent = 'Плыть';
      b.addEventListener('click', () => { closePhone(); if (typeof ferryTo === 'function') ferryTo(id); else travel(id); });
      row.appendChild(b);
    }
    body.appendChild(row);
  }
});
addPhoneTab('set', 'Настройки', body => {
  const mk = (label, fn) => {
    const row = document.createElement('div'); row.className = 'shop-item'; row.style.marginBottom = '6px';
    const sp = document.createElement('span'); sp.textContent = label; row.appendChild(sp);
    const b = document.createElement('button'); b.textContent = 'Открыть'; b.addEventListener('click', () => { Snd.click(); fn(); }); row.appendChild(b);
    body.appendChild(row);
  };
  mk('Звук: ' + (UI.sound ? 'включён' : 'выключен'), () => $('btn-sound').click());
  mk('Музыка: ' + (UI.music ? 'включена' : 'выключена'), () => $('btn-music').click());
  mk('Графика: ' + (UI.gfx ? 'высокая' : 'простая'), () => $('btn-gfx').click());
  if (typeof LLM !== 'undefined') mk('ИИ-режим: ' + (LLM.on ? LLM.provider : 'выключен'), () => { if (typeof llmSettings === 'function') llmSettings(); });
  mk('Сохранить игру', () => { if (typeof saveGame === 'function' && saveGame()) toast('Игра сохранена', 'good'); });
  mk('Начать заново', () => ask('Начать заново?', 'Сохранение пропадёт.', [{ t: 'Да, начать сначала', fn: () => { if (typeof wipeSave === 'function') wipeSave(); location.reload(); } }, { t: 'Отмена', fn: () => dialog(null) }]));
});
