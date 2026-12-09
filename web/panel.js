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
// attribute data-fm-url of #fm-page. After the first query it fetches
// search.json of each other site of data-also (the key search_also) for
// fm::panel::site.
//
// <meta name="fm-ztk"> names the folder of ztk.js and ztk.wasm, the
// WebAssembly build of ztk (the key ztk of the site file). The same Tcl
// then runs in ztk.wasm in place of ztcl-host.wasm, with the grants
// "dom" and "dom-html", and fm::panel::live is 1: the panel can draw ztk
// widgets. Tcl puts the code of a live window in data-fm-live of an
// element, and the loader runs it in a new instance of the same compiled
// module on a canvas in the element, with a limit of compute units and
// of memory. The loader gives the output and the result to
// fm::panel::liveDone, and ends the instance when the element leaves the
// page. A site with no ztk keeps ztcl-host.wasm.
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
const ztkBase = metaOf("fm-ztk") ? new URL(metaOf("fm-ztk"), location.href) : null;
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
    const [mod, index, scripts] = await Promise.all([
      import(new URL(ztkBase ? "ztk.js" : "ztcl.mjs", ztkBase || wasm)),
      text("search.json"),
      Promise.all(tclFiles.map(text)),
    ]);
    // The text of `puts` of panel.tcl, such as the error of a preview
    // that `pane` catches, goes to the console, so a broken preview is
    // seen and not only empty.
    const onOutput = (t) => { if (t.trim()) console.warn("panel.tcl: " + t.trimEnd()); };
    const onEvents = (r) => {
      if (r.output) onOutput(r.output);
      if (!r.ok) console.error("panel.tcl: " + r.result);
    };
    const tcl = ztkBase
      // ztk has `after` of its own, and the search page runs "Run it
      // here" in a live window.
      ? await mod.Interp.create(new URL("ztk.wasm", ztkBase), { allow: ["dom", "dom-html"], domRoot: document.documentElement, computeLimit: 4_000_000_000, memLimit: 256 << 20, dark: pageDark(), scale: 2, onEvents, onOutput })
      // The search page runs the examples of "Run it here" in safe child
      // interpreters of this one.
      : await mod.Interp.create(new URL("ztcl-host.wasm", wasm), {
        allow: page ? ["dom", "dom-html", "event", "interp"] : ["dom", "dom-html", "event"], domRoot: document.documentElement, computeLimit: 4_000_000_000, onEvents, onOutput,
      });
    run = (s) => { const r = tcl.eval(s); if (!r.ok) console.error("panel.tcl: " + r.result); return r; };
    if (ztkBase) run("namespace eval fm::panel { variable live 1 }");
    scripts.forEach((s) => run(`namespace eval :: ${word(s)}`));
    if (ztkBase) live(mod, tcl);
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
    // The indexes of the other sites of the search (data-also, pairs of a
    // name and a URL): panel.tcl sets data-fm-also-go on the element of
    // data-also after the first query. Each fetch runs one time, and a
    // fetch that fails drops its site.
    const also = (el) => {
      if (!el.dataset.fmAlsoGo || el.dataset.fmAlsoDone) return;
      el.dataset.fmAlsoDone = "1";
      const w = (el.dataset.also || "").trim().split(/\s+/);
      for (let i = 0; i + 1 < w.length; i += 2) {
        const [name, url] = [w[i], w[i + 1]];
        fetch(new URL("search.json", new URL(url, location.href)))
          .then((r) => (r.ok ? r.text() : Promise.reject(new Error(r.status))))
          .then((t) => run(`fm::panel::site ${word(name)} ${word(url)} ${word(t)}`), () => run(`fm::panel::siteGone ${word(name)}`));
      }
    };
    new MutationObserver((rs) => rs.forEach((r) => also(r.target)))
      .observe(document.body, { subtree: true, attributes: true, attributeFilter: ["data-fm-also-go"] });
    document.querySelectorAll("[data-fm-also-go]").forEach(also);
    // The text of the pages of another site (its search.txt), for its
    // snippets: panel.tcl puts the names of the sites with a result in
    // data-fm-also-text. Each fetch runs one time, and a fetch that fails
    // leaves the results of that site with the lines of their entries.
    const textAsked = new Set();
    const alsoText = (el) => {
      const w = (el.dataset.also || "").trim().split(/\s+/);
      const urls = new Map();
      for (let i = 0; i + 1 < w.length; i += 2) urls.set(w[i], w[i + 1]);
      for (const name of (el.dataset.fmAlsoText || "").split(/\s+/)) {
        if (!urls.has(name) || textAsked.has(name)) continue;
        textAsked.add(name);
        fetch(new URL("search.txt", new URL(urls.get(name), location.href)))
          .then((r) => (r.ok ? r.text() : Promise.reject(new Error(r.status))))
          .then((t) => run(`fm::panel::siteText ${word(name)} ${word(t)}`), () => {});
      }
    };
    new MutationObserver((rs) => rs.forEach((r) => alsoText(r.target)))
      .observe(document.body, { subtree: true, attributes: true, attributeFilter: ["data-fm-also-text"] });
    document.querySelectorAll("[data-fm-also-text]").forEach(alsoText);
  })();
}

// The live windows of the panel: an element with data-fm-live gets a
// canvas and a new instance of the module of the panel, which runs the
// code of the attribute. data-fm-live-id is the number that
// fm::panel::liveDone gets with the result, and data-fm-live-size the
// size of the window in logical pixels ("W H"). A change of the code
// starts a new instance, and an instance ends when its element leaves
// the page. Each instance has the limits of LIVE_LIMITS.
const LIVE_LIMITS = { computeLimit: 50_000_000, memLimit: 64 << 20 };
// The scheme of the page: data-theme on <html> (a theme button of the
// site), else the scheme of the system.
const pageDark = () => {
  const t = document.documentElement.dataset.theme;
  return t === "dark" ? true : t === "light" ? false : matchMedia("(prefers-color-scheme: dark)").matches;
};
function live(mod, tcl) {
  const boxes = new Map();
  const end = (box) => {
    const st = boxes.get(box);
    if (!st) return;
    st.seq++;
    st.app?.destroy();
    st.canvas?.remove();
    boxes.delete(box);
  };
  const draw = async (box) => {
    const st = boxes.get(box) ?? { seq: 0 };
    boxes.set(box, st);
    const seq = ++st.seq;
    st.app?.destroy();
    st.canvas?.remove();
    st.app = st.canvas = null;
    const code = box.dataset.fmLive ?? "";
    const id = box.dataset.fmLiveId ?? "0";
    const [w, h] = (box.dataset.fmLiveSize || "240 120").split(/\s+/).map(Number);
    const canvas = document.createElement("canvas");
    canvas.className = "fm-live-canvas";
    canvas.style.width = w + "px";
    canvas.style.height = h + "px";
    box.append(canvas);
    let out = "";
    let r = { ok: false, result: "" };
    try {
      const app = await mod.start(canvas, { module: tcl.module, width: w, height: h, ...LIVE_LIMITS, log: (t) => { out += t.endsWith("\n") ? t : t + "\n"; } });
      if (seq !== st.seq) { app.destroy(); canvas.remove(); return; }
      st.app = app;
      st.canvas = canvas;
      // The log of an error repeats the result.
      out = "";
      r = app.eval(code);
      if (!r.ok) out = out.replace(/(^|\n)error: [^]*$/, "$1");
      app.frame?.(performance.now());
    } catch (e) {
      canvas.remove();
      r = { ok: false, result: String(e.message || e) };
    }
    if (seq !== st.seq) return;
    box.dataset.fmLiveState = r.ok ? "1" : "error";
    run(`fm::panel::liveDone ${word(id)} ${r.ok ? 1 : 0} ${word(r.result)} ${word(out)}`);
  };
  // Each element of the records starts one instance, also when the
  // records name it more than one time.
  new MutationObserver((records) => {
    const todo = new Set();
    const watch = (n) => {
      if (n.nodeType !== 1) return;
      if (n.matches("[data-fm-live]")) todo.add(n);
      n.querySelectorAll?.("[data-fm-live]").forEach((b) => todo.add(b));
    };
    for (const r of records) {
      if (r.type === "attributes") todo.add(r.target);
      r.addedNodes.forEach(watch);
    }
    for (const box of todo) if (box.isConnected) draw(box);
    // An element that left the page ends its instance.
    for (const box of boxes.keys()) if (!box.isConnected) end(box);
  }).observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ["data-fm-live"] });
  document.querySelectorAll("[data-fm-live]").forEach(draw);
  // The fonts of ztk come after the first results: then the panel draws
  // its widgets again with them.
  // A change of the color scheme draws them again too.
  idle(() => tcl.loadFonts?.().then(() => run("fm::panel::liveRedraw")));
  const scheme = () => { tcl.setDark?.(pageDark()); run("fm::panel::liveRedraw"); };
  matchMedia("(prefers-color-scheme: dark)").addEventListener("change", scheme);
  document.addEventListener("themechange", scheme);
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
  }
  addEventListener("keydown", onKey, true);
}
// A box of an extension on the page, such as "Make a widget"
// (web/text2ui/), needs the Tcl at once.
if (!page && document.querySelector("[data-fm-start]")) start("ext");
