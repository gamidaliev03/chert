// ===== Подработки: такси, автобус, скорая, рыбалка =====

// описания работ
const job_JOBS = {
  taxi: { name: 'Такси', pay: 700, tip: 300, car: 'taxi', boss: 'Таксист-начальник',
    text: '«Такси у нас есть, лицензия... ну, почти. Платят 700 за смену, чаевые до 300. Через три дня — прощай.»' },
  bus: { name: 'Автобус', pay: 650, tip: 250, car: 'bus', boss: 'Диспетчер',
    text: '«Автобус ходит по маршруту, народ возит. Смена — 650, чаевые 250. Спина ваша, не моя.»' },
  amb: { name: 'Скорая помощь', pay: 900, tip: 350, car: 'ambulance', boss: 'Главврач',
    text: '«Скорая: 900 за смену, чаевые до 350. Успеешь — хорошо, не успел — тоже ничего. Ну, почти.»' },
  fish: { name: 'Рыбалка', pay: 550, tip: 250, car: null, boss: 'Рыбак-начальник',
    text: '«Рыбалка: 550 за смену, чаевые 250. Рыба сама не придёт, но улов я посчитаю.»' },
};

// состояние смены
const job_CON = { c: null, x: 0, z: 0, t: 0 };   // объявление с доски
const job_ST = {
  id: null, t: 0, pay: 0, phase: '', wait: 0, dwell: 0, timer: 0, hintT: 0,
  car: null, passenger: null, target: null, stops: [], stopI: 0, own: false, fishT: 0, fishSpot: null,
};

function job_hasMod(name) { return (typeof MODS !== 'undefined' && !!MODS[name]) ? true : false; }

// деньги: сначала экономика, иначе свой счёт
function job_earn(n, why) {
  if (n <= 0) return;
  if (job_hasMod('earn')) { call('earn', n, why); return; }
  G.cash = Math.round((G.cash || 0) + n);
  G.stats.earned = Math.round((G.stats.earned || 0) + n);
  emit('earn', n, why || '');
}

// за смену платят мало: больше базовой ставки с чаевыми не наливают
function job_addPay(sum) {
  const J = job_JOBS[job_ST.id];
  if (!J || !sum) return 0;
  const cap = J.pay + J.tip;
  const room = cap - job_ST.pay;
  if (room <= 0) return 0;
  const pay = Math.min(room, Math.round(sum));
  job_ST.pay += pay;
  job_earn(pay, 'работа: ' + J.name);
  return pay;
}

function job_ofNpc(npc) {
  if (!npc) return 'taxi';
  const j = npc.job || (npc.extra && npc.extra.job) || (npc.def && npc.def.job);
  return job_JOBS[j] ? j : 'taxi';
}

// ===== Начало и конец смены =====
function startJob(id) {
  if (!job_JOBS[id]) { toast('Такой работы нет.', 'bad'); return false; }
  if (job_ST.id) { toast('Ты уже на смене. Бросить можно в телефоне.', 'info'); return false; }
  const ok = call('jobStart', id);
  if (ok === false) return false;
  if (ok === undefined) emit('jobStart', id);
  job_ST.id = id; job_ST.t = 0; job_ST.pay = 0; job_ST.phase = 'idle'; job_ST.own = false;
  job_ST.wait = (id === 'amb') ? 3 : 0;
  job_ST.timer = 0;
  job_ST.passenger = null; job_ST.target = null; job_ST.stops = []; job_ST.stopI = 0;
  if (job_JOBS[id].car) jobCar(id);
  notify('Смена началась', job_JOBS[id].name + '. Платят мало, но своими. Рабочая машина рядом.');
  return true;
}

// бросить смену
function job_quit() {
  if (!job_ST.id) { toast('Ты и так не работаешь.', 'info'); return false; }
  const id = job_ST.id, pay = job_ST.pay;
  if (job_ST.car) {
    if (PL.inCar === job_ST.car) exitCar();
    job_ST.car.dead = true;
    job_ST.car = null;
  }
  job_ST.id = null; job_ST.phase = ''; job_ST.own = false;
  job_ST.passenger = null; job_ST.target = null; job_ST.stops = []; job_ST.stopI = 0;
  const r = call('jobEnd', id, pay);
  if (r === undefined) { job_earn(pay, 'смена: ' + job_JOBS[id].name); emit('jobEnd', id, pay); }
  notify('Смена закончена', 'Заработано за смену: ' + fmt(pay) + '. Мало, но без прикрас.');
  return true;
}

// рабочая машина на смену
function jobCar(id) {
  if (!id) id = job_ST.id;
  if (!id || !job_JOBS[id]) return null;
  const kind = job_JOBS[id].car;
  if (!kind) return null;
  if (job_ST.car && job_ST.car.kind === kind && !job_ST.car.dead) return job_ST.car;
  const s = car_SPEC[kind] || car_SPEC.car;
  const x = PL.x + Math.cos(PL.ry + 1.6) * 4, z = PL.z + Math.sin(PL.ry + 1.6) * 4;
  const c = spawnCar(kind, x, z, PL.ry, { owner: 'job', fuel: s.fuel });
  job_ST.car = c;
  return c;
}

// ===== Диалог с работодателем =====
function jobOffer(npc) {
  const id = job_ofNpc(npc);
  const J = job_JOBS[id];
  const name = (npc && npc.name) || J.boss;
  const opts = [];
  opts.push({ t: 'Устроиться (' + J.name + ')', fn: function () { dialog(null); startJob(id); } });
  opts.push({ t: 'Сколько платят?', fn: function () { job_talk(id, name); } });
  opts.push({ t: 'Не сейчас', fn: function () { dialog(null); } });
  dialog({ name: name, npc: npc, text: J.text, opts: opts });
  return true;
}

function job_talk(id, name) {
  const J = job_JOBS[id];
  const opts = [];
  opts.push({ t: 'Всё равно пойду', fn: function () { dialog(null); startJob(id); } });
  opts.push({ t: 'Подумаю', fn: function () { dialog(null); } });
  dialog({
    name: name,
    text: J.name + ': ' + fmt(J.pay) + ' за смену, чаевые до ' + fmt(J.tip) + '.\nДольше трёх дней на одной работе — попрощаемся. И ещё: платят мало, это не подарок.',
    opts: opts,
  });
}

// точка «работа» на карте
function job_spot(spot) {
  const id = (spot && spot.extra && spot.extra.job) || 'taxi';
  const boss = job_nearBoss(id);
  if (boss) return jobOffer(boss);
  return jobOffer({ name: job_JOBS[id] ? job_JOBS[id].boss : 'Начальник', job: id });
}

function job_nearBoss(id) {
  if (W && W.npcs) {
    let best = null, bd = 1e9;
    for (const n of W.npcs) {
      if (n.role !== 'boss') continue;
      if (job_ofNpc(n) !== id) continue;
      const d = (n.x - PL.x) * (n.x - PL.x) + (n.z - PL.z) * (n.z - PL.z);
      if (d < bd) { bd = d; best = n; }
    }
    if (best) return best;
  }
  return it_nearestNpc(PL.x, PL.z, 14, function (n) { return n.role === 'boss' && job_ofNpc(n) === id; });
}

// ===== Цели и маршруты =====
function job_randomSpot() {
  // цель должна быть на улице: точки «работа» лежат внутри зданий
  const kinds = ['shop', 'bench', 'square', 'market', 'garage'];
  const list = W.spots.filter(s => kinds.indexOf(s.kind) >= 0);
  for (let k = 0; k < 16 && list.length; k++) {
    const s = list[Math.floor(Math.random() * list.length)];
    if (!inBox(s.x, s.z, 2.5) && heightAt(s.x, s.z) > 0.9) return { x: s.x, z: s.z, name: s.kind };
  }
  const t = W.cfg.town;
  for (let k = 0; k < 16; k++) {
    const a = Math.random() * TAU, d = 20 + Math.random() * 60;
    const x = t.x + Math.cos(a) * d, z = t.z + Math.sin(a) * d;
    if (!inBox(x, z, 2.5) && heightAt(x, z) > 0.9) return { x: x, z: z, name: 'угол' };
  }
  return { x: t.x, z: t.z, name: 'площадь' };
}

function job_nearSpot(kind) {
  if (!W || !W.spots) return null;
  let best = null, bd = 1e9;
  for (const s of W.spots) {
    if (s.kind !== kind) continue;
    const d = (s.x - PL.x) * (s.x - PL.x) + (s.z - PL.z) * (s.z - PL.z);
    if (d < bd) { bd = d; best = s; }
  }
  return best;
}

function job_newRoute() {
  job_ST.stops = [];
  for (let i = 0; i < 5; i++) job_ST.stops.push(job_randomSpot());
  job_ST.stopI = 0;
  job_ST.dwell = 2.5;
  toast('Маршрут: ' + job_ST.stops.length + ' остановок. Погнали.', 'info');
}

function job_hint(text) {
  if (job_ST.hintT > 0) return;
  job_ST.hintT = 7;
  toast(text, 'info');
}

// ===== Рыбалка =====
function job_fishPrice(f) {
  const base = (FISH && FISH[f.i]) ? FISH[f.i].price : 120;
  return Math.round(base * (0.5 + (f.w || 1) * 0.25));
}

function job_fishStart() {
  const spot = job_nearSpot('fish');
  if (!spot) { toast('Рыбачить надо у воды. Ищи точку «рыбачить».', 'info'); return false; }
  job_ST.own = true;
  job_ST.phase = 'cast';
  job_ST.fishT = 2 + Math.random() * 4;
  job_ST.fishSpot = spot;
  toast('Забросил. Жди поклёвки...', 'info');
  return true;
}

function job_catch() {
  let tot = 0;
  for (const x of FISH) tot += x.w;
  let r = Math.random() * tot, idx = FISH.length - 1;
  for (let i = 0; i < FISH.length; i++) { r -= FISH[i].w; if (r <= 0) { idx = i; break; } }
  const weight = Math.round((0.4 + Math.random() * 3.2) * 10) / 10;
  const fish = { i: idx, w: weight, name: FISH[idx].name };
  G.fish = G.fish || [];
  G.fish.push(fish);
  G.stats.fish = (G.stats.fish || 0) + 1;
  emit('fish', fish);
  const price = job_fishPrice(fish);
  const got = job_addPay(price);
  if (got < price) toast('Улов сверх нормы не оплатили. Смена кончена.', 'info');
  job_ST.own = false;
  job_ST.phase = 'cast';
  job_ST.fishT = 3 + Math.random() * 5;
  toast('Поймал ' + fish.name + ' (' + weight + ' кг). Улов засчитан: ' + fmt(price) + '.', 'good');
}

// рыбу поймали мимо моей мини-игры (точка «рыбачить» в досуге) — тоже засчитываем
on('fish', function (f) {
  if (job_ST.id !== 'fish' || job_ST.own || !f) return;
  const price = job_fishPrice(f);
  job_addPay(price);
  toast('Улов засчитан: ' + fmt(price) + '.', 'good');
});

// ===== Игровой цикл работ =====
function updateJobs(dt) {
  job_contract(dt);
  if (!job_ST.id) return;
  job_ST.t += dt;
  job_ST.hintT -= dt;
  if (job_ST.id === 'taxi') job_taxi(dt);
  else if (job_ST.id === 'bus') job_bus(dt);
  else if (job_ST.id === 'amb') job_amb(dt);
  else if (job_ST.id === 'fish') job_fish(dt);
}

function job_taxi(dt) {
  const c = job_ST.car;
  if (!c || c.dead) { job_ST.car = null; jobCar('taxi'); return; }
  if (PL.inCar !== c) { job_hint('Садись в рабочее такси (F).'); return; }
  if (job_ST.phase === 'idle') {
    if (job_ST.wait > 0) { job_ST.wait -= dt; return; }
    const n = it_nearestNpc(c.x, c.z, 17, function (x) { return x !== job_ST.passenger; });
    if (!n) { job_ST.wait = 1.2; return; }
    job_ST.passenger = n;
    job_ST.target = job_randomSpot();
    job_ST.timer = 90;
    job_ST.phase = 'pick';
    notify('Такси: клиент', (n.name || 'Клиент') + ' ждёт рядом. Довезти до метки.');
    return;
  }
  job_ST.timer -= dt;
  if (job_ST.phase === 'pick') {
    const n = job_ST.passenger;
    if (!n) { job_ST.phase = 'idle'; return; }
    if (Math.hypot(c.x - n.x, c.z - n.z) < 6.5) {
      job_ST.phase = 'ride';
      toast('Клиент в машине. Везёшь до точки.', 'info');
      return;
    }
  } else if (job_ST.phase === 'ride') {
    const t = job_ST.target;
    if (t && Math.hypot(c.x - t.x, c.z - t.z) < 13) {
      const tip = Math.round(rand(0, job_JOBS.taxi.tip));
      const got = job_addPay(job_JOBS.taxi.pay + tip);
      toast('Клиент довезён: ' + fmt(got) + '.', 'gold');
      job_ST.passenger = null; job_ST.phase = 'idle'; job_ST.wait = 4;
      return;
    }
  }
  if (job_ST.timer <= 0) {
    job_ST.passenger = null; job_ST.phase = 'idle'; job_ST.wait = 3;
    toast('Клиент ушёл. Не повезло.', 'info');
  }
}

function job_bus(dt) {
  const c = job_ST.car;
  if (!c || c.dead) { job_ST.car = null; jobCar('bus'); return; }
  if (PL.inCar !== c) { job_hint('Садись в рабочий автобус (F).'); return; }
  if (!job_ST.stops.length) job_newRoute();
  const st = job_ST.stops[job_ST.stopI];
  if (!st) { job_newRoute(); return; }
  if (Math.hypot(c.x - st.x, c.z - st.z) > 15) return;
  job_ST.dwell -= dt;
  if (job_ST.dwell > 0) return;
  job_ST.dwell = 2.5;
  const per = job_addPay(Math.round(job_JOBS.bus.pay / 5));
  job_ST.stopI++;
  toast('Остановка ' + job_ST.stopI + ': пассажиры в автобусе. ' + fmt(per) + '.', 'gold');
  if (job_ST.stopI >= job_ST.stops.length) {
    const tip = job_addPay(Math.round(rand(0, job_JOBS.bus.tip)));
    toast('Маршрут пройден. Чаевые ' + fmt(tip) + '.', 'good');
    job_newRoute();
  }
}

function job_amb(dt) {
  const c = job_ST.car;
  if (!c || c.dead) { job_ST.car = null; jobCar('amb'); return; }
  if (PL.inCar !== c) { job_hint('Садись в скорую (F).'); return; }
  if (job_ST.phase === 'idle') {
    job_ST.wait -= dt;
    if (job_ST.wait <= 0) {
      job_ST.phase = 'call';
      job_ST.target = job_randomSpot();
      job_ST.timer = 75;
      notify('Вызов скорой', 'Больной ждёт. Успей за 75 секунд.');
      Snd.ring();
    }
    return;
  }
  job_ST.timer -= dt;
  const t = job_ST.target;
  if (t && Math.hypot(c.x - t.x, c.z - t.z) < 13) {
    const tip = Math.round(rand(0, job_JOBS.amb.tip));
    const got = job_addPay(job_JOBS.amb.pay + tip);
    toast('Больной жив. ' + fmt(got) + '.', 'good');
    job_ST.phase = 'idle'; job_ST.wait = 5;
    return;
  }
  if (job_ST.timer <= 0) {
    toast('Не успел. Больной ждал зря.', 'bad');
    job_ST.phase = 'idle'; job_ST.wait = 6;
  }
}

function job_fish(dt) {
  if (job_ST.phase !== 'cast' && job_ST.phase !== 'bite') return;
  job_ST.fishT -= dt;
  if (job_ST.fishT > 0) return;
  if (job_ST.phase === 'cast') {
    job_ST.phase = 'bite';
    job_ST.fishT = 1.5;
    Snd.plop();
    toast('КЛЮЁТ! Тяни!', 'good');
    return;
  }
  job_catch();
}

// ===== Объявление с доски =====
// модуль досуга отдал нам объявление: бежим к точке и укладываемся в время
function job_takeContract(c) {
  if (!c) return;
  const s = job_randomSpot();
  job_CON.c = c;
  job_CON.x = s.x; job_CON.z = s.z;
  job_CON.t = 70;
  notify('Объявление: ' + c.title, 'Нужно: ' + (c.need || 'пошевелиться') + '. Точка отмечена, 70 секунд. Заплатят ' + fmt(c.pay) + '.');
}
on('contract', job_takeContract);

function job_contract(dt) {
  if (!job_CON.c) return;
  job_CON.t -= dt;
  const d = Math.hypot(PL.x - job_CON.x, PL.z - job_CON.z);
  if (d < 7) {
    const c = job_CON.c;
    job_CON.c = null;
    job_earn(c.pay, 'объявление: ' + c.title);
    notify('Объявление выполнено', c.title + ' — заплатили ' + fmt(c.pay), 'good');
    return;
  }
  if (job_CON.t <= 0) {
    notify('Объявление провалено', job_CON.c.title + '. Заказчик не стал ждать.', 'bad');
    job_CON.c = null;
  }
}

// ===== Вкладка «Работа» в телефоне =====
function job_renderTab(body) {
  body.innerHTML = '';
  const info = document.createElement('div');
  info.style.cssText = 'font-size:12px;color:#5b6478;margin-bottom:8px';
  if (job_ST.id) info.textContent = 'Смена: ' + job_JOBS[job_ST.id].name + '. Заработано: ' + fmt(job_ST.pay) + '.';
  else info.textContent = 'Ты не работаешь. Можно устроиться: такси, автобус, скорая, рыбалка.';
  body.appendChild(info);
  if (job_CON.c) {
    const cn = document.createElement('div');
    cn.style.cssText = 'font-size:12px;color:#8a6a3a;margin-bottom:8px';
    const dd = Math.round(Math.hypot(PL.x - job_CON.x, PL.z - job_CON.z));
    cn.textContent = 'Объявление: ' + job_CON.c.title + ' — ' + dd + ' м, осталось ' + Math.max(0, Math.round(job_CON.t)) + ' сек';
    body.appendChild(cn);
  }
  for (const id in job_JOBS) {
    const J = job_JOBS[id];
    const row = document.createElement('div');
    row.className = 'shop-item';
    row.style.marginBottom = '5px';
    const sp = document.createElement('span');
    sp.textContent = J.name + ' — ' + fmt(J.pay) + ' за смену';
    row.appendChild(sp);
    const b = document.createElement('button');
    b.textContent = job_ST.id ? 'Уже на смене' : 'Устроиться';
    if (job_ST.id) { b.className = 'dis'; b.title = 'Сначала брось текущую смену'; }
    b.addEventListener('click', function () { closePhone(); if (!job_ST.id) startJob(id); });
    row.appendChild(b);
    body.appendChild(row);
  }
  if (job_ST.id === 'fish') {
    const row = document.createElement('div');
    row.className = 'shop-item';
    row.style.marginBottom = '5px';
    const sp = document.createElement('span');
    sp.textContent = 'Забросить удочку';
    row.appendChild(sp);
    const b = document.createElement('button');
    b.textContent = 'Забросить';
    b.addEventListener('click', function () { closePhone(); job_fishStart(); });
    row.appendChild(b);
    body.appendChild(row);
  }
  if (job_ST.id) {
    const row = document.createElement('div');
    row.className = 'shop-item';
    const sp = document.createElement('span');
    sp.textContent = 'Бросить смену';
    row.appendChild(sp);
    const b = document.createElement('button');
    b.textContent = 'Бросить';
    b.addEventListener('click', function () { closePhone(); job_quit(); });
    row.appendChild(b);
    body.appendChild(row);
  }
}

// ===== Запуск =====
function job_init() {
  if (typeof addPhoneTab === 'function') addPhoneTab('work', 'Работа', job_renderTab);
}

on('start', function () { job_init(); });
on('day', function () { if (job_ST.id) job_quit(); });

reg('updateJobs', updateJobs);
reg('jobOffer', jobOffer);
reg('jobCar', jobCar);
reg('jobSpot', job_spot);   // имя в реестре нужно досугу, функция — с префиксом
reg('startJob', startJob);
reg('quitJobShift', job_quit);
reg('jobFish', job_fishStart);
reg('jobContract', job_takeContract);
reg('jobContractState', function () { return job_CON.c ? { title: job_CON.c.title, pay: job_CON.c.pay, x: Math.round(job_CON.x * 10) / 10, z: Math.round(job_CON.z * 10) / 10, t: Math.round(job_CON.t) } : null; });
reg('jobState', function () {
  const c = job_ST.car, p = job_ST.passenger, t = job_ST.target, s = job_ST.stops[job_ST.stopI];
  return { id: job_ST.id, pay: job_ST.pay, phase: job_ST.phase, car: c ? c.kind : null,
    cx: c ? Math.round(c.x * 10) / 10 : 0, cz: c ? Math.round(c.z * 10) / 10 : 0,
    px: p ? Math.round(p.x * 10) / 10 : 0, pz: p ? Math.round(p.z * 10) / 10 : 0,
    tx: t ? Math.round(t.x * 10) / 10 : 0, tz: t ? Math.round(t.z * 10) / 10 : 0,
    sx: s ? Math.round(s.x * 10) / 10 : 0, sz: s ? Math.round(s.z * 10) / 10 : 0,
    stops: job_ST.stops.length, stopI: job_ST.stopI, timer: Math.round(job_ST.timer) };
});
reg('jobList', function () { return Object.keys(job_JOBS); });
