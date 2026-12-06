// ===== Уникальное наполнение островов =====
const START = { x: -108, z: -93 };
const ISLAND_CONTENT = {
  brod(W, lm) {
    const t = W.cfg.town, L = W.cfg.lake;
    const bank = bBank(W, t.x, t.z - 42);
    npc(W, 'bank', 'banker', 'Банкир', bank.door[0], bank.door[1] + 1, 1.2);
    const dis = bSimple(W, t.x - 26, t.z + 40, 9, 8, 4.4, '#7b5cd6', '#3c2a8f', 2, 'УСЫ И ТОЧКА', { awn: ['#3c2a8f', '#ffd166'] }); bMoustache(dis);
    npc(W, 'disguise', 'master', 'Усы-Мастер', dis.door[0], dis.door[1], 1.2);
    const mfc = bSimple(W, t.x - 2, t.z + 48, 12, 8, 4.6, '#4cc9f0', '#0077b6', 2, 'МФЦ', { awn: ['#0077b6', '#ffffff'] });
    npc(W, 'mfc', 'clerk', 'Инспектор МФЦ', mfc.door[0], mfc.door[1], 1.2);
    const home = bSimple(W, t.x - 46, t.z + 34, 9, 8, 4.6, '#c9ada7', '#6d6875', 1, 'ДОМ', { signOpt: { bg: '#fffaf0', color: '#1d3557', size: 76, border: '#1d3557' } });
    W.home = { x: home.door[0], z: home.door[1] }; spot(W, 'home', home.door[0], home.door[1], 2.2);
    // элитный район за рекой
    const V = [[286, -34, 14, 10, 8, '#f2ede2', '#9d6b53'], [318, -20, 15, 11, 8.5, '#f2ede2', '#8f5a45'], [322, 22, 14, 10, 8, '#f7f1e6', '#9d6b53'], [290, 36, 13, 10, 7.5, '#f2ede2', '#8f5a45'], [340, 0, 18, 13, 10, '#f7f1e6', '#7d4b39']];
    for (const v of V) bSimple(W, v[0], v[1], v[2], v[3], v[4], v[5], v[6], frontTo(v[0], v[1], 310, 0), '');
    lenders(W, { biz: 2, mayor: 1 }, { x: 310, z: 0, r0: 6, r1: 44, wander: 11 });
    // ферма
    bSimple(W, -200, 176, 13, 10, 6, '#b23a48', '#6d2e46', 0, 'ФЕРМА', { signOpt: { bg: '#fffaf0', color: '#6d2e46', size: 76, border: '#6d2e46' } });
    bSimple(W, -170, 204, 9, 8, 4.4, '#ffe8a3', '#bc4749', 2, '');
    npc(W, 'lender', 'babka', 'Фермер дядя Вася', -188, 192, 12, { wallet: 1800 });
    for (let i = 0; i < 3; i++) prop(W, 'hay', -225 + i * 16 + rr(-3, 3), 150 + rr(0, 6));
    for (let i = 0; i < 3; i++) scarecrow(W, -228 + i * 14, 196 + rr(-14, 14));
    for (let i = 0; i < 4; i++) W.nests.push({ x: -205 + rr(-9, 14), z: 186 + rr(-4, 10), cd: 0 });
    W.hives.push({ x: -158, z: 168, cd: 0 }, { x: -152, z: 176, cd: 0 });
    // лес
    bSimple(W, -206, -172, 8, 7, 4, '#b08968', '#7f5539', 0, 'ЛЕСНИЧЕСТВО', { signOpt: { bg: '#fffaf0', color: '#386641', size: 70, border: '#386641' } });
    npc(W, 'lender', 'rybak', 'Лесник Михалыч', -196, -164, 10, { wallet: 1500 });
    // карьер
    bSimple(W, 212, -185, 7, 6, 3.6, '#adb5bd', '#495057', 3, 'КАРЬЕР', { chimney: false });
    npc(W, 'lender', 'gopnik', 'Карьерщик Валера', 200, -180, 9, { wallet: 2600 });
    for (let i = 0; i < 5; i++) prop(W, 'boulder', 222 + rr(-14, 14), -196 + rr(-12, 12));
    // лагерь у стартового холма
    tent(W, -113.5, -97.5); campfire(W, -109.5, -96); spot(W, 'camp', -109.5, -96, 2.2);
    W.keep.push({ x: START.x, z: START.z }, { x: -112, z: -97 });
    // озерный причал и золотой катер
    const d = Math.hypot(L.x, L.z), ux = -L.x / d, uz = -L.z / d, bx = L.x + ux * (L.r + 7), bz = L.z + uz * (L.r + 7);
    W.piers.push({ x0: bx, z0: bz, ux: -ux, uz: -uz, len: 26, w: 1.7, y0: TOWN_Y, y1: 0.55 });
    const px = -ux, pz = -uz, ex = bx + px * 26, ez = bz + pz * 26;
    W.boat = { x: ex - px * 2 + pz * 4.4, z: ez - pz * 2 - px * 4.4, ry: Math.atan2(px, pz) };
    spot(W, 'boat', ex - px * 1.2, ez - pz * 1.2, 3);
    spot(W, 'fish', bx + px * 15 - pz * 1.2, bz + pz * 15 + px * 1.2, 2.4, { water: [bx + px * 17 - pz * 6, bz + pz * 17 + px * 6] });
    prop(W, 'boat', bx + px * 10 + pz * 6, bz + pz * 10 - px * 6);
    // шулер на площади
    npc(W, 'shuler', 'shuler', 'Шулер Вася', t.x + 13, t.z + 13, 0.8);
    // рыбалка у моста
    const br = W.bridges[0]; spot(W, 'fish', br.x, br.z + 1.5, 2.4, { water: [br.x, br.z + 8] });
    // рынок: физические пропсы
    for (let i = 0; i < 6; i++) prop(W, 'crate', t.x - 22 + rr(-3, 3), t.z + 12 + rr(-4, 4));
    for (let i = 0; i < 4; i++) prop(W, 'barrel', t.x - 9 + rr(-2, 2), t.z + 22 + rr(-2, 2));
    for (let i = 0; i < 6; i++) prop(W, 'melon', t.x - 19 + rr(-2, 2), t.z + 20 + rr(-2, 2));
    for (let i = 0; i < 4; i++) prop(W, 'cone', 30 + i * 9, 2.6);
    for (let i = 0; i < 5; i++) prop(W, 'can', t.x + rr(-60, 60), t.z + rr(-60, 60));
    prop(W, 'ball', START.x + 3, START.z + 2); prop(W, 'tire', -60, -40); prop(W, 'ball', -92, 18); prop(W, 'tire', 40, -70);
    for (const p of [[-70, -40], [-95, 24], [-60, 62], [20, -78], [-30, -98], [120, -72], [118, 62], [-128, -24]]) prop(W, 'hay', p[0], p[1]);
    for (let i = 0; i < 4; i++) prop(W, 'crate', 300 + rr(-10, 30), rr(-30, 30));
    prop(W, 'barrel', 62, 96); prop(W, 'crate', 66, 94); prop(W, 'ball', 46, 78);
    // пасхалки
    w_egg(W, -205, 190, 'note', 'Тут закопан ключ от шкатулки. Или пустая коробка. Или могила.');
    spot(W, 'beach', 120, 300, 4);
    w_egg(W, 214, -190, 'coin', 'Камень с блеском. Наверное, золото. Наверное.');
    w_egg(W, 310, 2, 'ring', 'Кольцо в раю дорогих. Почти наверное.');
    w_egg(W, -113, -99, 'photo', 'Старый снимок: ты, трава и очень испуганный дядя Борька.');
    w_egg(W, 120, 332, 'shell', 'На дне озера что-то блестит. Или это отражение.');
  },
  ryzhy(W, lm) {
    bSimple(W, 150, 90, 12, 8, 4.6, '#b08968', '#7f5539', 3, 'ЛЕСОПИЛКА', { signOpt: { bg: '#fffaf0', color: '#7f4f24', size: 70, border: '#7f4f24' } });
    npc(W, 'lender', 'gopnik', 'Лесоруб Вася', 138, 88, 9, { wallet: 2200 });
    for (let i = 0; i < 6; i++) prop(W, 'log', 140 + rr(-6, 16), 102 + rr(-4, 4));
    for (const p of [[-40, 60], [60, -60], [-110, -40], [30, 120]]) prop(W, 'hay', p[0], p[1]);
    for (let i = 0; i < 5; i++) prop(W, 'crate', 160 + rr(-4, 4), 80 + rr(-4, 4));
    prop(W, 'barrel', 146, 78); prop(W, 'tire', -30, -50); prop(W, 'ball', 20, 40);
    W.hives.push({ x: -40, z: -70, cd: 0 }, { x: -34, z: -76, cd: 0 });
    w_egg(W, 148, 96, 'mushroom', 'Осенний гриб размером с сапог. Хвастаться будетшь.');
    w_egg(W, -170, -178, 'ring', 'Под мхом спрятано кольцо. Жена просила — вот и нашёл.');
  },
  ples(W, lm) {
    bSimple(W, -60, 110, 9, 7, 4.2, '#c9ada7', '#7f5539', 2, 'БАНЯ', { signOpt: { bg: '#fffaf0', color: '#7f4f24', size: 76, border: '#7f4f24' } });
    npc(W, 'banya', 'clerk', 'Банщица', -60, 104.5, 1.2);
    const L = W.cfg.lake; spot(W, 'fish', L.x - 6, L.z + 4, 3, { water: [L.x - 2, L.z + 9], ice: true });
    spot(W, 'bath', -60, 106, 3);
    npc(W, 'lender', 'biz', 'Дед Мороз', 40, -30, 9, { wallet: 9000 });
    for (const p of [[-30, -50], [30, 70], [-90, 40]]) prop(W, 'hay', p[0], p[1]);
    for (let i = 0; i < 5; i++) prop(W, 'crate', 30 + rr(-12, 12), 30 + rr(-10, 10));
    prop(W, 'ball', 10, 30); prop(W, 'barrel', -52, 116); prop(W, 'tire', 60, -40); prop(W, 'cone', 46, 20); prop(W, 'cone', 52, 22);
    w_egg(W, -56, 116, 'coin', 'В бане в углу кто-то оставил монету. Банщица говорит — не она.');
    w_egg(W, 95, 45, 'ice', 'В лунке во льду — что-то голубое и очень нежное.');
  },
  sad(W, lm) {
    bSimple(W, -120, -110, 14, 9, 4.2, '#d8f3dc', '#95d5b2', 0, 'ТЕПЛИЦА', { chimney: false, signOpt: { bg: '#fffaf0', color: '#2d6a4f', size: 70, border: '#2d6a4f' } });
    npc(W, 'lender', 'babka', 'Садовница', -112, -98, 9, { wallet: 1600 });
    npc(W, 'lender', 'rybak', 'Пчеловод', -40, -50, 10, { wallet: 2000 });
    for (let i = 0; i < 12; i++) { const a = rnd() * TAU, d = 30 + rnd() * 60; W.hives.push({ x: -40 + Math.cos(a) * d, z: -50 + Math.sin(a) * d, cd: 0 }); }
    for (const p of [[60, 60], [-80, 30], [20, -90]]) prop(W, 'hay', p[0], p[1]);
    for (let i = 0; i < 5; i++) prop(W, 'crate', -104 + rr(-6, 6), -98 + rr(-4, 4));
    prop(W, 'barrel', -126, -98); prop(W, 'ball', 30, 30); prop(W, 'can', -30, 20);
    w_egg(W, -118, -104, 'note', 'Записка садовницы: "Если найдёшь — не спрашивай. Просто забери."');
    w_egg(W, -40, -50, 'honey', 'В одном улье — мёд вкуснее обычного. По крайней мере, так говорят.');
  },
  palm(W, lm) {
    bSimple(W, 130, 90, 10, 6, 3.8, '#ffd166', '#f77f00', 3, 'ПЛЯЖНЫЙ БАР', { chimney: false, awn: ['#f77f00', '#ffffff'] });
    npc(W, 'lender', 'hipster', 'Бармен', 121, 90, 1.5, { wallet: 2500 });
    lenders(W, { biz: 3 }, { x: 128, z: 96, r0: 10, r1: 46, wander: 10 });
    for (let i = 0; i < 12; i++) umbrella(W, 100 + rnd() * 70, 118 + rnd() * 26, pick(['#e8a87c', '#9fb8ad', '#d8c39f', '#c9ada7', '#a3b18a']));
    for (let i = 0; i < 4; i++) prop(W, 'ball', 105 + rr(0, 60), 112 + rr(0, 20));
    for (let i = 0; i < 4; i++) prop(W, 'crate', 118 + rr(-5, 5), 82 + rr(-4, 4));
    prop(W, 'barrel', 136, 82); prop(W, 'can', 126, 98); prop(W, 'tire', -40, -40); prop(W, 'boat', -72, 44);
    spot(W, 'beach', 96, 128, 4);
    w_egg(W, 128, 92, 'shell', 'В песке спрятана ракушка с жемчугом. Или с маленькой слизью.');
    w_egg(W, -95, 65, 'pearl', 'Жемчуг лежит прямо в воде. Словно специально.');
  },
  tuman(W, lm) {
    const hut = bSimple(W, 95, -95, 6, 6, 3.8, '#5a4a3a', '#2d2a32', 3, 'ВЕДЬМА', { chimney: true, signOpt: { bg: '#1b1b1b', color: '#b7f000', size: 76, border: '#b7f000' } });
    for (const sx of [-2.4, 2.4]) for (const sz of [-2.4, 2.4]) part(GEO.cyl, M('#4a3b2e'), 0.2, 1.2, 0.2, sx, -0.3, sz, hut.g);
    npc(W, 'witch', 'witch', 'Ведьма', hut.door[0], hut.door[1], 1.2);
    prop(W, 'boat', W.ferry.bx + W.piers[0].uz * 9, W.ferry.bz - W.piers[0].ux * 9);
    for (const p of [[60, 40], [-60, -30]]) prop(W, 'hay', p[0], p[1]);
    for (let i = 0; i < 4; i++) prop(W, 'barrel', 90 + rr(-4, 4), -88 + rr(-3, 3));
    prop(W, 'crate', 60, -60); prop(W, 'tire', -40, 40); prop(W, 'can', 20, 30);
    w_egg(W, 93, -92, 'note', 'Записка ведьмы: "Не ищи меня в тумане. Я и так тут."');
    w_egg(W, -20, 150, 'chest', 'В самой трясине стоит сундук. Он не открывается. Пока.');
  },
  law(W, lm) {
    const t = W.cfg.town;
    // дворец суда
    const court = bSimple(W, t.x, t.z - 62, 40, 22, 12, '#e6e1d6', '#8d8577', 0, 'ПАЛАТА СУДА', { signOpt: { bg: '#f4f0e6', color: '#4a453c', size: 62, border: '#4a453c' } });
    for (let i = 0; i < 6; i++) part(GEO.cyl, M('#f4f0e6'), 0.8, 8.4, 0.8, -17 + i * 6.8, 4.2, 12.4, court.g, true);
    part(GEO.box, M('#f4f0e6'), 42, 1.7, 4.2, 0, 12.6, 11.4, court.g, true);
    npc(W, 'lender', 'biz', 'Секретарь суда', court.door[0], court.door[1] + 1, 1.4, { wallet: 3200 });
    // адвокатская контора
    const law = bSimple(W, t.x - 44, t.z + 22, 18, 13, 8, '#ddd6c6', '#6f685c', 2, 'АДВОКАТУРА', { signOpt: { bg: '#f4f0e6', color: '#5c5348', size: 70, border: '#5c5348' } });
    npc(W, 'lawyer', 'lawyer', 'Адвокат Рудольф', law.door[0], law.door[1], 1.4);
    spot(W, 'lawyer', law.door[0], law.door[1], 3);
    npc(W, 'clerk', 'clerk', 'Секретарь', law.door[0] + 4, law.door[1], 1.4, { shop: 'law' });
    // нотариус
    const not = bSimple(W, t.x + 40, t.z + 26, 14, 11, 6, '#e9e4d6', '#7c7466', 2, 'НОТАРИУС', { signOpt: { bg: '#f4f0e6', color: '#6b6152', size: 68, border: '#6b6152' } });
    npc(W, 'lender', 'mayor', 'Нотариус', not.door[0], not.door[1], 1.4, { wallet: 6000 });
    // пристав
    npc(W, 'bouncer', 'bouncer', 'Пристав', t.x + 8, t.z - 34, 4);
    // памятник
    { const x = t.x, z = t.z - 18, g = new THREE.Group(); g.position.set(x, TOWN_Y, z); W.group.add(g);
      part(GEO.box, M('#d9d2c0'), 3.2, 0.6, 3.2, 0, 0.3, 0, g, true);
      part(GEO.box, M('#c8c0ac'), 1.6, 5.2, 1.6, 0, 3.2, 0, g, true);
      part(GEO.ico0, M('#a9a08c', { flatShading: true }), 1.0, 1.1, 1.0, 0, 6.2, 0, g, true);
      W.circles.push({ x, z, r: 2.4 }); }
    for (const p of [[-60, 60], [50, -80], [-90, -50]]) prop(W, 'hay', p[0], p[1]);
    for (let i = 0; i < 4; i++) prop(W, 'crate', -30 + rr(-6, 6), 50 + rr(-6, 6));
    prop(W, 'barrel', 42, 30); prop(W, 'ball', -20, 40); prop(W, 'can', 12, -20);
    w_egg(W, 0, -58, 'paper', 'Под скамьёй суда лежит лист с твоим именем. Не помнишь, чтобы оставлял.');
    w_egg(W, 118, 128, 'coin', 'На дне озера — монета. Судебная практика это допускает.');
    w_egg(W, -40, -50, 'ring', 'На скале в лесу спрятано кольцо. На суде это назовут доказательством.');
  },
};
function scatterAcorns(W, n) {
  let made = 0, tries = 0;
  while (made < n && tries++ < 5000) {
    let x, z;
    if (rnd() < 0.6 && W.trees.length) { const t = pick(W.trees), a = rnd() * TAU; x = t.x + Math.cos(a) * 1.7; z = t.z + Math.sin(a) * 1.7; }
    else { const a = rnd() * TAU, d = 25 + Math.sqrt(rnd()) * (W.cfg.R - 95); x = Math.cos(a) * d; z = Math.sin(a) * d; }
    if (heightAt(x, z) < 1.3 || pathMask(x, z) > 0.3 || inBox(x, z, 1)) continue;
    item(W, 'acorn', x, z); made++;
  }
}
function scatterNear(W, kind, n, cx, cz, r0, r1, test) {
  let made = 0, tries = 0;
  while (made < n && tries++ < 6000) { const a = rnd() * TAU, d = r0 + rnd() * (r1 - r0), x = cx + Math.cos(a) * d, z = cz + Math.sin(a) * d; if (test(x, z)) { item(W, kind, x, z); made++; } }
}
const ISLAND_ITEMS = {
  brod(W) {
    const land = (x, z) => heightAt(x, z) > 1.3 && !inBox(x, z, 1) && pathMask(x, z) < 0.3;
    let n = 0;
    for (const t of W.trees) { if (n >= 10) break; if (Math.hypot(t.x + 285, t.z + 30) < 70 && rnd() < 0.18) { item(W, 'truffle', t.x + rr(-1.6, 1.6), t.z + rr(-1.6, 1.6)); n++; } }
    n = 0;
    for (const t of W.trees) { if (n >= 8) break; if (t.x < -60 && t.z < -110 && rnd() < 0.08) { item(W, 'mushroom', t.x + rr(-2, 2), t.z + rr(-2, 2)); n++; } }
    scatterNear(W, 'gem', 8, 212, -190, 6, 46, land);
    scatterNear(W, 'herb', 5, -140, 120, 10, 70, land);
    scatterAcorns(W, 8);
    const p = W.piers[1]; item(W, 'acorn', p.x0 + p.ux * (p.len - 0.8), p.z0 + p.uz * (p.len - 0.8));
  },
  ryzhy(W) {
    const land = (x, z) => heightAt(x, z) > 1.3 && !inBox(x, z, 1) && pathMask(x, z) < 0.3;
    let n = 0;
    for (const t of W.trees) { if (n >= 12) break; if (rnd() < 0.18) { item(W, 'mushroom', t.x + rr(-2, 2), t.z + rr(-2, 2)); n++; } }
    n = 0;
    for (const t of W.trees) { if (n >= 8) break; if (rnd() < 0.06) { item(W, 'truffle', t.x + rr(-1.6, 1.6), t.z + rr(-1.6, 1.6)); n++; } }
    scatterNear(W, 'herb', 8, 120, -120, 10, 50, land);
    scatterAcorns(W, 8);
  },
  ples(W) {
    const land = (x, z) => heightAt(x, z) > 1.3 && !inBox(x, z, 1) && pathMask(x, z) < 0.3;
    scatterNear(W, 'gem', 12, -180, -140, 10, 60, land);
    scatterNear(W, 'mushroom', 8, 150, -120, 10, 70, land);
    scatterAcorns(W, 8);
  },
  sad(W) {
    const land = (x, z) => heightAt(x, z) > 1.3 && !inBox(x, z, 1) && pathMask(x, z) < 0.3;
    let n = 0;
    for (const t of W.trees) { if (n >= 8) break; if (rnd() < 0.05) { item(W, 'truffle', t.x + rr(-1.6, 1.6), t.z + rr(-1.6, 1.6)); n++; } }
    scatterNear(W, 'herb', 16, -100, 60, 10, 110, land);
    scatterAcorns(W, 8);
  },
  palm(W) {
    const L = W.cfg.lake, shallow = (x, z) => { const h = heightAt(x, z); return h < -0.12 && h > -0.7 && Math.hypot(x - L.x, z - L.z) < L.r; };
    scatterNear(W, 'pearl', 14, L.x, L.z, 10, L.r, shallow);
    scatterAcorns(W, 8);
  },
  tuman(W) {
    const S = W.cfg.swamp, wet = (x, z) => heightAt(x, z) > 0.05 && heightAt(x, z) < 1.4 && !inBox(x, z, 1);
    scatterNear(W, 'herb', 26, S.x, S.z, 10, S.r, wet);
    let n = 0;
    for (const t of W.trees) { if (n >= 10) break; if (rnd() < 0.2) { item(W, 'mushroom', t.x + rr(-2, 2), t.z + rr(-2, 2)); n++; } }
    scatterNear(W, 'chest', 1, S.x - 40, S.z + 30, 0, 20, wet);
    scatterAcorns(W, 8);
  },
  law(W) {
    const land = (x, z) => heightAt(x, z) > 1.3 && !inBox(x, z, 1) && pathMask(x, z) < 0.3;
    scatterNear(W, 'gem', 10, 170, -150, 10, 60, land);
    scatterNear(W, 'herb', 10, -120, 90, 10, 70, land);
    scatterAcorns(W, 8);
  },
};
