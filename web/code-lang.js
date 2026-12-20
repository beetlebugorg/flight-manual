// SPDX-License-Identifier: MIT
//
// The choice of a code language for a site with the key code_languages
// of the site file. The choice is the language of the code examples,
// such as Zig or C. It is not the spoken language of the page: the
// script never reads or sets the attribute lang.
//
// The build puts these parts in each page (lib/build.tcl, codelang):
//
// - data-code-lang on <html>, the default (the first language);
// - a short script in the head that sets data-code-lang of <html> from
//   localStorage (the key fm-code-lang) before the first paint;
// - a style that hides each element of the body with another
//   data-code-lang;
// - the menu of the slot {{code-lang}}, hidden;
// - this script, with the languages as JSON in data-langs.
//
// This script shows the menu, and opens in each group of tabs (.tabs,
// radio inputs with labels) the tab whose label is the name or the id of
// the chosen language. A change of the menu or a click on such a tab
// sets the choice for the whole site: the script saves it in
// localStorage, so the next page opens in the same language. It also
// sets data-code-lang of <body> to the name of the language, for the
// panel of the search field (web/panel.tcl). It sends the event
// "codelangchange" on document after a change.
//
// With no script, <html> keeps the default, and the tabs work with CSS
// only, from the tab that the page checks. The script is a function
// that runs at once, so its names stay out of the global scope.

(function () {
const KEY = "fm-code-lang";
const root = document.documentElement;
const me = document.currentScript;
let langs = {};
try { langs = JSON.parse(me.dataset.langs || "{}"); } catch (e) {}
const ids = Object.keys(langs);

// The id of the language of a label text, or "".
function idOf(text) {
  const t = text.trim().toLowerCase();
  for (const id of ids) if (t === id || t === langs[id].toLowerCase()) return id;
  return "";
}

const current = () => (ids.includes(root.dataset.codeLang) ? root.dataset.codeLang : ids[0]);

// The label of a radio input of a group of tabs.
function labelOf(input) {
  return input.id ? document.querySelector(`label[for="${CSS.escape(input.id)}"]`) : null;
}

function apply() {
  const id = current();
  if (document.body) document.body.dataset.codeLang = langs[id];
  for (const g of document.querySelectorAll(".tabs")) {
    for (const input of g.querySelectorAll(":scope > input[type=radio]")) {
      const l = labelOf(input);
      if (l && idOf(l.textContent) === id) { input.checked = true; break; }
    }
  }
  for (const s of document.querySelectorAll("select.fm-code-lang-select")) s.value = id;
}

function set(id) {
  if (!ids.includes(id) || id === current()) return;
  root.dataset.codeLang = id;
  try { localStorage.setItem(KEY, id); } catch (e) {}
  apply();
  document.dispatchEvent(new CustomEvent("codelangchange", { detail: { id, name: langs[id] } }));
}

function start() {
  if (ids.length === 0) return;
  for (const m of document.querySelectorAll(".fm-code-lang")) m.hidden = false;
  for (const s of document.querySelectorAll("select.fm-code-lang-select")) {
    s.addEventListener("change", () => set(s.value));
  }
  document.addEventListener("change", (e) => {
    const t = e.target;
    if (!(t instanceof HTMLInputElement) || t.type !== "radio" || !t.checked) return;
    if (!t.parentElement || !t.parentElement.classList.contains("tabs")) return;
    const l = labelOf(t);
    const id = l ? idOf(l.textContent) : "";
    if (id) set(id);
  });
  // A page that the browser shows again from its cache (Back) gets the
  // choice of the last page.
  addEventListener("pageshow", () => {
    try {
      const v = localStorage.getItem(KEY);
      if (ids.includes(v)) root.dataset.codeLang = v;
    } catch (e) {}
    apply();
  });
  apply();
}

if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
else start();
})();
