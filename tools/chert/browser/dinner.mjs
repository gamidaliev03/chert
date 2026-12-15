import assert from "node:assert/strict";
import { mkdir } from "node:fs/promises";
import path from "node:path";
import { chromium } from "playwright-core";

const scenario = process.argv[2] || "paid";
assert.ok(["paid", "unpaid"].includes(scenario), "Choose paid or unpaid");
const artifactDir = path.resolve(process.env.CHERT_QA_DIR || "work/browser");
await mkdir(artifactDir, { recursive: true });
const headed = process.argv.includes("--headed");
const url = process.env.CHERT_URL || "http://127.0.0.1:8766/chert/?qa=1";
const browser = await chromium.launch({...(process.env.CHERT_BROWSER ? {executablePath:process.env.CHERT_BROWSER} : {channel:"chrome"}),headless:!headed});
const page = await browser.newPage({viewport:{width:1280,height:720}});
const errors = [];
const resources = [];
const state = () => page.evaluate(() => window.chertQA);
const wait = (predicate, arg, timeout = 80000) => page.waitForFunction(predicate, arg, {timeout, polling:75});
const is = (key, value) => wait(([key,value]) => window.chertQA?.[key] === value, [key,value], value === "title" ? 80000 : 20000);
const hold = async (key, predicate, arg, extra = null) => {
  if (extra) await page.keyboard.down(extra);
  await page.keyboard.down(key);
  try { await wait(predicate, arg, extra === "Shift" ? 85000 : 20000); }
  finally { await page.keyboard.up(key); if (extra) await page.keyboard.up(extra); }
};
const move = (key, axis, threshold, relation, extra = null) =>
  hold(key, ([axis, value, way]) => way === "lt" ? window.chertQA.hero[axis] < value : window.chertQA.hero[axis] > value, [axis, threshold, relation], extra);
const key = value => page.keyboard.press(value);
const parkAt = async (z,d) => {
  // The real buses run through this street. Read the public dashboard and
  // ease off behind slower traffic instead of pushing the next car for 100 m.
  let held = "";
  const change = async button => {
    if (held === button) return;
    if (held) await page.keyboard.up(held);
    held = button;
    if (held) await page.keyboard.down(held);
  };
  const started = Date.now();
  let milestone = 150;
  try {
    for (;;) {
      const q = await state();
      const speed = Math.abs(q.motor_speed);
      const left = d * (z - q.car[1]);
      assert.ok(q.driving && q.mode === "play", "Player remains in the car");
      assert.ok(Date.now() - started < 85000, "Car reached the parking area");
      if (left <= speed * speed / 30.1 + .16 * speed + .32) break;
      let target = Math.min(13.5, Math.sqrt(left * 8.2));
      for (const car of q.traffic) {
        const gap = d * (car.at[1] - q.car[1]);
        if (gap <= 0 || Math.abs(car.at[0] - q.car[0]) > 2.35) continue;
        const lead = Math.max(0, d * car.dir[1] * car.speed);
        const reserve = car.kind === "bus" ? 8.5 : 7;
        target = Math.min(target, Math.sqrt(Math.max(0, lead * lead + (gap - reserve) * 6)));
      }
      if (left < milestone) {
        console.log("road", q.car, "speed", speed.toFixed(1), "damage", q.vehicle_damage);
        milestone -= 60;
      }
      await change(speed > target + 1.5 ? "Space" : speed < target - .15 ? "w" : "");
      await page.waitForTimeout(45);
    }
    await change("Space");
    await wait(() => Math.abs(window.chertQA.motor_speed) < .15, null, 5500);
  } finally {
    await change("");
  }
  await page.waitForTimeout(270);
  const q=await state();
  console.log("park",z,q.car,q.vehicle_damage,q.context);
  assert.ok(Math.abs(q.car[1]-z)<2.25,"Stopped within the parking bay");
  assert.equal(q.vehicle_damage, 0, "Reached the destination without a collision");
};
const screenshot = label => page.screenshot({path:path.join(artifactDir,"qa-"+scenario+"-"+label+".png")});
const checkpoint = async label => console.log(label, JSON.stringify(await state()));

page.on("console", m => {
  if (m.type() === "error") errors.push(m.text());
  if (m.type() !== "debug") console.log("browser", m.type(), m.text().slice(0,260));
});
page.on("pageerror", e => errors.push(String(e)));
page.on("response", r => resources.push({url:r.url(),status:r.status()}));
try {
  await page.addInitScript(() => {
    const Original = window.AudioContext;
    window.AudioContext = class extends Original {
      constructor(...args) {
        super(...args);
        (window.chertContexts ||= []).push(this);
      }
    };
  });
  const t0 = Date.now();
  await page.goto(url, {timeout:45000});
  await is("mode", "title");
  console.log("title_ms",Date.now()-t0);
  await key("2");
  await is("mode", "play");
  await is("meal", "none");
  await move("w", 2, 9.0, "lt", "Shift");
  await checkpoint("front");
  await screenshot("street");
  await move("w", 2, -1.05, "lt");
  await is("inside", true);
  await move("d", 0, 1.05, "gt");
  await is("context", "table");
  await key("e");
  await is("panel", "table");
  await key("2");
  await is("meal", "served");
  await is("audio", "lida_serve");
  await screenshot("served");
  await key("e");
  await is("panel", "table");
  await key("1");
  await is("meal", "eaten");
  await is("panel", "jacket");
  await page.waitForTimeout(325);
  await screenshot("offer");
  await key(scenario === "paid" ? "2" : "1");
  await is("mode", "play");
  if (scenario === "paid") {
    await key("e");
    await is("panel", "table");
    await key("1");
    await is("meal", "paid");
    await page.waitForTimeout(800);
    await screenshot("receipt");
  } else {
    await is("jacket", "hero");
  }
  await key("e");
  await is("panel", "table");
  await key(scenario === "paid" ? "1" : "2");
  await is("seated", false);
  await move("d", 0, 0.24, "lt");
  await move("w", 2, 12.9, "gt");
  await is("inside", false);
  await checkpoint("exit");
  const early = await state();
  assert.equal(early.cash, scenario === "paid" ? 2520 : 3000);
  assert.equal(early.card, 97000);
  assert.equal(early.debt, scenario === "paid" ? 0 : 480);
  if (scenario === "unpaid") {
    // Step around the shop awning, then approach the stop on the pavement.
    await move("a", 0, .72, "gt");
    await hold("w", () => window.chertQA.context==="bus_sanya");
    await is("context", "bus_sanya");
    await key("e");
    await is("panel", "talk_sanya");
    await is("followed", true);
    await screenshot("stop");
    await key("1");
    await is("jacket", "sanya");
    await page.waitForTimeout(225);
    await screenshot("handback");
    await key("1");
    await is("mode", "play");
    await move("s", 2, 13.9, "lt");
  }
  await hold("a", () => window.chertQA.context==="car");
  await is("context", "car");
  await key("e");
  await is("driving", true);
  await parkAt(203.65,1);
  await key("e");
  await is("driving", false);
  await hold("d", () => window.chertQA.context==="home");
  await is("context", "home");
  await screenshot("home");
  await key("e");
  await is("panel", "rest");
  await key("1");
  await is("day", 2);
  await checkpoint("morning");
  const nextDay = await state();
  assert.ok(nextDay.car[0] > 10 && nextDay.car[0] < 14.2, "Parked on the cafe-bound side of the street");
  assert.ok(Math.abs(nextDay.heading) < .05 && nextDay.hero[0] < 3, "Facing the cafe from the pavement");
  await screenshot("morning");
  await hold("d", () => window.chertQA.context==="car");
  await is("context", "car");
  await key("e");
  await is("driving", true);
  await parkAt(13,-1);
  await key("e");
  await is("driving", false);
  await checkpoint("outside");
  await screenshot("return");
  await move("a", 0, 0.22, "lt");
  await move("w", 2, -1.33, "lt");
  await hold("a", () => window.chertQA.context==="lida");
  await is("context", "lida");
  await key("e");
  await is("panel", "talk_lida");
  const lida = (await state()).line;
  assert.match(lida, scenario === "paid" ? /вчера сами рассчитались.*480/ : /счёт открыт.*480/);
  await screenshot("lida");
  await key(scenario === "paid" ? "2" : "3");
  await is("panel", "credit_lida");
  assert.equal((await state()).refusal.allowed, scenario === "paid");
  assert.equal((await state()).site === "red", scenario === "unpaid");
  assert.equal((await state()).audio, scenario === "paid" ? "lida_credit_yes" : "lida_credit_seen");
  await screenshot("decision");
  if (scenario === "paid") {
    assert.ok((await state()).choices[1].includes("Записать чай"));
    await key("2");
    await is("mode", "play");
    await key("e");
    await is("panel", "talk_lida");
    assert.match((await state()).choices[1], /Вернуть за чай.*90/);
    await key("1");
  } else {
    assert.ok(!(await state()).choices.some(row => row.includes("Записать чай")));
    await key("1");
    await is("panel", "talk_lida");
    await key("2");
  }
  await is("mode", "play");
  await key("Tab");
  await is("panel", "phone");
  await key("2");
  await is("panel", "reputation");
  await screenshot("reputation");
  await key("Escape");
  await is("mode", "play");
  await move("s", 2, 0.37, "gt");
  await move("d", 0, 3.55, "gt");
  await hold("w", () => window.chertQA.context==="sanya");
  await is("context", "sanya");
  await key("e");
  await is("panel", "talk_sanya");
  const sanya = (await state()).line;
  assert.match(sanya, scenario === "paid" ? /сам за всех отдал 480/ : /С Лидой тебе говорить.*куртку ты вернул/);
  await screenshot("sanya");
  await checkpoint("day_two");
  const sound = await page.evaluate(() => window.chertContexts?.map(context => context.state));
  assert.ok(sound?.includes("running"), JSON.stringify(sound));
  await key("1");
  await key("Escape");
  await is("panel", "pause");
  await page.waitForTimeout(950);
  await page.reload({timeout:45000});
  await is("mode", "title");
  await key("2");
  await is("panel", "episode_slot");
  await key("1");
  await is("day", 2);
  await is("mode", "play");
  await is("context", "sanya");
  await key("e");
  await is("panel", "talk_sanya");
  assert.equal((await state()).line, sanya);
  const restored = await state();
  assert.equal(restored.save_error, "");
  assert.equal(restored.cash, early.cash);
  assert.equal(restored.card, early.card);
  assert.equal(restored.debt, early.debt);
  assert.equal(restored.jacket, "sanya");
  assert.equal(restored.followed, scenario === "unpaid");
  assert.equal(restored.refusal.allowed, scenario === "paid");
  assert.deepEqual(restored.comments,{lida:true,sanya:true});
  assert.equal(restored.visits,2);
  assert.equal(restored.site === "red", scenario === "unpaid");
  await checkpoint("restored");
  // Return to Lida through the aisle. The meal and the tea are separate
  // transactions. Reopening the dialogue must never charge either twice.
  await key("1");
  await is("mode", "play");
  await move("s", 2, .32, "gt");
  await move("a", 0, -3.28, "lt");
  await hold("w", () => window.chertQA.context==="lida");
  await key("e");
  await is("panel", "talk_lida");
  const due = scenario === "paid" ? /Вернуть за чай.*90/ : /Вернуть 480/;
  const index = (await state()).choices.findIndex(row => due.test(row));
  assert.ok(index >= 0, "The original creditor offers to settle the saved balance");
  await key(String(index + 1));
  await is("cash", scenario === "paid" ? 2430 : 2520);
  await is("debt", 0);
  await is("panel", "talk_lida");
  const settled = await state();
  assert.equal(settled.card, 97000);
  assert.equal(settled.save_error, "");
  assert.ok(!settled.choices.some(row => due.test(row)));
  if (scenario === "unpaid") assert.match(settled.line, /Счёт закрыт/);
  await screenshot("settled");
  await checkpoint("settled");
  assert.equal(errors.length, 0, errors.join("\n"));
  console.log("PASS",scenario,await browser.version());
} catch (error) {
  console.error("FAILED",scenario,await state(),errors,resources);
  await screenshot("failure");
  throw error;
} finally {
  await browser.close();
}
