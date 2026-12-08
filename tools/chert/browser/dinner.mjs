import assert from "node:assert/strict";
import { mkdir } from "node:fs/promises";
import path from "node:path";
import { chromium } from "playwright-core";

const scenario = process.argv[2] || "paid";
const artifactDir = path.resolve(process.env.CHERT_QA_DIR || "work/browser");
await mkdir(artifactDir, { recursive: true });
const headed = process.argv.includes("--headed");
const url = process.env.CHERT_URL || "http://127.0.0.1:8766/chert/?qa=1";
const browser = await chromium.launch({channel:"chrome",headless:!headed});
const page = await browser.newPage({viewport:{width:1280,height:720}});
const errors = [];
const resources = [];
const state = () => page.evaluate(() => window.chertQA);
const wait = (predicate, arg, timeout = 36000) => page.waitForFunction(predicate, arg, {timeout, polling:75});
const is = (key, value) => wait(([key,value]) => window.chertQA?.[key] === value, [key,value]);
const hold = async (key, predicate, arg, extra = null) => {
  if (extra) await page.keyboard.down(extra);
  await page.keyboard.down(key);
  try { await wait(predicate, arg); }
  finally { await page.keyboard.up(key); if (extra) await page.keyboard.up(extra); }
};
const move = (key, axis, threshold, relation, extra = null) =>
  hold(key, ([axis, value, way]) => way === "lt" ? window.chertQA.hero[axis] < value : window.chertQA.hero[axis] > value, [axis, threshold, relation], extra);
const key = value => page.keyboard.press(value);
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
  await key("1");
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
    await move("w", 2, 33.7, "gt");
    await is("context", "bus_sanya");
    await key("e");
    await is("panel", "talk_sanya");
    await is("followed", true);
    await screenshot("stop");
    await key("1");
    await is("jacket", "sanya");
    await key("1");
    await is("mode", "play");
    await move("s", 2, 13.9, "lt");
  }
  await move("a", 0, 5.65, "gt");
  await is("context", "car");
  await key("e");
  await is("driving", true);
  await move("w", 2, 206.65, "gt");
  await page.waitForTimeout(700);
  await key("e");
  await is("driving", false);
  await move("d", 0, 2.65, "lt");
  await is("context", "home");
  await key("e");
  await is("panel", "rest");
  await key("1");
  await is("day", 2);
  await checkpoint("morning");
  await move("a", 0, 5.62, "gt");
  await is("context", "car");
  await key("e");
  await is("driving", true);
  await move("w", 2, 13.38, "lt");
  await page.waitForTimeout(700);
  await key("e");
  await is("driving", false);
  await move("a", 0, 0.22, "lt");
  await move("w", 2, -1.33, "lt");
  await move("a", 0, -2.75, "lt");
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
  await key("1");
  await is("panel", "talk_lida");
  await key(scenario === "paid" ? "1" : "2");
  await key("Tab");
  await is("panel", "phone");
  await key("2");
  await is("panel", "reputation");
  await screenshot("reputation");
  await key("Escape");
  await is("mode", "play");
  await move("s", 2, 0.37, "gt");
  await move("d", 0, 3.55, "gt");
  await move("w", 2, -0.15, "lt");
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
  assert.equal(restored.debt, early.debt);
  assert.deepEqual(restored.comments,{lida:true,sanya:true});
  assert.equal(restored.visits,2);
  assert.equal(restored.site === "red", scenario === "unpaid");
  await checkpoint("restored");
  assert.equal(errors.length, 0, errors.join("\n"));
  console.log("PASS",scenario,await browser.version());
} catch (error) {
  console.error("FAILED",scenario,await state(),errors,resources);
  await screenshot("failure");
  throw error;
} finally {
  await browser.close();
}
