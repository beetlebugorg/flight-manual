// SPDX-License-Identifier: BSD-2-Clause
// The beetlebug site kit script. It has two jobs.
//
// 1. The color theme: Auto, Light, or Dark. A short script in the head of
//    each page (bb-head.html) reads the choice from localStorage and sets
//    data-theme on <html> before the first paint. Auto removes the
//    attribute, so the media query of the system scheme applies. This
//    script fills the .bb-theme button, cycles the three values, and saves
//    the choice. All beetlebug sites use the same key.
// 2. The project switcher: it closes an open details.bb-switch on a click
//    outside it and on Escape.
//
// A <picture> chooses its dark source with a media query on the system
// scheme. With a forced theme, this script sets the media of each such
// source to "all" or "not all", and puts the first value back for Auto.
// The script sends the event "themechange" on document when the theme
// changes. The event bubbles to window.
const KEY = "beetlebug-theme";
const root = document.documentElement;
const NEXT = { auto: "light", light: "dark", dark: "auto" };
const NAME = { auto: "Auto", light: "Light", dark: "Dark" };
// The icon of each value: a half circle, an empty circle, a full circle.
const ICON = { auto: "\u25D0", light: "\u25CB", dark: "\u25CF" };
const current = () => root.dataset.theme || "auto";

function sources(list) {
  const theme = root.dataset.theme;
  for (const s of list) {
    if (s.dataset.media == null) s.dataset.media = s.media;
    const first = s.dataset.media;
    if (!theme) s.media = first;
    else s.media = /prefers-color-scheme:\s*dark/.test(first) === (theme === "dark") ? "all" : "not all";
  }
}
// A source keeps its first media in data-media.
const selector = 'source[media*="prefers-color-scheme"], source[data-media]';
const allSources = () => sources(document.querySelectorAll(selector));

let button = null;
function label() {
  if (!button) return;
  const t = current();
  button.innerHTML = `<span class="tt-icon" aria-hidden="true">${ICON[t]}</span><span class="tt-text">${NAME[t]}</span>`;
  button.setAttribute("aria-label", `Color theme: ${NAME[t]}. Change to ${NAME[NEXT[t]]}`);
  button.title = `Color theme: ${NAME[t]}`;
}

function set(theme) {
  if (theme === "auto") delete root.dataset.theme;
  else root.dataset.theme = theme;
  try {
    if (theme === "auto") localStorage.removeItem(KEY);
    else localStorage.setItem(KEY, theme);
  } catch { /* no storage: the choice applies to this page only */ }
  allSources();
  label();
  document.dispatchEvent(new CustomEvent("themechange", { detail: theme, bubbles: true }));
}

function start() {
  allSources();
  new MutationObserver((records) => {
    for (const r of records) for (const n of r.addedNodes) {
      if (n.nodeType !== 1) continue;
      if (n.matches(selector)) sources([n]);
      else sources(n.querySelectorAll(selector));
    }
  }).observe(document.body, { childList: true, subtree: true });
  button = document.querySelector(".bb-theme");
  if (!button) return;
  button.addEventListener("click", () => set(NEXT[current()]));
  label();
}

if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start, { once: true });
else start();

const menu = () => document.querySelector("details.bb-switch[open]");
document.addEventListener("click", (e) => {
  const d = menu();
  if (d && !d.contains(e.target)) d.removeAttribute("open");
});
document.addEventListener("keydown", (e) => {
  const d = menu();
  if (e.key !== "Escape" || !d) return;
  d.removeAttribute("open");
  d.querySelector("summary").focus();
});

// The grip of the menu: a handle on the right edge sets the width of the
// menu with a drag or the arrow keys. A double click gives the default
// back. The head of the page sets the saved width before the first paint.
const WKEY = "beetlebug-side-w";
const LO = 200;
const HI = 560;
function width(w) {
  w = Math.round(Math.min(HI, Math.max(LO, w)));
  root.style.setProperty("--side-w", `${w}px`);
  try { localStorage.setItem(WKEY, w); } catch { /* no storage */ }
}
function grip() {
  const side = document.querySelector(".docs > .sidebar");
  if (!side) return;
  const g = document.createElement("div");
  g.className = "side-grip";
  g.tabIndex = 0;
  g.setAttribute("role", "separator");
  g.setAttribute("aria-orientation", "vertical");
  g.setAttribute("aria-label", "Width of the menu");
  g.title = "Drag to change the width of the menu. Double-click for the default width.";
  side.appendChild(g);
  const pin = () => { g.style.top = `${side.scrollTop}px`; };
  pin();
  side.addEventListener("scroll", pin, { passive: true });
  new ResizeObserver(pin).observe(side);
  g.addEventListener("pointerdown", (e) => {
    if (e.button) return;
    e.preventDefault();
    try { g.setPointerCapture(e.pointerId); } catch { /* no capture */ }
    g.classList.add("drag");
    const x0 = e.clientX;
    const w0 = side.getBoundingClientRect().width;
    const move = (m) => width(w0 + m.clientX - x0);
    const up = () => {
      g.classList.remove("drag");
      removeEventListener("pointermove", move);
      removeEventListener("pointerup", up);
      removeEventListener("pointercancel", up);
    };
    addEventListener("pointermove", move);
    addEventListener("pointerup", up);
    addEventListener("pointercancel", up);
  });
  g.addEventListener("keydown", (e) => {
    const n = e.key === "ArrowLeft" ? -16 : e.key === "ArrowRight" ? 16 : 0;
    if (!n) return;
    e.preventDefault();
    width(side.getBoundingClientRect().width + n);
  });
  g.addEventListener("dblclick", () => {
    root.style.removeProperty("--side-w");
    try { localStorage.removeItem(WKEY); } catch { /* no storage */ }
  });
}
if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", grip, { once: true });
else grip();
