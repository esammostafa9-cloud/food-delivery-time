"use strict";

// A coefficient such as "weatherFog:farTRUE" counts only when every part of its name is true for
// the order. A numeric part such as "km" multiplies the coefficient by its value.
window.predict = function predict(model, order, jumps) {
  const parts = {
    "(Intercept)": 1, km: order.km, age: order.age, rating: order.rating, condition: order.condition,
    extra_orders: order.extra_orders, pickup_delay: order.pickup_delay,
    // The small margin matches R: 4.5 stored as 4.499999 still counts as 4.5.
    farTRUE: Number(order.km >= jumps.km - 1e-6),
    olderTRUE: Number(order.age >= jumps.age - 1e-6),
    low_ratingTRUE: Number(order.rating < jumps.rating - 1e-6),
    [`condition_f${order.condition}`]: 1, [`extra_f${order.extra_orders}`]: 1,
  };
  for (const name of ["traffic", "vehicle", "weather", "festival", "city", "time_of_day"]) {
    parts[name + order[name]] = 1;
  }
  let minutes = 0;
  for (const [name, value] of Object.entries(model)) {
    minutes += name.split(":").reduce((product, part) => product * (parts[part] ?? 0), value);
  }
  return minutes;
};

// How much longer the orders on the slow side of the step took, from the averages on the chart.
window.headline = function headline(demo, variable, weather) {
  const cut = demo.jumps[variable];
  const shown = demo.profiles[variable].filter((p) => p.weather === weather);
  const average = (list) => list.reduce((sum, p) => sum + p.actual * p.n, 0) / list.reduce((sum, p) => sum + p.n, 0);
  const above = shown.filter((p) => p.x >= cut - 1e-6);
  const below = shown.filter((p) => p.x < cut - 1e-6);
  const where = { All: "", Sandstorms: " in sandstorms", Fog: " in fog" }[weather] ?? ` in ${weather.toLowerCase()} weather`;
  const who = {
    age: `Couriers aged ${cut} and over`, rating: `Couriers rated below ${cut}`, km: `Orders beyond ${cut} km`,
  }[variable];
  if (!above.length || !below.length) return `${who}: too few orders to compare${where}`;
  const gap = (average(above) - average(below)) * (variable === "rating" ? -1 : 1);
  return `${who} take ${Math.abs(gap).toFixed(1)} minutes ${gap >= 0 ? "longer" : "less"}${where}`;
};

if (typeof document !== "undefined") {
  const { DEMO, predict, headline } = window;
  const $ = (id) => document.getElementById(id);
  const VARIABLES = {
    age: { axis: "Courier age", tick: 5, at: (x) => `At age ${x}`, show: (x) => String(x) },
    rating: { axis: "Courier rating", tick: 0.5, at: (x) => `At a rating of ${x.toFixed(1)}`, show: (x) => x.toFixed(1) },
    km: { axis: "Distance (km)", tick: 5, at: (x) => `At about ${Math.round(x)} km`, show: (x) => String(Math.round(x)) },
  };
  const SERIES = ["original", "corrected"];
  const WEATHERS = [...new Set(DEMO.profiles.age.map((p) => p.weather))];
  const min = (x) => x.toFixed(1);

  for (const [id, list] of [["weather", WEATHERS], ["o-weather", WEATHERS.slice(1)]]) {
    for (const w of list) $(id).append(new Option(w === "All" ? "All weather" : w, w));
  }
  $("o-weather").value = "Windy";
  $("orders").textContent = DEMO.orders.toLocaleString("en");

  const state = { variable: "age", weather: "All", at: null };
  const points = () => DEMO.profiles[state.variable].filter((p) => p.weather === state.weather);

  const element = (name, attributes, text) => {
    const node = document.createElementNS("http://www.w3.org/2000/svg", name);
    for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, value);
    if (text !== undefined) node.textContent = text;
    return node;
  };

  let toX; // set by draw(), used to find the point nearest the pointer
  function draw() {
    const variable = VARIABLES[state.variable];
    const shown = points();
    const all = DEMO.profiles[state.variable]; // one scale for every weather, so they can be compared
    const width = $("plot").clientWidth;
    const height = $("plot").clientHeight;
    const box = { left: 40, right: width - 14, top: 14, bottom: height - 46 };
    const xs = all.map((p) => p.x);
    const ys = all.flatMap((p) => [p.actual, p.original, p.corrected]);
    const [x0, x1] = [Math.min(...xs), Math.max(...xs)];
    const [y0, y1] = [Math.floor(Math.min(...ys) / 5) * 5, Math.ceil(Math.max(...ys) / 5) * 5];
    toX = (x) => box.left + 10 + ((x - x0) / (x1 - x0)) * (box.right - box.left - 20);
    const toY = (y) => box.bottom - ((y - y0) / (y1 - y0)) * (box.bottom - box.top);

    const svg = element("svg", { viewBox: `0 0 ${width} ${height}` });
    for (let y = y0; y <= y1; y += 5) {
      svg.append(element("line", { class: "grid", x1: box.left, x2: box.right, y1: toY(y), y2: toY(y) }));
      svg.append(element("text", { x: box.left - 8, y: toY(y) + 5, "text-anchor": "end" }, y));
    }
    for (let i = Math.ceil(x0 / variable.tick - 1e-6); i * variable.tick <= x1 + 1e-6; i += 1) {
      const x = i * variable.tick;
      svg.append(element("text", { x: toX(x), y: box.bottom + 20, "text-anchor": "middle" }, variable.show(x)));
    }
    svg.append(element("text", { x: box.right, y: height - 4, "text-anchor": "end" }, variable.axis));
    svg.append(element("text", { x: 0, y: height - 4 }, "Average minutes"));

    const here = shown.find((p) => p.x === state.at);
    if (here) svg.append(element("line", { class: "guide", x1: toX(here.x), x2: toX(here.x), y1: box.top, y2: box.bottom }));
    for (const name of SERIES) {
      const path = shown.map((p, i) => `${i ? "L" : "M"}${toX(p.x).toFixed(1)} ${toY(p[name]).toFixed(1)}`).join("");
      svg.append(element("path", { class: `s-${name}`, d: path }));
    }
    for (const p of shown) svg.append(element("circle", { class: "s-actual", cx: toX(p.x), cy: toY(p.actual), r: p === here ? 7 : 5 }));
    if (here) for (const name of SERIES) svg.append(element("circle", { class: `on-${name}`, cx: toX(here.x), cy: toY(here[name]), r: 5 }));
    $("plot").replaceChildren(svg);
  }

  function update() {
    const variable = VARIABLES[state.variable];
    const shown = points();
    if (!shown.some((p) => p.x === state.at)) {
      const cut = DEMO.jumps[state.variable];
      const near = shown.filter((p) => p.x < cut - 1e-6);
      state.at = (near[near.length - 1] ?? shown[0]).x;
    }
    const here = shown.find((p) => p.x === state.at);
    $("finding").textContent = headline(DEMO, state.variable, state.weather);
    $("readout").textContent = `${variable.at(here.x)}, deliveries took ${min(here.actual)} minutes on average. ` +
      `The original model says ${min(here.original)} and the corrected one ${min(here.corrected)}.`;
    $("plot").setAttribute("aria-label", `Average delivery time by ${variable.axis.toLowerCase()}. Use the arrow keys to move between points.`);
    $("numbers").tHead.rows[0].cells[0].textContent = variable.axis;
    $("numbers").tBodies[0].replaceChildren(...shown.map((p) => {
      const row = document.createElement("tr");
      for (const value of [variable.show(p.x), p.n.toLocaleString("en"), min(p.actual), min(p.original), min(p.corrected)]) {
        row.insertCell().textContent = value;
      }
      return row;
    }));
    draw();
  }

  $("variables").addEventListener("change", (event) => { state.variable = event.target.value; state.at = null; update(); });
  $("weather").addEventListener("change", (event) => { state.weather = event.target.value; update(); });
  const follow = (event) => {
    const x = event.clientX - $("plot").getBoundingClientRect().left;
    const nearest = points().reduce((a, b) => (Math.abs(toX(b.x) - x) < Math.abs(toX(a.x) - x) ? b : a));
    if (nearest.x !== state.at) { state.at = nearest.x; update(); }
  };
  $("plot").addEventListener("pointermove", follow);
  $("plot").addEventListener("pointerdown", follow);
  $("plot").addEventListener("keydown", (event) => {
    const step = { ArrowLeft: -1, ArrowRight: 1 }[event.key];
    if (!step) return;
    event.preventDefault();
    const shown = points();
    const next = shown[shown.findIndex((p) => p.x === state.at) + step];
    if (next) { state.at = next.x; update(); }
  });
  const resized = new ResizeObserver(draw);
  resized.observe($("plot"));

  function price() {
    const form = $("order").elements;
    const order = {
      age: Number(form.age.value), rating: Number(form.rating.value), km: Number(form.km.value),
      weather: form.weather.value, traffic: form.traffic.value, extra_orders: Number(form.extra_orders.value),
      condition: 1, vehicle: "motorcycle", city: "Metropolitan", time_of_day: "Dinner", festival: "No", pickup_delay: 10,
    };
    form.age.previousElementSibling.textContent = order.age;
    form.rating.previousElementSibling.textContent = order.rating.toFixed(1);
    form.km.previousElementSibling.textContent = `${order.km} km`;
    const minutes = {};
    for (const name of SERIES) {
      minutes[name] = predict(DEMO.models[name], order, DEMO.jumps);
      const card = document.querySelector(`.answer.${name}`);
      card.querySelector("b").textContent = Math.round(minutes[name]);
      card.querySelector("i").style.width = `${Math.max(2, Math.min(100, (minutes[name] / 60) * 100))}%`;
      card.querySelector("small").textContent = `Off by ${min(DEMO.mae[name])} minutes on average`;
    }
    const gap = Math.round(minutes.corrected) - Math.round(minutes.original);
    $("gap").textContent = gap === 0 ? "Here the two models agree." :
      `The corrected model expects ${Math.abs(gap)} ${Math.abs(gap) === 1 ? "minute" : "minutes"} ${gap > 0 ? "more" : "less"}.`;
  }
  $("order").addEventListener("input", price);
  $("order").addEventListener("submit", (event) => event.preventDefault());

  update();
  price();
}
