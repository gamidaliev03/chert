// ===== Досуг: отдых, магазины, азартные игры, подработки (владелец: leisure) =====

// --- Каталог отдыха: вид точки в мире (spot) ---
const LEISURE = [
  { id: 'bar', name: 'Бар', icon: '🍺', desc: 'Тихо посидеть, громко забыть.', spot: 'bar' },
  { id: 'club', name: 'Клуб', icon: '🕺', desc: 'Толпа, свет, и никто не считает твои деньги.', spot: 'club' },
  { id: 'bath', name: 'Сауна и баня', icon: '🧖', desc: 'Отдохнуть и смыть с себя вчерашнее.', spot: 'bath' },
  { id: 'billiard', name: 'Бильярд', icon: '🎱', desc: 'Бить по шарам — и по нервам.', spot: 'pool' },
  { id: 'darts', name: 'Дартс', icon: '🎯', desc: 'Кто-то попадает. Иногда это ты.', spot: 'darts' },
  { id: 'slots', name: 'Игровые автоматы', icon: '🎰', desc: 'Рубашка крутится, и с ней — твоя жизнь.', spot: 'slots' },
  { id: 'shell', name: 'Напёрстки', icon: '🥤', desc: 'Три стакана и одна ловкость рук.', spot: 'shell' },
  { id: 'cards', name: 'Карты', icon: '🃏', desc: 'Подкидной дурак или что-то похуже.', spot: 'cards' },
  { id: 'hookah', name: 'Кальян', icon: '💨', desc: 'Час спокойствия под медный котёл.', spot: 'hookah' },
  { id: 'cinema', name: 'Кино', icon: '🎬', desc: 'Час чужой истории вместо своей.', spot: 'cinema' },
  { id: 'mall', name: 'Торговый центр', icon: '🛍', desc: 'Витрины, скидки и чужие кошельки.', spot: 'mall' },
  { id: 'beach', name: 'Пляж', icon: '🏖', desc: 'Лечь и смотреть на небо, пока есть время.', spot: 'beach' },
  { id: 'camp', name: 'Костёр', icon: '🔥', desc: 'Погреться и поговорить о жизни.', spot: 'camp' },
  { id: 'sport', name: 'Спортплощадка', icon: '⚽', desc: 'Побегать и поколотиться мячом.', spot: 'sport' },
  { id: 'dance', name: 'Танцы', icon: '💃', desc: 'Танцпол — место, где забывают о долгах.', spot: 'dance' },
  { id: 'karaoke', name: 'Караоке', icon: '🎤', desc: 'Спеть что-нибудь, что все знают.', spot: 'karaoke' },
  { id: 'shashlik', name: 'Шашлыки', icon: '🍢', desc: 'Мясо, угли, и ни одного дела.', spot: 'shashlik' },
  { id: 'trampoline', name: 'Батут', icon: '🤸', desc: 'Подпрыгнуть и упасть смешнее, чем встал.', spot: 'trampoline' },
  { id: 'swing', name: 'Качели', icon: '🎠', desc: 'Ещё чуть-чуть — и отпустишь.', spot: 'swing' },
  { id: 'meditation', name: 'Медитация', icon: '🧘', desc: 'Посидеть тихо. Человек внутри тебя ещё жив.', spot: 'meditation' },
  { id: 'fishing', name: 'Рыбалка', icon: '🐟', desc: 'Удочка, тишина и редкая удача.', spot: 'fish' },
  { id: 'herbs', name: 'Сбор цветов и грибов', icon: '🍄', desc: 'Лес отдаёт, если просить вежливо.', spot: 'forest' },
  { id: 'swim', name: 'Купание', icon: '🏊', desc: 'Холодная вода быстро прочищает голову.', spot: 'swim' },
  { id: 'table', name: 'Стол', icon: '🍽', desc: 'Поесть за счёт дома.', spot: 'table' },
  { id: 'tv', name: 'Телевизор', icon: '📺', desc: 'Чужые новости и чужое счастье.', spot: 'tv' },
  { id: 'bench', name: 'Скамейка', icon: '🪑', desc: 'Просто сесть и ничего не делать.', spot: 'bench' },
  { id: 'square', name: 'Площадь', icon: '🏛', desc: 'Пройтись и послушать, что говорят.', spot: 'square' },
  { id: 'lake', name: 'Озеро', icon: '🏞', desc: 'Тишина у воды.', spot: 'lake' },
  { id: 'boat', name: 'Катер', icon: '⛵', desc: 'Прокатиться и подышать.', spot: 'boat' }
];

// --- Еда в лавке ---
const LEI_FOOD = {
  shashlik: { name: 'Шашлык', icon: '🍢', price: 350, food: 35 },
  shawarma: { name: 'Шаурма', icon: '🌯', price: 250, food: 28 },
  beer: { name: 'Пиво', icon: '🍺', price: 180, food: 6, drink: 12 },
  coffee: { name: 'Кофе', icon: '☕', price: 120, food: 10, clean: 4 }
};
const LEI_TICKET = { name: 'Лотерейный билет', icon: '🎟', price: 500 };

// --- Лавки ---
const LEI_SHOPS = {
  default: { name: 'Лавка', text: 'Запах хлеба, палёного и ещё чего-то.', stock: ['cracker', 'banana', 'gum', 'wipes', 'soap', 'energy', 'spray', 'decoy'], food: ['shashlik', 'shawarma', 'beer', 'coffee'] },
  shop: { name: 'Лавка', text: 'Запах хлеба, палёного и ещё чего-то.', stock: ['cracker', 'banana', 'gum', 'wipes', 'soap', 'energy', 'spray', 'decoy'], food: ['shashlik', 'shawarma', 'beer', 'coffee'] },
  mall: { name: 'Торговый центр', text: 'Тут всё дороже, чем нужно, и всё смотрит на твой кошелёк.', stock: ['energy', 'gum', 'wipes', 'soap', 'spray', 'decoy'], food: ['shawarma', 'coffee', 'beer'] }
};

// --- Мелкие помощники (мягкие вызовы чужих модулей) ---
function lei_hasMod(name) { return typeof MODS !== 'undefined' && !!MODS[name]; }
function lei_cash() { if (typeof balance === 'function') return balance(); return (G.cash || 0) + (G.bank || 0); }
function lei_pay(n, why) {
  n = Math.round(n || 0);
  if (n <= 0) return true;
  if (lei_hasMod('pay')) return call('pay', n, why) !== false;
  if (typeof pay === 'function') return pay(n, why) !== false;
  if (lei_cash() < n) return false;
  if ((G.cash || 0) >= n) G.cash -= n;
  else { const c = G.cash || 0; G.cash = 0; G.bank = (G.bank || 0) - (n - c); }
  return true;
}
function lei_earn(n, why) {
  n = Math.round(n || 0);
  if (n <= 0) return true;
  if (lei_hasMod('earn')) { call('earn', n, why); return true; }
  if (typeof earn === 'function') { earn(n, why); return true; }
  G.cash = (G.cash || 0) + n;
  return true;
}
function lei_devil(n, why) {
  if (typeof addDevil === 'function') { addDevil(n, why); return; }
  G.devil = clamp((G.devil || 0) + n, 0, 100);
  G.human = clamp((G.human || 0) - n * 0.7, 0, 100);
}
function lei_human(n) {
  if (typeof addHuman === 'function') { addHuman(n, 'отдых'); return; }
  G.human = clamp((G.human || 0) + n, 0, 100);
}
function lei_drink(n) {
  if (n <= 0) return;
  if (typeof drink === 'function') { drink(n); return; }
  G.hang = clamp((G.hang || 0) + n * 0.7, 0, 100);
}
function lei_wash(kind) {
  if (typeof wash === 'function') { wash(kind || 'water'); return; }
  G.clean = 100;
}
function lei_food(n) { G.food = clamp((G.food || 0) + n, 0, 100); }
function lei_skill(k) { return (G.skills && G.skills[k]) || 1; }

// --- Простое занятие: заплатить, получить кайф, стать чуть человекее ---
function lei_activity(o) {
  const opts = [];
  const cost = o.cost || 0;
  opts.push({ t: cost > 0 ? ('За ' + fmt(cost) + ' — давай') : 'Давай', fn: function () {
    if (cost > 0 && !lei_pay(cost, o.name)) { toast('Не хватило денег', 'bad'); dialog(null); return; }
    if (o.food) lei_food(o.food);
    if (o.drink) lei_drink(o.drink);
    if (o.clean) G.clean = clamp((G.clean || 0) + o.clean, 0, 100);
    if (o.human) lei_human(o.human);
    if (o.devil) lei_devil(o.devil, o.name);
    if (o.stam && typeof PL !== 'undefined') PL.stam = clamp(PL.stam - o.stam, 0, 100);
    emit('leisure', o.id);
    toast((o.icon || '') + ' ' + o.name + ': настроение +' + (o.fun || 3), 'good');
    dialog(null);
  } });
  opts.push({ t: 'Не сейчас', fn: function () { dialog(null); } });
  dialog({ name: (o.icon || '') + ' ' + o.name, text: o.text, opts: opts });
}

// --- Точки отдыха ---
function lei_h_bar(spot) { lei_activity({ id: 'bar', name: 'Бар', icon: '🍺', text: 'Бармен подмигивает: «За счёт заведения? С тобой приятно.»', cost: 300, fun: 5, drink: 10, human: 1 }); }
function lei_h_club(spot) { lei_activity({ id: 'club', name: 'Клуб', icon: '🕺', text: 'Свет, толпа и никаких вопросов о долгах.', cost: 700, fun: 10, drink: 14, devil: 2 }); }
function lei_h_bath(spot) { lei_activity({ id: 'bath', name: 'Сауна', icon: '🧖', text: 'Пахнет веником и чужими грехами. Пар снимает и то, и другое.', cost: 400, fun: 6, clean: 40, human: 4 }); }
function lei_h_hookah(spot) { lei_activity({ id: 'hookah', name: 'Кальян', icon: '💨', text: 'Медный котёл, табак и час без суеты.', cost: 500, fun: 8, drink: 8, human: 2 }); }
function lei_h_cinema(spot) { lei_activity({ id: 'cinema', name: 'Кино', icon: '🎬', text: 'Час чужой истории. Идёт — значит, не ты.', cost: 450, fun: 7, human: 3 }); }
function lei_h_dance(spot) { lei_activity({ id: 'dance', name: 'Танцы', icon: '💃', text: 'Танцпол — место, где прощаются с днём.', cost: 200, fun: 9, drink: 6, devil: 2 }); }
function lei_h_karaoke(spot) { lei_activity({ id: 'karaoke', name: 'Караоке', icon: '🎤', text: 'Микрофон дрожит, зал поёт. Ты тоже.', cost: 400, fun: 8, human: 3 }); }
function lei_h_shashlik(spot) { lei_activity({ id: 'shashlik', name: 'Шашлыки', icon: '🍢', text: 'Мясо на углях. Дёшево бывает только одно.', cost: 350, fun: 6, food: 35 }); }
function lei_h_mall(spot) {
  lei_activity({ id: 'mall', name: 'Торговый центр', icon: '🛍', text: 'Витрины, скидки и чужие кошельки.', cost: 200, fun: 4, human: 1 });
}
function lei_h_beach(spot) { lei_activity({ id: 'beach', name: 'Пляж', icon: '🏖', text: 'Песок, соль и ветер. Лежи, пока есть время.', fun: 6, food: 4 }); }
function lei_h_camp(spot) { lei_activity({ id: 'camp', name: 'Костёр', icon: '🔥', text: 'Костёр греет и слушает. Обычно молчит, потом говорит.', fun: 5 }); }
function lei_h_sport(spot) { lei_activity({ id: 'sport', name: 'Спортплощадка', icon: '⚽', text: 'Мяч, ворота и ноги. Беги, пока бегается.', fun: 6, stam: 22 }); }
function lei_h_trampoline(spot) { lei_activity({ id: 'trampoline', name: 'Батут', icon: '🤸', text: 'Прыгай, пока не надоест. Потом ещё.', fun: 9, stam: 12 }); }
function lei_h_swing(spot) { lei_activity({ id: 'swing', name: 'Качели', icon: '🎠', text: 'Ещё чуть-чуть — и отпустишь.', fun: 6, human: 2 }); }
function lei_h_meditation(spot) { lei_activity({ id: 'meditation', name: 'Медитация', icon: '🧘', text: 'Тихо. Просто дыши. Человек внутри тебя ещё жив.', fun: 4, human: 9 }); }
function lei_h_swim(spot) { lei_activity({ id: 'swim', name: 'Купание', icon: '🏊', text: 'Холодная вода прочищает голову быстрее любого аспирина.', fun: 7, clean: -20 }); }
function lei_h_table(spot) { lei_activity({ id: 'table', name: 'Обед', icon: '🍽', text: 'Тёплое и почти бесплатно. Редкость.', cost: 150, fun: 4, food: 25 }); }
function lei_h_tv(spot) { lei_activity({ id: 'tv', name: 'Телевизор', icon: '📺', text: 'Чужое счастье смотрится спокойнее.', fun: 4 }); }
function lei_h_bench(spot) { lei_activity({ id: 'bench', name: 'Скамейка', icon: '🪑', text: 'Ничего не делать — тоже занятие.', fun: 4, human: 2 }); }
function lei_h_square(spot) { lei_activity({ id: 'square', name: 'Площадь', icon: '🏛', text: 'Пройтись и послушать, что говорят про тебя.', fun: 4, human: 1 }); }
function lei_h_lake(spot) { lei_activity({ id: 'lake', name: 'Озеро', icon: '🏞', text: 'Тишина у воды. Редкий дефицит.', fun: 5, human: 3 }); }
function lei_h_boat(spot) { lei_activity({ id: 'boat', name: 'Катер', icon: '⛵', text: 'Прокатиться, подышать, вернуться.', fun: 6, human: 1 }); }
function lei_h_forest(spot) { lei_gather(); }

// --- Сбор в лесу: грибы и цветы ---
function lei_gather() {
  const opts = [];
  opts.push({ t: 'Собрать грибы', fn: function () {
    if (Math.random() < 0.6) {
      const n = 1 + Math.floor(Math.random() * 2);
      G.bag = G.bag || {};
      G.bag.mushroom = (G.bag.mushroom || 0) + n;
      toast('Грибы: ' + n + ' шт. Потом отдашь флористке.', 'good');
    } else toast('Только сырое мясо и мох. Грибы сегодня не пошли.', 'info');
    emit('leisure', 'herbs');
    dialog(null);
  } });
  opts.push({ t: 'Набрать трав', fn: function () {
    G.bag = G.bag || {};
    G.bag.herb = (G.bag.herb || 0) + 1;
    toast('Травы — штука', 'good');
    emit('leisure', 'herbs');
    dialog(null);
  } });
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({ name: '🍄 Лес', text: 'В лесу есть грибы, травы и следы, которые лучше не разгадывать.', opts: opts });
}

// --- Азартные игры ---
function playSlots(bet) {
  bet = Math.max(100, Math.round(bet || 100));
  if (!lei_pay(bet, 'игровые автоматы')) { toast('Не хватило денег', 'bad'); return { win: false, delta: 0, payout: 0, bet: bet }; }
  const syms = ['🍒', '🍋', '⭐', '💎', '7️⃣'];
  const w = [30, 22, 16, 10, 6];
  const tot = w[0] + w[1] + w[2] + w[3] + w[4];
  const luck = 1 + lei_skill('luck') * 0.05;
  const reels = [];
  for (let i = 0; i < 3; i++) {
    let r = Math.random() * tot, idx = 0;
    for (let k = 0; k < w.length; k++) { r -= w[k] * (k >= 3 ? luck : 1); if (r <= 0) { idx = k; break; } idx = k; }
    reels.push(syms[idx]);
  }
  let payout = 0;
  if (reels[0] === reels[1] && reels[1] === reels[2]) payout = bet * (reels[0] === '7️⃣' ? 30 : reels[0] === '💎' ? 20 : reels[0] === '⭐' ? 10 : 5);
  else if (reels[0] === reels[1] || reels[1] === reels[2] || reels[0] === reels[2]) payout = bet * 2;
  if (payout > 0) lei_earn(payout, 'выигрыш в автомате');
  const delta = payout - bet;
  emit('gamble', 'slots', bet, delta);
  return { win: payout > 0, delta: delta, payout: payout, bet: bet, reels: reels };
}
function playShell(bet) {
  bet = Math.max(100, Math.round(bet || 100));
  if (!lei_pay(bet, 'напёрстки')) { toast('Не хватило денег', 'bad'); return { win: false, delta: 0, payout: 0, bet: bet }; }
  const win = Math.random() < 0.3 + lei_skill('luck') * 0.03;
  const payout = win ? bet * 2 : 0;
  if (payout > 0) lei_earn(payout, 'напёрстки');
  const delta = payout - bet;
  emit('gamble', 'shell', bet, delta);
  return { win: win, delta: delta, payout: payout, bet: bet };
}
function playDarts(bet) {
  bet = Math.max(100, Math.round(bet || 100));
  if (!lei_pay(bet, 'дартс')) { toast('Не хватило денег', 'bad'); return { win: false, delta: 0, payout: 0, bet: bet }; }
  const aim = lei_skill('luck') * 7 + (G.skills && G.skills.charisma ? 0 : 0) + Math.random() * 45;
  const win = aim >= 45;
  const payout = win ? bet * 2 : 0;
  if (payout > 0) lei_earn(payout, 'дартс');
  const delta = payout - bet;
  emit('gamble', 'darts', bet, delta);
  return { win: win, delta: delta, payout: payout, bet: bet, score: Math.round(aim) };
}
function playBilliard(bet) {
  bet = Math.max(100, Math.round(bet || 100));
  if (!lei_pay(bet, 'бильярд')) { toast('Не хватило денег', 'bad'); return { win: false, delta: 0, payout: 0, bet: bet }; }
  const stam = (typeof PL !== 'undefined' && PL.stam) || 50;
  const win = Math.random() * 60 + stam * 0.4 + lei_skill('luck') * 3 >= 60;
  const payout = win ? bet * 2 : 0;
  if (payout > 0) lei_earn(payout, 'бильярд');
  const delta = payout - bet;
  emit('gamble', 'billiard', bet, delta);
  return { win: win, delta: delta, payout: payout, bet: bet };
}
function lei_playCards(bet) {
  bet = Math.max(100, Math.round(bet || 100));
  if (!lei_pay(bet, 'карты')) { toast('Не хватило денег', 'bad'); return { win: false, delta: 0, payout: 0, bet: bet }; }
  const win = Math.random() < 0.42 + lei_skill('luck') * 0.03;
  const payout = win ? bet * 2 : 0;
  if (payout > 0) lei_earn(payout, 'карты');
  const delta = payout - bet;
  emit('gamble', 'cards', bet, delta);
  return { win: win, delta: delta, payout: payout, bet: bet };
}

// --- Меню ставки ---
function lei_betMenu(o, go) {
  const opts = [];
  for (const b of [100, 500, 1000]) opts.push({ t: 'Ставить ' + fmt(b), fn: function () { go(b); } });
  opts.push({ t: 'Не играть', fn: function () { dialog(null); } });
  dialog({ name: o.name, text: o.text, opts: opts });
}
function lei_h_slots(spot) { lei_betMenu({ name: '🎰 Игровые автоматы', text: 'Рубашки крутятся, монеты падают в желоб. Не смотри вниз.' }, lei_slotsPlay); }
function lei_slotsPlay(bet) {
  const res = playSlots(bet);
  dialog(null);
  if (res.delta > 0) { toast('Автомат: ' + fmt(res.payout) + ' тебе! ' + (res.reels ? res.reels.join(' ') : ''), 'gold'); Snd.coinBig(); }
  else toast('Автомат: ' + fmt(Math.abs(res.delta)) + ' ушло вниз. Крутим ещё?', 'bad');
}
function lei_h_darts(spot) { lei_betMenu({ name: '🎯 Дартс', text: 'Кто-то попадает в центр. Иногда это ты.' }, function (bet) {
  const res = playDarts(bet); dialog(null);
  if (res.delta > 0) toast('Дартс: ' + fmt(res.payout) + '! Очки: ' + res.score, 'gold'); else toast('Дартс: мимо. Очки: ' + res.score, 'bad');
}); }
function lei_h_billiard(spot) { lei_betMenu({ name: '🎱 Бильярд', text: 'Шары стучат, брат пьёт. Ставь на свою удачу.' }, function (bet) {
  const res = playBilliard(bet); dialog(null);
  if (res.delta > 0) toast('Бильярд: ' + fmt(res.payout) + ' — твой шар ушёл в угол!', 'gold'); else toast('Бильярд: мимо лузы', 'bad');
}); }
function lei_h_cards(spot) { lei_betMenu({ name: '🃏 Карты', text: 'Колоду держат ближе к тебе. Как всегда.' }, function (bet) {
  const res = lei_playCards(bet); dialog(null);
  if (res.delta > 0) toast('Карты: ' + fmt(res.payout) + ' — угадал!', 'gold'); else toast('Карты: не угадал', 'bad');
}); }
function lei_h_shell(spot) { lei_betMenu({ name: '🥤 Напёрстки', text: 'Шулер Вася ставит три стакана. Один — с кубиком.' }, lei_shellStart); }

// --- Мини-игра «напёрстки» (настоящий интерфейс) ---
const lei_shell = { done: false, bet: 0, right: 0 };
function lei_shellStart(bet) {
  bet = Math.max(100, Math.round(bet || 100));
  if (!lei_pay(bet, 'напёрстки')) { toast('Не хватило денег', 'bad'); return; }
  const box = document.getElementById('shell'), stage = document.getElementById('shell-stage');
  if (!box || !stage) { toast('Шулер куда-то делся', 'bad'); return; }
  lei_shell.done = false; lei_shell.bet = bet; lei_shell.right = Math.floor(Math.random() * 3);
  stage.innerHTML = '';
  const btns = document.getElementById('shell-btns');
  if (btns) btns.innerHTML = '';
  const ball = document.createElement('div'); ball.className = 'ball';
  stage.appendChild(ball);
  const cups = [];
  for (let i = 0; i < 3; i++) {
    const c = document.createElement('div'); c.className = 'cup';
    c.style.left = (7 + i * 30) + '%';
    c.textContent = '№' + (i + 1);
    stage.appendChild(c);
    cups.push(c);
  }
  ball.style.left = (7 + lei_shell.right * 30 + 3) + '%';
  ball.style.opacity = '0.35';
  const nameEl = document.getElementById('dlg-name2'), textEl = document.getElementById('shell-text');
  if (nameEl) nameEl.textContent = 'Шулер Вася';
  if (textEl) textEl.textContent = 'Кубик под одним из стаканов. Твой ход, брат.';
  box.classList.remove('hidden');
  for (let i = 0; i < cups.length; i++) {
    cups[i].addEventListener('click', function () { lei_shellPick(i, cups, ball); });
  }
  if (btns) {
    const leave = document.createElement('button'); leave.textContent = 'Уйти';
    leave.addEventListener('click', function () { box.classList.add('hidden'); });
    btns.appendChild(leave);
  }
}
function lei_shellPick(i, cups, ball) {
  if (lei_shell.done) return;
  lei_shell.done = true;
  for (let k = 0; k < cups.length; k++) if (k === i) cups[k].classList.add('open');
  ball.style.left = (7 + i * 30 + 3) + '%';
  ball.style.opacity = '1';
  const bet = lei_shell.bet || 100;
  const win = i === lei_shell.right;
  const payout = win ? bet * 2 : 0;
  if (payout > 0) lei_earn(payout, 'напёрстки');
  const delta = payout - bet;
  emit('gamble', 'shell', bet, delta);
  const textEl = document.getElementById('shell-text');
  if (textEl) textEl.textContent = win ? 'Шулер нервничает: «Ты видел?! Ладно, забирай.»' : 'Шулер улыбается: «Ага. Кто следующий?»';
  toast(win ? ('Напёрстки: ' + fmt(payout) + ' твои!') : 'Напёртки: мимо', win ? 'good' : 'bad');
}

// ===== Рыбалка =====
function lei_h_fish(spot) {
  const opts = [];
  opts.push({ t: 'Забросить удочку', fn: function () { lei_fishStart(spot); } });
  opts.push({ t: 'Позже', fn: function () { dialog(null); } });
  dialog({ name: '🐟 Рыбалка', text: 'Вода тихая. Иногда из неё вылезает удача, иногда — нет.', opts: opts });
}
function lei_fishStart(spot) {
  dialog(null);
  G.leisure = G.leisure || {};
  G.leisure.fish = { t: 2 + Math.random() * 4, phase: 'wait', spot: spot };
  lei_fishUI('Жди поклёвки…', 'терпение');
}
function lei_fishUI(text, sub) {
  const box = document.getElementById('fish');
  if (!box) return;
  const t = document.getElementById('fish-text'), s = document.getElementById('fish-sub');
  if (t) { t.textContent = text; t.classList.remove('bite'); }
  if (s) s.textContent = sub || '';
  box.classList.remove('hidden');
}
function lei_fishHide() { const box = document.getElementById('fish'); if (box) box.classList.add('hidden'); }
function lei_fishPrice(fish) {
  const base = FISH[fish.i] ? FISH[fish.i].price : 100;
  return Math.round(base * (0.5 + (fish.w || 1) * 0.25) * (1 + lei_skill('trade') * 0.05));
}
function lei_sellFish(fish) {
  const p = lei_fishPrice(fish);
  G.fish = (G.fish || []).filter(function (f) { return f !== fish; });
  lei_earn(p, 'продал рыбу');
  emit('sell', 'fish', 1, p);
  toast('Продал рыбу за ' + fmt(p), 'gold');
}
function lei_fishCatch(f) {
  G.leisure.fish = null;
  lei_fishHide();
  const luck = 1 + lei_skill('luck') * 0.08;
  let tot = 0; for (const x of FISH) tot += x.w;
  let r = Math.random() * tot, idx = FISH.length - 1;
  for (let i = 0; i < FISH.length; i++) { r -= FISH[i].w * (i >= FISH.length - 2 ? luck : 1); if (r <= 0) { idx = i; break; } }
  const weight = Math.round((0.4 + Math.random() * 3.2) * 10) / 10;
  const fish = { i: idx, w: weight, name: FISH[idx].name };
  G.fish = G.fish || [];
  G.fish.push(fish);
  G.stats.fish = (G.stats.fish || 0) + 1;
  emit('fish', fish);
  const opts = [];
  opts.push({ t: 'Продать сразу (' + fmt(lei_fishPrice(fish)) + ')', fn: function () { lei_sellFish(fish); dialog(null); } });
  opts.push({ t: 'Забрать домой', fn: function () { toast(fish.name + ' — ' + weight + ' кг. Дома продашь дороже?', 'good'); dialog(null); } });
  dialog({ name: '🐟 Поймал!', text: 'Из воды вылез ' + fish.name + ' на ' + weight + ' кг.\nЦена в лавке: ' + fmt(lei_fishPrice(fish)) + '.', opts: opts });
}

// ===== Магазин =====
function lei_giveItem(kind, n) {
  if (lei_hasMod('giveItem')) { call('giveItem', kind, n); return true; }
  if (typeof giveItem === 'function') { giveItem(kind, n); return true; }
  G.inv = G.inv || {};
  G.inv[kind] = (G.inv[kind] || 0) + n;
  return true;
}
function openShop(id, npc) {
  const shop = LEI_SHOPS[id] || LEI_SHOPS.default;
  const opts = [];
  opts.push({ t: 'Купить', fn: function () { lei_shopBuy(id, npc); } });
  opts.push({ t: 'Продать', fn: function () { lei_shopSell(id, npc); } });
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({ name: shop.name, text: shop.text, opts: opts, npc: npc });
}
function lei_shopBuy(id, npc) {
  const shop = LEI_SHOPS[id] || LEI_SHOPS.default;
  const opts = [];
  opts.push({ t: 'Товары', fn: function () { lei_shopItems(id, npc); } });
  opts.push({ t: 'Еда и напитки', fn: function () { lei_shopFood(id, npc); } });
  opts.push({ t: LEI_TICKET.icon + ' ' + LEI_TICKET.name + ' — ' + fmt(LEI_TICKET.price), fn: function () { lei_buyTicket(id, npc); } });
  opts.push({ t: 'Назад', fn: function () { openShop(id, npc); } });
  dialog({ name: shop.name + ' — купить', text: 'Деньги вперёд, товар — попозже.', opts: opts, npc: npc });
}
function lei_shopItems(id, npc) {
  const shop = LEI_SHOPS[id] || LEI_SHOPS.default;
  const opts = [];
  for (const kind of shop.stock) {
    const it = ITEMS[kind];
    if (!it) continue;
    const price = it.price || 200;
    opts.push({ t: it.icon + ' ' + it.name + ' — ' + fmt(price), fn: function () { lei_buyItem(kind, price, id, npc); } });
  }
  opts.push({ t: 'Назад', fn: function () { lei_shopBuy(id, npc); } });
  dialog({ name: shop.name + ' — товары', text: 'Хлеб, соль, спички и кое-что похуже.', opts: opts, npc: npc });
}
function lei_shopFood(id, npc) {
  const shop = LEI_SHOPS[id] || LEI_SHOPS.default;
  const opts = [];
  for (const key in LEI_FOOD) {
    const f = LEI_FOOD[key];
    opts.push({ t: f.icon + ' ' + f.name + ' — ' + fmt(f.price), fn: function () { lei_buyFood(key, id, npc); } });
  }
  opts.push({ t: 'Назад', fn: function () { lei_shopBuy(id, npc); } });
  dialog({ name: shop.name + ' — еда', text: 'Еда — это когда ты не думаешь о деньгах.', opts: opts, npc: npc });
}
function lei_buyItem(kind, price, id, npc) {
  if (!lei_pay(price, 'покупка: ' + kind)) { toast('Не хватило денег', 'bad'); return; }
  lei_giveItem(kind, 1);
  const it = ITEMS[kind];
  emit('buy', kind, 1);
  toast('Куплено: ' + ((it && it.name) || kind), 'good');
  lei_shopItems(id, npc);
}
function lei_buyFood(key, id, npc) {
  const f = LEI_FOOD[key];
  if (!f) return;
  if (!lei_pay(f.price, 'еда: ' + key)) { toast('Не хватило денег', 'bad'); return; }
  lei_food(f.food || 0);
  if (f.drink) lei_drink(f.drink);
  if (f.clean) G.clean = clamp((G.clean || 0) + f.clean, 0, 100);
  emit('buy', key, 1);
  toast('Съел: ' + f.name, 'good');
  lei_shopFood(id, npc);
}
function lei_buyTicket(id, npc) {
  if (!lei_pay(LEI_TICKET.price, 'лотерейный билет')) { toast('Не хватило денег', 'bad'); return; }
  G.flags = G.flags || {};
  G.flags.lottery = 1;
  G.flags.lotteryDone = 0;
  G.flags.lotteryT = 25;
  emit('item', 'ticket', 1);
  toast('Лотерейный билет. Типа выиграл — но типов у нас тут нет.', 'gold');
  lei_shopBuy(id, npc);
}
function lei_shopSell(id, npc) {
  const opts = [];
  const bag = G.bag || {};
  for (const key in GOODS) {
    const n = bag[key] || 0;
    if (n <= 0) continue;
    const price = Math.round(GOODS[key].price * (1 + lei_skill('trade') * 0.05));
    opts.push({ t: GOODS[key].icon + ' ' + GOODS[key].name + ' ×' + n + ' — ' + fmt(price), fn: function () { lei_sellGood(key, n, price, id, npc); } });
  }
  const fish = G.fish || [];
  for (let i = 0; i < fish.length; i++) {
    const f = fish[i];
    opts.push({ t: '🐟 ' + f.name + ' (' + f.w + ' кг) — ' + fmt(lei_fishPrice(f)), fn: function () { lei_sellFish(f); lei_shopSell(id, npc); } });
  }
  if (opts.length > 8) opts.length = 8;   // список не должен вылезать за экран
  if (!opts.length) {
    opts.push({ t: 'Назад', fn: function () { openShop(id, npc); } });
    dialog({ name: lei_shopName(id) + ' — продать', text: 'Нечего продавать. Сорви цветы или поймай рыбу.', opts: opts, npc: npc });
    return;
  }
  opts.push({ t: 'Назад', fn: function () { openShop(id, npc); } });
  dialog({ name: lei_shopName(id) + ' — продать', text: 'Скупщик ждёт. Смотрит на руки, потом на цену.', opts: opts, npc: npc });
}
function lei_shopName(id) { const s = LEI_SHOPS[id] || LEI_SHOPS.default; return s.name; }
function lei_sellGood(key, n, price, id, npc) {
  G.bag = G.bag || {};
  G.bag[key] = Math.max(0, (G.bag[key] || 0) - n);
  const total = price * n;
  lei_earn(total, 'продал ' + key);
  emit('sell', key, n, total);
  toast('Продал за ' + fmt(total), 'gold');
  lei_shopSell(id, npc);
}

// ===== Даркнет =====
function openDarknet(npc) {
  if (!G.flags || !G.flags.darknet) {
    toast('Ты не знаешь, что такое даркнет', 'bad');
    notify('Даркнет?', 'Ты даже не знаешь, что это такое. Спроси кента, который шарит: Женя на Цветущем Саду вроде знает.');
    return;
  }
  const opts = [];
  opts.push({ t: 'Фальшивые права — 2 500 ₽', fn: function () { lei_darkBuy('disguise', 2500, 'Фальшивые права. В полиции не отличают, если не смотрят в упор.'); } });
  opts.push({ t: 'База клиентов (долги, слив) — 4 000 ₽', fn: function () { lei_darkBuy('decoy', 4000, 'Список тех, кому можно продать что угодно. Теперь и ты такой.'); } });
  opts.push({ t: 'Информация о кенте — 1 000 ₽', fn: function () { lei_darkInfo(npc); } });
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({ name: '💻 Даркнет', text: 'Терминал мигает. Здесь нет полиции — здесь есть только ты и кошелёк.', opts: opts, npc: npc });
}
function lei_darkBuy(kind, price, text) {
  if (!lei_pay(price, 'даркнет: ' + kind)) { toast('Не хватило денег', 'bad'); return; }
  lei_giveItem(kind, 1);
  toast(text, 'good');
  dialog(null);
}
function lei_darkInfo(npc) {
  const opts = [];
  if (typeof KENTS !== 'undefined') {
    for (const K of KENTS) {
      const st = (G.kents && G.kents[K.id]) || {};
      opts.push({ t: K.name + ' — надёжность ' + Math.round(K.rot * 100) + '%', fn: function () {
        if (G.kents && G.kents[K.id]) G.kents[K.id].known = 1;
        toast(K.name + ': надёжность ' + Math.round(K.rot * 100) + '%', 'info');
        dialog(null);
      } });
    }
  }
  opts.push({ t: 'Назад', fn: function () { openDarknet(npc); } });
  dialog({ name: '💻 Даркнет — досье', text: 'Досье на друзей. Дорого, но честно.', opts: opts, npc: npc });
}

// ===== Объявления (доска) =====
let lei_cid = 1;
function genContract() {
  if (!G.contracts) G.contracts = [];
  const list = [
    ['Разгрузить фуру у причала', 800, 'силы'],
    ['Отнести посылку через остров', 600, 'быстро'],
    ['Покрасить забор', 700, 'краска'],
    ['Присмотреть за лавкой', 900, 'доверие'],
    ['Выкопать колодец', 1200, 'лопата'],
    ['Собрать ягоды на продажу', 500, 'корзина'],
    ['Поменять колесо у грузовика', 1000, 'инструмент'],
    ['Сходить в магазин за бабушкой', 400, 'время'],
    ['Перетащить ящики на склад', 700, 'спина'],
    ['Сходить в аптеку за рецептом', 500, 'очередь']
  ];
  const c0 = list[Math.floor(Math.random() * list.length)];
  const con = { id: lei_cid++, title: c0[0], pay: c0[1], need: c0[2], t: 0, took: 0 };
  G.contracts.push(con);
  return con;
}
function openBoard(npc) {
  if (!G.contracts) G.contracts = [];
  while (G.contracts.length < 3) genContract();
  const opts = [];
  for (const c of G.contracts) {
    opts.push({ t: c.title + ' — ' + fmt(c.pay), fn: function () { lei_takeContract(c, npc); } });
  }
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({ name: '📌 Доска объявлений', text: 'Объявления на той стороне. Одни мелкие, другие — с подвохом.', opts: opts, npc: npc });
}
function lei_takeContract(c, npc) {
  if (!c || c.took) { toast('Ты уже взял это объявление', 'bad'); return; }
  c.took = 1;
  emit('contract', c);
  const handled = (typeof EVH !== 'undefined' && EVH['contract'] && EVH['contract'].length) || lei_hasMod('contract');
  if (!handled) {
    G.leisure = G.leisure || {};
    G.leisure.work = { c: c, t: 22 };
    notify('Взял объявление: ' + c.title, 'Нужно: ' + c.need + '. Заплатят ' + fmt(c.pay) + '.');
  } else {
    notify('Взял объявление: ' + c.title, 'Нужно: ' + c.need + '. Заплатят ' + fmt(c.pay) + '.');
  }
  dialog(null);
}

// ===== Точки мира: баки, ульи, гнёзда =====
const lei_cd = {};
function lei_cdKey(kind, obj) { return kind + ':' + Math.round((obj && obj.x) || 0) + ':' + Math.round((obj && obj.z) || 0); }
function useWorld(kind, obj) {
  if (kind === 'bin') { lei_bin(obj); return; }
  if (kind === 'hive') { lei_hive(obj); return; }
  if (kind === 'nest') { lei_nest(obj); return; }
  call('spotCustom', obj);
}
function lei_bin(obj) {
  const key = lei_cdKey('bin', obj);
  if ((lei_cd[key] || 0) > 0) { toast('Бак ещё воняет, сюда не лезь', 'bad'); return; }
  lei_cd[key] = 40;
  const r = Math.random();
  if (r < 0.35) {
    const n = 20 + Math.floor(Math.random() * 250);
    lei_earn(n, 'нашёл в баке');
    toast('В баке: ' + fmt(n), 'good');
  } else if (r < 0.62) {
    const kinds = ['cracker', 'gum', 'wipes', 'soap', 'banana'];
    const k = kinds[Math.floor(Math.random() * kinds.length)];
    lei_giveItem(k, 1);
    toast('В баке: ' + ((ITEMS[k] && ITEMS[k].name) || k), 'good');
  } else {
    toast('В баке только бутылки и мнение о тебе', 'info');
  }
  G.odor = clamp((G.odor || 0) + 7, 0, 100);
}
function lei_hive(obj) {
  const key = lei_cdKey('hive', obj);
  if ((lei_cd[key] || 0) > 0) { toast('Улей уже разорён, пчёлы злые', 'bad'); return; }
  lei_cd[key] = 60;
  if (Math.random() < 0.55) {
    G.bag = G.bag || {};
    G.bag.honey = (G.bag.honey || 0) + 1;
    toast('Мёд! Целый килограмм', 'good');
  } else toast('Только пчёлы и их мнение о тебе', 'info');
  if (Math.random() < 0.55) {
    G.odor = clamp((G.odor || 0) + 12, 0, 100);
    toast('Пчела укусила', 'bad');
    if (typeof PL !== 'undefined') PL.stun = Math.max(PL.stun, 0.7);
  }
}
function lei_nest(obj) {
  const key = lei_cdKey('nest', obj);
  if ((lei_cd[key] || 0) > 0) { toast('Гнездо пустое, птица ушла', 'bad'); return; }
  lei_cd[key] = 60;
  if (Math.random() < 0.6) {
    G.bag = G.bag || {};
    G.bag.egg = (G.bag.egg || 0) + 2;
    toast('Яйца!', 'good');
  } else toast('Только перья', 'info');
}

// ===== Цветы =====
function pickFlower(f) {
  if (!f || f.taken) return;
  const kinds = ['daisy', 'poppy', 'corn'];
  const kind = kinds[(f.type || 0) % kinds.length];
  f.taken = true;
  G.bag = G.bag || {};
  G.bag[kind] = (G.bag[kind] || 0) + 1;
  G.stats.flowers = (G.stats.flowers || 0) + 1;
  if (typeof setFlower === 'function' && typeof W !== 'undefined' && W && f.idx !== undefined) setFlower(W, f);
  toast('+ ' + ((GOODS[kind] && GOODS[kind].name) || kind), 'good');
  emit('use', 'flower');
}

// ===== Точки: маршрутизация по виду =====
function lei_nearNpc(x, z, r, role) {
  const list = call('npcs');
  if (!list) return null;
  let best = null, bd = 1e9;
  for (const n of list) {
    const d = Math.hypot((n.x || 0) - x, (n.z || 0) - z);
    if (d > r) continue;
    const def = n.def || n;
    if (role && def && def.role !== role) continue;
    if (d < bd) { bd = d; best = n; }
  }
  return best;
}
function lei_h_board(spot) { openBoard(null); }
function lei_h_shop(spot) {
  const id = spot.extra && spot.extra.shop;
  openShop(id || 'shop', lei_nearNpc(spot.x, spot.z, 5, 'clerk'));
}
function lei_h_darknet(spot) { openDarknet(lei_nearNpc(spot.x, spot.z, 5)); }
function lei_h_lawyer(spot) {
  if (typeof ms_bankruptFlow === 'function') { ms_bankruptFlow(); return; }
  if (lei_hasMod('lawyerSpot')) { call('lawyerSpot', spot); return; }
  toast('Адвокат отдыхает. Приходи позже.', 'info');
}
// убежище от коллекторов: логику ведёт модуль людей (hideoutUse)
function lei_h_hideout(spot) {
  if (lei_hasMod('hideoutUse')) { call('hideoutUse', spot); return; }
  const opts = [];
  opts.push({ t: 'Переждать', fn: function () { dialog(null); } });
  dialog({ name: 'Убежище', text: 'Убежище. Пока никто не гонится — можно переждать.', opts: opts });
}
function lei_h_ferry(spot) {
  if (lei_hasMod('ferryUse')) { call('ferryUse', spot); return; }
  const opts = [];
  for (const id of ISLAND_ORDER) {
    if (id === G.island) continue;
    opts.push({ t: 'Плыть: ' + ISLANDS[id].name, fn: function () { dialog(null); if (typeof travel === 'function') travel(id); } });
  }
  opts.push({ t: 'Остаться', fn: function () { dialog(null); } });
  dialog({ name: '⛴ Паром', text: 'Капитан ждёт, пока ты решишь, куда плыть.', opts: opts });
}

// карта: вид точки -> что делать
const LEI_HANDLERS = {
  bar: lei_h_bar, club: lei_h_club, bath: lei_h_bath, pool: lei_h_billiard, darts: lei_h_darts,
  slots: lei_h_slots, shell: lei_h_shell, cards: lei_h_cards, hookah: lei_h_hookah, cinema: lei_h_cinema,
  mall: lei_h_mall, beach: lei_h_beach, camp: lei_h_camp, sport: lei_h_sport, dance: lei_h_dance,
  karaoke: lei_h_karaoke, shashlik: lei_h_shashlik, trampoline: lei_h_trampoline, swing: lei_h_swing,
  meditation: lei_h_meditation, fish: lei_h_fish, forest: lei_h_forest, swim: lei_h_swim, table: lei_h_table,
  tv: lei_h_tv, bench: lei_h_bench, square: lei_h_square, lake: lei_h_lake, boat: lei_h_boat,
  board: lei_h_board, ferry: lei_h_ferry, shop: lei_h_shop, darknet: lei_h_darknet, lawyer: lei_h_lawyer,
  hideout: lei_h_hideout
};

// чужие точки: пробуем модули, если их нет — отдаём обратно в общую очередь
const LEI_FOREIGN = {
  work: ['jobSpot', 'useJobSpot', 'jobOffer'],
  garage: ['garageSpot', 'carSpot'],
  home: ['homeSpot'],
  door: ['houseSpot']
};

function useSpot(spot) {
  if (!spot) return;
  const kind = spot.kind;
  const h = LEI_HANDLERS[kind];
  if (h) { h(spot); return; }
  const names = LEI_FOREIGN[kind];
  if (names) {
    for (const n of names) if (lei_hasMod(n)) { call(n, spot); return; }
  }
  call('spotCustom', spot);
}

// ===== Телефон: вкладка «Отдых» =====
function lei_spotInfo(kind) {
  if (typeof W === 'undefined' || !W || !W.spots) return 'нет на острове';
  let best = null, bd = 1e9;
  for (const s of W.spots) {
    if (s.kind !== kind) continue;
    const d = Math.hypot((s.x || 0) - PL.x, (s.z || 0) - PL.z);
    if (d < bd) { bd = d; best = s; }
  }
  if (!best) return 'нет на острове';
  return Math.round(bd) + ' м от тебя';
}
function lei_renderLeisure(body) {
  const head = document.createElement('div'); head.className = 'shop-item'; head.style.marginBottom = '8px';
  const s = document.createElement('span'); s.textContent = 'Отдых';
  const b = document.createElement('b'); b.textContent = 'видов: ' + LEISURE.length;
  head.appendChild(s); head.appendChild(b);
  body.appendChild(head);
  for (const L of LEISURE) {
    const card = document.createElement('div'); card.className = 'loan'; card.style.marginBottom = '6px';
    const ln = document.createElement('div'); ln.className = 'ln';
    const n1 = document.createElement('span'); n1.textContent = L.icon + ' ' + L.name;
    const n2 = document.createElement('b'); n2.textContent = lei_spotInfo(L.spot);
    ln.appendChild(n1); ln.appendChild(n2);
    card.appendChild(ln);
    const l = document.createElement('div'); l.className = 'lt'; l.textContent = L.desc;
    card.appendChild(l);
    body.appendChild(card);
  }
}

// ===== Инициализация и обновление =====
function initLeisure() {
  G.leisure = { fish: null, work: null };
  G.contracts = [];
  for (const k in lei_cd) delete lei_cd[k];
  for (let i = 0; i < 3; i++) genContract();
  addPhoneTab('leisure', 'Отдых', lei_renderLeisure);
  // вкладок телефона стало много — пусть полоса прокручивается
  if (typeof document !== 'undefined' && !document.getElementById('lei-tabs-style')) {
    const st = document.createElement('style');
    st.id = 'lei-tabs-style';
    st.textContent = '.ph-tabs{overflow-x:auto;overflow-y:hidden;scrollbar-width:none}.ph-tabs::-webkit-scrollbar{display:none}.ph-tabs button{flex:0 0 auto;padding:7px 9px}';
    document.head.appendChild(st);
  }
}

function updateLeisure(dt) {
  G.leisure = G.leisure || {};
  // рыбалка
  const f = G.leisure.fish;
  if (f) {
    f.t -= dt;
    if (f.phase === 'wait') {
      lei_fishUI('Жди поклёвки…', 'терпение');
      if (f.t <= 0) { f.phase = 'bite'; f.t = 1.3 + Math.random() * 1.6; }
    }
    if (f.phase === 'bite') {
      const t = document.getElementById('fish-text');
      if (t) { t.textContent = 'ТЯНИ!'; t.classList.add('bite'); }
      const sub = document.getElementById('fish-sub');
      if (sub) sub.textContent = 'жми E';
      let pulled = false;
      if (typeof INPUT !== 'undefined' && INPUT.hits) {
        const i = INPUT.hits.indexOf('KeyE');
        if (i >= 0) { INPUT.hits.splice(i, 1); pulled = true; }
      }
      if (pulled || f.t <= 0) lei_fishCatch(f);
    }
  }
  // объявление в работе
  const w = G.leisure.work;
  if (w) {
    w.t -= dt;
    if (w.t <= 0) {
      G.leisure.work = null;
      lei_earn(w.c.pay, 'объявление: ' + w.c.title);
      notify('Объявление выполнено', w.c.title + ' — заплатили ' + fmt(w.c.pay), 'good');
    }
  }
  // лотерейный билет
  if (G.flags && G.flags.lottery && !G.flags.lotteryDone) {
    G.flags.lotteryT = (G.flags.lotteryT || 0) - dt;
    if (G.flags.lotteryT <= 0) {
      G.flags.lotteryDone = 1;
      if (Math.random() < 0.75) {
        lei_earn(1000000, 'выигрыш в лотерею');
        G.won = 1000000;
        G.known = (G.known || 0) + 40;
        notify('Лотерея: миллион!', 'Телефон дребезжит — все узнали. Раздай долги, пока не пришли.', 'gold');
        Snd.coinBig();
      } else {
        notify('Лотерея: пусто', 'Билет был счастливый, но не твой.', 'bad');
      }
    }
  }
  // доска объявлений не копится мусор
  if (G.contracts) {
    while (G.contracts.length > 5) G.contracts.shift();
    while (G.contracts.length < 2) genContract();
  }
}

reg('initLeisure', initLeisure);
reg('updateLeisure', updateLeisure);
reg('useSpot', useSpot);
reg('useWorld', useWorld);
reg('pickFlower', pickFlower);
reg('openShop', openShop);
reg('openDarknet', openDarknet);
reg('openBoard', openBoard);
reg('genContract', genContract);
reg('playSlots', playSlots);
reg('playShell', playShell);
reg('playDarts', playDarts);
reg('playBilliard', playBilliard);
