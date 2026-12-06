// ===== Главный цикл, сохранение, путешествия между островами =====
const SAVE_KEY = 'chert_save_v4';
const G0 = JSON.parse(JSON.stringify(G));            // эталон новой игры
let lastT = performance.now(), lastDay = Math.floor(G.time), menuAng = 0.6, target = null;

function dayOf() { return Math.floor(G.time) + 1; }
function newGame() {
  Object.assign(G, JSON.parse(JSON.stringify(G0)));
  call('initEconomy'); call('initMissions'); call('initItems'); call('initLeisure'); call('initAI'); call('initCars'); call('initEvents'); call('initFauna');
  G.state = 'play'; lastDay = Math.floor(G.time);
}
function saveGame() { try { localStorage.setItem(SAVE_KEY, JSON.stringify(G)); return true; } catch (e) { return false; } }
function loadGame() {
  try {
    const s = localStorage.getItem(SAVE_KEY); if (!s) return false;
    const d = JSON.parse(s); if (!d || d.v !== G0.v || !(ISLANDS[d.island] || hasInterior(d.island))) return false;
    Object.assign(G, JSON.parse(JSON.stringify(G0)), d); G.state = 'play'; lastDay = Math.floor(G.time);
    return true;
  } catch (e) { return false; }
}
function hasSave() { try { return !!localStorage.getItem(SAVE_KEY); } catch (e) { return false; } }
function wipeSave() { try { localStorage.removeItem(SAVE_KEY); } catch (e) {} }

function startGame(fresh) {
  Snd.init();
  const loaded = !fresh && loadGame();
  if (!loaded) newGame();
  if (G.island !== W.id) { call('onLeaveWorld'); unloadWorld(); loadWorld(G.island); }
  buildMapCanvas(); call('onEnterWorld', W); if (typeof gfxCalibrate === 'function') gfxCalibrate();
  PL.h = makeHumanoid('chert'); scene.add(PL.h.g);
  plPlace(START.x, START.z, 2.4);
  $('menu').classList.add('hidden'); $('hud').classList.remove('hidden');
  G.state = 'play'; syncBlock(); emit('start', loaded); UI.musOver = ''; sndMus = '';
  if (loaded) toast('Сохранение загружено', 'good');
  else { notify('День 1', 'У тебя работа и 100 000 ₽. Избавься от них сегодня.'); Snd.narr('prologue'); }
}

// переезд на другой остров: x, z — куда поставить игрока (по умолчанию у причала)
// интерьеры-инстансы (отдельные локации): INTERIORS[id].build() -> W
function hasInterior(id) { return typeof INTERIORS !== 'undefined' && !!INTERIORS[id]; }
function loadWorld(id) { W = hasInterior(id) ? INTERIORS[id].build() : buildWorld(id); call('onBuildWorld', W, id); return W; }
function travel(id, x, z) {
  if ((!ISLANDS[id] && !hasInterior(id)) || id === G.island) return false;
  call('onLeaveWorld');
  unloadWorld(); G.island = id; loadWorld(id);
  const p = W.piers[0];
  if (x === undefined) {
    if (p && W.ferry) { x = W.ferry.bx - p.ux * 3; z = W.ferry.bz - p.uz * 3; }
    else if (W.cfg.entry) { x = W.cfg.entry[0]; z = W.cfg.entry[1]; }
    else { x = W.cfg.town.x; z = W.cfg.town.z; }
  }
  plPlace(x, z, Math.atan2(-p.ux, -p.uz));
  buildMapCanvas(); call('onEnterWorld', W); emit('enter', id); if (typeof gfxCalibrate === 'function') gfxCalibrate(); renderer.shadowMap.needsUpdate = true;
  G.weather.t = 0;
  return true;
}

// ближайший объект для клавиши E
function findTarget() {
  let best = null, bd = 1e9;
  const add = (kind, o, x, z, r, label) => { const d = Math.hypot(x - PL.x, z - PL.z); if (d < r && d < bd) { bd = d; best = { kind, o, label }; } };
  const npcs = call('npcs');
  if (npcs) for (const n of npcs) if (!n.dead) add('npc', n, n.x, n.z, 2.7, 'E — говорить: ' + n.name);
  for (const s of W.spots) add('spot', s, s.x, s.z, (s.r || 2.6) + 0.5, 'E — ' + (s.kind === 'door' ? (s.interior ? 'войти' : hasInterior(G.island) ? 'выйти' : 'постучать в дверь') : (SPOT_LABEL[s.kind] || s.kind)));
  for (const it of W.items) if (!it.taken) add('item', it, it.x, it.z, 1.7, 'E — подобрать: ' + ((ITEMS[it.kind] && ITEMS[it.kind].name) || it.kind));
  for (const f of W.flowers) if (!f.taken) add('flower', f, f.x, f.z, 1.6, 'E — сорвать цветок');
  for (const b of W.bins) add('bin', b, b.x, b.z, 1.6, 'E — порыться в баке');
  for (const h of W.hives) add('hive', h, h.x, h.z, 2.2, 'E — улей');
  for (const n of W.nests) add('nest', n, n.x, n.z, 1.8, 'E — гнездо');
  if (W.houses) for (const h of W.houses) add('house', h, h.door[0], h.door[1], 1.9, 'E — постучать в дверь');
  return best;
}
function interact(t) {
  if (!t) return;
  if (t.kind === 'npc') call('talkTo', t.o);
  else if (t.kind === 'spot') { if (t.o.kind === 'switch' && t.o.zone) call('setZonePower', t.o.zone, !t.o.zone.power); else call('useSpot', t.o); }
  else if (t.kind === 'item') call('pickupItem', t.o);
  else if (t.kind === 'flower') call('pickFlower', t.o);
  else if (t.kind === 'house') call('knock', t.o);
  else call('useWorld', t.kind, t.o);
}

function handleInput() {
  const hits = INPUT.hits; if (!hits.length) return;
  for (let i = 0; i < hits.length; i++) {
    const k = hits[i], m = /^Digit([1-9])$/.exec(k);
    if (UI.dlg) { if (m) dlgKey(+m[1] - 1); else if (k === 'Escape' && UI.dlg.esc !== false) dialog(null); continue; }
    if (UI.call) { if (m) callPick(+m[1] - 1); continue; }
    if (k === 'Tab') { if (UI.phoneOpen) closePhone(); else openPhone(); continue; }
    if (UI.phoneOpen || UI.over) continue;
    if (k === 'KeyE') interact(target);
    else if (k === 'Space') PL.jumpBuf = 0.14;
    else if (k === 'KeyC' || k === 'ControlLeft') PL.crouch = !PL.crouch;
    else if (k === 'KeyM') showMap();
    else if (k === 'KeyQ') call('useItem');
    else if (k === 'KeyF') call('carKey');
    else if (k === 'MouseL') call('throwItem');
    else if (k === 'MouseR') call('kick');
    else if (m && +m[1] <= 5) { G.slot = +m[1] - 1; Snd.click(); }
  }
  hits.length = 0;
}

function tickTime(dt) {
  G.time += dt / DAY_LEN;
  const d = Math.floor(G.time);
  if (d !== lastDay) { lastDay = d; G.stats.days = d; emit('day', d + 1); saveGame(); }
  G.weather.t -= dt; if (G.weather.t <= 0) rollWeather();
}

// быстрый проп об лампу — фонарь разбивается
function lampHits() {
  if (!W.lamps.length) return;
  for (const p of W.props) {
    if (p.dead || p.sleep) continue;
    const sp = Math.hypot(p.vx || 0, p.vz || 0); if (sp < 6) continue;
    for (const l of W.lamps) { if (l.broken) continue; const dx = p.x - l.x, dz = p.z - l.z; if (dx * dx + dz * dz < 0.5 && p.y < heightAt(l.x, l.z) + 5) { call('hitLamp', l, sp); break; } }
  }
}

// ===== Что сейчас звучит: музыка и эмбиент по окружению =====
let sndT = 0, sndAmb = {}, sndMus = '', sndCand = '', sndCandT = 0, sndWas = false, sndStink = false, sndStinkT = 0;
function sndState(dt) {
  const st = { chase: G.wanted > 0, police: G.wanted > 1, rain: ENV.rain, night: ENV.night > 0.5, amb: sndAmb, music: sndMus };
  if (G.state !== 'play') { st.music = 'mus_menu'; st.amb = {}; return st; }
  if (UI.over) { st.music = UI.musOver || 'mus_sad'; return st; }
  if (hasInterior(G.island)) { st.amb = {}; st.rain = 0; st.music = (INTERIORS[G.island] && INTERIORS[G.island].music) || 'mus_bar'; return st; }
  if (G.wanted > 0 && !sndWas) { sndWas = true; if (G.wantedBy === 'collector') Snd.narr('collectors'); } else if (!G.wanted) sndWas = false;
  sndT -= dt;
  if (sndT > 0) return st;
  sndT = 0.5; sndStinkT -= 0.5;
  const sm = call('smell') || 0;
  if (sm > 70 && !sndStink && sndStinkT <= 0) { sndStink = true; sndStinkT = 60; Snd.narr('stink'); } else if (sm < 40) sndStink = false;
  // море: доля точек вокруг, которые ниже уровня воды
  let wet = 0; for (let i = 0; i < 8; i++) { const a = i * TAU / 8; if (heightAt(PL.x + Math.cos(a) * 45, PL.z + Math.sin(a) * 45) < 0.15) wet++; }
  const night = ENV.night || 0, rain = ENV.rain || 0, sea = clamp(wet / 3, 0, 1);
  // город: близость к поселению
  let city = 0; if (W.settlements) for (const s of W.settlements) { const k = s.kind === 'city' ? 1 : s.kind === 'town' ? 0.7 : s.kind === 'village' ? 0.4 : 0.2; city = Math.max(city, clamp(1 - (Math.hypot(s.x - PL.x, s.z - PL.z) - s.r) / 70, 0, 1) * k); }
  // лес: деревья рядом
  let trees = 0; const T = W.trees; if (T && T.length) { const step = Math.max(1, Math.floor(T.length / 600)); for (let i = 0; i < T.length; i += step) { const t = T[i]; if (Math.abs(t.x - PL.x) < 28 && Math.abs(t.z - PL.z) < 28) trees++; } }
  const forest = clamp(trees / 14, 0, 1) * (1 - city * 0.6);
  // костры
  let fire = 0; for (const e of W.emitters) if (e.kind === 'fire') { const d = Math.hypot(e.x - PL.x, e.z - PL.z); if (d < 20) fire = Math.max(fire, 1 - d / 20); }
  sndAmb = { amb_forest: forest * (1 - night) * (1 - rain * 0.7) * 0.9, amb_night: night * (1 - city * 0.6) * 0.8, amb_sea: sea * 0.9, amb_city: city * (0.5 + 0.3 * (1 - night)), amb_fire: fire };
  // музыка: погоня — сразу, смена окружения — с задержкой, чтобы не мигало на границе
  let m;
  if (G.wanted > 0) m = 'mus_chase';
  else if (hasInterior(G.island)) m = (INTERIORS[G.island] && INTERIORS[G.island].music) || 'mus_bar';
  else if (night > 0.5) m = 'mus_night';
  else if (sea > 0.6) m = 'mus_beach';
  else if (city > 0.45) m = 'mus_day';
  else m = 'mus_nature';
  if (m !== sndMus) {
    if (m === 'mus_chase' || !sndMus) { sndMus = m; sndCand = ''; }
    else { if (m !== sndCand) { sndCand = m; sndCandT = 0; } sndCandT += 0.5; if (sndCandT >= 3) { sndMus = m; sndCand = ''; } }
  } else sndCand = '';
  st.music = sndMus;
  return st;
}
on('ticket', () => Snd.narr('ticket'));
on('arrest', () => Snd.narr('caught'));
on('bankrupt', () => Snd.narr('bankrupt'));
on('loan', () => Snd.narr('loan'));
on('day', n => { if (n > 1) Snd.narr('day'); });

function menuCamera(dt) {
  menuAng += dt * 0.05;
  const t = W.cfg.town, r = 58, x = t.x + Math.cos(menuAng) * r, z = t.z + Math.sin(menuAng) * r;
  camera.position.set(x, TOWN_Y + 24, z); camera.lookAt(t.x, TOWN_Y + 4, t.z);
  U.player.value.set(t.x, TOWN_Y, t.z);
}

const dbg = window.__dbg = {
  frames: 0, G, PL, CAM, ENV, U, THREE, PHYS, POST, FX, UI, INPUT, Snd, camera, scene, renderer, call, travel, start: startGame, newGame, saveGame, loadGame,
  get W() { return W; }, get target() { return target; },
  get ASSETS() { return typeof ASSETS !== 'undefined' ? ASSETS : null; }, get VOX() { return typeof VOX !== 'undefined' ? VOX : null; },
  get LF() { return typeof LF !== 'undefined' ? LF : null; },
  fn: { heightAt, groundAt, surfAt, plPlace, spawnProp, fxSplash, fxSparks, fxPuff, buildMapCanvas, intentOf },
};

function frame(now) {
  requestAnimationFrame(frame);
  const dt = clamp((now - lastT) / 1000, 0, 0.05); lastT = now;   // метка первого кадра может оказаться раньше запуска скрипта
  U.time.value += dt;
  if (G.state === 'play') {
    call('updateNeeds', dt);
    updatePlayer(dt); poseHumanoid(PL.h, dt);
    call('updateCars', dt);
    updatePhysics(dt); lampHits();
    call('updateAI', dt);
    call('updateFauna', dt);
    call('updateItems', dt);
    call('updateEvents', dt);
    call('updateFerries', dt);
    call('updateEconomy', dt);
    call('updateMissions', dt);
    call('updatePopulation', dt);
    call('updateLeisure', dt);
    call('updateJobs', dt);
    tickTime(dt);
    target = findTarget(); setPrompt(target && !UI.block ? target.label : '');
    handleInput();
    updateCamera(dt);
    updateBubbles(dt);
    updateGrass(PL.x, PL.z);
  } else {
    menuCamera(dt); INPUT.hits.length = 0; setPrompt('');
    updateGrass(camera.position.x, camera.position.z);
  }
  updateEnv(dt); updateClouds(dt); updateFlora(dt); recolorStep(W);
  updateFx(dt, camera.position.x, camera.position.y, camera.position.z);
  call('updateLamps', dt);
  sky.position.copy(camera.position);
  water.position.set(Math.round(camera.position.x / 20) * 20, 0, Math.round(camera.position.z / 20) * 20);
  Snd.update(dt, sndState(dt));
  updateUI(dt);
  if ((dbg.frames & 1) === 0) renderer.shadowMap.needsUpdate = true;   // карту теней обновляем через кадр
  renderFrame();
  dbg.frames++;
}

function boot() {
  setGfx(true); initGrass(); initClouds(); initUI(); resizeAll(); window.addEventListener('resize', resizeAll);
  renderer.shadowMap.autoUpdate = false; renderer.shadowMap.needsUpdate = true;
  const wake = () => Snd.init(); window.addEventListener('pointerdown', wake); window.addEventListener('keydown', wake);
  buildWorld(G.island);
  PL.h = makeHumanoid('chert'); scene.add(PL.h.g); plPlace(START.x, START.z, 2.4);
  buildMapCanvas();
  if (hasSave()) {
    $('menu-rec').textContent = 'Найдено сохранение'; $('btn-start').textContent = 'ПРОДОЛЖИТЬ';
    const b = document.createElement('button'); b.textContent = 'Новая игра';
    b.style.cssText = 'font-size:15px;font-weight:900;color:#fff;background:rgba(24,30,48,.75);border-radius:14px;padding:9px 16px';
    b.addEventListener('click', () => { wipeSave(); startGame(true); });
    $('btn-start').parentNode.insertBefore(b, $('btn-start').nextSibling);
  }
  requestAnimationFrame(frame);
}
boot();
