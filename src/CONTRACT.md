# ЧЁРТ — контракт модулей (плоский открытый мир)

Игра — один HTML-файл `chert.html`. `build.sh` склеивает `src/*` в один `<script>` внутри одной IIFE: все объявления верхнего уровня общие для всех файлов. Каждый агент работает в своей песочнице `agents/<имя>/` (копия `src`, `tools`, `build.sh`) и сдаёт файлы в `agents/<имя>/src/`; родитель переносит их в общий `src/`.

## 1. Правила
1. Three.js r128, без аддонов и внешних ресурсов (кроме `three.min.js` с CDN). Текстуры — Canvas/DataTexture, звук — Web Audio API (`Snd`).
2. В коде НЕТ обратных кавычек и ${ — только конкатенация строк и `['...', '...'].join('\n')`.
3. Не переобъявлять имена из базы (список — `node tools/names.cjs`). Свои помощники — с префиксом модуля: `eco_`, `ms_`, `ai_`, `it_`, `car_`, `job_`, `lei_`, `llm_`, `w_` (мир), `rd_` (рендер).
4. Тексты игры — по-русски. Комментарии — по-русски, коротко.
5. Каждый агент пишет ТОЛЬКО свои файлы. Чужие не править. Если контракт мешает — не менять его молча, а написать в отчёте.
6. Чужие функции вызывать только по контракту и мягко: через `call('имя', ...)` или `typeof X === 'function'`. Соседний модуль может быть ещё не написан.
7. `node --check <файл>` обязан проходить. В браузере — 0 ошибок консоли.
8. Мир плоский: Y вверх, уровень моря y = 0, город на высоте `TOWN_Y = 1.2`. Высота — `heightAt(x, z)`, опора — `groundAt(x, z)` (учитывает мосты, пирсы, лёд).
9. `G` — только JSON-данные (уходит в `localStorage`). Никаких функций, THREE-объектов и ссылок на DOM внутри `G`.
10. Время: 1 игровой день = 15 минут (`DAY_LEN = 900`). `G.time` — дни (дробная часть — время суток). Смена дня — событие `day`.

## 2. Сборка и тест (в своей песочнице)
```
./build.sh                          # полная игра -> chert.html
tools/g.sh tools/scen_game.mjs      # собрать игру и прогнать сценарий (в конце должно быть errors (0))
tools/t.sh tools/scen_show.mjs      # стенд: база + свободный полёт (без игровой логики)
tools/t.sh tools/scen_show.mjs -- 40_fx.js   # стенд + указанные модули
EXPR_FILE=tools/tmp_expr.js tools/t.sh tools/scen_eval.mjs    # выполнить выражение в стенде
node tools/names.cjs                # занятые имена
```
Сценарий — файл `tools/scen_<имя>.mjs` с `export default async ({ goto, eval, shot, sleep, key, press, click, logs, errors }) => {}`. Всё внутри IIFE, поэтому из сценария обращаться только через `window.__dbg` (`4). Выражение для `scen_eval.mjs` кладётся в `tools/tmp_expr.js` и должно само вернуть строку: `(async () => { ...; return JSON.stringify(out); })()`.

## 3. База — уже написано, не трогать

### 10_core.js
- Утилиты: `clamp lerp sstep damp angDiff dampAngle mulberry32 rnd rr ri pick rand chance fmt C hash2 vnoise fbm` (`rnd/rr/ri/pick` — детерминированные от `rnd`; `rand/chance` — от `Math.random`).
- Константы: `TAU DEG DAY_LEN HOUR TOWN_Y SEASON_DAYS SEASONS BOAT_PRICE PASSPORT_PRICE HONEST_CASH`.
- `LENDERS` (naive, rich, mfo, bank), `ITEMS` (16 предметов), `HOTBAR`, `SKILLS`, `xp(skill, n)`, `G`, `GOODS`, `FISH`.
- `U` — общие uniform-ы шейдеров; `LM(o)`, `M(hex, o)` (кэш материалов), `GEO` (box, sphere, cyl, cone, ico, ico0, pyr, plane, circle), `part(geo, mat, sx, sy, sz, x, y, z, parent, shadow)`.
- Шина и реестр — `4.

### 20_audio.js
`Snd`: `init setOn tone noise coin coinBig pay ring pickup jump land step(surf) splash boing fail success levelup click alarm caught hit win eat wash burp slip bang cough hiss thunder plop pop whoosh horn update(dt, {chase, police, rain, night})`, поля `on`, `musicOn`.

### 30_terrain.js
`canvas renderer scene camera hemi sun moon`; небо `sky`, `skyMat`; облака `CLOUDS initClouds() updateClouds(dt)`; палитры `PALS PAL_KEYS mixPal`; рельеф `buildTerrain(W) recolorTerrain(W) recolorStep(W)`; вода `waterMat water waveAt(x, z, t) ripple(x, z, s)`; `ENV {day, dusk, night, rain, snow, fog, storm, cloud, flash, season, ...}`, `localTime()`, `updateEnv(dt)`; флаги поверхности `S_PATH=1 S_ROCK=2 S_MUD=4 S_SQUARE=8 S_FIELD=16 S_SAND=32`.

### 32_flora.js
`W` (let), `heightAt(x, z)`, `gridIdx`, `surfAt(x, z)` (флаги S_*), `grassAt(x, z)`, `inst(geo, mat, n)`, `finishInst(mesh, shadow)`, трава `GRASS initGrass() updateGrass(px, pz, force)`, цветы `buildFlowers(W) setFlower(W, f)`, `buildTalls buildBushes placeBushes paintBushes buildTrees paintTrees buildRocks paintRocks buildShoreLife seasonFlora(W) updateFlora(dt)`.

### 34_islands.js
`ISLANDS` (brod, ryzhy, ples, sad, palm, tuman), `ISLAND_ORDER`, `riverX`, `makeHeightFn(cfg)`, `pathMask(x, z)`, `deckAt(x, z)`, `onIce(x, z)`, `groundAt(x, z)`, `isDeep(x, z)`, `inBox(x, z, m)`, `resolveStatic(p, r)` (p — объект с x, z), `crossesWater`, `walkable(x, z)`, `computeMasks(W)`, `setWaterTex(W)`, `near(x, z, list, d)`, `siteFree(x, z, m)`, `genFlora(W)`, `buildWorld(id)`, `unloadWorld()`, `rollWeather()`.

### 36_town.js
`FRONT`, `FP(b, l, dist)`, `addBox(W, x, z, w, d, h)`, `signTex`, `addSign(g, lines, x, y, z, ry, w, h, o)`, `house(W, x, z, w, d, h, wall, roof, o)` → `{x, z, w, d, h, g, front, door: [x, z]}`, `awning`, `bSimple(...)`, `bBank`, `bMfo`, `bMoustache`, `NAMES`, `npc(W, role, type, name, x, z, r, extra)`, `lenders(W, counts, zone)`, `spot(W, kind, x, z, r, extra)`, `item(W, kind, x, z, extra)`, `prop(W, type, x, z, extra)`, `genHouses(W, n, pal)`, `HOUSE_PAL`, `populate(W)`.

### 38_islands.js
`START = {x: -108, z: -93}`, `ISLAND_CONTENT` (уникальное наполнение каждого острова), `scatterAcorns`, `scatterNear`, `ISLAND_ITEMS`.

### 39_meshes.js
`cobbleTex glowTex tent(W, x, z) campfire(W, x, z) scarecrow umbrella itemMesh(kind) hiveMesh nestMesh binMesh meshSquare meshFountain meshWindows(W) meshLamps(W) meshBridge meshPier meshBoat buildTownMeshes(W)`.

### 40_fx.js
`FX {norm, add, ...}`, `FxPool`, `fxBurst(pool, x, y, z, n, o)`, `fxDust(x, y, z, n, s)`, `fxSplash(x, z, big)`, `fxSparks(x, y, z, n, c0, c1)`, `fxPuff(x, y, z, n, c0, c1, size, life, spread)`, `fxChunks`, `fxLeaves`, `fxConfetti`, `fxRing`; эмиттеры `W.emitters` (`{kind: 'smoke'|'fire'|'spark'|'fountain', x, y, z, t}`); осадки; `updateFx(dt, cx, cy, cz)`; пост-обработка `POST`, `setGfx(high)`, `resizeAll()`, `renderFrame()`.

### 42_physics.js
`G_ACC`, `PHYS {fast, top, ret}`, `PROP_DEF`, `PROP_COL`, `makePropMesh(type)`, `spawnBody`, `spawnProp(type, x, z, extra) -> body` (extra: `{y, vx, vy, vz, w, life, onHit, onExpire}`), `wake(p)`, `breakProp(p)`, `updatePhysics(dt)`, `pushProps`, `propTop`. Тело: `{type, def, mesh, x, y, z, vx, vy, vz, w, r, hh, m, sleep, dead, sq, sup, onHit, onExpire}`. Типы: crate, barrel, hay, boulder, boat, melon, cone, can, ball, tire, log.

### 50_chars.js
- Ввод: `INPUT {keys, hits, lock, mdx, mdy, wheel, drag}`, `grabMouse()`, `freeMouse()`. `INPUT.hits` — коды нажатий за кадр (`'KeyE'`, `'MouseL'`, `'MouseR'`, `'Digit1'`…), их разбирает главный цикл.
- Гуманоиды: `HUM_STYLE` (типы: chert, babka, hipster, rybak, gopnik, biz, mayor, mfo, florist, clerk, vendor, banker, master, captain, fishman, shuler, witch, collector, bouncer, elite, police, kent), `makeHumanoid(type, o) -> h` (`h = {g, b, head, armL, armR, legL, legR, pupL, pupR, ph, spd, t, crouch, sit, stunT, slipT, blindT, talk, lookYaw, shifty, kickT, throwT, swim, hgt}`), `poseHumanoid(h, dt)`.
- Реплики: `say(who, text, dur)` (who — объект с полем `h`), `updateBubbles(dt)`.
- Игрок: `PL {x, y, z, vx, vy, vz, ry, grounded, crouch, swim, hidden, stam, h, stun, slip, blind, knockT, inCar, sp, kickCd, throwCd, surf}`, `CAM {yaw, pitch, dist, d, shake, focus}`, `boxAt`, `inHide`, `plPlace(x, z, ry)`, `plKnock(vx, vy, vz, stun)`, `plSlip(sec)`, `plBlind(sec)`, `updatePlayer(dt)`, `updateCamera(dt)`.

### 70_ui.js
`UI {block, over, dlg, call, phoneOpen, tab, tabs}`, `toast(text, kind)` (kind: good|bad|info|devil|human|gold), `notify(title, text, kind)`, `setPrompt(text)`, `dialog(o)` / `dialog(null)` (`o = {name, text, opts: [{t, fn, dis, tip}], npc, ai: {intent, player}, esc}`), `ask(title, text, opts)`, `addPhoneTab(id, name, render(body))`, `openPhone(tab)`, `closePhone()`, `phoneBadge(n)`, `showMap()`, `settingsOpen()`, `callIncoming(o)` (`o = {name, text, opts: [{t, fn}], timer, onMiss}`), `fade(on, cb)`, `gameOverScreen(title, text, stats)`, `winScreen(title, text, stats)`, `updateUI(dt)`.

### 80_main.js
`dayOf()`, `newGame()`, `saveGame()`, `loadGame()`, `wipeSave()`, `startGame(fresh)`, `travel(id, x, z)`, `findTarget()`, `interact(t)`.

## 4. Реестр, события, отладка
```js
reg(name, fn)            // модуль объявляет свою функцию в конце файла
call(name, a, b, c, d)   // мягкий вызов: вернёт undefined, если модуль не подключён
on(ev, fn) / emit(ev, a, b, c)
```
Главный цикл вызывает (в этом порядке): `updateNeeds` → игрок → камера → `updateCars` → физика → `updateAI` → `updateItems` → `updateFerries` → `updateEconomy` → `updateMissions` → `updatePopulation` → `updateLeisure` → `updateJobs` → время → `updateLamps` → `updateUI` → рендер.
При старте новой игры: `initEconomy`, `initMissions`, `initItems`, `initLeisure`, `initAI`, `initCars`. При въезде на остров: `onEnterWorld(W)`; перед выгрузкой: `onLeaveWorld()`.
Клавиши: E — `talkTo(npc)` | `useSpot(spot)` | `pickupItem(item)` | `pickFlower(f)` | `useWorld(kind, obj)` | `knock(house)`; Q — `useItem`; ЛКМ — `throwItem`; ПКМ — `kick`; F — `carKey`; 1–5 — слот `G.slot`.
События: `start(loaded)`, `day(n)`, `enter(islandId)`. Остальные события модули добавляют сами: `talk(npc)`, `meet(person)`, `pay(n, why)`, `earn(n, why)`, `loan(loan)`, `repay(loan)`, `overdue(loan)`, `jobStart(id)`, `jobEnd(id, pay)`, `kent(id, what)`, `betray(id)`, `betrayed(id)`, `wanted(level)`, `arrest`, `ticket`, `bankrupt`, `prologue(ok)`, `item(kind, n)`, `use(kind)`, `hit(npc, dmg)`, `power(zone, on)`, `lamp(lamp)`, `wash`, `drink`, `gamble(game, bet, delta)`, `leisure(id)`, `contract(c)`, `car(what)`, `ferry(route)`, `fish(fish)`, `sell(good, n, price)`, `buy(item, n)`.

`window.__dbg` (для сценариев): `{frames, G, PL, CAM, ENV, U, THREE, PHYS, POST, FX, UI, INPUT, camera, scene, renderer, call, travel, start, newGame, saveGame, loadGame, W (getter), target (getter), fn: {heightAt, groundAt, surfAt, spawnProp, fxSplash, fxSparks, fxPuff, buildMapCanvas}}`. `__dbg.start(true)` — начать новую игру.

## 5. Мир `W`
```js
W = { id, cfg (ISLANDS[id]), HALF, HC, HN, H (Float32Array HN×HN), S (флаги поверхности), G (маска травы), group,
  boxes: [{x0, x1, z0, z1, h}], circles: [{x, z, r}], hides: [{x, z, r, kind}], paths: [{x0, z0, x1, z1, w}],
  bridges: [{x, z, half, w}], piers: [{x0, z0, ux, uz, len, w, y0, y1, ferry}], trees, bushes, talls, rocks, flowers: [{x, z, y, type, s, rot, taken}],
  props: [body], npcs: [NpcDef], spots: [Spot], emitters, win: [{x, y, z, ry, sx, sy}], lamps: [Lamp], bins: [{x, z, cd}], items: [Item],
  keep: [{x, z}], zones: [Zone], hives: [{x, z, cd}], nests: [{x, z, cd}], pal, palAt, home, ferry: {x, z, bx, bz}, boat, sq, addRoad(x, z),
  houses: [House], people: [] }
NpcDef = { id, role, type, name, x, z, r, island, wallet?, ... }   // постоянные персонажи острова (размещает мир)
Spot   = { kind, x, z, r, ... }                                     // точки действия: E
Item   = { kind, x, z, y, taken, t, mesh? }                         // предмет в мире
Lamp   = { x, z, zone?, on, broken }                                // фонарь; on/broken ведёт рендер
Zone   = { id, name, power, sw: {x, z}, lamps: [Lamp] }             // двор/улица с щитком
House  = { x, z, w, d, h, front, door: [x, z], zone? }              // дом; door — точка стука
```
`W.houses` — все дома острова (для стука в дверь). `W.people` — жители (создаёт ИИ).

## 6. Роли и точки
Роли `NpcDef.role`: `mfo` (дядя Борька), `bank` (банкир), `buyer` (флорист/скупщик), `hotel`, `vendor` (лавка Димы), `disguise`, `mfc`, `captain` (паром), `fishman`, `shuler`, `banya`, `witch`, `lender` (частные кредиторы; type: babka|hipster|rybak|gopnik|biz|mayor), `mother` (мать Чёрта), `kent` (друг; `extra.kent` = id из KENTS), `boss` (работодатель; `extra.job` = taxi|fish|amb|bus|office), `lawyer` (адвокат на острове law), `clerk` (продавец; `extra.shop`), `barman`, `bouncer`. Временных NPC (жители, коллекторы, полиция) создаёт ИИ.
Виды `Spot.kind`: `board` (объявления), `ferry`, `fish`, `camp`, `home`, `boat`, `bar`, `club`, `mall`, `bath`, `slots`, `square`, `bench`, `beach`, `forest`, `lake`, `work` (место работы; `extra.job`), `switch` (щиток; `extra.zone` — Zone), `shop` (`extra.shop`), `garage`, `lawyer`, `door`, `table`, `dance`, `pool`, `darts`, `hookah`, `tv`, `darknet` (терминал).
KENTS (id — имя — тип — остров): `sanych` Санёк gopnik brod; `timur` Тимур biz brod; `zhenya` Женя hipster sad; `mikhail` Михалыч rybak ryzhy; `olga` Ольга hipster palm; `petr` Пётр gopnik tuman.

## 7. Модули и что они экспортируют

### 44_items.js — предметы (владелец: items)
```js
giveItem(kind, n); takeItem(kind, n) -> bool; hasItem(kind) -> n      // инвентарь G.inv
useItem(kind) -> bool            // применить/бросить предмет
spawnPickup(kind, x, z, extra) -> item   // предмет в мире (W.items, mesh через itemMesh)
pickupItem(it)                   // E: подобрать
updateItems(dt)                  // полёт снарядов, ловушки (банан, мыло, батут)
kick()                           // ПКМ: пнуть ближайший проп или NPC
reg: initItems, updateItems, useItem (выбранный предмет), throwItem, kick, pickupItem
```
16 предметов `ITEMS`: socks, smoke, cracker, banana, soap, spray, decoy, pie, swatter, pad, potion, energy, gum, wipes, disguise, cloak. Каждый по-разному действует на разных NPC: уважаемый (banker, biz, mayor, lawyer, police), простой житель, гопник, коллектор/вышибала, кент, мать — своя реакция. Реакции — через `npcReact(n, ev, a, b)` (ИИ). Снаряд при ударе: NPC → `npcReact(n, 'hit', speed, kind)`; фонарь → `call('hitLamp', lamp, speed)`; проп → толчок. Можно дописывать новые ключи в `ITEMS` и `HOTBAR` (общие объекты, не переобъявлять): beer, shawarma, deodorant, ticket, earrings.

### 46_car.js + 66_jobs.js — машины, паром, подработки (владелец: cars)
```js
const CARS = [];  spawnCar(kind, x, z, ry, extra) -> car     // kind: car|taxi|bus|ambulance|police
car = { kind, mesh, x, z, ry, speed, fuel, owner: 'player'|'kent:<id>'|'job'|'parked', driver, seats }
updateCars(dt); enterCar(car) -> bool; exitCar(); carKey()   // F
const FERRIES = [];  updateFerries(dt); ferryTo(id)          // паром: цена, посадка, travel(id)
startJob(id); updateJobs(dt); jobCar(id)                     // геймплей подработок: такси (заказы), автобус (остановки), скорая (вызовы), рыбалка (улов)
jobOffer(npc)                                                 // диалог с работодателем (role 'boss')
reg: initCars, updateCars, carKey, updateFerries, ferryTo, updateJobs
```
Правила подработок (считает экономика): `JOBS`, `jobStart(id)`, `jobEnd(id, pay)`, `jobDays(id)`; платят мало; больше 3 дней на одной работе — проигрыш.

### 52_ai.js — население и ИИ (владелец: people)
```js
const NPCS = [];   // активные NPC рядом с игроком
npc = { id, def?, person?, role, type, name, h, x, y, z, ry, sp, mode, t }
initAI(); onEnterWorld(W); onLeaveWorld(); updateAI(dt); updatePopulation(dt)
spawnNPC(def, x, z) -> npc; despawnNPC(n); npcs() -> NPCS
npcNear(x, z, r) -> npc[]; npcNearest(x, z, r, filter) -> npc|null; npcFace(n, x, z); npcMoveTo(n, x, z); npcSay(n, text, dur)
npcReact(n, ev, a, b)   // ev: hit (a — сила, b — чем), stun, slip, blind, stink, noise (a — громкость), crime, threat, gift, paid, talk, splash
knock(house) -> { state: 'open'|'nobody'|'sleep', person, npc }
meet(n)                 // знакомство: G.known++
talkTo(n)               // E: диалог с NPC (роутит по роли в экономику/сюжет/досуг/подработки)
Person = { id, site, name, home, job, gen (щедрость 0..1), greed, gossip, brave, cash, rel (−100..100), met, state: home|work|out|away|sleep, spot, mood }
reg: initAI, onEnterWorld, onLeaveWorld, npcs, updateAI, updatePopulation, talkTo, knock
```
300–500 жителей на каждое поселение, не толпой: кто-то у костра, кто-то на отдыхе, кто-то дома. В каждый дом можно постучаться: попросить в долг, переночевать, попить чаю. Коллекторы, вышибалы, отряд «Анти-Чёрт», полиция — погони, `G.wanted`.

### 58_llm.js — ИИ-режим (владелец: llm)
```js
const LLM = { on: false, provider: 'deepseek'|'gemini', key: '', model: '', load(), save(), set(cfg), test() -> Promise<{ok, msg}>, say(npc, playerText, intent) -> Promise<string|null> };
llmSettings()   // диалог настроек (вкладка «Настройки» телефона)
```
Ключ хранится только в `localStorage` игрока и уходит только на выбранный провайдер. У каждого персонажа своя роль (системный промпт по role/type/name/rel). `null` — режим выключен или ошибка: UI показывает заготовленный текст.

### 60_economy.js — экономика (владелец: economy)
```js
balance() -> cash + bank; canPay(n); pay(n, why) -> bool; earn(n, why);
addDevil(n, why); addHuman(n, why); devilRank() -> {title, level}; authority() -> G.known
smell() -> 0..100 (max(G.odor, G.hang)); stinksFor(role) -> bool; updateNeeds(dt); wash(kind); drink(n)
loanOffer(lenderId, who) -> {ok, amount, rate, term, why}; takeLoan(lenderId, amount, who, guarantorId) -> loan|null   // who: self|mom|guarantor
repayLoan(id, amount); totalDebt(kind); checkLoans();          // kind: 'bank' | 'people' | undefined
const JOBS = { taxi, fish, amb, bus }; jobStart(id) -> bool; jobEnd(id, pay); jobDays(id)
findTicket(x, z) -> bool; cashTicket(); canBankrupt(); doBankrupt();
gameOver(reason)   // 'job' (3 дня на одной работе) | 'prologue' (остался человеком) | 'dead'
initEconomy(); updateEconomy(dt)
reg: initEconomy, updateNeeds, updateEconomy
```
Вкладка телефона «Долги».

### 62_missions.js — кенты, сюжет, концовки (владелец: story)
```js
const KENTS = [{ id, name, nick, site, type, rot (0..1 скрытая гнилость), bio, tell: [...], teach: 'online'|'darknet'|null }];
G.kents[id] = { trust, lvl (жизненный уровень 0..100), cash, owe, youOwe, met, down, up }
kentTalk(id)               // диалог с кентом
pullDown(id, how, n)       // how: party|loan|credit|car|setup|pyramid|drink
pullUp(id, what)           // кент тянет тебя вверх: учит, зовёт на работу
startMission(id); completeMission(id); updateMissions(dt); winGame(kind); initMissions()
reg: initMissions, updateMissions
```
Вкладка телефона «Кенты».

### 66_leisure.js — досуг, магазины, азартные игры (владелец: leisure)
```js
const LEISURE = [{ id, name, icon, desc, spot (kind), ... }];
useSpot(spot)                      // E на точке: по kind
useWorld(kind, obj)                // баки, ульи, гнёзда
pickFlower(f)
openShop(id, npc); openDarknet(npc)
playSlots(bet) -> {win, delta}; playShell(bet) -> {win, delta}; playDarts(...); playBilliard(...)
genContract(); openBoard(npc)      // бесконечные подработки
initLeisure(); updateLeisure(dt)
reg: initLeisure, updateLeisure, useSpot, useWorld, pickFlower
```

### 30_terrain.js, 39_meshes.js, 40_fx.js — цвет, свет, шейдеры, текстуры (владелец: render)
```js
setZonePower(zone, on)   // выключить/включить электричество в зоне: фонари и окна гаснут
breakLamp(lamp)          // фонарь разбит
hitLamp(lamp, speed)     // удар пропом или снарядом
updateLamps(dt)
reg: setZonePower, hitLamp, breakLamp, updateLamps
```
`buildTerrain(W)` читает `W.HN, W.HALF, W.HC, W.H, W.S` и строит меш по этим данным; `W.HALF` может вырасти до ~800.

### 34_islands.js, 36_town.js, 38_islands.js — мир (владелец: world)
География, зоны, дома (`W.houses`), роли и точки (`6), фонари (`W.lamps`), дворы со щитками (`W.zones`), новый остров `law` (Адвокатура). Сохранять API базы и существующие объекты главного острова (площадь, банк, МФО, лавки, дом, лагерь у `START`, причал парома, озеро с катером).

## 8. Правила игры (общие для всех)
- Пролог: в первый день у игрока стабильная работа и 100 000 ₽ (`G.cash = 3000`, `G.bank = 97000`, `G.job = 'office'`). От них нужно избавиться (проиграть в автоматы, заложить мамины серёжки, прогулять работу). Проверка в конце дня 1: баланс (наличные + карта + ценности) ≤ 0 и работы нет, иначе `gameOver('prologue')`.
- Миссия — стать как можно большим чёртом, а не человеком: шкалы `G.devil` и `G.human`. Подработки платят мало; больше 3 дней на одной работе — `gameOver('job')` и игра с начала.
- Кенты: «гнилые», игрок должен уметь распознать, кто кинет и кого можно кинуть самому. Друзья тянут Чёрта вверх, его задача — тянуть их вниз (гулянки, клубы, ТЦ за их счёт, не платить по счёту, кинуть таксиста, бухать в баре в долг). Победа — за счёт использования друзей. Чёрт по умолчанию тупой: про даркнет и онлайн-заработок не слышал, узнаёт от друзей.
- Кредиты: только при хорошей кредитной истории, либо на мать, либо через поручителя. Шкала запаха из двух составляющих — вонь (`G.odor`) и перегар (`G.hang`); если от тебя воняет, на контакт не идут («иди мойся»).
- Лотерейные билеты: случайно почти не найти; найденный билет даёт миллион, но сразу все узнают, телефон дребезжит, нужно раздать все долги.
- Банкротство: при большом числе кредитов плыть (желательно с матерью) в адвокатуру; списывают банковские кредиты (`kind: 'bank'`), но не долги «пацанам» (`kind: 'people'`). Долг на мать и долг с поручителем не списываются.
- Псевдо-авторитет: `G.known` — число знающих тебя людей, растёт при обращении к ним.
- Досуг: много видов отдыха помимо бесконечных заданий.
- Свет и цвет: мягкий, не «кислотный» цвет; мягкое свечение фонарей и огня; отрубил электричество во дворе — темно; выбил фонарь — разбился.
- Машина, деньги, ресурсы, паром между островами.

## 9. Имена
`node tools/names.cjs` — список занятых имён верхнего уровня.

## 10. Правки пользователя (актуальные, важнее старых пунктов)
1. Мир не должен быть пустым: большие города, сёла, **случайные поселения**, леса и горы до горизонта, толпы людей (300–500 на поселение, не кучей), животные, пасхалки, видимая физика.
2. Игрок — обычный парень, «чёрт» здесь значит «друг/братан», а не рогатый дьявол. Рогов, хвоста и красной кожи нет.
3. Цвет и свет — спокойные, мягкие, не «кислотные». Фигуры — скруглённые, без топорных углов. Сглаживание обязательно.
4. **Инстансы** — отдельные локации-интерьеры (бар, клуб, казино, банк, сауна, лавка, дом), в которые заходят через дверь: `INTERIORS[id] = { name, build() -> W }` (файл `35_places.js`, агент `places`).
5. Работают одновременно 5 агентов; вторая волна — `things` (предметы, машина, паром, подработки) и `llm` (ИИ-режим), `places` (интерьеры).

### Новые модули и хуки
- `48_events.js` (агент `life`, префикс `ev_`): случайные события, пасхалки, видимая физика. `reg: initEvents, updateEvents, spotCustom, kickBase, onEnterWorld, onLeaveWorld`.
- `54_fauna.js` (агент `life`, префикс `lf_`): животные. `reg: initFauna, updateFauna, onEnterWorld, onLeaveWorld`.
- Пасхалки: мир ставит `spot(W, 'egg', x, z, r, { id, kind, hint })`; взаимодействие — `spotCustom(spot)` у `life`. `useSpot` при неизвестном kind обязан звать `call('spotCustom', spot)`.
- Физический удар по прпам/NPC/животным — `reg('kickBase', x, z, dx, dz, power)` (life); `reg('kick')` (things) вызывает её.
- `makeBatch()` в `10_core.js` — пакетная сборка статичной геометрии в один меш (для городов).
- `80_main.js` уже вызывает: `initEvents, initFauna, updateEvents, updateFauna, onBuildWorld`; `loadWorld(id)` умеет грузить интерьеры.
- `W.settlements = [{ id, name, kind: 'city'|'town'|'village'|'hamlet'|'camp', x, z, r, pop, anchors: [{ kind: 'fire'|'bench'|'beach'|'sport'|'work'|'market'|'home', x, z, r }] }]` — поселения острова (создаёт `world`). Жителей (300–500 на поселение) создаёт `people` в `W.people` и заполняет `house.residents`.
- Погоня: `G.wanted` (0..3) и `G.wantedBy` ('collector'|'bouncer'|'elite'|'police'). Экономика поднимает при просрочке; `people` спавнит преследователей, ловит (`emit('arrest')`) и снимает, когда игрок оторвался.
- Диалоги: `kentTalk(id)`, `momTalk(n)` — `story`; `talkTo(n)` зовёт их по ролям `kent` (`n.kent`) и `mother`.
- `useSpot`: паром — `call('ferryUse', spot)`, если модуля нет — выбор острова через `travel(id)`.

### Арт-дирекшн для всех
- Никаких неоновых и «кислотных» цветов. Ориентир: тёплый беж, серый камень, терракота, приглушённый синий и зелёный, тёмное дерево.
- Формы скруглённые: капсулы, сферы, цилиндры со сглаженными нормалями; у крыш и стен — мягкие кромки.
- Бюджет: не больше ~300 draw calls на статичную геометрию мира и ~120 на всех NPC.
