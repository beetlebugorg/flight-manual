// SPDX-License-Identifier: MIT
//
// The loader of the panel of the search field. The panel and its keys
// are a Tcl script, assets/panel.tcl, that runs in the WebAssembly build
// of ztcl with the capabilities "dom" and "event" only. This file loads
// it on the first use: the first focus of the search field, the key "/",
// Ctrl+K, or Cmd+K. On the search page, it loads at once. With no
// JavaScript or no WebAssembly, the field stays a form that goes to the
// search page.

const assets = new URL(".", import.meta.url);
const root = new URL("..", assets).href;
const field = document.getElementById("site-q");
const page = document.getElementById("search-results");
// A text as one Tcl word in double quotes.
const word = (s) => '"' + s.replace(/[\\$\[\]"{}]/g, "\\$&") + '"';
const typing = (e) => e.matches?.("input, textarea, select, [contenteditable], [contenteditable] *");
let started = null;

function start(first) {
  started ??= (async () => {
    const [{ Interp }, index, script] = await Promise.all([
      import(new URL("ztcl.mjs", assets)),
      fetch(new URL("search.json", root)).then((r) => r.text()),
      fetch(new URL("panel.tcl", assets)).then((r) => r.text()),
    ]);
    const tcl = await Interp.create(new URL("ztcl-host.wasm", assets), {
      allow: ["dom", "event"], domRoot: document.documentElement, computeLimit: 200_000_000,
      onEvents: (r) => { if (!r.ok) console.error("panel.tcl: " + r.result); },
    });
    const r = tcl.eval(`${script}\nfm::panel::start ${word(index)} ${word(root)} ${word(first)} ${word(new URLSearchParams(location.search).get("q") ?? "")}`);
    if (!r.ok) console.error("panel.tcl: " + r.result);
    removeEventListener("keydown", onKey, true);
  })();
}

function onKey(e) {
  const k = e.key.toLowerCase();
  const slash = e.key === "/" && !e.ctrlKey && !e.altKey && !e.metaKey && !typing(e.target);
  const ctrlK = k === "k" && (e.ctrlKey || e.metaKey) && !e.altKey;
  if (!field || !(slash || ctrlK)) return;
  e.preventDefault();
  field.focus();
}

if (field) {
  field.addEventListener("focus", () => start("focus"), { once: true });
  addEventListener("keydown", onKey, true);
}
if (page) start("page");
