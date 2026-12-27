// SPDX-License-Identifier: MIT
//
// Checks a built site in a headless Chromium:
//
//   node tests/browser.mjs CHROMIUM BASE PAGE... [-search WORD] [-shots DIR]
//       [-pdf] [-panel URL -command NAME -word WORD]
//       [-bar URL]... [-barword WORD]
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
// With -bar, each URL is a page of a site with the search field in its
// top bar: of another style, or of another site with a brand and links
// of other lengths. At each width the script checks:
//
// - at 1280 and 1440 px, the center of the field is the center of the
//   page (of the header) within 2 px, and the field has the same box on each URL within
//   1 px;
// - at 1280 and 1440 px, the panel of the field (a site with "panel 1")
//   opens with its center on the center of the field within 2 px, for
//   the query of -barword;
// - at 768, 1024, and 1280 px, no two parts of the top bar overlap;
// - at 320 and 390 px, the page has no horizontal scroll;
// - at each width, the text box of the brand (with its descenders) is
//   inside each box of the header that clips it;
// - in the header of the site kit (.bb-top), the links of the site are
//   in the sub-bar under the top bar, in its center, in a smaller font
//   than the site flip, and Tab goes from the skip link to the brand,
//   the field, the site flip, the GitHub mark, the theme button, and
//   then the links;
// - the GitHub mark (a.repo) of a site with a repository on GitHub is a
//   link in the top bar with the name "GitHub" and a title, and no text
//   link GitHub is in the header. A header of the site kit must have it.
//
// With -typing PATH, it opens BASE + PATH and types a request with "k",
// "j", and "/" in it, one key at a time with pauses, in each text field
// of the page (.t2u-q, a box "Make a widget") and in the search field.
// After each key, the field must have the focus and the full text: no
// key of a single letter has a binding on a page.
//
// With -theme PATH -theme-other OTHER, it opens BASE + PATH with no stored theme and
// clicks the theme button (.bb-theme) of the site kit. The page must get
// data-theme="light" and the key beetlebug-theme in localStorage, and
// keep the theme after a load again. BASE + OTHER, a page of another
// site on the same origin, must show the same theme. Two more clicks go
// to Dark, then to Auto with no data-theme.
//
// With -menu PATH, it opens BASE + PATH in a window of 390 by 600 and
// opens the project menu of the site kit (details.bb-switch). A menu of
// fewer than 30 links gets copies of its links, so that it is taller
// than the window. The menu must end above the bottom of the window,
// scroll inside, and show its last link after a scroll.
//
// With -links PATH, it opens BASE + PATH at 1280 and at 360 px wide and
// reads the links of the key links. At 1280 the links of the sub-bar
// (.bb-links) show; at 360 the sub-bar is hidden, and after a click on
// the button Contents the links at the top of the menu (.side-links)
// show. At both widths the links of the footer show too. Each link has
// a box inside the window, and one link has aria-current="page".
//
// With -codelang PATH -codelang-next NEXT, PATH and NEXT are pages of a
// site with the key code_languages, each with an <h1> for each language
// (data-code-lang) and a group of tabs with a label for each language.
// The script checks:
//
// - the default: with no stored choice, <html> has the first language,
//   the <h1> of that language is the only one that shows, its tab is
//   open, and the menu of the top bar (.fm-code-lang) shows it;
// - the switch: a click on the label of the second language sets the
//   choice for the site, in localStorage (fm-code-lang), and the <h1>,
//   the tabs, and the menu follow it; lang of <html> does not change;
// - the memory: NEXT opens in the second language, and a change of the
//   menu back to the first language opens its tabs;
// - no script: with scripts off and a stored choice of the second
//   language, PATH shows the tab and the <h1> of the default, and no
//   menu.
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
const themeAt = opt("-theme");
const themeOther = opt("-theme-other");
const linksAt = opt("-links");
const codeAt = opt("-codelang");
const codeNext = opt("-codelang-next");
const menus = [];
for (let m; (m = opt("-menu")) !== null;) menus.push(m);
const shots = opt("-shots");
const needPdf = args.includes("-pdf");
if (needPdf) args.splice(args.indexOf("-pdf"), 1);
const panel = opt("-panel");
const command = opt("-command");
const many = opt("-word");
const bars = [];
for (let b; (b = opt("-bar")) !== null;) bars.push(b);
const barWord = opt("-barword") || "the";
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
  // Browser.close ends each process of Chromium. After a kill, a process
  // can still write to the profile while it goes.
  child.stdio[3].write(JSON.stringify({ id: next++, method: "Browser.close" }) + "\0");
  setTimeout(() => child.kill(), 5000).unref();
};
setTimeout(() => { console.log("FAIL timeout"); done(1); }, 30000 + 15000 * (pages.length + 1) + (panel ? 90000 : 0) + 25000 * bars.length);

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
    // on one line on a phone: the button of the style beetlebug is 30 px
    // high), the text PDF, and the page PDF exists and has the title of
    // the page.
    const pdf = await js(`(() => {
      const a = document.querySelector(".page-head .page-pdf");
      const h = document.querySelector(".page-head > h1");
      if (!a) return ${needPdf} && document.querySelector("main h1") && !location.pathname.endsWith("/search/") ? "no link" : "none";
      const r = a.getBoundingClientRect(), t = h.getBoundingClientRect();
      // At the right of the title on each width, as the style gives it (#207).
      const row = r.top < t.bottom && r.bottom > t.top && r.left >= t.right - 1 && r.height <= 32;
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

if (bars.length) {
  const box = {};
  // The parts of the top bar: each control and each box of text that is
  // shown, but not the links of the sub-bar, the menu of the switcher,
  // and the parts of the field.
  const parts = `(() => {
    const h = document.querySelector("header");
    const f = document.querySelector("#site-q");
    const form = f && f.closest("form");
    const seen = (e) => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && getComputedStyle(e).visibility !== "hidden"; };
    const out = [];
    for (const e of h.querySelectorAll("a, button, summary, .bb-sep, .mast-run, form")) {
      if (e.closest(".bb-links, .bb-menu") || (form && form.contains(e) && e !== form) || !seen(e)) continue;
      if (e.closest(".bb-logo") && e !== e.closest(".bb-logo")) continue;
      const r = e.getBoundingClientRect();
      out.push([e.tagName.toLowerCase() + (e.className && typeof e.className === "string" ? "." + e.className.split(" ")[0] : ""), r.left, r.top, r.right, r.bottom]);
    }
    return out;
  })()`;
  for (const url of bars) {
    for (const width of [1440, 1280, 1024, 768, 390, 320]) {
      const at = `bar ${url.replace(base, "")} ${width}`;
      const phone = width < 600;
      await send("Emulation.setDeviceMetricsOverride", { width, height: 900, deviceScaleFactor: 1, mobile: phone });
      await send("Emulation.setEmulatedMedia", { features: [{ name: "prefers-color-scheme", value: "light" }] });
      await open(url);
      const clip = await js(`(() => {
        const bad = [];
        for (const e of document.querySelectorAll("header .bb-logo-name, header .logo, header .mast-run")) {
          if (!e.getClientRects().length) continue;
          const r = document.createRange();
          r.selectNodeContents(e);
          const t = r.getBoundingClientRect();
          for (let a = e; a && a !== document.body; a = a.parentElement) {
            if (getComputedStyle(a).overflowY === "visible" && getComputedStyle(a).overflowX === "visible") continue;
            const c = a.getBoundingClientRect();
            if (t.top < c.top - 0.5 || t.bottom > c.bottom + 0.5) bad.push((e.className || e.tagName) + " " + [t.top, t.bottom] + " in " + [c.top, c.bottom]);
          }
        }
        return bad.join("; ");
      })()`);
      check(`${at}: no glyph of the brand is clipped`, clip === "", clip);
      if (width <= 390) {
        const sw = await js("document.documentElement.scrollWidth + ' ' + document.documentElement.clientWidth");
        const [a, b] = sw.split(" ").map(Number);
        check(`${at}: no horizontal scroll`, a <= b, sw);
        continue;
      }
      const p = await js(parts);
      const hit = [];
      for (let i = 0; i < p.length; i++) for (let j = i + 1; j < p.length; j++) {
        const [na, l1, t1, r1, b1] = p[i], [nb, l2, t2, r2, b2] = p[j];
        if (Math.min(r1, r2) - Math.max(l1, l2) > 0.5 && Math.min(b1, b2) - Math.max(t1, t2) > 0.5) hit.push(`${na} and ${nb}`);
      }
      check(`${at}: no two parts of the top bar overlap`, hit.length === 0, hit.join("; "));
      if (width < 1280) continue;
      const f = await js(`(() => { const r = document.querySelector("#site-q").getBoundingClientRect(); const h = document.querySelector("header").getBoundingClientRect(); return [r.left, r.top, r.width, r.height, h.left + h.right]; })()`);
      const mid = f[0] + f[2] / 2;
      check(`${at}: the field is in the center of the page`, Math.abs(mid - f[4] / 2) <= 2, `center ${mid}, page ${f[4] / 2}`);
      if (box[width]) {
        const d = Math.max(...f.slice(0, 4).map((v, i) => Math.abs(v - box[width][1][i])));
        check(`${at}: the field has the box of ${box[width][0].replace(base, "")}`, d <= 1, `${f.slice(0, 4)} and ${box[width][1].slice(0, 4)}`);
      } else box[width] = [url, f];
      const repo = await js(`(() => {
        const a = document.querySelector("header a.repo");
        const kit = !!document.querySelector(".bb-top");
        if (!a) return kit ? "no GitHub link" : "none";
        const bad = [];
        if ((a.getAttribute("aria-label") || a.textContent).trim() !== "GitHub") bad.push("name " + a.getAttribute("aria-label"));
        if (!a.title) bad.push("no title");
        if (!/^https:\\/\\/github\\.com\\//.test(a.href)) bad.push("href " + a.href);
        if (a.closest(".bb-links")) bad.push("in the sub-bar");
        if (kit && !a.closest(".bb-end")) bad.push("not in the right group");
        if ([...document.querySelectorAll("header a")].some((e) => e.textContent.trim() === "GitHub")) bad.push("a text link GitHub");
        const r = a.getBoundingClientRect();
        if (r.width < 24 || r.height < 24) bad.push("size " + r.width + "x" + r.height);
        return bad.join("; ");
      })()`);
      if (repo !== "none") check(`${at}: the GitHub mark is a link with a name in the top bar`, repo === "", repo);
      if (await js(`!!document.querySelector(".bb-top")`)) {
        const sub = await js(`(() => {
          const top = document.querySelector(".bb-wrap").getBoundingClientRect();
          const nav = document.querySelector(".bb-top > .bb-links");
          if (!nav) return "no .bb-links in the header";
          const n = nav.getBoundingClientRect(), a = [...nav.querySelectorAll("a")];
          const bad = [];
          if (n.top < top.bottom - 0.5) bad.push("not under the top bar");
          if (n.height < 32 || n.height > 37) bad.push("height " + n.height);
          if (!a.length || a.some((e) => { const r = e.getBoundingClientRect(); return r.top < n.top - 0.5 || r.bottom > n.bottom + 0.5; })) bad.push("a link outside the sub-bar");
          const mid = (a[0].getBoundingClientRect().left + a[a.length - 1].getBoundingClientRect().right) / 2;
          const hr = document.querySelector("header").getBoundingClientRect();
          if (Math.abs(mid - (hr.left + hr.right) / 2) > 2) bad.push("links not in the center: " + mid);
          const sib = document.querySelector(".bb-sib");
          if (sib && parseFloat(getComputedStyle(a[0]).fontSize) >= parseFloat(getComputedStyle(sib).fontSize)) bad.push("font not smaller");
          if (document.querySelector(".bb-top .bb-wrap .bb-links, .bb-wrap a:not(.bb-logo):not(.bb-sib):not(.repo):not(.bb-switch a)")) bad.push("a site link in the top bar");
          return bad.join("; ");
        })()`);
        check(`${at}: the links are in the sub-bar`, sub === "", sub);
        if (width === 1280) {
          await js("document.activeElement && document.activeElement.blur()");
          const order = [];
          for (let i = 0; i < 8; i++) {
            await key("Tab", "Tab", 9);
            order.push(await js(`(() => { const a = document.activeElement;
              if (a.matches(".skip")) return "skip"; if (a.matches(".bb-switch summary")) return "switch";
              if (a.matches(".bb-logo")) return "logo"; if (a.id === "site-q") return "search";
              if (a.matches(".bb-sib")) return "flip"; if (a.matches(".bb-theme")) return "theme"; if (a.matches(".repo")) return "github";
              if (a.closest(".bb-top > .bb-links")) return "link"; return a.tagName; })()`));
          }
          const want = ["skip", "switch", "logo", "search", "flip", "github", "theme", "link"];
          const has = (await js(`!!document.querySelector(".bb-sib")`)) ? want : want.filter((w) => w !== "flip").concat("link");
          check(`${at}: Tab goes skip, brand, field, flip, GitHub, theme, links`, order.join() === has.join(), order.join());
        }
      }
      if (await js(`!!document.querySelector("form.fm-search")`)) {
        await js(`document.querySelector("#site-q").focus()`);
        for (const c of barWord) await key(c, "Key" + c.toUpperCase(), c.toUpperCase().charCodeAt(0), c);
        const pr = await until(`(() => { const p = document.querySelector("#fm-panel"); if (!p || p.classList.contains("fm-hidden")) return null; const r = p.getBoundingClientRect(); return r.width > 0 ? [r.left, r.width] : null; })()`, 15000);
        const fm = await js(`(() => { const r = document.querySelector("#site-q").getBoundingClientRect(); return r.left + r.width / 2; })()`);
        check(`${at}: the panel opens in the center of the field`, pr && Math.abs(pr[0] + pr[1] / 2 - fm) <= 2, pr ? `panel ${pr[0] + pr[1] / 2}, field ${fm}` : "no panel");
        await key("Escape", "Escape", 27);
      }
    }
  }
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
    // A screen reader stays in the field while the user types: the first
    // result is marked, but the field names no active result, and the
    // live region says the count and the first title.
    const [act, said, desc] = await js(`(() => { const f = document.getElementById("site-q"); return [f.getAttribute("aria-activedescendant"), document.getElementById("fm-said").textContent, f.getAttribute("aria-describedby")]; })()`);
    check(`panel ${v.name}: typing makes no result active for a screen reader`, act === "", String(act));
    check(`panel ${v.name}: the live region says the count and the first result`, /^\d+ results\. The first is .+\. Press Enter to open it/.test(said), said);
    check(`panel ${v.name}: the field is described by the keys of the search`, desc === "fm-help", String(desc));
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
    // A second Escape, in the empty field, gives the focus back.
    await key("Escape", "Escape", 27);
    const back = await until(`document.activeElement && document.activeElement.id !== "site-q"`);
    check(`panel ${v.name}: a second Escape gives the focus back`, back === true, String(back));
    // A click outside the field and the panel closes the panel, and then
    // the field has no focus. A Tab out of the field closes it too.
    const isClosed = `(() => { const f = document.getElementById("site-q"); return document.getElementById("fm-panel").classList.contains("fm-hidden") && f.getAttribute("aria-expanded") === "false"; })()`;
    const clickAt = async (sel) => {
      const p = JSON.parse(await js(`(() => { const r = document.querySelector(${JSON.stringify(sel)}).getBoundingClientRect(); return JSON.stringify({ x: r.left + 4, y: r.top + r.height / 2 }); })()`));
      for (const type of ["mouseMoved", "mousePressed", "mouseReleased"]) {
        await send("Input.dispatchMouseEvent", { type, x: p.x, y: p.y, button: type === "mouseMoved" ? "none" : "left", clickCount: 1 });
      }
    };
    for (const [how, sel] of [["text", "main h1"], ["link", "a[data-fm-away]"]]) {
      await open(panel);
      await js(`document.getElementById("site-q").focus()`);
      await send("Input.insertText", { text: command });
      await until(first);
      // A link of the page, such as one of the header, that the panel does
      // not cover.
      if (how === "link") await js(`(() => { for (const l of document.querySelectorAll("a[href]")) { const r = l.getBoundingClientRect(); if (r.width < 8 || r.top < 0 || r.bottom > innerHeight || l.closest("#fm-panel, form")) continue; if (document.elementFromPoint(r.left + 4, r.top + r.height / 2) !== l) continue; l.dataset.fmAway = "1"; l.addEventListener("click", (e) => e.preventDefault(), { once: true }); return; } })()`);
      await clickAt(sel);
      const away = await until(isClosed);
      check(`panel ${v.name}: a click on the ${how} of the page closes the panel`, away === true, `${away}, the click went to ${await js(`(() => { const r = document.querySelector(${JSON.stringify(sel)}).getBoundingClientRect(); const e = document.elementFromPoint(r.left + 4, r.top + r.height / 2); return e ? e.tagName + "#" + e.id + "." + e.className : "none"; })()`)}`);
    }
    await open(panel);
    await js(`document.getElementById("site-q").focus()`);
    await send("Input.insertText", { text: command });
    await until(first);
    await js(`[...document.querySelectorAll("a[href]")].find((l) => !l.closest("#fm-panel, form")).focus()`);
    const blurred = await until(isClosed);
    check(`panel ${v.name}: the focus out of the field closes the panel`, blurred === true, String(blurred));
    await open(panel);
    await js(`document.getElementById("site-q").focus()`);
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

for (const at of menus) {
  await send("Emulation.setDeviceMetricsOverride", { width: 390, height: 600, deviceScaleFactor: 1, mobile: true });
  await open(base + at);
  await pause(1000);
  const r = await js(`(() => {
    const d = document.querySelector("details.bb-switch"), menu = d && d.querySelector(".bb-menu");
    if (!menu) return "no project menu";
    d.open = true;
    const links = [...menu.querySelectorAll("a")];
    for (let i = 0; menu.querySelectorAll("a").length < 30; i++) menu.append(links[i % links.length].cloneNode(true));
    const bad = [];
    const m = menu.getBoundingClientRect();
    if (m.bottom > innerHeight + 0.5) bad.push("the menu ends at " + Math.round(m.bottom) + " below the window " + innerHeight);
    if (menu.scrollHeight <= menu.clientHeight) bad.push("the menu does not scroll");
    const last = [...menu.querySelectorAll("a")].pop();
    last.scrollIntoView({ block: "nearest" });
    const l = last.getBoundingClientRect(), m2 = menu.getBoundingClientRect();
    if (l.bottom > m2.bottom + 0.5 || l.bottom > innerHeight + 0.5 || l.top < 0) bad.push("the last link is out of view at " + Math.round(l.top) + "-" + Math.round(l.bottom));
    return bad.join("; ");
  })()`);
  check(`menu ${at} 390x600: the project menu ends in the window and its last link scrolls into view`, r === "", r);
}

if (linksAt !== null) {
  for (const width of [1280, 360]) {
    await send("Emulation.setDeviceMetricsOverride", { width, height: 800, deviceScaleFactor: 1, mobile: width < 700 });
    await open(base + linksAt);
    if (width < 700) await js(`document.querySelector(".toc-button")?.click()`);
    await pause(100);
    const r = await js(`(() => {
      const fit = (e) => { const b = e.getBoundingClientRect(); return b.width > 0 && b.height > 0 && b.left >= 0 && b.right <= innerWidth && getComputedStyle(e).visibility !== "hidden"; };
      const bad = [];
      const bar = [...document.querySelectorAll(".bb-links a")], side = [...document.querySelectorAll(".side-links a")];
      const shown = ${width} < 700 ? side : bar, hidden = ${width} < 700 ? bar : side;
      if (!shown.length) bad.push("no links");
      for (const a of shown) if (!fit(a)) bad.push(a.textContent + " not in the window");
      for (const a of hidden) if (a.getBoundingClientRect().width > 0) bad.push(a.textContent + " shows twice");
      document.querySelector("footer").scrollIntoView();
      const foot = [...document.querySelectorAll("footer .right a")];
      if (foot.length !== bar.length + 1) bad.push("the footer has " + foot.length + " links");
      for (const a of foot) if (!fit(a)) bad.push("footer " + a.textContent + " not in the window");
      if (shown.filter((a) => a.getAttribute("aria-current") === "page").length !== 1) bad.push("no link with aria-current");
      if (document.documentElement.scrollWidth > innerWidth) bad.push("horizontal scroll " + document.documentElement.scrollWidth);
      return bad.join("; ");
    })()`);
    check(`links ${linksAt} ${width}: each link of the key links shows in the window`, r === "", r);
  }
}

if (themeAt !== null) {
  await send("Emulation.setDeviceMetricsOverride", { width: 1200, height: 900, deviceScaleFactor: 1, mobile: false });
  await open(base + themeAt);
  await js(`localStorage.removeItem("beetlebug-theme")`);
  await open(base + themeAt);
  const state = `[document.documentElement.dataset.theme || "auto", localStorage.getItem("beetlebug-theme"), document.querySelector(".bb-theme .tt-text")?.textContent]`;
  check(`theme ${themeAt}: with no stored theme the button says Auto`, (await js(state)).join() === "auto,,Auto", (await js(state)).join());
  await js(`document.querySelector(".bb-theme").click()`);
  check(`theme ${themeAt}: a click gives Light, stored in beetlebug-theme`, (await js(state)).join() === "light,light,Light", (await js(state)).join());
  await open(base + themeAt);
  check(`theme ${themeAt}: the theme stays after a load again`, (await js(state)).join() === "light,light,Light", (await js(state)).join());
  if (themeOther !== null) {
    await open(base + themeOther);
    const other = await js(`document.documentElement.dataset.theme`);
    check(`theme ${themeAt}: ${themeOther || "/"}, a site on the same origin, has the same theme`, other === "light", other);
    await open(base + themeAt);
  }
  await js(`document.querySelector(".bb-theme").click()`);
  check(`theme ${themeAt}: a second click gives Dark`, (await js(state)).join() === "dark,dark,Dark", (await js(state)).join());
  await js(`document.querySelector(".bb-theme").click()`);
  check(`theme ${themeAt}: a third click gives Auto, with no data-theme and no stored value`, (await js(state)).join() === "auto,,Auto", (await js(state)).join());
}

if (codeAt !== null) {
  await send("Emulation.setDeviceMetricsOverride", { width: 1200, height: 900, deviceScaleFactor: 1, mobile: false });
  await open(base + codeAt);
  await js(`localStorage.removeItem("fm-code-lang")`);
  await open(base + codeAt);
  await pause(200);
  // The state: the language of <html>, the stored choice, the <h1> that
  // show, the labels of the open tabs, the menu (or "hidden"), and lang.
  const state = `(() => {
    const shown = (e) => e.getClientRects().length > 0;
    const m = document.querySelector(".fm-code-lang");
    const tabs = [...document.querySelectorAll(".tabs > input:checked")].map((i) => document.querySelector('label[for="' + i.id + '"]').textContent.trim().toLowerCase());
    const open = [...document.querySelectorAll(".tabs > .tab")].filter(shown).length;
    return JSON.stringify({ lang: document.documentElement.dataset.codeLang || "", stored: localStorage.getItem("fm-code-lang") || "",
      h1: [...document.querySelectorAll("main h1")].filter(shown).map((h) => h.textContent.trim()),
      tabs: [...new Set(tabs)], open, menu: !m || !shown(m) ? "hidden" : m.querySelector("select").value,
      html: document.documentElement.lang });
  })()`;
  const st = async () => JSON.parse(await js(state));
  let s0 = await st();
  const [first, second] = await js(`Object.keys(JSON.parse(document.querySelector("script[data-langs]").dataset.langs))`);
  const h1Of = async (id) => js(`[...document.querySelectorAll('main h1[data-code-lang="${id}"]')].map((h) => h.textContent.trim())`);
  const h1First = await h1Of(first), h1Second = await h1Of(second);
  check(`codelang ${codeAt}: the default is ${first}: the <h1>, the tabs, and the menu`,
    s0.lang === first && s0.stored === "" && s0.h1.join() === h1First.join() && s0.tabs.join() === first && s0.menu === first, JSON.stringify(s0));
  await js(`(() => { const i = [...document.querySelectorAll(".tabs > input")].find((i) => document.querySelector('label[for="' + i.id + '"]').textContent.trim().toLowerCase() === ${JSON.stringify(second)}); document.querySelector('label[for="' + i.id + '"]').click(); })()`);
  await pause(100);
  let s1 = await st();
  check(`codelang ${codeAt}: a click on the tab ${second} sets the choice for the site`,
    s1.lang === second && s1.stored === second && s1.h1.join() === h1Second.join() && s1.tabs.join() === second && s1.menu === second && s1.html === s0.html, JSON.stringify(s1));
  if (codeNext !== null) {
    await open(base + codeNext);
    await pause(200);
    const h1n = await h1Of(second);
    let s2 = await st();
    check(`codelang ${codeNext}: the next page opens in ${second}`,
      s2.lang === second && s2.h1.join() === h1n.join() && s2.tabs.join() === second && s2.menu === second, JSON.stringify(s2));
    await js(`(() => { const s = document.querySelector("select.fm-code-lang-select"); s.value = ${JSON.stringify(first)}; s.dispatchEvent(new Event("change", { bubbles: true })); })()`);
    await pause(100);
    s2 = await st();
    check(`codelang ${codeNext}: the menu sets ${first} again`,
      s2.lang === first && s2.stored === first && s2.tabs.join() === first, JSON.stringify(s2));
    await js(`localStorage.setItem("fm-code-lang", ${JSON.stringify(second)})`);
  }
  await send("Emulation.setScriptExecutionDisabled", { value: true });
  await open(base + codeAt);
  await pause(200);
  const s3 = await st();
  check(`codelang ${codeAt}: with no script the page shows the default ${first} and no menu`,
    s3.h1.join() === h1First.join() && s3.tabs.join() === first && s3.open === 1 && s3.menu === "hidden", JSON.stringify(s3));
  await send("Emulation.setScriptExecutionDisabled", { value: false });
  await js(`localStorage.removeItem("fm-code-lang")`);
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
