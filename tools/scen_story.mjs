// Проверка сюжета и досуга: кенты, автоматы, рыбалка, магазин, объявления, телефон.
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const TAB = function (name) {
  return '(function(){var b=[].slice.call(document.querySelectorAll("#ph-full .ph-tabs button")).filter(function(x){return x.textContent===' + JSON.stringify(name) + ';}); if(b[0]) b[0].click(); return b.length;})()';
};

export default async ({ goto, eval: ev, shot, sleep, key, press, logs, errors }) => {
  const url = process.env.URL || pathToFileURL(path.resolve('chert.html')).href;
  await goto(url);
  await sleep(+(process.env.WAIT || 7000));
  console.log('START', await ev('__dbg.start(true); "ok"'));
  await sleep(2500);
  await shot('shots/story_1_start.png');

  // --- 1. разговор с кентом ---
  console.log('KENT', await ev('__dbg.call("kentTalk", "sanych"); "opened"'));
  await sleep(700);
  await shot('shots/story_2_kent.png');
  await press('Digit1'); await sleep(600);   // поболтать
  await shot('shots/story_3_kent_chat.png');
  await press('Digit2'); await sleep(600);   // проверить на честность
  await shot('shots/story_4_kent_test.png');
  await press('Digit3'); await sleep(600);   // как его развести
  await shot('shots/story_5_kent_down.png');
  await press('Digit1'); await sleep(800);   // гулянка за его счёт
  await shot('shots/story_6_kent_party.png');
  console.log('KENTSTATE', await ev('JSON.stringify({k: __dbg.G.kents.sanych, devil: Math.round(__dbg.G.devil), cash: __dbg.G.cash})'));
  await press('Escape'); await sleep(400);

  // --- 2. мать ---
  console.log('MOM', await ev('__dbg.call("momTalk", null); "opened"'));
  await sleep(600);
  await shot('shots/story_7_mom.png');
  await press('Digit1'); await sleep(700);   // попросить денег
  await shot('shots/story_8_mom_money.png');
  await press('Escape'); await sleep(300);

  // --- 3. игровые автоматы ---
  console.log('SLOTS', await ev('JSON.stringify(__dbg.call("playSlots", 100))'));
  await ev('__dbg.call("useSpot", {kind:"slots", x:0, z:0}); "ok"');
  await sleep(600);
  await shot('shots/story_9_slots.png');
  await press('Digit1'); await sleep(900);   // крутить на 100
  await shot('shots/story_10_slots_result.png');

  // --- 4. рыбалка ---
  await ev('__dbg.call("useSpot", {kind:"fish", x:0, z:0}); "ok"');
  await sleep(600);
  await shot('shots/story_11_fish_dialog.png');
  await press('Digit1'); await sleep(1200);  // забросить удочку
  await shot('shots/story_12_fish_wait.png');
  let phase = '';
  for (let i = 0; i < 14; i++) {
    await sleep(900);
    phase = await ev('(__dbg.G.leisure && __dbg.G.leisure.fish) ? __dbg.G.leisure.fish.phase : "done"');
    if (phase === 'bite') { await shot('shots/story_13_fish_bite.png'); await press('KeyE'); await sleep(700); break; }
    if (phase === 'done') break;
  }
  await sleep(600);
  await shot('shots/story_14_fish_catch.png');
  console.log('FISH', await ev('JSON.stringify({phase: ' + JSON.stringify(String(phase)) + ', fish: __dbg.G.fish})'));
  await press('Escape'); await sleep(300);

  // --- 5. магазин ---
  await ev('__dbg.call("openShop", "shop", null); "ok"');
  await sleep(600);
  await shot('shots/story_15_shop.png');
  await press('Digit1'); await sleep(600);   // купить
  await shot('shots/story_16_shop_buy.png');
  await press('Digit1'); await sleep(700);   // товары
  await shot('shots/story_17b_shop_items.png');
  await press('Digit1'); await sleep(800);   // купить первый товар
  await shot('shots/story_17c_shop_bought.png');
  console.log('INV', await ev('JSON.stringify(__dbg.G.inv)'));
  await press('Escape'); await sleep(400);

  // --- 6. объявления ---
  await ev('__dbg.call("openBoard", null); "ok"');
  await sleep(600);
  await shot('shots/story_18_board.png');
  await press('Digit1'); await sleep(800);   // взять объявление
  await shot('shots/story_19_board_taken.png');
  console.log('CONTRACTS', await ev('JSON.stringify(__dbg.G.contracts)'));

  // --- 7. даркнет и убежище ---
  await ev('__dbg.call("openDarknet", null); "ok"');
  await sleep(700);
  await shot('shots/story_20_darknet_locked.png');
  await ev('__dbg.G.flags.darknet = 1; "ok"');
  await ev('__dbg.call("openDarknet", null); "ok"');
  await sleep(700);
  await shot('shots/story_21_darknet.png');
  await press('Escape'); await sleep(300);
  await ev('__dbg.call("useSpot", {kind:"hideout", x:0, z:0}); "ok"');
  await sleep(600);
  await shot('shots/story_22_hideout.png');
  await press('Escape'); await sleep(300);

  // --- 8. цветы и баки ---
  console.log('FLOWER', await ev('(function(){var f=__dbg.W.flowers[0]; if(!f) return "no flowers"; __dbg.call("pickFlower", f); return JSON.stringify(__dbg.G.bag);})()'));
  await ev('__dbg.call("useWorld", "bin", {x:0, z:0}); "ok"');
  await sleep(700);
  await shot('shots/story_23_world.png');

  // --- 8b. кент учит и цепочка миссий ---
  console.log('TEACH', await ev('JSON.stringify(__dbg.call("pullUp", "timur", "teach"))'));
  console.log('FLAGS', await ev('JSON.stringify(__dbg.G.flags)'));
  console.log('MISSION', await ev('__dbg.call("completeMission", "prologue"); JSON.stringify(__dbg.G.missions)'));

  // --- 9. телефон: кенты, дела, отдых ---
  await press('Tab'); await sleep(900);
  await shot('shots/story_24_phone.png');
  console.log('TAB_KENTS', await ev(TAB('Кенты')));
  await sleep(700);
  await shot('shots/story_25_phone_kents.png');
  console.log('BODY_KENTS', await ev('document.getElementById("ph-body").textContent.slice(0, 220)'));
  console.log('TAB_DEALS', await ev(TAB('Дела')));
  await sleep(700);
  await shot('shots/story_26_phone_deals.png');
  console.log('BODY_DEALS', await ev('document.getElementById("ph-body").textContent.slice(0, 220)'));
  console.log('TAB_LEISURE', await ev(TAB('Отдых')));
  await sleep(700);
  await shot('shots/story_27_phone_leisure.png');
  console.log('BODY_LEISURE', await ev('document.getElementById("ph-body").textContent.slice(0, 220)'));
  await press('Tab'); await sleep(400);

  // --- 10. итог ---
  console.log('STATE', await ev('JSON.stringify({devil: Math.round(__dbg.G.devil), human: Math.round(__dbg.G.human), known: __dbg.G.known, cash: __dbg.G.cash, kents: __dbg.G.kents, missions: __dbg.G.missions, flags: __dbg.G.flags, fish: __dbg.G.fish, contracts: (__dbg.G.contracts||[]).length})'));
  console.log('FRAMES', await ev('__dbg.frames'));
  await ev('__dbg.call("winGame", "devil"); "ok"');
  await sleep(1000);
  await shot('shots/story_28_win.png');
};
