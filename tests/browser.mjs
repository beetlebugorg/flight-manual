// SPDX-License-Identifier: MIT
//
// Checks a built site in a headless Chromium:
//
//   node tests/browser.mjs CHROMIUM BASE PAGE... [-search WORD] [-shots DIR]
//       [-pdf] [-panel URL -command NAME -word WORD]
//
// BASE is the URL of the site, with a "/" at its end. Each PAGE is a path
// below BASE. The script opens each page in three views: light at
// 1200 by 900, dark at 1200 by 900, and light at 390 by 844 on a phone.
// For each view it checks:
//
// - no console error, no exception, and no failed request (a network
//   fault or a status of 400 or more);
// - no part of the page wider than the screen;
// - the first Tab gives the skip link, Enter on it moves the focus to
//   <main>, and the focus has a visible outline;
// - the colors of the text change between the light and the dark view.
//
// With -pdf, each page with a heading must have the link to its PDF, in
// the row of its title; the PDF has the title of the page.
//
// With -search, it opens BASE + "search/", types WORD with the keyboard,
// and checks that results show.
//
// With -panel, URL is a site with "panel 1" and a page with the title
// NAME of -command, a command. At a desktop and at a phone size, with a
// cold cache, the script presses "/", types NAME, and checks:
//
// - the first result of the panel is NAME, and the ARIA of a combobox;
// - with WORD, a word of two pages or more, the first result is
//   selected, and Down, Enter opens the second result;
// - Enter with no result opens the search page, and search/?q=NAME
//   shows the results in groups;
// - Ctrl+K puts the focus in the field, and Escape clears the field and
//   closes the panel;
// - "j" and "/" in the field type the character;
// - on the phone, a tap on the first result opens it.
//
// With -typing PATH, it opens BASE + PATH and types a request with "k",
// "j", and "/" in it, one key at a time with pauses, in each text field
// of the page (.t2u-q, a box "Make a widget") and in the search field.
// After each key, the field must have the focus and the full text: no
// key of a single letter has a binding on a page.
//
// It prints the time from the first key to the panel, and the bytes of
// the first search, at the desktop size with no CPU throttling and with
// a CPU 4 times slower. The script talks to Chromium with the
// DevTools protocol on fd 3 and fd 4 (--remote-debugging-pipe): each
// message is JSON and ends with a zero byte. It prints one line for each
// check and exits 1 on a fault.

import { spawn } from "node:child_process";
import { mkdtempSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const args = process.argv.slice(2);
const opt = (name) => {
  const i = args.indexOf(name);
  if (i < 0) return null;
  const v = args[i + 1];
  args.splice(i, 2);
  return v;
};
const word = opt("-search");
const typing = opt("-typing");
const shots = opt("-shots");
const needPdf = args.includes("-pdf");
if (needPdf) args.splice(args.indexOf("-pdf"), 1);
const panel = opt("-panel");
const command = opt("-command");
const many = opt("-word");
const [browser, base, ...pages] = args;
if (!browser || !base) {
  console.error("usage: node tests/browser.mjs CHROMIUM BASE PAGE... [-search WORD] [-shots DIR]");
  process.exit(2);
}
if (shots) mkdirSync(shots, { recursive: true });

const tmp = process.env.TMPDIR || join(homedir(), ".cache");
mkdirSync(tmp, { recursive: true });
const profile = mkdtempSync(join(tmp, "fm-browser-"));
const child = spawn(browser, ["--headless=new", "--no-sandbox", "--remote-debugging-pipe",
  `--user-data-dir=${profile}`, "--no-first-run", "about:blank"],
  { stdio: ["ignore", "ignore", "ignore", "pipe", "pipe"] });

let next = 1;
const waiting = new Map();
let faults = [];
// The bytes of each finished request, for -panel.
let loaded = [];
let buf = Buffer.alloc(0);
const urls = new Map();
child.stdio[4].on("data", (chunk) => {
  buf = Buffer.concat([buf, chunk]);
  let end;
  while ((end = buf.indexOf(0)) >= 0) {
    const msg = JSON.parse(buf.subarray(0, end).toString("utf8"));
    buf = buf.subarray(end + 1);
    const p = msg.params;
    if (msg.method === "Runtime.exceptionThrown") faults.push("exception: " + p.exceptionDetails.exception?.description);
    if (msg.method === "Runtime.consoleAPICalled" && p.type === "error") faults.push("console: " + p.args.map((a) => a.value ?? a.description).join(" "));
    if (msg.method === "Log.entryAdded" && p.entry.level === "error") faults.push("log: " + p.entry.text + " " + (p.entry.url || ""));
    if (msg.method === "Network.loadingFailed" && !p.canceled) faults.push("request failed: " + p.errorText);
    if (msg.method === "Network.responseReceived") urls.set(p.requestId, p.response.url);
    if (msg.method === "Network.loadingFinished") loaded.push([urls.get(p.requestId), p.encodedDataLength]);
    if (msg.method === "Network.responseReceived" && p.response.status >= 400) faults.push(`request ${p.response.status}: ${p.response.url}`);
    if (msg.id && waiting.has(msg.id)) {
      waiting.get(msg.id)(msg);
      waiting.delete(msg.id);
    }
  }
});

let session;
const send = (method, params = {}) => new Promise((res) => {
  const id = next++;
  waiting.set(id, res);
  child.stdio[3].write(JSON.stringify({ id, method, params, ...(session ? { sessionId: session } : {}) }) + "\0");
});
const js = async (expr) => {
  const r = await send("Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true });
  return r.result?.result?.value;
};
const pause = (ms) => new Promise((r) => setTimeout(r, ms));
// Stops Chromium, and removes its profile after it exits.
const done = (code) => {
  child.on("exit", () => {
    rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
    process.exit(code);
  });
  child.kill();
};
setTimeout(() => { console.log("FAIL timeout"); done(1); }, 30000 + 15000 * (pages.length + 1) + (panel ? 90000 : 0));

let failed = 0;
const check = (name, ok, detail = "") => {
  if (!ok) failed++;
  console.log(`${ok ? "ok" : "FAIL"} ${name}${ok ? "" : ": " + detail}`);
};

// A key. TEXT is the character that it types, and MODS the modifiers
// (2 is Ctrl).
const sleep = (ms) => new Promise((ok) => setTimeout(ok, ms));
const key = async (k, code, vk, text = "", mods = 0) => {
  await send("Input.dispatchKeyEvent", { type: text ? "keyDown" : "rawKeyDown", key: k, code, windowsVirtualKeyCode: vk, text, modifiers: mods });
  await send("Input.dispatchKeyEvent", { type: "keyUp", key: k, code, windowsVirtualKeyCode: vk, modifiers: mods });
};
// Waits until the expression EXPR is true, at most MS milliseconds.
const until = async (expr, ms = 10000) => {
  for (let t = 0; t < ms; t += 25) {
    const v = await js(expr);
    if (v) return v;
    await pause(25);
  }
  return null;
};

// Opens URL and waits for the load event and a quiet time.
const open = async (url) => {
  const loaded = new Promise((res) => {
    const id = setInterval(async () => {
      if ((await js("document.readyState")) === "complete") { clearInterval(id); res(); }
    }, 50);
  });
  await send("Page.navigate", { url });
  await loaded;
  await pause(300);
};

const views = [
  { name: "light", width: 1200, height: 900, mobile: false, dark: false },
  { name: "dark", width: 1200, height: 900, mobile: false, dark: true },
  { name: "phone", width: 390, height: 844, mobile: true, dark: false },
];

const { result: { targetId } } = await send("Target.createTarget", { url: "about:blank" });
session = (await send("Target.attachToTarget", { targetId, flatten: true })).result.sessionId;
await send("Runtime.enable");
await send("Log.enable");
await send("Network.enable");
await send("Page.enable");
await send("Emulation.setFocusEmulationEnabled", { enabled: true });

const colors = {};
for (const page of pages) {
  for (const v of views) {
    const at = `${page || "/"} ${v.name}`;
    await send("Emulation.setDeviceMetricsOverride", { width: v.width, height: v.height, deviceScaleFactor: 1, mobile: v.mobile });
    await send("Emulation.setEmulatedMedia", { features: [{ name: "prefers-color-scheme", value: v.dark ? "dark" : "light" }] });
    faults = [];
    await open(base + page);
    check(`${at}: no console error and no failed request`, faults.length === 0, faults.join("; "));
    const wide = await js(`(() => {
      const w = document.documentElement.clientWidth;
      if (document.documentElement.scrollWidth <= w) return "";
      const out = [];
      for (const e of document.querySelectorAll("body *")) {
        const r = e.getBoundingClientRect();
        if (r.right > w + 1 && !e.closest("pre, .table, table") && getComputedStyle(e).position !== "fixed") out.push(e.tagName.toLowerCase() + (e.className ? "." + e.className : ""));
        if (out.length > 3) break;
      }
      return document.documentElement.scrollWidth + " > " + w + " " + out.join(" ");
    })()`);
    check(`${at}: no part wider than the screen`, wide === "", wide);
    // The link to the PDF of the page: in the row of the title (under it
    // on one line on a phone), the text PDF, and the page PDF exists and
    // has the title of the page.
    const pdf = await js(`(() => {
      const a = document.querySelector(".page-head .page-pdf");
      const h = document.querySelector(".page-head > h1");
      if (!a) return ${needPdf} && document.querySelector("main h1") && !location.pathname.endsWith("/search/") ? "no link" : "none";
      const r = a.getBoundingClientRect(), t = h.getBoundingClientRect();
      const phone = innerWidth < 600;
      const row = phone ? (r.top >= t.bottom - 2 && r.top - t.bottom < 24 && r.height < 30)
                        : (r.top < t.bottom && r.bottom > t.top && r.left >= t.right - 1);
      const bad = [];
      if (!row) bad.push("not in the title row " + JSON.stringify([r.top, r.bottom, t.top, t.bottom]));
      if (a.textContent.trim() !== "PDF") bad.push("text " + a.textContent.trim());
      if (a.title !== "This page as PDF" || a.getAttribute("aria-label") !== "This page as PDF") bad.push("title or label");
      if (document.querySelectorAll(".page-head .page-pdf").length !== (location.pathname.replace(/[^/]/g, "") === "/" ? 2 : 1)) bad.push("count of links");
      return bad.join("; ") || ["ok", a.href, h.textContent.trim()];
    })()`);
    if (pdf !== "none") {
      check(`${at}: the PDF link is in the title row`, Array.isArray(pdf), String(pdf));
      if (Array.isArray(pdf)) {
        const got = await js(`fetch(${JSON.stringify(pdf[1])}).then(async (r) => { const b = new Uint8Array(await r.arrayBuffer()); return r.status + " " + new TextDecoder("latin1").decode(b.slice(0, 5)) + " " + new TextDecoder("latin1").decode(b).includes("/Title (" + ${JSON.stringify(pdf[2])} + ")"); })`);
        check(`${at}: the page PDF exists and has the title of the page`, got === "200 %PDF- true", got);
      }
    }
    colors[`${page} ${v.name}`] = await js(`getComputedStyle(document.body).color + " on " + getComputedStyle(document.body).backgroundColor`);
    // The picture is of the page as it loads, before the keys move the
    // focus and the scroll position.
    if (shots) {
      const r = await send("Page.captureScreenshot", { format: "png" });
      writeFileSync(join(shots, `${(page || "index").replace(/[/]/g, "_")}-${v.name}.png`), Buffer.from(r.result.data, "base64"));
    }
    if (v.name !== "dark") {
      await js("document.activeElement && document.activeElement.blur()");
      await key("Tab", "Tab", 9);
      const first = await js(`(() => {
        const a = document.activeElement;
        if (!a || a.tagName !== "A") return "no link: " + (a && a.tagName);
        const s = getComputedStyle(a);
        const r = a.getBoundingClientRect();
        if (s.outlineStyle === "none" && s.boxShadow === "none") return "no visible focus";
        if (r.width < 1 || r.bottom < 0) return "not on the screen";
        return a.getAttribute("href");
      })()`);
      check(`${at}: the first Tab gives the skip link with a visible focus`, typeof first === "string" && first.startsWith("#"), first);
      if (typeof first === "string" && first.startsWith("#")) {
        await key("Enter", "Enter", 13);
        await pause(100);
        const there = await js(`(() => { const t = document.getElementById(${JSON.stringify(first.slice(1))}); return !!t && (location.hash === ${JSON.stringify(first)}) && t.getBoundingClientRect().top < innerHeight; })()`);
        check(`${at}: Enter on the skip link goes to the main part`, there === true, String(there));
      }
    }
  }
  check(`${page || "/"}: the dark view has other colors`, colors[`${page} light`] !== colors[`${page} dark`], colors[`${page} light`]);
}

if (word) {
  await send("Emulation.setDeviceMetricsOverride", { width: 1200, height: 900, deviceScaleFactor: 1, mobile: false });
  faults = [];
  await open(base + "search/");
  await js(`document.getElementById("search-q").focus()`);
  await send("Input.insertText", { text: word });
  let n = 0;
  for (let i = 0; i < 40 && !n; i++) {
    await pause(50);
    n = await js(`document.querySelectorAll("#search-results li, #fm-list .fm-option").length`);
  }
  const status = await js(`document.getElementById("search-status").textContent`);
  check(`search: "${word}" typed gives results (${status})`, n > 0, status);
  check("search: no console error and no failed request", faults.length === 0, faults.join("; "));
}

if (panel) {
  const shown = `[...document.querySelectorAll("#fm-panel:not(.fm-hidden) .fm-option")].filter((o) => !o.closest(".fm-hidden"))`;
  const first = `(() => { const o = ${shown}[0]; return o ? o.querySelector(".fm-title").textContent : ""; })()`;
  // Notes the time of the first key, and of the first frame with a
  // result in the panel.
  const clock = `(() => {
    window.fmTime = {};
    addEventListener("keydown", (e) => { fmTime.key ??= performance.now(); }, { capture: true });
    const poll = () => { if (${shown}.length) fmTime.panel = performance.now(); else requestAnimationFrame(poll); };
    requestAnimationFrame(poll);
  })()`;
  // The queries of the test of the same list, from the words of the
  // command and of -word, and words of most docs sites.
  const consistent = [...new Set([command, many, command.slice(0, 3), many.slice(0, 2), "a", "se", "page", "site", "the", "link", "build", "searc", "panel", "pnael", "key", "list of", "how to", "x", "style", "plugin"])].slice(0, 20);
  const views = [
    { name: "desktop", width: 1200, height: 900, mobile: false, cpu: 1 },
    { name: "desktop cpu/4", width: 1200, height: 900, mobile: false, cpu: 4 },
    { name: "dark", width: 1200, height: 900, mobile: false, cpu: 1, dark: true },
    { name: "phone", width: 390, height: 844, mobile: true, cpu: 1 },
  ];
  for (const v of views) {
    await send("Emulation.setDeviceMetricsOverride", { width: v.width, height: v.height, deviceScaleFactor: 1, mobile: v.mobile });
    await send("Emulation.setEmulatedMedia", { features: [{ name: "prefers-color-scheme", value: v.dark ? "dark" : "light" }] });
    await send("Emulation.setTouchEmulationEnabled", { enabled: v.mobile });
    await send("Emulation.setCPUThrottlingRate", { rate: v.cpu });
    await send("Network.clearBrowserCache");
    faults = [];
    await open(panel);
    // The engine starts at idle after the load of the page.
    const ready = await until(`document.documentElement.dataset.fmReady === "1"`, 20000);
    check(`panel ${v.name}: the engine starts at idle after the load`, ready === true, String(ready));
    await js(clock);
    loaded = [];
    await key("/", "Slash", 191, "/");
    const focused = await until(`document.activeElement && document.activeElement.id === "site-q"`);
    check(`panel ${v.name}: "/" puts the focus in the field`, focused === true, String(focused));
    await send("Input.insertText", { text: command });
    const top = await until(`fmTime.panel && ${first}`, 20000);
    const t = await js("fmTime");
    const bytes = loaded.reduce((n, [, b]) => n + b, 0);
    console.log(`time panel ${v.name}: first key to panel ${t.panel && t.key ? Math.round(t.panel - t.key) : "?"} ms, ${bytes} bytes in ${loaded.length} requests: ${loaded.map(([u, b]) => (u || "").split("/").pop() + " " + b).join(", ")}`);
    check(`panel ${v.name}: the first result is the command ${command}`, top === command, String(top));
    const aria = await js(`(() => {
      const f = document.getElementById("site-q"), l = document.getElementById(f.getAttribute("aria-controls"));
      if (f.getAttribute("role") !== "combobox") return "no role combobox";
      if (f.getAttribute("aria-expanded") !== "true") return "not aria-expanded";
      if (!l || l.getAttribute("role") !== "listbox") return "no listbox";
      if (!l.querySelector('[role="group"] [role="option"]')) return "no group with an option";
      const s = document.getElementById("fm-status").textContent;
      return /result/.test(s) ? "" : "status: " + s;
    })()`);
    check(`panel ${v.name}: the ARIA of a combobox and the count of results`, aria === "", aria);
    if (shots) {
      const r = await send("Page.captureScreenshot", { format: "png" });
      writeFileSync(join(shots, `panel-${v.name.replace(/\W+/g, "-")}.png`), Buffer.from(r.result.data, "base64"));
    }
    // Each key of the command, one at a time, with the panel loaded.
    if (v.cpu !== 1 && !v.dark) {
      await js(`(() => { const f = document.getElementById("site-q"); f.value = ""; f.dispatchEvent(new Event("input")); })()`);
      const times = [];
      for (const ch of command) {
        await js(`window.fmKey = performance.now(); new Promise((ok) => { const f = document.getElementById("site-q"); const l = document.getElementById(f.getAttribute("aria-controls")); const want = f.value + ${JSON.stringify(ch)}; const poll = () => (l.dataset.q === want ? (window.fmDone = performance.now(), ok()) : requestAnimationFrame(poll)); requestAnimationFrame(poll); }); undefined`);
        await key(ch, "Key" + ch.toUpperCase(), ch.toUpperCase().charCodeAt(0), ch);
        await until(`window.fmDone > window.fmKey`);
        times.push(Math.round(await js("fmDone - fmKey")));
        await js("window.fmDone = 0");
      }
      console.log(`time panel ${v.name}: each key of "${command}": ${times.join(", ")} ms, the slowest ${Math.max(...times)} ms`);
    }
    if (v.cpu !== 1 || v.dark) { await send("Emulation.setCPUThrottlingRate", { rate: 1 }); continue; }
    if (v.mobile) {
      const wide = await js(`document.documentElement.scrollWidth > document.documentElement.clientWidth`);
      check(`panel ${v.name}: the open panel is not wider than the screen`, wide === false, String(wide));
      const [x, y, href] = await js(`(() => { const o = ${shown}[0]; const r = o.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2, o.href]; })()`);
      await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
      await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
      const went = await until(`location.href === ${JSON.stringify(href)}`);
      check(`panel ${v.name}: a tap on the first result opens it`, went === true, href);
      continue;
    }
    // The first result is selected: Down, Enter opens the second result.
    await js(`(() => { const f = document.getElementById("site-q"); f.value = ""; f.dispatchEvent(new Event("input")); })()`);
    await send("Input.insertText", { text: many });
    await until(`${shown}.length > 1`);
    const second = await js(`${shown}[1] && ${shown}[1].href`);
    await key("ArrowDown", "ArrowDown", 40);
    const sel = await until(`document.getElementById("site-q").getAttribute("aria-activedescendant") === ${shown}[1].id && ${shown}[1].getAttribute("aria-selected") === "true"`);
    check(`panel ${v.name}: Down selects the second result`, sel === true, String(sel));
    await key("Enter", "Enter", 13, "\r");
    const went = await until(`location.href === ${JSON.stringify(second)}`);
    check(`panel ${v.name}: Enter opens the second result`, went === true, `${second}, at ${await js("location.href")}`);
    // Enter with no result: the search page.
    await open(panel);
    await js(`document.getElementById("site-q").focus()`);
    await send("Input.insertText", { text: "qqzzxq" });
    await until(`document.getElementById("fm-status").textContent === "No results"`);
    await key("Enter", "Enter", 13, "\r");
    const none = await until(`location.pathname.endsWith("/search/") && new URLSearchParams(location.search).get("q") === "qqzzxq"`);
    check(`panel ${v.name}: Enter with no result opens the search page`, none === true, String(none));
    // The search page of a query: the results in groups.
    await open(panel + "search/?q=" + encodeURIComponent(command));
    const page = await until(`document.querySelector("#fm-list .fm-group-label") && document.querySelector("#fm-list .fm-option .fm-title").textContent`);
    check(`panel ${v.name}: the search page shows the results in groups`, page === command, String(page));
    // Ctrl+K, Escape, and the keys "j" and "/" in the field.
    await open(panel);
    await key("k", "KeyK", 75, "", 2);
    const k = await until(`document.activeElement && document.activeElement.id === "site-q"`);
    check(`panel ${v.name}: Ctrl+K puts the focus in the field`, k === true, String(k));
    await send("Input.insertText", { text: command });
    await until(first);
    await key("Escape", "Escape", 27);
    const closed = await until(`(() => { const f = document.getElementById("site-q"); return document.getElementById("fm-panel").classList.contains("fm-hidden") && f.getAttribute("aria-expanded") === "false" && f.value === ""; })()`);
    check(`panel ${v.name}: Escape clears the field and closes the panel`, closed === true, String(closed));
    await key("j", "KeyJ", 74, "j");
    await key("/", "Slash", 191, "/");
    const typed = await until(`document.getElementById("site-q").value === "j/"`);
    check(`panel ${v.name}: "j" and "/" in the field type the character`, typed === true, await js(`document.getElementById("site-q").value`));
    // The same query gives the same list, typed with random pauses,
    // pasted, after a Backspace, or set at once.
    await until(`document.documentElement.dataset.fmData === "1"`, 20000);
    const list = `[...document.querySelectorAll("#fm-list .fm-option:not(.fm-hidden) .fm-title")].filter((t) => !t.closest(".fm-hidden")).slice(0, 10).map((t) => t.textContent).join(" | ")`;
    const settle = async (q) => { await until(`document.getElementById(document.getElementById("site-q").getAttribute("aria-controls")).dataset.q === ${JSON.stringify(q)}`); await sleep(80); return js(list); };
    const clear = () => js(`(() => { const f = document.getElementById("site-q"); f.focus(); f.value = ""; f.dispatchEvent(new Event("input")); })()`);
    const typeKey = (ch) => ch === " " ? key(" ", "Space", 32, " ") : key(ch, "Key" + ch.toUpperCase(), ch.toUpperCase().charCodeAt(0), ch);
    let odd = [];
    for (const q of consistent) {
      await clear();
      await js(`(() => { const f = document.getElementById("site-q"); f.value = ${JSON.stringify(q)}; f.dispatchEvent(new Event("input")); })()`);
      const direct = await settle(q);
      await clear();
      for (const ch of q) { await typeKey(ch); await sleep(Math.floor(Math.random() * 120)); }
      const typed = await settle(q);
      await clear();
      await send("Input.insertText", { text: q });
      const pasted = await settle(q);
      await typeKey("x");
      await key("Backspace", "Backspace", 8);
      const back = await settle(q);
      for (const [how, got] of [["typed", typed], ["pasted", pasted], ["after Backspace", back]]) {
        if (got !== direct) odd.push(`${q} ${how}: ${got} / at once: ${direct}`);
      }
    }
    check(`panel ${v.name}: ${consistent.length} queries give the same list typed, pasted, after Backspace, and at once`, odd.length === 0, odd.join("; "));
    // A query on a page with the panel loaded.
    await js(`(() => { const f = document.getElementById("site-q"); f.value = ""; f.dispatchEvent(new Event("input")); window.fmTime = {}; })()`);
    await until(`!${shown}.length`);
    await js(clock);
    await key(command[0], "Key" + command[0].toUpperCase(), command.toUpperCase().charCodeAt(0), command[0]);
    await send("Input.insertText", { text: command.slice(1) });
    await until(`fmTime.panel && ${first} === ${JSON.stringify(command)}`);
    const w = await js("fmTime");
    console.log(`time panel ${v.name}: a key to the panel, with the panel loaded, ${w.panel && w.key ? Math.round(w.panel - w.key) : "?"} ms`);
    // A filter: "command:" becomes a pill, the list has only commands,
    // Backspace at the start of the text takes the pill away, and the
    // query of the search page keeps the filter.
    if (v.cpu === 1 && !v.dark) {
      const kinds = `[...new Set([...document.querySelectorAll("#fm-list .fm-option")].filter((o) => !o.closest(".fm-hidden") && !o.classList.contains("fm-hidden")).map((o) => o.querySelector(".fm-kind").textContent))].join(",")`;
      const pills = `[...document.querySelectorAll(".fm-pill")].map((b) => b.getAttribute("aria-label")).join(",")`;
      await clear();
      await send("Input.insertText", { text: "command:" + command });
      const pill = await until(`${pills} === "Filter: command, remove" && document.getElementById("site-q").value === ${JSON.stringify(command)} && ${kinds}`);
      check(`panel ${v.name}: "command:${command}" makes a pill and shows only commands`, pill === "Command", String(pill) + " " + await js(pills));
      await js(`document.getElementById("site-q").setSelectionRange(0, 0)`);
      await key("Backspace", "Backspace", 8);
      const gone = await until(`${pills} === "" && document.getElementById("site-q").value === ${JSON.stringify(command)}`);
      check(`panel ${v.name}: Backspace at the start of the text takes the pill away`, gone === true, await js(pills));
      await open(panel + "search/?q=command:" + encodeURIComponent(command));
      const round = await until(`${pills} === "Filter: command, remove" && document.getElementById("search-q").value === ${JSON.stringify(command)} && new URLSearchParams(location.search).get("q")`);
      check(`panel ${v.name}: the search page shows the pill of the URL and keeps it in the URL`, round === "command:" + command, String(round));
      await open(panel);
      await until(`document.documentElement.dataset.fmReady === "1"`, 20000);
    }
    check(`panel ${v.name}: no console error and no failed request`, faults.length === 0, faults.join("; "));
  }
  await send("Emulation.setTouchEmulationEnabled", { enabled: false });
}

if (typing) {
  await send("Emulation.setDeviceMetricsOverride", { width: 1200, height: 900, deviceScaleFactor: 1, mobile: false });
  await open(base + typing);
  await pause(1500);
  const text = "a black link bar with a jacket / ok";
  for (const sel of [".t2u-q", "#site-q"]) {
    if (!(await js(`!!document.querySelector(${JSON.stringify(sel)})`))) continue;
    await js(`(() => { const f = document.querySelector(${JSON.stringify(sel)}); f.focus(); f.value = ""; f.dispatchEvent(new Event("input", { bubbles: true })); })()`);
    let typed = "";
    let lost = "";
    for (const c of text) {
      const code = c === " " ? "Space" : c === "/" ? "Slash" : "Key" + c.toUpperCase();
      const vk = c === " " ? 32 : c === "/" ? 191 : c.toUpperCase().charCodeAt(0);
      await key(c, code, vk, c);
      typed += c;
      await pause(60 + (typed.length % 4) * 60);
      const got = await js(`(() => { const a = document.activeElement; return a && a.matches(${JSON.stringify(sel)}) ? a.value : "focus on " + (a ? a.tagName + "#" + a.id + "." + a.className : "none"); })()`);
      if (got !== typed) { lost = `after ${JSON.stringify(typed)}: ${got}`; break; }
    }
    if (!lost) {
      await pause(1500);
      const got = await js(`document.activeElement && document.activeElement.matches(${JSON.stringify(sel)}) ? document.activeElement.value : "focus moved"`);
      if (got !== typed) lost = `after the pane: ${got}`;
    }
    check(`typing ${typing} ${sel}: the field keeps the focus and each key`, !lost, lost);
  }
}

console.log(failed ? `browser: ${failed} faults` : "browser: all checks passed");
done(failed ? 1 : 0);
