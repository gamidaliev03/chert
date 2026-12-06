// Проверка экономики: пролог, кредиты, запах, просрочка, лимит работы, билет, банкротство.
// Запуск: node tools/cdp.mjs tools/scen_eco.mjs   (URL=... чтобы проверить другой файл)
import path from 'node:path';
import { pathToFileURL } from 'node:url';

export default async ({ goto, eval: ev, shot, sleep, key, press, click, logs, errors }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  let bad = 0;
  const check = (name, ok, info) => {
    if (ok) console.log('ok   ' + name + (info ? ' — ' + info : ''));
    else { bad++; console.log('FAIL ' + name + (info ? ' — ' + info : '')); }
  };
  const J = async (expr) => {
    const s = await ev(expr);
    try { return JSON.parse(s); } catch (e) { return s; }
  };
  const resetOver = () => ev('__dbg.UI.over = false; if (__dbg.UI.dlg && __dbg.UI.dlg.opts && __dbg.UI.dlg.opts[0]) __dbg.UI.dlg.opts[0].fn(); var w = document.getElementById("win"); if (w) w.classList.add("hidden"); "ok"');
  const advanceDay = async () => { await ev('__dbg.G.time += 1; "ok"'); await sleep(700); };

  await goto(url);
  await sleep(+(process.env.WAIT || 6000));
  await ev('__dbg.start(true); "ok"');
  await sleep(1500);

  // --- 1. новая игра и пролог ---
  const s1 = await J('JSON.stringify({cash: __dbg.G.cash, bank: __dbg.G.bank, job: __dbg.G.job, bal: __dbg.call("balance"), loans: (__dbg.G.loans||[]).length, hist: __dbg.G.eco.hist, worth: __dbg.call("balance")})');
  check('старт: наличные 3000', s1.cash === 3000, 'cash=' + s1.cash);
  check('старт: карта 97000', s1.bank === 97000, 'bank=' + s1.bank);
  check('старт: баланс 100000', s1.bal === 100000, 'bal=' + s1.bal);
  check('старт: работа офис', s1.job === 'office', 'job=' + s1.job);
  check('старт: кредитов нет', s1.loans === 0, 'loans=' + s1.loans);
  check('старт: кредитная история 60', s1.hist === 60, 'hist=' + s1.hist);

  // пролог не пройден -> проигрыш
  await ev('__dbg.G.time = 0.9995; "ok"');
  await sleep(2200);
  const s2 = await J('JSON.stringify({over: __dbg.UI.over, reason: __dbg.G.eco.over, prolog: __dbg.G.eco.prologue})');
  check('пролог не пройден: проигрыш', s2.over === true && s2.reason === 'prologue', JSON.stringify(s2));
  await shot('shots/eco_1_prologue_over.png');
  await resetOver();

  // пролог пройден: деньги, ценности и работа — всё в ноль
  await ev('__dbg.newGame(); "ok"');
  await sleep(400);
  await ev('__dbg.G.cash = 0; __dbg.G.bank = 0; __dbg.G.job = null; __dbg.G.inv = {}; __dbg.G.time = 0.9995; "ok"');
  await sleep(2200);
  const s3 = await J('JSON.stringify({over: __dbg.UI.over, prolog: __dbg.G.eco.prologue, devil: Math.round(__dbg.G.devil)})');
  check('пролог пройден: без проигрыша', s3.over === false && s3.prolog && s3.prolog.ok === true, JSON.stringify(s3));
  check('пролог пройден: чёртовость выросла', s3.devil > 0, 'devil=' + s3.devil);

  // --- 2. кредиты ---
  const off = await J('__dbg.call("loanOffer", "bank", "self") && JSON.stringify(__dbg.call("loanOffer", "bank", "self"))');
  check('оферта банка: ок', off.ok === true, JSON.stringify(off));
  check('оферта банка: сумма 20000-50000', off.amount >= 20000 && off.amount <= 50000, 'amount=' + off.amount);
  check('оферта банка: ставка 5% в день', Math.round(off.rate * 100) === 5, 'rate=' + off.rate);
  const loan = await J('(function(){var l = __dbg.call("takeLoan", "bank", 30000, "self"); return JSON.stringify({id: l && l.id, kind: l && l.kind, left: l && l.left, bal: __dbg.call("balance"), debt: __dbg.call("totalDebt"), bank: __dbg.call("totalDebt", "bank"), n: (__dbg.G.loans||[]).length});})()');
  check('кредит выдан', loan.id > 0 && loan.n === 1, JSON.stringify(loan));
  check('кредит: kind bank', loan.kind === 'bank', 'kind=' + loan.kind);
  check('кредит: деньги пришли', loan.bal === 30000, 'bal=' + loan.bal);
  check('кредит: долг 30000', loan.debt === 30000 && loan.bank === 30000, 'debt=' + loan.debt);
  const rep = await J('(function(){var r = __dbg.call("repayLoan", 1, 30000); var l = __dbg.G.loans[0]; return JSON.stringify({r: r, left: l.left, done: l.done, debt: __dbg.call("totalDebt"), bal: __dbg.call("balance"), hist: __dbg.G.eco.hist});})()');
  check('погашение кредита', rep.r === true && rep.done === 1, JSON.stringify(rep));
  check('погашение: долг 0, деньги вернулись', rep.debt === 0 && rep.bal === 0, JSON.stringify(rep));
  check('погашение: история выросла', rep.hist > 60, 'hist=' + rep.hist);
  const mom = await J('(function(){var l = __dbg.call("takeLoan", "mfo", 10000, "mom"); return JSON.stringify({kind: l && l.kind, who: l && l.who, left: l && l.left});})()');
  check('кредит на мать', mom.who === 'mom' && mom.kind === 'people' && mom.left === 10000, JSON.stringify(mom));
  const gar = await J('(function(){var l = __dbg.call("takeLoan", "mfo", 5000, "guarantor", "sanych"); return JSON.stringify({who: l && l.who, g: l && l.guarantorId});})()');
  check('кредит через поручителя', gar.who === 'guarantor' && gar.g === 'sanych', JSON.stringify(gar));
  const badHist = await J('(function(){__dbg.G.eco.hist = 20; var o = __dbg.call("loanOffer", "bank", "self"); __dbg.G.eco.hist = 60; return JSON.stringify(o);})()');
  check('плохая история: банк отказывает', badHist.ok === false, badHist.why || '');

  // --- 3. запах ---
  const st = await J('(function(){__dbg.G.odor = 40; return JSON.stringify({smell: __dbg.call("smell"), bank: __dbg.call("stinksFor", "bank"), gop: __dbg.call("stinksFor", "gopnik")});})()');
  check('вонь 40: банк на контакт не идёт', st.smell === 40 && st.bank === true, JSON.stringify(st));
  check('вонь 40: гопник терпит', st.gop === false, JSON.stringify(st));
  const st2 = await J('(function(){__dbg.G.odor = 80; return JSON.stringify({smell: __dbg.call("smell"), bank: __dbg.call("stinksFor", "bank"), gop: __dbg.call("stinksFor", "gopnik")});})()');
  check('вонь 80: банк не идёт, гопник тоже', st2.bank === true && st2.gop === true, JSON.stringify(st2));
  const dlg = await J('(function(){__dbg.call("talkRole", "bank", {role: "bank", name: "Банкир"}); var d = __dbg.UI.dlg; return JSON.stringify({name: d && d.name, text: d && d.text});})()');
  check('вонь: отказ в разговоре', !!dlg.text && dlg.text.indexOf('мойся') >= 0, dlg.text || 'нет диалога');
  await resetOver();
  const wash = await J('(function(){var ok = __dbg.call("wash", "banya"); return JSON.stringify({ok: ok, odor: __dbg.G.odor, smell: __dbg.call("smell"), bank: __dbg.call("stinksFor", "bank")});})()');
  check('мытьё в бане: вонь ушла', wash.ok === true && wash.odor < 30 && wash.bank === false, JSON.stringify(wash));
  const dr = await J('(function(){__dbg.G.hang = 0; var ok = __dbg.call("drink", 12); return JSON.stringify({ok: ok, hang: Math.round(__dbg.G.hang), smell: Math.round(__dbg.call("smell"))});})()');
  check('выпил: перегар вырос', dr.ok === true && dr.hang >= 8, JSON.stringify(dr));

  // --- 4. просрочка и погоня ---
  const ov = await J('(function(){var l = __dbg.G.loans.filter(function(x){return !x.done;})[0]; l.day = __dbg.G.time - 5; return JSON.stringify({id: l.id, left: l.left});})()');
  await sleep(900);
  const ov2 = await J('(function(){var l = __dbg.G.loans.filter(function(x){return x.overdue;})[0]; return JSON.stringify({overdue: l && l.overdue, wanted: __dbg.G.wanted, by: __dbg.G.wantedBy, hist: Math.round(__dbg.G.eco.hist), debt: __dbg.call("totalDebt")});})()');
  check('просрочка найдена', ov2.overdue === 1, JSON.stringify(ov2));
  check('просрочка: G.wanted вырос', ov2.wanted >= 1, 'wanted=' + ov2.wanted);
  check('просрочка: G.wantedBy = collector', ov2.by === 'collector', 'by=' + ov2.by);
  check('просрочка: история испорчена', ov2.hist < 60, 'hist=' + ov2.hist);

  // --- 4б. заложить ценности и бросить работу ---
  const pawn = await J('(function(){__dbg.G.inv.cloak = 1; var cash = __dbg.G.cash; var ok = __dbg.call("pawnItem", "cloak", 1); return JSON.stringify({ok: ok, left: __dbg.G.inv.cloak, cash: __dbg.G.cash - cash});})()');
  check('заложить вещи: часть цены', pawn.ok === true && (pawn.left || 0) === 0 && pawn.cash === 2000, JSON.stringify(pawn));
  const quit = await J('(function(){__dbg.G.job = "office"; var devil = __dbg.G.devil; var ok = __dbg.call("quitJob"); return JSON.stringify({ok: ok, job: __dbg.G.job, devil: Math.round(__dbg.G.devil - devil)});})()');
  check('бросить работу: работа снята, чёртовость выросла', quit.ok === true && quit.job === null && quit.devil > 0, JSON.stringify(quit));

  // --- 5. лимит 3 дня на одной работе ---
  for (let d = 1; d <= 3; d++) {
    await ev('__dbg.call("jobStart", "taxi"); "ok"');
    await advanceDay();
    const jd = await J('JSON.stringify({days: __dbg.call("jobDays", "taxi"), job: __dbg.G.job})');
    check('работа: отработан день ' + d, jd.days === d, JSON.stringify(jd));
  }
  const j4 = await J('(function(){var r = __dbg.call("jobStart", "taxi"); return JSON.stringify({r: r, over: __dbg.UI.over, reason: __dbg.G.eco.over});})()');
  check('работа: 4-й день — проигрыш', j4.r === false && j4.over === true && j4.reason === 'job', JSON.stringify(j4));
  await shot('shots/eco_2_job_over.png');
  await resetOver();

  // --- 6. билет ---
  const tk = await J('(function(){var b = __dbg.W.bins[0]; var n = 0; for (var i = 0; i < 30000; i++) { n++; if (__dbg.call("findTicket", b.x, b.z)) break; } return JSON.stringify({tries: n, flag: __dbg.G.flags.lottery, cash: __dbg.G.cash});})()');
  check('билет найден', tk.flag === 1, JSON.stringify(tk));
  const cash0 = tk.cash;
  const tk2 = await J('(function(){var ok = __dbg.call("cashTicket"); return JSON.stringify({ok: ok, cash: __dbg.G.cash, known: __dbg.G.known, done: __dbg.G.flags.lotteryDone});})()');
  check('билет обналичирован: +1 000 000', tk2.ok === true && tk2.cash === cash0 + 1000000, JSON.stringify(tk2));
  check('билет: все узнали (G.known +40)', tk2.known >= 40, 'known=' + tk2.known);
  check('билет: повторно не обналичить', (await J('__dbg.call("cashTicket") && "да" || "нет"')) === 'нет');
  await sleep(900);
  const ring = await J('JSON.stringify({call: !!__dbg.UI.call, name: __dbg.UI.call && __dbg.UI.call.name})');
  check('билет: телефон дребезжит', ring.call === true, JSON.stringify(ring));
  await shot('shots/eco_3_ticket.png');

  // --- 7. банкротство ---
  const bk = await J('(function(){__dbg.G.eco.hist = 70; __dbg.G.bank = 500000; var a = __dbg.call("takeLoan", "bank", 40000, "self"); var b = __dbg.call("takeLoan", "mfo", 3000, "self"); __dbg.G.island = "law"; return JSON.stringify({bank: a && a.id, people: b && b.id, can: __dbg.call("canBankrupt"), bankDebt: __dbg.call("totalDebt", "bank"), peopleDebt: __dbg.call("totalDebt", "people")});})()');
  check('банкротство: есть что списывать', bk.can === true && bk.bankDebt === 40000 && bk.peopleDebt >= 3000, JSON.stringify(bk));
  const dp = await J('(function(){var ok = __dbg.call("doBankrupt"); return JSON.stringify({ok: ok, flag: __dbg.G.flags.bankrupt, bankDebt: __dbg.call("totalDebt", "bank"), peopleDebt: __dbg.call("totalDebt", "people")});})()');
  check('банкротство: банк списан наполовину (без матери)', dp.ok === true && dp.bankDebt === 20000 && dp.flag === 1, JSON.stringify(dp));
  check('банкротство: долги «пацанам» остались', dp.peopleDebt >= 3000, 'people=' + dp.peopleDebt);
  const dp2 = await J('(function(){__dbg.G.flags.momLawyer = 1; var ok = __dbg.call("doBankrupt"); return JSON.stringify({ok: ok, bankDebt: __dbg.call("totalDebt", "bank"), peopleDebt: __dbg.call("totalDebt", "people")});})()');
  check('банкротство с матерью: банк списан полностью', dp2.ok === true && dp2.bankDebt === 0, JSON.stringify(dp2));
  check('банкротство: долги «пацанам» не списаны', dp2.peopleDebt >= 3000, 'people=' + dp2.peopleDebt);

  const tabs = await J('JSON.stringify(__dbg.UI.tabs.map(function(t){return t.id;}))');
  check('телефон: есть вкладка «Долги»', tabs.indexOf('debt') >= 0, JSON.stringify(tabs));
  const rank = await J('JSON.stringify(__dbg.call("devilRank"))');
  check('звание по чёртовости', !!rank.title && typeof rank.level === 'number', JSON.stringify(rank));
  const auth = await J('JSON.stringify(__dbg.call("authority"))');
  check('авторитет = G.known', auth === 41, JSON.stringify(auth));

  console.log('errors (' + bad + ')');
};
