// SPDX-License-Identifier: MIT
//
// The loader of the panel of the search field. It only starts the
// WebAssembly build of ztcl and gives it the files. The search, the
// ranking, the panel, its keys, and the previews are Tcl (web/find.tcl,
// web/panel.tcl, and the extensions of the site), in ztcl with the
// capabilities "dom", "dom-html", and "event" only. "dom-html" puts the
// parts of the pages of the site (pane/N.txt) in the pane.
//
// It starts when the page is idle after its load, or on the first use
// before that: the first focus of the search field, the key "/", Ctrl+K,
// Cmd+K, or the search button of a narrow screen, which also shows the
// field. On the search page with a query, it starts at once, and with no
// query at idle or at the first focus of its field. On a page with an
// element data-fm-start, it starts at once. The data files of the
// extensions, such as the model of the ranking by meaning, load after
// the engine, at idle: the keyword results come first, and the panel
// shows the query again with the model. The
// module comes from <meta name="fm-wasm"> when the site serves its own
// ztcl (the key wasm of the site file), else from assets/.
//
// The loader also gives the services that the sandbox of ztcl does not
// have: Ctrl+Enter or Cmd+Enter opens the selected result in a new tab,
// a button with data-fm-copy copies its value to the clipboard (also
// Ctrl+C or Cmd+C in the field with no selected text), Right with the
// caret at the end of the field calls fm::panel::intoPane, Tab calls
// fm::panel::accept (the ghost of the field or a filter row), Backspace
// with the caret at the start of the field calls fm::panel::unpill, and
// a change of the width of the screen calls
// fm::panel::narrow. It also puts the panel below the field and inside
// the window, and on the search page puts the query in the URL from the
// attribute data-fm-url of #fm-page.
//
// <meta name="fm-search-ext"> lists the extensions of the site (the hook
// searchext of a plugin) as JSON: "tcl", the Tcl files to run after
// web/find.tcl and web/panel.tcl, and "data", pairs of a file and a proc
// that gets its text before the first query. The loader fetches all the
// files at the same time. With no JavaScript or no WebAssembly, the
// field stays a form that goes to the search page.

const assets = new URL(".", import.meta.url);
const root = new URL("..", assets).href;
const metaOf = (n) => document.querySelector(`meta[name="${n}"]`)?.content;
const wasm = metaOf("fm-wasm") ? new URL(metaOf("fm-wasm"), location.href) : assets;
const ext = JSON.parse(metaOf("fm-search-ext") || "{}");
const field = document.getElementById("site-q");
// The fields of a page that filter a list of the page, such as the field
// of the index of a reference (panel.tcl, `addLocal`).
const locals = [...document.querySelectorAll("input[data-fm-filter]")];
// The search page: #fm-page, or #search-results of an older build.
const page = document.getElementById("fm-page") || document.getElementById("search-results");
const pageField = page && document.getElementById("search-q");
const pageQuery = new URLSearchParams(location.search).get("q") ?? "";
// The query is in the field of the page before the first paint of the
// results.
if (pageField && pageQuery && !pageField.value) pageField.value = pageQuery;
const word = (s) => '"' + s.replace(/[\\$\[\]"{}]/g, "\\$&") + '"';
const text = (u) => fetch(new URL(u, root)).then((r) => (r.ok ? r.text() : ""));
const typing = (e) => e.matches?.("input, textarea, select, [contenteditable], [contenteditable] *");
let started = null;
let run = null;
// The search page folds the pane below the result on a screen narrower
// than its two columns.
const narrow = matchMedia(page ? "(max-width: 1099px)" : "(max-width: 720px)");
const idle = (f) => (window.requestIdleCallback ? requestIdleCallback(f, { timeout: 2000 }) : setTimeout(f, 300));

function start(first) {
  // On the search page, each start is the start of the page.
  if (page) first = "page";
  started ??= (async () => {
    const t0 = performance.now();
    const tclFiles = ["assets/find.tcl", "assets/panel.tcl", ...(ext.tcl || [])];
    const data = ext.data || [];
    // The data files of the extensions, such as the model of the ranking
    // by meaning, load after the engine: the keyword results come first.
    const texts = Promise.all(data.map(([f]) => text(f)));
    const [{ Interp }, index, scripts] = await Promise.all([
      import(new URL("ztcl.mjs", wasm)),
      text("search.json"),
      Promise.all(tclFiles.map(text)),
    ]);
    const tcl = await Interp.create(new URL("ztcl-host.wasm", wasm), {
      // The search page runs the examples of "Run it here" in safe child
      // interpreters of this one.
      allow: page ? ["dom", "dom-html", "event", "interp"] : ["dom", "dom-html", "event"], domRoot: document.documentElement, computeLimit: 4_000_000_000,
      onEvents: (r) => { if (!r.ok) console.error("panel.tcl: " + r.result); },
    });
    run = (s) => { const r = tcl.eval(s); if (!r.ok) console.error("panel.tcl: " + r.result); return r; };
    scripts.forEach((s) => run(`namespace eval :: ${word(s)}`));
    // The search page shows all its results at once, with the data.
    const early = first === "page";
    if (early) { const t = await texts; data.forEach(([, proc], i) => run(`${proc} ${word(t[i])}`)); document.documentElement.dataset.fmData = "1"; }
    run(`fm::panel::narrow ${narrow.matches ? 1 : 0}`);
    narrow.addEventListener("change", () => run(`fm::panel::narrow ${narrow.matches ? 1 : 0}`));
    // Started at idle, the panel opens when the reader already typed.
    const now = first === "idle" && document.activeElement === field && field.value ? "focus" : first;
    run(`fm::panel::start ${word(index)} ${word(root)} ${word(now)} ${word(pageQuery)} ${Math.round(performance.now() - t0)}`);
    removeEventListener("keydown", onKey, true);
    document.documentElement.dataset.fmReady = "1";
    if (!early) texts.then((t) => idle(() => {
      data.forEach(([, proc], i) => run(`${proc} ${word(t[i])}`));
      if (data.length) run("fm::panel::again");
      document.documentElement.dataset.fmData = "1";
    }));
    // The part of a page for the pane: panel.tcl puts the file that it
    // needs in data-fm-load of the pane, and gets its text.
    // The answer card of the search page asks the same way.
    const asked = new Set();
    const load = (el) => {
      const f = el?.dataset.fmLoad;
      if (!f || asked.has(f)) return;
      asked.add(f);
      text(f).then((t) => run(`fm::panel::parts ${f.match(/\d+/)[0]} ${word(t)}`));
    };
    new MutationObserver((rs) => rs.forEach((r) => load(r.target)))
      .observe(document.body, { subtree: true, attributes: true, attributeFilter: ["data-fm-load"] });
    document.querySelectorAll("[data-fm-load]").forEach(load);
    // The query of the search page in the URL, as the reader types:
    // panel.tcl puts it in data-fm-url of #fm-page.
    const box = document.getElementById("fm-page");
    if (box) new MutationObserver(() => {
      const u = box.dataset.fmUrl;
      if (u && new URL(u, location.href).href !== location.href) history.replaceState(null, "", u);
    }).observe(box, { attributes: true, attributeFilter: ["data-fm-url"] });
    // The text of the pages, for the snippets, after the first results.
    text("search.txt").then((t) => run(`fm::panel::text ${word(t)}`));
  })();
}

// Copies the example of the pane, or the value of the button B.
function copy(b) {
  b ??= document.querySelector("#fm-panel [data-fm-copy]:not(.fm-hidden *), #fm-page [data-fm-copy]:not(.fm-hidden *)");
  if (!b) return false;
  navigator.clipboard?.writeText(b.dataset.fmCopy).then(() => {
    b.textContent = "Copied";
    setTimeout(() => { b.textContent = "Copy"; }, 1200);
  });
  return true;
}

function onFieldKey(e) {
  const f = e.currentTarget;
  const open = f.getAttribute("aria-expanded") === "true";
  if (!open || !run) return;
  const sel = document.getElementById(f.getAttribute("aria-activedescendant") || "-");
  if (e.key === "Enter" && (e.ctrlKey || e.metaKey) && sel) {
    e.preventDefault();
    window.open(sel.href, "_blank", "noopener");
  } else if (e.key === "Tab" && !e.shiftKey && !e.ctrlKey && !e.altKey && !e.metaKey) {
    // The ghost of the field, or the pill of a filter row.
    if (run("fm::panel::accept").result === "1") e.preventDefault();
  } else if (e.key === "Backspace" && f.selectionStart === 0 && f.selectionEnd === 0) {
    // Backspace at the start of the text takes the last pill away.
    if (run("fm::panel::unpill").result === "1") e.preventDefault();
  } else if (e.key === "ArrowRight" && !e.shiftKey && f.selectionStart === f.value.length && f.selectionEnd === f.value.length) {
    if (run("fm::panel::intoPane").result === "1") e.preventDefault();
  } else if (e.key.toLowerCase() === "c" && (e.ctrlKey || e.metaKey) && f.selectionStart === f.selectionEnd) {
    if (copy()) e.preventDefault();
  }
}

// Puts the panel below the field and inside the window: the CSS
// variables --fm-left and --fm-top of the form (web/panel.css).
function place() {
  const a = document.activeElement;
  const f = locals.includes(a) ? a : field ?? locals[0];
  const form = f?.form;
  if (!form) return;
  const r = f.getBoundingClientRect();
  const w = Math.min(1024, innerWidth - 16);
  const left = Math.max(8, Math.min(r.left + r.width / 2 - w / 2, innerWidth - w - 8));
  form.style.setProperty("--fm-left", `${Math.round(left)}px`);
  form.style.setProperty("--fm-top", `${Math.round(r.bottom + 6)}px`);
}

function open() {
  // The search page has its own field.
  if (pageField) { pageField.focus(); return; }
  if (!field) { locals[0]?.focus(); return; }
  field.form?.classList.add("fm-open");
  field.focus();
}

function onKey(e) {
  const k = e.key.toLowerCase();
  const slash = e.key === "/" && !e.ctrlKey && !e.altKey && !e.metaKey && !typing(e.target);
  const ctrlK = k === "k" && (e.ctrlKey || e.metaKey) && !e.altKey;
  if (!(field || pageField || locals.length) || !(slash || ctrlK)) return;
  e.preventDefault();
  open();
}

document.addEventListener("click", (e) => {
  const b = e.target.closest?.("#fm-panel [data-fm-copy], #fm-page [data-fm-copy]");
  if (b) { e.preventDefault(); copy(b); }
});

if ((field || locals.length) && !page) {
  for (const f of [field, ...locals].filter(Boolean)) {
    f.addEventListener("keydown", onFieldKey);
    for (const t of ["focus", "input"]) f.addEventListener(t, place);
    f.addEventListener("focus", () => start("focus"), { once: true });
  }
  addEventListener("resize", place);
  addEventListener("scroll", place, { passive: true });
  // The engine starts when the page is idle after its load, so that the
  // first key finds it ready.
  const later = () => idle(() => start("idle"));
  if (document.readyState === "complete") later(); else addEventListener("load", later, { once: true });
  addEventListener("keydown", onKey, true);
}
document.querySelector(".fm-find")?.addEventListener("click", open);
if (page) {
  pageField?.addEventListener("keydown", onFieldKey);
  // With a query, the results are the content of the page: the engine
  // starts at once. With no query, it starts when the page is idle, or at
  // the first focus of the field.
  if (pageQuery) start("page");
  else {
    pageField?.addEventListener("focus", () => start("page"), { once: true });
    const later = () => idle(() => start("page"));
    if (document.readyState === "complete") later(); else addEventListener("load", later, { once: true });
    if (pageField && !matchMedia("(pointer: coarse)").matches) pageField.focus();
  }
  addEventListener("keydown", onKey, true);
}
// A box of an extension on the page, such as "Make a widget"
// (web/text2ui/), needs the Tcl at once.
if (!page && document.querySelector("[data-fm-start]")) start("ext");
