// SPDX-License-Identifier: MIT
//
// Checks a built site in a headless Chromium:
//
//   node tests/browser.mjs CHROMIUM BASE PAGE... [-search WORD] [-shots DIR]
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
// With -search, it opens BASE + "search/", types WORD with the keyboard,
// and checks that results show. The script talks to Chromium with the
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
const shots = opt("-shots");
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
let buf = Buffer.alloc(0);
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
setTimeout(() => { console.log("FAIL timeout"); done(1); }, 30000 + 15000 * (pages.length + 1));

let failed = 0;
const check = (name, ok, detail = "") => {
  if (!ok) failed++;
  console.log(`${ok ? "ok" : "FAIL"} ${name}${ok ? "" : ": " + detail}`);
};

const key = async (k, code, vk) => {
  await send("Input.dispatchKeyEvent", { type: "keyDown", key: k, code, windowsVirtualKeyCode: vk });
  await send("Input.dispatchKeyEvent", { type: "keyUp", key: k, code, windowsVirtualKeyCode: vk });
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
    n = await js(`document.querySelectorAll("#search-results li").length`);
  }
  const status = await js(`document.getElementById("search-status").textContent`);
  check(`search: "${word}" typed gives results (${status})`, n > 0, status);
  check("search: no console error and no failed request", faults.length === 0, faults.join("; "));
}

console.log(failed ? `browser: ${failed} faults` : "browser: all checks passed");
done(failed ? 1 : 0);
