// The page works out predictions itself. They must match the ones R wrote into the data file.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const read = (name) => readFileSync(new URL(`../docs/demo/${name}`, import.meta.url), "utf8");
const page = vm.createContext({ window: {} });
vm.runInContext(read("data.js"), page);
vm.runInContext(read("demo.js"), page);
const { DEMO, predict, headline } = page.window;

test("both models give the same minutes as R", () => {
  assert.ok(DEMO.checks.length >= 50);
  for (const order of DEMO.checks) {
    for (const model of ["original", "corrected"]) {
      const minutes = predict(DEMO.models[model], order, DEMO.jumps);
      assert.ok(Math.abs(minutes - order[model]) < 0.001, `${model}: ${minutes} is not ${order[model]}`);
    }
  }
});

test("the checks cover both sides of every step and every kind of weather", () => {
  for (const [name, cut] of Object.entries(DEMO.jumps)) {
    assert.ok(DEMO.checks.some((o) => o[name] >= cut) && DEMO.checks.some((o) => o[name] < cut), name);
  }
  assert.equal(new Set(DEMO.checks.map((o) => o.weather)).size, 6);
});

test("every headline gives the gap R found in the orders", () => {
  assert.equal(DEMO.gaps.length, 21);
  for (const { variable, weather, gap } of DEMO.gaps) {
    const shown = Number(headline(DEMO, variable, weather).match(/take ([\d.]+) minutes longer/)?.[1]);
    assert.ok(Math.abs(shown - gap) <= 0.061, `${variable}, ${weather}: ${shown} is not ${gap}`);
  }
});

test("the page loads nothing from other sites and never writes HTML from data", () => {
  const html = read("index.html");
  assert.doesNotMatch(html, /(src|href)="(https?:)?\/\/(?!github\.com|esammostafa9-cloud\.github\.io)/);
  assert.match(html, /Content-Security-Policy/);
  assert.doesNotMatch(read("demo.js"), /innerHTML|insertAdjacentHTML|document\.write|eval\(/);
});
