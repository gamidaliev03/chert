// ===== Экономика: деньги, кредиты, запах, подработки, билеты, банкротство (владелец: economy) =====
// Пролог: в первый день у игрока 100 000 ₽ и работа — от них нужно избавиться.
// Дальше: кредиты (на себя, на мать, через поручителя), запах (вонь + перегар),
// подработки (платят мало, больше 3 дней на одной — проигрыш), лотерейный билет, банкротство.

const eco_LEND_NAME = { naive: 'Бабуля с лавки', rich: 'Делец', mfo: 'Дядя Борька', bank: 'Банк' };
// звания по чёртовости
const eco_RANKS = [
  { level: 0, title: 'Свой парень' },
  { level: 12, title: 'Чуть-чуть чёрт' },
  { level: 28, title: 'Братан для своих' },
  { level: 46, title: 'Тёмный брат' },
  { level: 64, title: 'Серый кардинал' },
  { level: 82, title: 'Чёрт с большой дороги' },
  { level: 100, title: 'Большой Чёрт' },
];
// порог вонючести по роли: выше порога на контакт не идут
const eco_STINK = {
  bank: 22, lawyer: 22, mfc: 26, police: 26, elite: 26, boss: 30, buyer: 30, clerk: 32, vendor: 32,
  hotel: 34, captain: 38, witch: 36, biz: 38, mayor: 32, mother: 46, babka: 46, hipster: 46,
  collector: 40, bouncer: 42, barman: 42, fishman: 52, resident: 50, lender: 55, rybak: 58,
  kent: 62, gopnik: 66, shuler: 66, banya: 70,
};
const eco_TICKET_CHANCE = 3000;   // 1 шанс из 3000 проверок в подходящем месте
const eco_VALUABLE_MIN = 500;     // цена вещи, с которой она считается «ценностью» для пролога
const eco_TICKET_WIN = 1000000;   // выигрыш по билету

// Подработки: платят мало, зато свои
const JOBS = {
  taxi: { name: 'Такси', pay: 700, tip: 300 },
  fish: { name: 'Рыбалка', pay: 550, tip: 250 },
  amb: { name: 'Скорая помощь', pay: 900, tip: 350 },
  bus: { name: 'Автобус', pay: 650, tip: 250 },
};

// очередь входящих звонков (в G не кладём — там только данные)
let eco_calls = [];
let eco_prevTalkTo = null;

// ===== Состояние экономики (только данные, в G) =====
function eco_state() {
  if (!G.eco) G.eco = {};
  const e = G.eco;
  if (e.hist === undefined) e.hist = 60;
  if (!e.jobs) e.jobs = {};
  if (e.mood === undefined) e.mood = 70;
  if (e.sleep === undefined) e.sleep = 100;
  if (e.warnT === undefined) e.warnT = 0;
  if (e.prologChecked === undefined) e.prologChecked = 0;
  if (e.deadline === undefined) e.deadline = 0;
  if (e.hint === undefined) e.hint = 0;
  return e;
}
function eco_hasMod(name) { return typeof MODS !== 'undefined' && !!MODS[name]; }
function eco_jobName(id) { return id === 'office' ? 'офис' : (JOBS[id] ? JOBS[id].name : id); }

// ===== Деньги =====
function balance() { return Math.round((G.cash || 0) + (G.bank || 0)); }
function canPay(n) { return balance() >= Math.max(0, Math.round(n || 0)); }
function pay(n, why) {
  n = Math.round(n || 0);
  if (n <= 0) return true;
  if (!canPay(n)) { toast('Не хватает денег: нужно ' + fmt(n), 'bad'); Snd.fail(); return false; }
  const c = G.cash || 0;
  if (c >= n) G.cash = c - n;
  else { G.cash = 0; G.bank = Math.round((G.bank || 0) - (n - c)); }
  emit('pay', n, why || '');
  return true;
}
function earn(n, why) {
  n = Math.round(n || 0);
  if (n <= 0) return;
  G.cash = Math.round((G.cash || 0) + n);
  G.stats.earned = Math.round((G.stats.earned || 0) + n);
  emit('earn', n, why || '');
}
// всё, что у игрока есть: наличные + карта + ценности
function eco_worth() {
  let n = balance();
  const inv = G.inv || {};
  for (const k in inv) {
    const it = ITEMS[k];
    if (!it) continue;
    const price = it.price || 0;
    if (price < eco_VALUABLE_MIN) continue;
    n += price * (inv[k] || 0);
  }
  if (G.flags && G.flags.lottery && !G.flags.lotteryDone) n += eco_TICKET_WIN;
  return Math.round(n);
}

// ===== Шкала чёртовости =====
function addDevil(n, why) {
  n = Math.max(0, n || 0);
  if (n <= 0) return;
  G.devil = clamp((G.devil || 0) + n, 0, 100);
  G.human = clamp((G.human || 0) - n * 0.75, 0, 100);
  emit('devil', n, why || '');
}
function addHuman(n, why) {
  n = Math.max(0, n || 0);
  if (n <= 0) return;
  G.human = clamp((G.human || 0) + n, 0, 100);
  G.devil = clamp((G.devil || 0) - n * 0.75, 0, 100);
  emit('human', n, why || '');
}
function devilRank() {
  const d = Math.round(G.devil || 0);
  let r = eco_RANKS[0];
  for (const x of eco_RANKS) if (d >= x.level) r = x;
  return { title: r.title, level: r.level, devil: d, human: Math.round(G.human || 0) };
}
function authority() { return Math.max(0, Math.round(G.known || 0)); }

// ===== Запах: вонь + перегар =====
function smell() { return clamp(Math.max(G.odor || 0, G.hang || 0), 0, 100); }
function stinksFor(role) {
  const s = smell();
  if (s < 20) return false;
  const lim = eco_STINK[role] !== undefined ? eco_STINK[role] : 50;
  return s > lim;
}
function wash(kind) {
  kind = kind || 'water';
  if (smell() < 4) { toast('Ты и так чистый. Зачем вода?', 'info'); return false; }
  let cost = 0, odor = 20, hang = 5, clean = 10, text = 'Ты чуть-чуть отмылся.';
  if (kind === 'banya' || kind === 'bath' || kind === 'sauna') { cost = 300; odor = 70; hang = 30; clean = 50; text = 'Баня: жар, веник, и с тебя сходит всё дурное.'; }
  else if (kind === 'shower' || kind === 'home' || kind === 'water') { cost = 0; odor = 45; hang = 12; clean = 30; text = 'Ты отмылся. Немного.'; }
  else if (kind === 'cologne' || kind === 'deodorant' || kind === 'spray') { cost = 400; odor = 60; hang = 15; clean = 25; text = 'Одеколон. Теперь пахнешь дорого.'; }
  else if (kind === 'wipes' || kind === 'napkin') { cost = 0; odor = 32; hang = 6; clean = 12; text = 'Салфетки. Тоже вариант.'; }
  if (cost > 0 && !pay(cost, 'мытьё: ' + kind)) return false;
  G.odor = clamp((G.odor || 0) - odor, 0, 100);
  G.hang = clamp((G.hang || 0) - hang, 0, 100);
  G.clean = clamp((G.clean || 0) + clean, 0, 100);
  G.stats.washed = (G.stats.washed || 0) + 1;
  const e = eco_state();
  e.mood = clamp(e.mood + 3, 0, 100);
  emit('wash', kind);
  toast(text, 'good');
  Snd.wash();
  return true;
}
function drink(n) {
  n = Number(n) || 0;
  if (n <= 0) return false;
  const e = eco_state();
  if (n < 2) {   // вода или что-то нехмельное
    G.hang = clamp((G.hang || 0) + 0.15, 0, 100);
    G.clean = clamp((G.clean || 0) + 3, 0, 100);
    G.food = clamp((G.food || 0) + 1, 0, 100);
    emit('drink', 0);
    return true;
  }
  G.hang = clamp((G.hang || 0) + n * 0.7, 0, 100);
  G.clean = clamp((G.clean || 0) - 2, 0, 100);
  G.food = clamp((G.food || 0) + 3, 0, 100);
  e.mood = clamp(e.mood + 2, 0, 100);
  emit('drink', n);
  Snd.burp();
  return true;
}

// ===== Потребности: голод, сон, трезвость =====
function updateNeeds(dt) {
  const e = eco_state();
  const d = dt / DAY_LEN;          // доля игрового дня
  const hunger = (G.food || 0) < 30;
  const dirty = (G.clean || 0) < 45;
  // голод и грязь
  G.food = clamp((G.food || 0) - 55 * d, 0, 100);
  G.clean = clamp((G.clean || 0) - 12 * d, 0, 100);
  // сон
  e.sleep = clamp((e.sleep || 0) - 60 * d, 0, 100);
  if (e.sleep < 12) e.sleep = 12;                 // совсем без сна нельзя
  // вонь: растёт от жажды и немытости, выветривается, если чистый
  const grow = (2 + (hunger ? 4 : 0) + (dirty ? 3 : 0)) * d;
  const fade = ((G.clean || 0) > 60 ? 7 : 2) * d;
  G.odor = clamp((G.odor || 0) + grow - fade, 0, 100);
  // перегар выветривается
  G.hang = clamp((G.hang || 0) - 14 * d, 0, 100);
  // настроение
  let mood = 0;
  if (hunger) mood -= 3 * d;
  if ((e.sleep || 0) < 30) mood -= 2 * d;
  if (smell() > 50) mood -= 2 * d;
  if ((G.food || 0) > 70 && (e.sleep || 0) > 60 && smell() < 30) mood += 3 * d;
  e.mood = clamp(e.mood + mood, 0, 100);
  // голодный и невыспавшийся — силы падают (а с ними и скорость)
  if ((hunger || (e.sleep || 0) < 25) && typeof PL !== 'undefined' && PL) {
    PL.stam = Math.max(0, (PL.stam || 0) - 4 * dt);
  }
}

// ===== Кредиты =====
function eco_limits(lenderId, who) {
  const L = LENDERS[lenderId];
  if (!L) return { min: 0, max: 0 };
  if (who === 'mom') return { min: L.min, max: Math.min(L.max, 15000) };
  return { min: L.min, max: L.max };
}
function eco_openLoans() {
  const out = [];
  for (const l of (G.loans || [])) if (l && !l.done && (l.left || 0) > 0) out.push(l);
  return out;
}
function eco_histVerdict(h) {
  if (h >= 80) return 'отличная';
  if (h >= 60) return 'нормальная';
  if (h >= 45) return 'так себе';
  if (h >= 30) return 'плохая';
  return 'ужасная';
}
function eco_loanCheck(lenderId, who, guarantorId) {
  const L = LENDERS[lenderId];
  if (!L) return { ok: false, why: 'Такого кредитора нет.' };
  const e = eco_state();
  who = who || 'self';
  const open = eco_openLoans().length;
  if (who === 'self') {
    if ((lenderId === 'bank' || lenderId === 'rich') && (e.hist || 0) < 55) {
      return { ok: false, why: 'Кредитная история ' + eco_histVerdict(e.hist) + ' (' + Math.round(e.hist) + '/100). ' + (lenderId === 'bank' ? 'Банк' : 'Делец') + ' тебе не даст.' };
    }
    if (open >= 3) return { ok: false, why: 'У тебя уже ' + open + ' кредитов. Больше никто не даст.' };
  }
  if (who === 'mom') {
    if (!G.mom) G.mom = { mood: 55, pocketT: 0, nagT: 0, owe: 0 };
  }
  if (who === 'guarantor') {
    if (!guarantorId) return { ok: false, why: 'Нужен поручитель. Кто-то же должен за тебя поручиться.' };
    if (G.kents && G.kents[guarantorId] && !G.kents[guarantorId].met) {
      return { ok: false, why: 'Этот человек тебя ещё не знает. Поручиться за тебя он не станет.' };
    }
    if (G.kents && !G.kents[guarantorId]) return { ok: false, why: 'Такого поручителя нет.' };
  }
  return { ok: true, why: '' };
}
function loanOffer(lenderId, who) {
  const L = LENDERS[lenderId];
  if (!L) return { ok: false, amount: 0, rate: 0, term: 0, why: 'Такого кредитора нет.' };
  who = who || 'self';
  const chk = eco_loanCheck(lenderId, who);
  const lim = eco_limits(lenderId, who);
  if (!chk.ok) return { ok: false, amount: 0, rate: L.rate, term: L.term, why: chk.why };
  const amount = Math.round(rand(lim.min, lim.max) / 50) * 50;
  return { ok: true, amount: amount, rate: L.rate, term: L.term, why: chk.why || '' };
}
function takeLoan(lenderId, amount, who, guarantorId) {
  const L = LENDERS[lenderId];
  if (!L) return null;
  who = who || 'self';
  amount = Math.round(amount || 0);
  if (amount <= 0) return null;
  const chk = eco_loanCheck(lenderId, who, guarantorId);
  if (!chk.ok) { toast(chk.why, 'bad'); Snd.fail(); return null; }
  const lim = eco_limits(lenderId, who);
  if (amount < lim.min || amount > lim.max) {
    toast('Сумма не такая: от ' + fmt(lim.min) + ' до ' + fmt(lim.max), 'bad');
    Snd.fail();
    return null;
  }
  const e = eco_state();
  const day = Math.floor(G.time);
  const loan = {
    id: G.nextLoan || 1, lender: lenderId, kind: lenderId === 'bank' ? 'bank' : 'people',
    name: eco_LEND_NAME[lenderId] || L.who, amount: amount, left: amount,
    rate: L.rate, term: L.term, grace: L.grace, who: who, guarantorId: guarantorId || null,
    day: day, t: 0, due: day + L.term + L.grace, accrued: 0, overdue: 0, done: 0,
  };
  G.nextLoan = (G.nextLoan || 1) + 1;
  G.loans = G.loans || [];
  G.loans.push(loan);
  earn(amount, 'кредит: ' + loan.name);
  e.taken = (e.taken || 0) + 1;
  e.hist = clamp((e.hist || 60) - 3, 0, 100);
  G.stats.borrowed = Math.round((G.stats.borrowed || 0) + amount);
  G.stats.loans = (G.stats.loans || 0) + 1;
  G.stats.maxDebt = Math.max(G.stats.maxDebt || 0, totalDebt());
  emit('loan', loan);
  notify('Кредит оформлен', loan.name + ': ' + fmt(amount) + ', срок ' + L.term + ' дн., ставка ' + Math.round(L.rate * 100) + '% в день', 'gold');
  return loan;
}
function repayLoan(id, amount) {
  const list = G.loans || [];
  let l = null;
  for (const x of list) if (x && x.id === id) l = x;
  if (!l || l.done) return false;
  amount = Math.round(amount || 0);
  if (amount <= 0) amount = l.left;
  if (amount > l.left) amount = l.left;
  if (amount <= 0) return false;
  if (!canPay(amount)) { toast('Не хватает денег на долг: нужно ' + fmt(amount), 'bad'); Snd.fail(); return false; }
  if (!pay(amount, 'долг: ' + (l.name || l.lender))) return false;
  const e = eco_state();
  l.left = Math.round(l.left - amount);
  e.repaid = (e.repaid || 0) + amount;
  G.stats.repaid = Math.round((G.stats.repaid || 0) + amount);
  if (l.left <= 0) {
    l.left = 0; l.done = 1; l.doneDay = Math.floor(G.time);
    e.hist = clamp((e.hist || 60) + (l.overdue ? 3 : 6), 0, 100);
    notify('Долг закрыт', (l.name || l.lender) + ' доволен. Ты даже улыбнулся.', 'good');
    Snd.success();
  } else {
    e.hist = clamp((e.hist || 60) + 1, 0, 100);
    toast('Гасишь долг: осталось ' + fmt(l.left), 'good');
  }
  emit('repay', l);
  return true;
}
function totalDebt(kind) {
  let n = 0;
  for (const l of (G.loans || [])) {
    if (!l || l.done) continue;
    if (kind && l.kind !== kind) continue;
    n += l.left || 0;
  }
  return Math.round(n);
}
function checkLoans() {
  const e = eco_state();
  for (const l of (G.loans || [])) {
    if (!l || l.done) continue;
    const L = LENDERS[l.lender];
    const rate = l.rate !== undefined ? l.rate : (L ? L.rate : 0);
    const term = l.term !== undefined ? l.term : (L ? L.term : 1);
    const grace = l.grace !== undefined ? l.grace : (L ? L.grace : 0);
    const elapsed = Math.max(0, G.time - (l.day || 0));
    l.t = Math.round(elapsed * 100) / 100;
    const days = Math.floor(elapsed);
    while ((l.accrued || 0) < days) {           // проценты за целые дни
      l.left = Math.round(l.left * (1 + rate));
      l.accrued = (l.accrued || 0) + 1;
    }
    if (elapsed > term + grace && !l.overdue) {
      l.overdue = 1;
      e.late = (e.late || 0) + 1;
      e.hist = clamp((e.hist || 60) - 15, 0, 100);
      G.wanted = Math.min(3, (G.wanted || 0) + 1);
      G.wantedBy = (L && L.squad) || 'collector';
      emit('overdue', l);
      notify('Просрочка!', (l.name || l.lender) + ' ждёт денег. Пора бежать.', 'bad');
      eco_queueLenderCall(l);
    }
  }
}

// ===== Подработки =====
function jobDays(id) {
  const e = eco_state();
  const j = e.jobs[id];
  return j ? (j.days || 0) : 0;
}
function jobStart(id) {
  const J = JOBS[id];
  if (!J) { toast('Такой работы нет.', 'bad'); return false; }
  const e = eco_state();
  if (jobDays(id) >= 3) { gameOver('job'); return false; }
  G.job = id;
  e.job = id;
  e.jobDay = Math.floor(G.time);
  emit('jobStart', id);
  toast('Смена началась: ' + J.name + '. Платят мало, но своими.', 'info');
  return true;
}
function jobEnd(id, payAmt) {
  const e = eco_state();
  const J = JOBS[id];
  const day = Math.floor(G.time);
  const j = e.jobs[id] || (e.jobs[id] = { days: 0, last: -1 });
  if (j.last !== day) { j.last = day; j.days = (j.days || 0) + 1; }
  if (payAmt > 0) earn(payAmt, 'работа: ' + (J ? J.name : id));
  if (G.job === id) { G.job = null; e.job = null; }
  emit('jobEnd', id, payAmt || 0);
  if (j.days > 3) { gameOver('job'); return false; }
  return true;
}
function eco_quitJob() {
  if (!G.job) { toast('Ты и так не работаешь.', 'info'); return false; }
  const old = G.job;
  G.job = null;
  const e = eco_state();
  e.job = null;
  addDevil(4, 'бросил работу: ' + eco_jobName(old));
  notify('Работа брошена', 'Ничего не делаешь. Зато свободен.', 'devil');
  emit('jobEnd', old, 0);
  return true;
}

// ===== Лотерейный билет =====
function eco_ticketPlace(x, z) {
  if (typeof W === 'undefined' || !W) return true;
  if (W.bins) for (const b of W.bins) if (Math.hypot(b.x - x, b.z - z) < 2.6) return true;
  if (W.spots) {
    for (const s of W.spots) {
      const k = s.kind;
      if (k !== 'bench' && k !== 'shop' && k !== 'board' && k !== 'square' && k !== 'work') continue;
      if (Math.hypot(s.x - x, s.z - z) < (s.r || 2.6) + 1.6) return true;
    }
  }
  return false;
}
function findTicket(x, z) {
  G.flags = G.flags || {};
  if (G.flags.lottery) return false;
  if (x === undefined || x === null) {
    x = (typeof PL !== 'undefined' && PL) ? PL.x : 0;
    z = (typeof PL !== 'undefined' && PL) ? PL.z : 0;
  }
  if (!eco_ticketPlace(x, z)) return false;
  if (Math.random() >= 1 / eco_TICKET_CHANCE) return false;
  G.flags.lottery = 1;
  const e = eco_state();
  e.ticket = 1;
  if (eco_hasMod('giveItem')) call('giveItem', 'ticket', 1);
  else { G.inv = G.inv || {}; G.inv.ticket = (G.inv.ticket || 0) + 1; }
  emit('ticket', { found: true });
  notify('Ты нашёл билет!', 'Лотерейный. Кто-то его недосмотрел. Можешь обналичить.', 'gold');
  Snd.pickup();
  return true;
}
function cashTicket() {
  G.flags = G.flags || {};
  if (!G.flags.lottery) { toast('Билет не найден. Ищи в баках и на скамейках.', 'info'); return false; }
  if (G.flags.lotteryDone) return false;
  G.flags.lotteryDone = 1;
  const e = eco_state();
  earn(eco_TICKET_WIN, 'выигрыш в лотерею');
  G.won = eco_TICKET_WIN;
  G.known = (G.known || 0) + 40;          // все узнали
  e.won = 1;
  e.deadline = G.time + 3;                 // три дня на раздачу долгов
  emit('ticket', { cash: eco_TICKET_WIN });
  notify('Лотерея: миллион!', 'Телефон дребезжит — все узнали. Раздай долги, пока не пришли.', 'gold');
  Snd.coinBig();
  eco_queueWinCalls();
  return true;
}

// ===== Банкротство =====
function eco_hasLaw() {
  return (typeof ISLANDS !== 'undefined' && !!ISLANDS['law']) || (typeof hasInterior === 'function' && hasInterior('law'));
}
function canBankrupt() {
  if (totalDebt('bank') <= 0) return false;
  if (eco_hasLaw() && G.island !== 'law' && !(G.flags && G.flags.lawyerOk)) return false;
  return true;
}
function doBankrupt() {
  G.flags = G.flags || {};
  if (eco_hasLaw() && G.island !== 'law' && !G.flags.lawyerOk) {
    toast('Сначала к адвокату. На острове law.', 'bad');
    return false;
  }
  const bank = (G.loans || []).filter(l => l && l.kind === 'bank' && !l.done && (l.left || 0) > 0);
  if (!bank.length) { toast('Банковских кредитов нет. Списывать нечего.', 'info'); return false; }
  const hasMom = !!G.flags.momLawyer;
  let written = 0, n = 0;
  for (const l of bank) {
    const part = hasMom ? l.left : Math.round(l.left / 2);   // без матери банк идёт навстречу наполовину
    if (part <= 0) continue;
    l.left = Math.round(l.left - part);
    written += part; n++;
    if (l.left <= 0) { l.left = 0; l.done = 1; }
  }
  if (!n || written <= 0) { toast('Адвокат: «Списывать нечего. Идите, подумайте.»', 'info'); return false; }
  G.flags.bankrupt = 1;
  const e = eco_state();
  e.hist = clamp((e.hist || 60) - 5, 0, 100);
  emit('bankrupt');
  notify('Банкротство', 'Списано ' + fmt(written) + (hasMom ? '. Мать подписала — банк не спорил.' : ' (наполовину: без матери банк спорил).'), 'good');
  Snd.success();
  return true;
}

// ===== Проигрыш =====
function gameOver(reason) {
  const e = eco_state();
  if (e.over) return;
  e.over = reason || 'dead';
  const stats = {
    'Дней прожито': Math.floor(G.time) + 1,
    'Долг': fmt(totalDebt()),
    'Чёртовость': Math.round(G.devil || 0),
    'Тебя знают': (G.known || 0) + ' чел.',
    'Взято в долг': fmt(G.stats.borrowed || 0),
  };
  let title = 'ИГРА ОКОНЧЕНА', text = 'Ну, вот и конец.';
  if (reason === 'prologue') {
    title = 'ОСТАЛСЯ ЧЕЛОВЕКОМ';
    text = 'К концу первого дня деньги или работа были на месте. Значит, ты ещё человек.\nА Чёртом так не становят.';
  } else if (reason === 'job') {
    title = 'ТРИ ДНЯ НА ОДНОЙ РАБОТЕ';
    text = 'Ты ходил на одну и ту же работу слишком долго. Даже человеку это надоедает.\nСыграть заново?';
  } else if (reason === 'dead') {
    title = 'ВСЁ, ПРИЕХАЛИ';
    text = 'Ну, вот и конец.';
  }
  emit('gameOver', reason || 'dead');
  gameOverScreen(title, text, stats);
}

// ===== Пролог: конец первого дня =====
function eco_dayCheck(n) {
  const e = eco_state();
  // база шлёт событие с номером НОВОГО дня: конец дня 1 — это событие 2 (и 1, если нумерацию поправят)
  if (n !== 1 && n !== 2) return;
  if (e.prologChecked) return;
  e.prologChecked = 1;
  // если сюжет уже закрыл пролог — всё хорошо
  if (G.missions && G.missions.done && G.missions.done['prologue']) { e.prologue = { ok: true, worth: eco_worth(), day: n }; return; }
  const worth = eco_worth();
  const noJob = !G.job;
  const ok = worth <= 0 && noJob;
  e.prologue = { ok: ok, worth: worth, day: n };
  if (ok) {
    if (!eco_hasMod('completeMission')) emit('prologue', true);
    notify('Пролог пройден', 'Денег нет, работы нет. Добро пожаловать вниз.', 'devil');
    addDevil(6, 'сбросил честность');
    return;
  }
  emit('prologue', false);
  gameOver('prologue');
}
const eco_HINTS = [
  'Подработки платят по 500–900 ₽. Сто тысяч так не выкинешь.',
  'Автоматы на площади ждут. Только держи карту крепче.',
  'Скупщик возьмёт твои вещи за половину цены. Серёжки тоже.',
  'Прогуляй работу: поговори с начальником и уйди.',
  'Кредит дадут только с хорошей историей, на мать или через поручителя.',
];
function eco_prologueHints(dt) {
  const e = eco_state();
  if (e.prologChecked || e.over) return;
  if (Math.floor(G.time) > 0) return;
  e.warnT = (e.warnT || 0) + dt;
  if (e.warnT < 120) return;
  e.warnT = 0;
  const h = eco_HINTS[e.hint % eco_HINTS.length];
  e.hint = (e.hint || 0) + 1;
  toast(h, 'info');
}

// ===== Телефон: входящие звонки =====
function eco_queueLenderCall(l) {
  const opts = [];
  opts.push({ t: 'Отдать ' + fmt(l.left), fn: function () { if (!repayLoan(l.id, l.left)) toast('Денег не хватает. Он это знает.', 'bad'); } });
  opts.push({ t: 'Позже', fn: function () {} });
  eco_calls.push({ name: l.name || eco_LEND_NAME[l.lender] || 'Кредитор', text: 'Деньги есть? Срок вышел. Я жду.', opts: opts, timer: 20 });
}
function eco_queueWinCalls() {
  const loans = eco_openLoans();
  const mfo = loans.filter(l => l.lender === 'mfo')[0];
  const bank = loans.filter(l => l.lender === 'bank')[0];
  if (mfo) {
    eco_calls.push({
      name: 'Дядя Борька', text: 'Слышал, у тебя миллион появился? Долги-то не забыл?',
      opts: [{ t: 'Отдать долг', fn: function () { eco_repayFirst('mfo'); } }, { t: 'Потом', fn: function () {} }], timer: 22,
    });
  }
  if (bank) {
    eco_calls.push({
      name: 'Банкир', text: 'У нас новости: ваша задолженность выросла. Обсудим?',
      opts: [{ t: 'Отдать долг', fn: function () { eco_repayFirst('bank'); } }, { t: 'Позже', fn: function () {} }], timer: 22,
    });
  }
  eco_calls.push({
    name: 'Санёк', text: 'Братан! Слышал, ты разбогател? Угощай. Или не угощай — сойдёт.',
    opts: [{ t: 'Позже', fn: function () {} }], timer: 18,
  });
}
function eco_repayFirst(lenderId) {
  const l = eco_openLoans().filter(x => x.lender === lenderId)[0];
  if (!l) { toast('Долгов этому человеку нет.', 'info'); return; }
  if (!repayLoan(l.id, l.left)) toast('Денег не хватает. Он это знает.', 'bad');
}
function eco_pumpCalls(dt) {
  if (!eco_calls.length) return;
  if (G.state !== 'play') return;
  if (typeof UI !== 'undefined' && (UI.call || UI.dlg || UI.phoneOpen || UI.over)) return;
  const c = eco_calls.shift();
  callIncoming(c);
}

// ===== Диалоги по ролям =====
function eco_meet(n) {
  if (!n) return;
  const p = n.person || null;
  if (p) { if (p.met) return; p.met = true; }
  else { if (n.met) return; n.met = true; }
  G.known = (G.known || 0) + 1;
}
function eco_lenderKind(n) {
  const t = (n && n.type) || '';
  if (t === 'biz' || t === 'mayor') return 'rich';
  if (t === 'gopnik' || t === 'mfo') return 'mfo';
  return 'naive';
}
function eco_roleName(role) {
  return { mfo: 'Дядя Борька', bank: 'Банкир', lender: 'Кредитор', lawyer: 'Адвокат', buyer: 'Скупщик', mother: 'Мама', kent: 'Друг', boss: 'Начальник', clerk: 'Продавец' }[role] || role;
}
function eco_stinkLine(role) {
  const lines = {
    bank: 'Фу, от тебя воняет! Иди мойся, а потом и разговаривать будем.',
    lawyer: 'Братан, я с тобой в одном помещении сидеть не могу. Иди мойся.',
    mfo: 'Слышь, от тебя воняет. Иди мойся, а то разговор короткий будет.',
    lender: 'От тебя воняет, братан. Иди мойся.',
    buyer: 'Фу! Иди мойся. Вещи от тебя не приму.',
  };
  return lines[role] || 'Фу, от тебя воняет! Иди мойся, а потом и разговаривать будем.';
}
function eco_talkRole(role, npc) {
  const d = npc || {};
  const name = d.name || eco_roleName(role);
  if (stinksFor(role)) {
    eco_meet(npc);
    dialog({ name: name, npc: npc, text: eco_stinkLine(role), opts: [{ t: 'Извини, пойду умоюсь', fn: function () { dialog(null); } }] });
    return true;
  }
  eco_meet(npc);
  if (role === 'mother') {
    if (eco_hasMod('momTalk')) { call('momTalk', npc); return true; }
    dialog({ name: 'Мама', npc: npc, text: '«СынОК, ты поел? Опять голодный? Опять долг?»', opts: [{ t: 'Всё хорошо, мам', fn: function () { dialog(null); } }, { t: 'Пока', fn: function () { dialog(null); } }] });
    return true;
  }
  if (role === 'kent') {
    if (eco_hasMod('kentTalk')) { call('kentTalk', d.kent); return true; }
    dialog({ name: name, npc: npc, text: '«Братан! Ну ты куда пропал?»', opts: [{ t: 'Пока', fn: function () { dialog(null); } }] });
    return true;
  }
  if (role === 'boss') {
    if (eco_hasMod('jobOffer')) { call('jobOffer', npc); return true; }
    eco_dlgBoss(npc);
    return true;
  }
  if (role === 'clerk') {
    if (eco_hasMod('openShop')) { call('openShop', d.shop || 'default', npc); return true; }
    dialog({ name: name, npc: npc, text: '«Спрашивайте, но по существу. У меня очередь.»', opts: [{ t: 'Пока', fn: function () { dialog(null); } }] });
    return true;
  }
  if (role === 'mfo') { eco_dlgLender(npc, 'mfo', name); return true; }
  if (role === 'bank') { eco_dlgLender(npc, 'bank', name); return true; }
  if (role === 'lender') { eco_dlgLender(npc, eco_lenderKind(d), name); return true; }
  if (role === 'lawyer') { eco_dlgLawyer(npc); return true; }
  if (role === 'buyer') { eco_dlgBuyer(npc); return true; }
  return false;
}
function eco_dlgLender(npc, lenderId, name) {
  const L = LENDERS[lenderId];
  const opts = [];
  opts.push({ t: 'Сколько дашь?', fn: function () { eco_dlgLoanOffer(npc, lenderId, name); } });
  opts.push({ t: 'На кого оформим?', fn: function () { eco_dlgLoanWho(npc, lenderId, name); } });
  opts.push({ t: 'Отдать долг', fn: function () { eco_dlgRepay(npc, lenderId); } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  const intro = {
    mfo: '«Деньги есть? Нет? Тогда зачем пришёл. Деньги есть — десять минут, без вопросов.»',
    bank: '«Здравствуйте. Кредит — от двадцати тысяч. Ставка небольшая, но бумажку подпишите.»',
    naive: '«Денег? А на что тебе? Ну ладно, только не тяни.»',
    rich: '«Деньги найдутся всегда. Вопрос — в проценте. Мой, кстати.»',
  }[lenderId] || '«Ну?»';
  dialog({ name: name, npc: npc, text: intro, opts: opts });
}
function eco_dlgLoanOffer(npc, lenderId, name) {
  const off = loanOffer(lenderId, 'self');
  if (!off.ok) {
    dialog({ name: name, npc: npc, text: '«' + off.why + '»', opts: [{ t: 'Понятно', fn: function () { dialog(null); } }] });
    return;
  }
  const opts = [];
  opts.push({
    t: 'Беру ' + fmt(off.amount), fn: function () {
      const l = takeLoan(lenderId, off.amount, 'self');
      if (l) toast('Деньги получил. Счётчик пошёл.', 'gold');
      else toast('Не вышло. Попробуй позже.', 'bad');
      dialog(null);
    },
  });
  opts.push({ t: 'Не, я передумал', fn: function () { dialog(null); } });
  dialog({
    name: name, npc: npc,
    text: 'Держи ' + fmt(off.amount) + '. Под ' + Math.round((off.rate || 0) * 100) + '% в день, вернёшь через ' + off.term + ' ' + (off.term === 1 ? 'день' : 'дня') + '.',
    opts: opts,
  });
}
function eco_dlgLoanWho(npc, lenderId, name) {
  const opts = [];
  opts.push({ t: 'На себя', fn: function () { eco_dlgLoanOffer(npc, lenderId, name); } });
  opts.push({ t: 'На мать', fn: function () { eco_dlgLoanMom(npc, lenderId, name); } });
  const kents = G.kents || {};
  let gid = null;
  for (const k in kents) if (kents[k] && kents[k].met) { gid = k; break; }
  if (gid) opts.push({ t: 'Через поручителя', fn: function () { eco_dlgLoanGuar(npc, lenderId, name, gid); } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  dialog({ name: name, npc: npc, text: '«На кого оформляем? Только чтоб потом не клялись.»', opts: opts });
}
function eco_dlgLoanMom(npc, lenderId, name) {
  const off = loanOffer(lenderId, 'mom');
  if (!off.ok) {
    dialog({ name: name, npc: npc, text: '«' + off.why + '»', opts: [{ t: 'Понятно', fn: function () { dialog(null); } }] });
    return;
  }
  const lim = eco_limits(lenderId, 'mom');
  const amount = Math.round(rand(lim.min, lim.max) / 50) * 50;
  const opts = [];
  opts.push({
    t: 'Оформить на мать: ' + fmt(amount), fn: function () {
      const l = takeLoan(lenderId, amount, 'mom');
      if (l) toast('Мать расписалась поручительницей. Её будут доставать — не тебя.', 'gold');
      dialog(null);
    },
  });
  opts.push({ t: 'Не надо', fn: function () { dialog(null); } });
  dialog({
    name: name, npc: npc,
    text: '«На мать? Ладно. Только она потом спросит, зачем. Сумма — ' + fmt(amount) + '.»',
    opts: opts,
  });
}
function eco_dlgLoanGuar(npc, lenderId, name, gid) {
  const chk = eco_loanCheck(lenderId, 'guarantor', gid);
  const lim = eco_limits(lenderId, 'self');
  const amount = Math.round(rand(lim.min, lim.max) / 50) * 50;
  const opts = [];
  opts.push({
    t: 'Поручитель: ' + fmt(amount), fn: function () {
      const l = takeLoan(lenderId, amount, 'guarantor', gid);
      if (l) toast('Поручитель подписал. Теперь и за него стыдно.', 'gold');
      else toast('Не вышло.', 'bad');
      dialog(null);
    },
  });
  opts.push({ t: 'Не, я передумал', fn: function () { dialog(null); } });
  dialog({
    name: name, npc: npc,
    text: chk.ok ? '«Поручитель есть? Тогда с его слов — возьму. Сумма ' + fmt(amount) + '. И другу потом сам объяснишь.»'
      : '«' + chk.why + '»',
    opts: opts,
  });
}
function eco_dlgRepay(npc, lenderId) {
  const loans = eco_openLoans().filter(l => !lenderId || l.lender === lenderId);
  if (!loans.length) {
    dialog({ name: (npc && npc.name) || 'Кредитор', npc: npc, text: 'Тебе бы долги отдавать, а не кредиты брать.', opts: [{ t: 'Пока', fn: function () { dialog(null); } }] });
    return;
  }
  const opts = [];
  for (const l of loans) {
    opts.push({
      t: 'Отдать ' + fmt(l.left) + ' (' + (l.name || l.lender) + ')', fn: function () {
        if (repayLoan(l.id, l.left) === false) toast('Не вышло. Денег не хватает.', 'bad');
        else toast('Долг гашен.', 'good');
        dialog(null);
      },
    });
  }
  opts.push({ t: 'Потом', fn: function () { dialog(null); } });
  dialog({ name: (npc && npc.name) || 'Кредитор', npc: npc, text: 'Конечно, отдавай. Долгов у тебя: ' + fmt(totalDebt()) + '.', opts: opts });
}
function eco_dlgLawyer(npc) {
  G.flags = G.flags || {};
  G.flags.lawyerOk = 1;
  const bank = totalDebt('bank');
  const people = totalDebt('people');
  const hasMom = !!G.flags.momLawyer;
  const opts = [];
  if (bank > 0) {
    opts.push({
      t: 'Списать банковские кредиты (' + fmt(bank) + ')', fn: function () {
        const ok = doBankrupt();
        if (!ok) toast('Адвокат: «Сначала приходите с матерью. И с заявлением.»', 'bad');
        dialog(null);
      },
    });
  }
  opts.push({
    t: 'Сколько я должен?', fn: function () {
      dialog({
        name: 'Адвокат Рудольф', npc: npc,
        text: 'Банку — ' + fmt(bank) + ', «пацанам» — ' + fmt(people) + '.\nСписываются только банковские. Долги «пацанам», на мать и по поручительству — нет.\n' + (hasMom ? 'Мать рядом: с её подписью банк пойдёт навстречу.' : 'Мать не пришла: без её подписи банк будет спорить.'),
        opts: [{ t: 'Понятно', fn: function () { dialog(null); } }],
      });
    },
  });
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({
    name: 'Адвокат Рудольф', npc: npc,
    text: 'Адвокат устало перебирает бумаги.\nСписываются только банковские кредиты. Долги «пацанам», на мать и по поручительству — нет.\n' + (hasMom ? 'Мать рядом: с её подписью банк пойдёт навстречу.' : 'Мать не пришла: без её подписи банк будет спорить.'),
    opts: opts,
  });
}
function eco_dlgBuyer(npc) {
  const inv = G.inv || {};
  const opts = [];
  const kinds = [];
  for (const k in inv) {
    if (!inv[k]) continue;
    const it = ITEMS[k];
    if (!it || !it.price) continue;
    kinds.push(k);
  }
  if (kinds.length) {
    opts.push({
      t: 'Заложить вещи', fn: function () {
        const opts2 = [];
        for (const k of kinds) {
          const it = ITEMS[k];
          opts2.push({
            t: (it.name || k) + ' — ' + fmt(Math.round(it.price * 0.4)), fn: function () {
              const n = Math.min(inv[k], 1);
              if (eco_pawn(k, n)) { toast('Забрал ' + fmt(Math.round(it.price * 0.4)) + ' и даже не моргнул.', 'good'); eco_dlgBuyer(npc); }
              else toast('Не вышло.', 'bad');
            },
          });
        }
        opts2.push({ t: 'Не, оставлю', fn: function () { eco_dlgBuyer(npc); } });
        dialog({ name: (npc && npc.name) || 'Скупщик', npc: npc, text: '«Ну, давай, что закладываешь. За половину цены — как всегда.»', opts: opts2 });
      },
    });
  }
  opts.push({ t: 'Что у тебя есть?', fn: function () { dialog({ name: (npc && npc.name) || 'Скупщик', npc: npc, text: '«Цветы принимаю. Только свежие. Или как обычно — с рынка?»', opts: [{ t: 'Пока', fn: function () { dialog(null); } }] }); } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  dialog({ name: (npc && npc.name) || 'Скупщик', npc: npc, text: '«Заходи. Если есть что заложить — говори сразу.»', opts: opts });
}
function eco_pawn(kind, n) {
  const it = ITEMS[kind];
  if (!it || !it.price) return false;
  const have = (G.inv && G.inv[kind]) || 0;
  n = Math.min(have, Math.max(1, Math.round(n || 1)));
  if (n <= 0) return false;
  const price = Math.round(it.price * 0.4);
  if (price <= 0) return false;
  G.inv[kind] = have - n;
  if (G.inv[kind] <= 0) delete G.inv[kind];
  earn(price, 'заложил: ' + (it.name || kind));
  emit('sell', kind, n, price);
  return true;
}
function eco_dlgBoss(npc) {
  const opts = [];
  for (const id in JOBS) {
    const J = JOBS[id];
    opts.push({
      t: J.name + ' (' + fmt(J.pay) + ' за смену)', fn: function () {
        const ok = eco_hasMod('startJob') ? call('startJob', id) : jobStart(id);
        if (!ok) toast('Пока не выходит. Спроси позже.', 'bad');
        dialog(null);
      },
    });
  }
  if (G.job) opts.push({ t: 'Уволиться с работы', fn: function () { eco_quitJob(); dialog(null); } });
  opts.push({ t: 'Пока', fn: function () { dialog(null); } });
  dialog({
    name: (npc && npc.name) || 'Начальник', npc: npc,
    text: '«Работа есть: ' + (G.job ? eco_jobName(G.job) : 'ни одна') + '. Плата — так себе, но и работа не тяжёлая.\nТолько не сиди на одной и той же дольше трёх дней — надорвёшься.»',
    opts: opts,
  });
}
function eco_lawyerSpot(spot) { eco_dlgLawyer(null); }

// перехват разговора: роли экономики — свои диалоги, остальное — к ИИ
function eco_talkTo(n) {
  if (!n) return;
  const d = n.def || n;
  const role = d && d.role;
  if (role === 'mfo' || role === 'bank' || role === 'lender' || role === 'lawyer' || role === 'buyer' || role === 'mother' || role === 'kent' || role === 'boss' || role === 'clerk') {
    if (eco_talkRole(role, n)) return;
  }
  if (eco_prevTalkTo) { eco_prevTalkTo(n); return; }
  if (role) eco_talkRole(role, n);
}

// ===== Телефон: вкладка «Долги» =====
function eco_row(parent, label, value) {
  const row = document.createElement('div');
  row.className = 'shop-item';
  row.style.marginBottom = '5px';
  const s = document.createElement('span'); s.textContent = label;
  const b = document.createElement('b'); b.textContent = value;
  row.appendChild(s); row.appendChild(b);
  parent.appendChild(row);
  return row;
}
function eco_btn(parent, text, fn, dis) {
  const b = document.createElement('button');
  b.textContent = text;
  if (dis) { b.disabled = true; b.style.opacity = '.4'; }
  b.addEventListener('click', fn);
  parent.appendChild(b);
  return b;
}
function eco_loanTitle(l) {
  let t = l.name || eco_LEND_NAME[l.lender] || l.lender;
  if (l.who === 'mom') t += ' (на мать)';
  else if (l.who === 'guarantor') t += ' (поручитель: ' + (l.guarantorId || 'друг') + ')';
  if (l.kind === 'bank') t += ' · банк';
  else t += ' · пацанам';
  return t;
}
function eco_loanInfo(l) {
  const days = Math.max(0, Math.ceil(l.due - G.time));
  return 'Ставка ' + Math.round((l.rate || 0) * 100) + '% в день · срок ' + l.term + ' дн. · осталось дней: ' + days;
}
function eco_renderDebt(body) {
  const e = eco_state();
  const sm = Math.round(smell());
  eco_row(body, 'Деньги', fmt(balance()));
  eco_row(body, 'Долг', fmt(totalDebt()));
  const srow = eco_row(body, 'Запах', sm + ' / 100' + (sm >= 40 ? ' — воняет' : ''));
  if (sm >= 40) srow.style.color = '#d7263d';
  const hist = Math.round(e.hist || 0);
  const hrow = eco_row(body, 'Кредитная история', hist + ' / 100 — ' + eco_histVerdict(hist));
  if (hist < 55) hrow.style.color = '#d7263d';
  const jrow = eco_row(body, 'Работа', G.job ? eco_jobName(G.job) + ' (день ' + jobDays(G.job) + ')' : 'нет');
  if (G.job) eco_btn(jrow, 'Бросить', function () { eco_quitJob(); closePhone(); });
  if (Math.floor(G.time) < 1 && !e.prologChecked) {
    eco_row(body, 'Пролог', 'осталось ценностей: ' + fmt(Math.max(0, eco_worth())));
  }
  if (G.flags && G.flags.lottery && !G.flags.lotteryDone) {
    const trow = eco_row(body, 'Лотерейный билет', 'найден');
    eco_btn(trow, 'Обналичить', function () { closePhone(); cashTicket(); });
  }
  const head = document.createElement('div');
  head.style.cssText = 'font-size:12px;font-weight:900;color:#5b6478;margin:10px 0 4px';
  head.textContent = 'Кредиты';
  body.appendChild(head);
  const loans = eco_openLoans();
  if (!loans.length) {
    const em = document.createElement('div');
    em.className = 'empty';
    em.style.padding = '10px';
    em.textContent = 'Долгов нет. Пока.';
    body.appendChild(em);
  }
  for (const l of loans) {
    const card = document.createElement('div');
    card.className = 'loan' + (l.overdue ? ' over' : '');
    const ln = document.createElement('div'); ln.className = 'ln';
    const n1 = document.createElement('span'); n1.textContent = eco_loanTitle(l);
    const n2 = document.createElement('b'); n2.textContent = fmt(l.left);
    ln.appendChild(n1); ln.appendChild(n2);
    card.appendChild(ln);
    const t1 = document.createElement('div'); t1.className = 'lt';
    t1.textContent = eco_loanInfo(l);
    card.appendChild(t1);
    if (l.overdue) {
      const t2 = document.createElement('div'); t2.className = 'lt bad';
      t2.textContent = 'ПРОСРОЧКА! Кредитор ждёт, и это плохо.';
      card.appendChild(t2);
    }
    const row = document.createElement('div');
    row.className = 'shop-item';
    row.style.marginTop = '6px';
    const sp = document.createElement('span');
    sp.textContent = 'Осталось ' + fmt(l.left);
    row.appendChild(sp);
    eco_btn(row, 'Погасить', function () {
      if (repayLoan(l.id, l.left) === false) toast('Денег не хватает.', 'bad');
      else closePhone();
    }, !canPay(l.left));
    eco_btn(row, 'Позвонить', function () { closePhone(); eco_queueLenderCall(l); eco_pumpCalls(0); });
    card.appendChild(row);
    body.appendChild(card);
  }
}
function eco_addStyle() {
  if (typeof document === 'undefined') return;
  if (document.getElementById('eco-tabs-style')) return;
  const st = document.createElement('style');
  st.id = 'eco-tabs-style';
  st.textContent = '.ph-tabs{overflow-x:auto;overflow-y:hidden;scrollbar-width:none}.ph-tabs::-webkit-scrollbar{display:none}.ph-tabs button{flex:0 0 auto;padding:7px 9px}';
  document.head.appendChild(st);
}

// ===== Запуск и тик =====
function initEconomy() {
  const fresh = G.state !== 'play';
  G.eco = {
    hist: 60, taken: 0, repaid: 0, late: 0, jobs: {}, mood: 70, sleep: 100,
    warnT: 0, hint: 0, prologChecked: 0, prologue: null, deadline: 0, ticket: 0, won: 0, over: 0,
  };
  if (fresh) {
    G.loans = [];
    G.nextLoan = 1;
    G.cash = 3000; G.bank = 97000; G.job = 'office';
    G.devil = 0; G.human = 100; G.known = 0;
    G.odor = 0; G.hang = 0; G.food = 85; G.clean = 90; G.breath = 90;
    G.wanted = 0; G.wantedBy = null;
    G.flags = {};
  } else {
    if (!G.loans) G.loans = [];
    if (!G.nextLoan) G.nextLoan = 1;
  }
  eco_calls = [];
  eco_addStyle();
  addPhoneTab('debt', 'Долги', eco_renderDebt);
  notify('День 1', 'У тебя работа и 100 000 ₽. Избавься от них сегодня: прогуляй работу, заложи вещи, проиграй остальное.');
}
function updateEconomy(dt) {
  const e = eco_state();
  checkLoans();
  // если модуля подработок нет — смена сама кончается на следующий день
  if (!eco_hasMod('updateJobs') && JOBS[G.job] && e.jobDay !== undefined && Math.floor(G.time) > e.jobDay) {
    jobEnd(G.job, JOBS[G.job].pay);
  }
  // миллион: три дня на раздачу долгов
  if (e.deadline && G.time > e.deadline) {
    e.deadline = 0;
    if (totalDebt() > 0) {
      G.wanted = Math.max(G.wanted || 0, 2);
      G.wantedBy = 'collector';
      emit('wanted', G.wanted);
      notify('Коллекторы пришли', 'Миллион есть, а долги не отданы. Вот и гости.', 'bad');
    }
  }
  eco_pumpCalls(dt);
  eco_prologueHints(dt);
}

// ===== События =====
on('day', function (n) { eco_dayCheck(n); });
// перехват разговора делаем на старте игры — тогда не важно, в каком порядке собраны модули
on('start', function () {
  if (typeof MODS === 'undefined') return;
  const cur = MODS.talkTo;
  if (cur && cur !== eco_talkTo) eco_prevTalkTo = cur;
  reg('talkTo', eco_talkTo);
});
on('talk', function (npc) {
  if (!npc) return;
  const d = npc.def || npc;
  if (!d) return;
  if (typeof UI !== 'undefined' && UI.dlg) return;
  if (d.role === 'mfo' || d.role === 'bank' || d.role === 'lender' || d.role === 'lawyer' || d.role === 'buyer') eco_talkRole(d.role, npc);
});

// ===== Регистрация =====
if (typeof MODS !== 'undefined') eco_prevTalkTo = MODS.talkTo || null;
reg('initEconomy', initEconomy);
reg('updateNeeds', updateNeeds);
reg('updateEconomy', updateEconomy);
reg('balance', balance);
reg('canPay', canPay);
reg('pay', pay);
reg('earn', earn);
reg('addDevil', addDevil);
reg('addHuman', addHuman);
reg('devilRank', devilRank);
reg('authority', authority);
reg('smell', smell);
reg('stinksFor', stinksFor);
reg('wash', wash);
reg('drink', drink);
reg('loanOffer', loanOffer);
reg('takeLoan', takeLoan);
reg('repayLoan', repayLoan);
reg('totalDebt', totalDebt);
reg('checkLoans', checkLoans);
reg('jobStart', jobStart);
reg('jobEnd', jobEnd);
reg('jobDays', jobDays);
reg('findTicket', findTicket);
reg('cashTicket', cashTicket);
reg('canBankrupt', canBankrupt);
reg('doBankrupt', doBankrupt);
reg('gameOver', gameOver);
reg('talkRole', eco_talkRole);
reg('lawyerSpot', eco_lawyerSpot);
reg('pawnItem', eco_pawn);
reg('quitJob', eco_quitJob);
reg('talkTo', eco_talkTo);
