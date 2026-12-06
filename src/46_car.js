// ===== Машины, бензин, паром =====

const CARS = [];        // все машины на острове
const FERRIES = [];     // паромы у причала
let car_FERRY = null;   // переезд: {from, to, t}
let car_MOUSE = 0;      // секунд с последнего движения мыши
const car_FERRY_PRICE = 900;

// характеристики машин
const car_SPEC = {
  car:       { w: 1.9, l: 4.2, h: 1.5, body: '#8d99ae', roof: '#5c677d', price: 42000, max: 21, fuel: 0.6, seats: 4, name: 'Легковой' },
  taxi:      { w: 2.0, l: 4.5, h: 1.6, body: '#e9b949', roof: '#3d405b', price: 26000, max: 23, fuel: 0.65, seats: 4, name: 'Такси', sign: 1 },
  bus:       { w: 2.5, l: 9.4, h: 2.9, body: '#c9a23a', roof: '#8a5a3c', price: 0, max: 17, fuel: 0.7, seats: 20, name: 'Автобус' },
  ambulance: { w: 2.1, l: 5.2, h: 2.3, body: '#f4f1e8', roof: '#e63946', price: 0, max: 22, fuel: 0.7, seats: 4, name: 'Скорая', cross: 1 },
  police:    { w: 2.0, l: 4.6, h: 1.7, body: '#e9ecef', roof: '#1e3a8a', price: 0, max: 24, fuel: 0.75, seats: 4, name: 'Полиция', light: 1 },
};

// ===== Меш машины: кузов одним мешем + четыре колеса =====
function car_mesh(kind) {
  const s = car_SPEC[kind] || car_SPEC.car;
  const g = new THREE.Group();
  const b = makeBatch();
  const hw = s.w / 2, hl = s.l / 2;
  // кузов
  b.add(GEO.rbox, s.body, s.w, 0.66, s.l, 0, 0.72, 0, 0);
  // кабина
  const cw = s.w * 0.88, cl = s.l * (kind === 'bus' ? 0.8 : 0.5), ch = s.h * 0.42;
  const cz = kind === 'bus' ? 0 : -s.l * 0.05;
  b.add(GEO.rbox, s.roof, cw, ch, cl, 0, 1.05 + ch / 2, cz, 0);
  // стёкла
  b.add(GEO.box, '#2f3b4a', cw * 0.9, ch * 0.6, 0.08, 0, 1.12 + ch * 0.3, cz + cl / 2 + 0.02, 0);
  b.add(GEO.box, '#2f3b4a', cw * 0.9, ch * 0.6, 0.08, 0, 1.12 + ch * 0.3, cz - cl / 2 - 0.02, 0);
  // фары и задние огни
  for (const sx of [-1, 1]) {
    b.add(GEO.box, '#fff3b0', 0.3, 0.16, 0.1, sx * (hw - 0.32), 0.78, hl + 0.02, 0);
    b.add(GEO.box, '#c1121f', 0.26, 0.14, 0.1, sx * (hw - 0.32), 0.78, -hl - 0.02, 0);
  }
  // бампера
  b.add(GEO.box, '#495057', s.w * 0.96, 0.16, 0.14, 0, 0.5, hl + 0.02, 0);
  b.add(GEO.box, '#495057', s.w * 0.96, 0.16, 0.14, 0, 0.5, -hl - 0.02, 0);
  if (s.sign) b.add(GEO.box, '#f4f1e8', 0.7, 0.22, 0.26, 0, 1.05 + ch + 0.12, cz, 0);
  if (s.cross) {
    b.add(GEO.box, '#e63946', 0.1, 0.5, 0.5, hw + 0.01, 1.2, cz, 0);
    b.add(GEO.box, '#e63946', 0.5, 0.5, 0.1, hw + 0.01, 1.2, cz, 0);
  }
  if (s.light) {
    b.add(GEO.box, '#1e3a8a', 0.34, 0.16, 0.2, -0.24, 1.05 + ch + 0.1, cz + 0.2, 0);
    b.add(GEO.box, '#c1121f', 0.34, 0.16, 0.2, 0.24, 1.05 + ch + 0.1, cz + 0.2, 0);
  }
  const body = b.build();
  g.add(body);
  // колёса
  const wheels = [];
  const wm = M('#2b2d42');
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    const grp = new THREE.Group();
    grp.position.set(sx * (hw - 0.08), 0.42, sz * (hl - 0.95));
    const m = new THREE.Mesh(GEO.cyl, wm);
    m.scale.set(0.42, 0.26, 0.42);
    m.rotation.z = Math.PI / 2;
    m.castShadow = true;
    grp.add(m);
    g.add(grp);
    wheels.push(grp);
  }
  g.userData.wheels = wheels;
  return g;
}

// ===== Появление и убор машин =====
function spawnCar(kind, x, z, ry, extra) {
  const s = car_SPEC[kind] || car_SPEC.car;
  const mesh = car_mesh(kind);
  const y = groundAt(x, z);
  mesh.position.set(x, y, z);
  mesh.rotation.y = ry || 0;
  scene.add(mesh);
  const c = Object.assign({
    kind, mesh, x, z, y, ry: ry || 0, speed: 0, fuel: s.fuel, owner: 'parked', driver: null, seats: s.seats,
    spec: s, wheels: mesh.userData.wheels, wheelT: 0, lean: 0, turnRate: 0, home: { x, z },
  }, extra || {});
  CARS.push(c);
  return c;
}

function car_clear() {
  for (const c of CARS) if (c.mesh) scene.remove(c.mesh);
  CARS.length = 0;
  for (const f of FERRIES) if (f.mesh) scene.remove(f.mesh);
  FERRIES.length = 0;
  if (PL.inCar) {
    PL.inCar = null;
    if (PL.h && PL.h.g) PL.h.g.visible = true;
  }
}

function car_free(x, z) {
  if (heightAt(x, z) < 0.9) return false;
  if (inBox(x, z, 2.6)) return false;
  return true;
}

// где припарковать машину
function car_parkSpot() {
  let x = 0, z = 0;
  const g = W.spots.filter(s => s.kind === 'garage')[0];
  if (g) { x = g.x + 5; z = g.z + 5; }
  else { const t = W.cfg.town; x = t.x + 7; z = t.z + 7; }
  for (let i = 0; i < 30; i++) {
    const a = i * 0.83, d = 3 + i * 0.8;
    const px = x + Math.cos(a) * d, pz = z + Math.sin(a) * d;
    if (car_free(px, pz)) return { x: px, z: pz, ry: a + Math.PI / 2 };
  }
  return { x: x, z: z, ry: 0 };
}

// паром у причала
function car_buildFerry() {
  if (!W.ferry || !W.piers.length) return;
  const f = W.ferry, p = W.piers[0];
  const b = makeBatch();
  b.add(GEO.rbox, '#7f5539', 3.4, 0.9, 7.2, 0, 0.25, 0, 0);
  b.add(GEO.rbox, '#f4f1e8', 2.8, 1.7, 3.4, 0, 1.25, -0.9, 0);
  b.add(GEO.box, '#2f3b4a', 2.4, 0.8, 0.1, 0, 1.5, 0.85, 0);
  b.add(GEO.cyl, '#e63946', 0.28, 0.28, 0.28, 0, 2.2, -0.9, 0);
  const m = b.build();
  const ry = Math.atan2(p.ux, p.uz);
  m.position.set(f.x, 0.3, f.z);
  m.rotation.y = ry;
  scene.add(m);
  FERRIES.push({ mesh: m, x: f.x, z: f.z, ry: ry, t: rand(0, 6) });
}

// собрать машины для текущего острова
function car_buildWorld() {
  car_clear();
  if (!W) return;
  if (G.car) {
    const p = car_parkSpot();
    spawnCar(G.car, p.x, p.z, p.ry, { owner: 'player', fuel: car_SPEC[G.car] ? car_SPEC[G.car].fuel : 0.6 });
  }
  if (W.npcs) {
    for (const n of W.npcs) {
      if (n.role !== 'kent') continue;
      const a0 = rand(0, TAU);
      let put = false;
      for (let k = 0; k < 10 && !put; k++) {
        const a = a0 + k * 0.7, d = 5 + k * 0.9;
        const x = n.x + Math.cos(a) * d, z = n.z + Math.sin(a) * d;
        if (!car_free(x, z)) continue;
        spawnCar('taxi', x, z, a, { owner: 'kent:' + (n.kent || n.name) });
        put = true;
      }
    }
  }
  car_buildFerry();
}

// ===== Езда =====
function car_drive(c, dt) {
  const k = INPUT.keys, s = c.spec;
  const gas = (k.KeyW || k.ArrowUp) ? 1 : 0;
  const brk = (k.KeyS || k.ArrowDown) ? 1 : 0;
  const turn = (k.KeyA || k.ArrowLeft ? 1 : 0) - (k.KeyD || k.ArrowRight ? 1 : 0);
  let sp = c.speed;
  if (c.fuel <= 0) {
    sp -= Math.sign(sp) * Math.min(Math.abs(sp), 9 * dt);
  } else {
    if (gas) sp += 12 * dt * (1 - clamp(sp / s.max, 0, 1));
    if (brk) sp -= (sp > 0 ? 22 : 8) * dt;
    if (!gas && !brk) sp -= Math.sign(sp) * Math.min(Math.abs(sp), 6.5 * dt);
    const grip = clamp(Math.abs(sp) / 5.5, 0, 1);
    c.turnRate = turn * 2.0 * dt * grip * (sp < -0.2 ? -1 : 1);
    c.ry += c.turnRate;
    c.fuel = Math.max(0, c.fuel - (0.0008 + Math.abs(sp) * 0.00034) * dt);
  }
  c.speed = clamp(sp, -6, s.max);
  const vx = Math.sin(c.ry) * c.speed, vz = Math.cos(c.ry) * c.speed;
  const ox = c.x, oz = c.z;
  c.x += vx * dt; c.z += vz * dt;
  resolveStatic(c, 1.15);
  const moved = Math.hypot(c.x - ox, c.z - oz);
  const want = Math.hypot(vx, vz) * dt;
  if (moved < want * 0.8 && want > 0.02) {
    c.speed *= 0.4;
    Snd.hit();
    CAM.shake = Math.max(CAM.shake || 0, 0.32);
  }
  const g = groundAt(c.x, c.z);
  if (g < 0.05) { c.speed *= 0.9; }
  c.y = damp(c.y, g, 12, dt);
  // расталкиваем пропы
  const out = car_OUT;
  pushProps(c.x, c.y, c.z, 1.05, vx, vz, out);
  c.x += out.x; c.z += out.z;
  // сбиваем людей
  if (Math.abs(c.speed) > 2.2) {
    const n = it_nearestNpc(c.x, c.z, 2.7);
    if (n) { it_hitNpc(n, Math.abs(c.speed), 'car'); c.speed *= 0.92; }
    call('faunaKick', c.x, c.z, Math.sin(c.ry), Math.cos(c.ry), Math.abs(c.speed));
  }
  // камера: едет за машиной, если мышь не крутится
  if (INPUT.mdx) car_MOUSE = 1.4; else car_MOUSE = Math.max(0, car_MOUSE - dt);
  if (car_MOUSE <= 0) CAM.yaw = dampAngle(CAM.yaw, c.ry + Math.PI, 2.4, dt);
}
const car_OUT = { x: 0, z: 0 };

function car_sync(c, dt) {
  c.mesh.position.set(c.x, c.y, c.z);
  c.mesh.rotation.y = c.ry;
  c.wheelT = (c.wheelT || 0) + c.speed * dt * 2.4;
  for (const w of c.wheels) w.rotation.x = c.wheelT;
  c.lean = damp(c.lean || 0, clamp(c.turnRate || 0, -0.09, 0.09), 9, dt);
  c.mesh.rotation.z = c.lean;
}

function updateCars(dt) {
  if (!W) return;
  // невидимость (плащ, зелье): ИИ смотрит на PL.hidden уже после updatePlayer
  if (it_stealthOn()) PL.hidden = true;
  for (let i = CARS.length - 1; i >= 0; i--) {
    const c = CARS[i];
    if (c.dead) { if (c.mesh) scene.remove(c.mesh); CARS.splice(i, 1); continue; }
    if (PL.inCar === c) {
      car_drive(c, dt);
      PL.x = c.x; PL.y = c.y; PL.z = c.z; PL.ry = c.ry;
    }
    car_sync(c, dt);
  }
  const d = PL.inCar;
  Snd.engine(!!d, d ? clamp(0.16 + Math.abs(d.speed) / d.spec.max * 0.8, 0, 1) : 0);
  for (const h of INPUT.hits) if (h === 'KeyH') car_horn();
}

// гудок
function car_horn() {
  const c = PL.inCar;
  Snd.horn();
  if (c) c.lean = 0.05;
  const n = it_nearestNpc(PL.x, PL.z, 18);
  if (n) it_react(n, 'noise', 1);
}

// ===== Посадка и высадка =====
function enterCar(car) {
  if (!car) return false;
  if (PL.inCar) return false;
  const d = Math.hypot(car.x - PL.x, car.z - PL.z);
  if (d > 3.8) { toast('Слишком далеко от машины.', 'info'); return false; }
  if (car.fuel <= 0.001) { toast('Бак пуст. Двигатель не заведётся.', 'bad'); Snd.fail(); return false; }
  PL.inCar = car;
  car.driver = 'player';
  car.ry = CAM.yaw + Math.PI;
  if (PL.h && PL.h.g) PL.h.g.visible = false;
  CAM.yaw = car.ry + Math.PI;
  emit('car', 'enter');
  Snd.click();
  toast('F — выйти. H — гудок.', 'info');
  return true;
}

function exitCar() {
  const c = PL.inCar;
  if (!c) return false;
  c.driver = null;
  PL.inCar = null;
  if (PL.h && PL.h.g) PL.h.g.visible = true;
  const sx = Math.cos(c.ry), sz = -Math.sin(c.ry);
  PL.x = c.x + sx * 1.8;
  PL.z = c.z + sz * 1.8;
  PL.y = groundAt(PL.x, PL.z);
  PL.vx = 0; PL.vy = 0; PL.vz = 0;
  PL.ry = c.ry;
  car_checkSkip(c);
  emit('car', 'exit');
  return true;
}

// F — сесть или выйти
function carKey() {
  if (PL.inCar) { exitCar(); return true; }
  let best = null, bd = 3.8 * 3.8;
  for (const c of CARS) {
    const d = (c.x - PL.x) * (c.x - PL.x) + (c.z - PL.z) * (c.z - PL.z);
    if (d < bd) { bd = d; best = c; }
  }
  if (!best) { toast('Рядом нет машины.', 'info'); return false; }
  return enterCar(best);
}

// уехал на чужом такси и не заплатил
function car_checkSkip(c) {
  if (!c || !c.home || !c.owner || c.owner.indexOf('kent:') !== 0) return;
  const d = Math.hypot(c.x - c.home.x, c.z - c.home.z);
  if (d < 30) return;
  const kent = c.owner.slice(5);
  const fare = 700 + Math.round(rand(0, 900));
  const r = call('pullDown', kent, 'car', fare);
  if (r === undefined && typeof pullDown === 'function') pullDown(kent, 'car', fare);
  emit('car', 'skip');
  const wit = it_nearestNpc(c.x, c.z, 26);
  if (wit) {
    G.wanted = Math.min(3, (G.wanted || 0) + 1);
    if (!G.wantedBy) G.wantedBy = 'police';
    emit('wanted', G.wanted);
  }
  toast('Уехал на такси, счёт ушёл кенту. Символично, но он заметил.', 'devil');
}

// ===== Деньги, гараж, заправка =====
function car_pay(n, why) {
  const r = call('pay', n, why);
  if (r === undefined) {
    if ((G.cash || 0) < n) { toast('Не хватает денег: нужно ' + fmt(n), 'bad'); Snd.fail(); return false; }
    G.cash = Math.round(G.cash - n);
    emit('pay', n, why || '');
    return true;
  }
  return r !== false;
}

function car_buy(kind) {
  const s = car_SPEC[kind];
  if (!s || !s.price) return false;
  if (!car_pay(s.price, 'машина')) return false;
  G.car = kind;
  const x = PL.x + Math.cos(PL.ry + 1.6) * 4, z = PL.z + Math.sin(PL.ry + 1.6) * 4;
  spawnCar(kind, x, z, PL.ry, { owner: 'player', fuel: s.fuel });
  emit('car', 'buy');
  notify('Машина твоя', s.name + ' стоит у гаража. F — сесть, H — гудок.');
  return true;
}

function car_refuel() {
  let best = null, bd = 9 * 9;
  for (const c of CARS) {
    const d = (c.x - PL.x) * (c.x - PL.x) + (c.z - PL.z) * (c.z - PL.z);
    if (d < bd) { bd = d; best = c; }
  }
  if (!best) { toast('Машины рядом нет.', 'info'); return false; }
  if (best.fuel > 0.95) { toast('Бак и так полный.', 'info'); return false; }
  if (!car_pay(500, 'бензин')) return false;
  best.fuel = 1;
  toast('Заправился. Бензин пахнет деньгами.', 'good');
  return true;
}

// точка «гараж»
function car_garageSpot(spot) {
  const opts = [];
  opts.push({ t: 'Купить такси — ' + fmt(car_SPEC.taxi.price), fn: function () { dialog(null); car_buy('taxi'); } });
  opts.push({ t: 'Купить легковой — ' + fmt(car_SPEC.car.price), fn: function () { dialog(null); car_buy('car'); } });
  opts.push({ t: 'Заправить — 500 ₽', fn: function () { dialog(null); car_refuel(); } });
  opts.push({ t: 'Уйти', fn: function () { dialog(null); } });
  dialog({ name: '🔧 Гараж', text: 'Машины есть, цены кусаются. Бензин тоже.', opts: opts });
  return true;
}

// ===== Паром =====
function ferryUse(spot) {
  const opts = [];
  const mom = !!(G.flags && G.flags.momLawyer);
  for (const id of ISLAND_ORDER) {
    if (id === G.island) continue;
    const free = mom && id === 'law';
    opts.push({
      t: (free ? 'С матерью: ' : 'Плыть: ') + ISLANDS[id].name + ' — ' + (free ? 'бесплатно' : fmt(car_FERRY_PRICE)),
      fn: function () { dialog(null); ferryTo(id); },
    });
  }
  opts.push({ t: 'Остаться', fn: function () { dialog(null); } });
  dialog({ name: '⛴ Паром', text: 'Капитан ждёт. Жетон на острова — ' + fmt(car_FERRY_PRICE) + '. Обратно — тоже.', opts: opts });
  return true;
}

function ferryTo(id) {
  if (!ISLANDS[id]) { toast('Такого острова нет.', 'bad'); return false; }
  if (id === G.island) return false;
  const mom = !!(G.flags && G.flags.momLawyer) && id === 'law';
  if (!mom && !car_pay(car_FERRY_PRICE, 'паром')) return false;
  emit('ferry', id);
  car_FERRY = { from: G.island, to: id, t: 0 };
  toast('Паром отходит. Жетон на обратную дорогу лучше бы припас.', 'info');
  return true;
}

function updateFerries(dt) {
  for (const f of FERRIES) {
    f.t += dt;
    f.mesh.position.y = 0.3 + Math.sin(f.t * 1.1) * 0.09;
    f.mesh.rotation.z = Math.sin(f.t * 0.8) * 0.035;
  }
  if (car_FERRY) {
    car_FERRY.t += dt;
    if (car_FERRY.t > 1.2) {
      const to = car_FERRY.to;
      car_FERRY = null;
      if (typeof travel === 'function') travel(to); else call('travel', to);
    }
  }
}

// ===== Запуск =====
function initCars() {
  if (G.car === undefined) G.car = null;
  car_buildWorld();
}

on('enter', function () { car_buildWorld(); });
on('start', function () { car_buildWorld(); });

reg('initCars', initCars);
reg('updateCars', updateCars);
reg('carKey', carKey);
reg('updateFerries', updateFerries);
reg('ferryTo', ferryTo);
reg('ferryUse', ferryUse);
reg('garageSpot', car_garageSpot);
reg('enterCar', enterCar);
reg('spawnCar', spawnCar);
reg('exitCar', exitCar);
reg('carList', function () { return CARS.map(c => ({ kind: c.kind, x: Math.round(c.x * 10) / 10, z: Math.round(c.z * 10) / 10, ry: Math.round(c.ry), speed: Math.round(c.speed * 10) / 10, fuel: Math.round(c.fuel * 100) / 100, owner: c.owner, driver: c.driver })); });
reg('carCount', function () { return { cars: CARS.length, ferries: FERRIES.length, mine: G.car }; });
