// SPDX-License-Identifier: MIT
//
// The drop-down of the search field, in JavaScript, for `panel js`. It
// needs no WebAssembly, so the first result shows soon after the first
// key, also on a phone.
//
// The index. The field loads search.json (lib/search.tcl has its
// format) on its first focus, not with the page. `rank` scores each
// entry of the index (a command, an option, a subcommand, a guide page,
// or a heading) by its title:
//
// - 1000 when the title is the query (an exact name);
// - 600 when the title starts with the query;
// - 400 when each word of the query starts a word of the title;
// - 200 when the title has the query;
// - 60 when the line of the entry has each word of the query.
//
// A command and a subcommand get 50 more, and a shorter title gets a
// little more. The pages that have the words of the query in their text
// (web/search.js) fill the group Text.
//
// The groups. A result is in the group of its kind: Commands (command
// and subcommand), Guides, Options, Sections (headings), then Text. The
// group of the best result goes first, so an exact command name is the
// first result.
//
// The view. The field has role="combobox", and the drop-down is a
// listbox with a role="group" for each group. A status line says the
// count of results. The first result is selected. Down and Up move,
// Enter opens the selected result (or the search page when there is no
// result), and Escape closes the drop-down. "/", Ctrl+K, and Cmd+K put
// the focus in the field. On a narrow screen the button .fm-find opens
// the field over the full width of the top bar.

import { load as loadText, search as textSearch } from "./search.js";

const assets = new URL(".", import.meta.url);
const root = new URL("..", assets).href;
const field = document.getElementById("site-q");
const form = field?.form;
const opener = document.querySelector(".fm-find");

const GROUPS = [
  ["Commands", ["command", "subcommand"], 6],
  ["Guides", ["guide"], 4],
  ["Options", ["option"], 3],
  ["Sections", ["heading"], 4],
  ["Text", ["text"], 3],
];

let index = null;
let loading = null;
let shown = [];
let sel = -1;
let panel, status;

const norm = (s) => s.toLowerCase().replace(/\s+/g, " ").trim();
const split = (s) => s.toLowerCase().split(/[^\p{L}\p{N}_:-]+/u).filter(Boolean);

function prepare(json) {
  const kinds = json.kinds || [];
  const entries = (json.entries || []).map(([k, page, anchor, title, line]) => {
    const t = norm(title);
    return { kind: kinds[k] || "guide", page, anchor, title, line, t, tw: split(title), lw: line.toLowerCase() };
  });
  return { entries, text: loadText(json) };
}

function load() {
  loading ??= fetch(new URL("search.json", root)).then((r) => r.json()).then((j) => {
    index = prepare(j);
    if (document.activeElement === field && field.value.trim()) show();
  }).catch(() => { loading = null; });
  return loading;
}

function score(e, q, qw) {
  let s = 0;
  if (e.t === q) s = 1000;
  else if (e.t.startsWith(q)) s = 600;
  else if (qw.every((w) => e.tw.some((t) => t.startsWith(w)))) s = 400;
  else if (e.t.includes(q)) s = 200;
  else if (e.kind !== "heading" && qw.every((w) => e.lw.includes(w))) s = 60;
  if (s === 0) return 0;
  if (e.kind === "command" || e.kind === "subcommand") s += 50;
  return s - Math.min(e.t.length, 40) / 2;
}

// The results of QUERY, in groups: a list of [group name, results].
export function rank(ix, query) {
  const q = norm(query);
  const qw = split(q);
  if (!qw.length) return [];
  const byGroup = new Map(GROUPS.map(([g]) => [g, []]));
  const groupOf = new Map();
  for (const [g, ks] of GROUPS) for (const k of ks) groupOf.set(k, g);
  const seen = new Set();
  const hits = [];
  for (const e of ix.entries) {
    const s = score(e, q, qw);
    if (s > 0) hits.push([s, e]);
  }
  hits.sort((a, b) => b[0] - a[0]);
  let best = null;
  for (const [s, e] of hits) {
    const key = e.page + "#" + e.anchor + "|" + e.title;
    if (seen.has(key)) continue;
    seen.add(key);
    const g = groupOf.get(e.kind) || "Guides";
    const list = byGroup.get(g);
    const max = GROUPS.find(([n]) => n === g)[2];
    if (list.length >= max) continue;
    if (!best) best = g;
    list.push({ ...e, score: s });
  }
  const pages = new Set(hits.map(([, e]) => e.page));
  const text = byGroup.get("Text");
  for (const r of textSearch(ix.text, query, 12)) {
    if (text.length >= 3) break;
    if (pages.has(r.page)) continue;
    text.push({ kind: "text", page: r.page, anchor: r.anchor, title: r.heading ? `${r.title}: ${r.heading}` : r.title, line: r.description });
  }
  if (!best && text.length) best = "Text";
  const order = GROUPS.map(([g]) => g).filter((g) => byGroup.get(g).length);
  if (best) order.sort((a, b) => (b === best) - (a === best));
  return order.map((g) => [g, byGroup.get(g)]);
}

function href(r) {
  return root + r.page + (r.anchor ? "#" + r.anchor : "");
}

function el(tag, cls, text) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text != null) e.textContent = text;
  return e;
}

function setup() {
  panel = el("div", "fm-drop");
  panel.id = "fm-drop";
  panel.setAttribute("role", "listbox");
  panel.setAttribute("aria-label", "Search results");
  panel.hidden = true;
  status = el("p", "fm-status");
  status.setAttribute("role", "status");
  form.append(panel, status);
  field.setAttribute("role", "combobox");
  field.setAttribute("aria-controls", "fm-drop");
  field.setAttribute("aria-expanded", "false");
  field.setAttribute("aria-autocomplete", "list");
  field.autocomplete = "off";
  field.spellcheck = false;
  // A press in the panel must not blur the field before the click.
  panel.addEventListener("mousedown", (e) => e.preventDefault());
}

function open(yes) {
  panel.hidden = !yes;
  field.setAttribute("aria-expanded", yes ? "true" : "false");
  if (!yes) field.removeAttribute("aria-activedescendant");
}

function select(i) {
  const opts = panel.querySelectorAll(".fm-option");
  opts.forEach((o, n) => o.setAttribute("aria-selected", n === i ? "true" : "false"));
  sel = i;
  if (i >= 0 && opts[i]) {
    field.setAttribute("aria-activedescendant", opts[i].id);
    opts[i].scrollIntoView({ block: "nearest" });
  } else {
    field.removeAttribute("aria-activedescendant");
  }
}

function show() {
  const q = field.value;
  if (!q.trim()) { open(false); status.textContent = ""; shown = []; return; }
  if (!index) { load(); return; }
  const groups = rank(index, q);
  panel.replaceChildren();
  shown = [];
  for (const [g, list] of groups) {
    const box = el("div", "fm-group");
    box.setAttribute("role", "group");
    const label = el("p", "fm-group-label", g);
    label.id = "fm-g-" + g.toLowerCase();
    box.setAttribute("aria-labelledby", label.id);
    box.append(label);
    for (const r of list) {
      const a = el("a", "fm-option");
      a.id = "fm-o-" + shown.length;
      a.href = href(r);
      a.setAttribute("role", "option");
      a.tabIndex = -1;
      const head = el("span", "fm-head");
      head.append(el("span", "fm-title", r.title), el("span", "fm-kind", g === "Commands" ? "Command" : g === "Text" ? "Page" : g.replace(/s$/, "")));
      a.append(head);
      if (r.line) a.append(el("span", "fm-line" + (r.kind === "command" || r.kind === "subcommand" ? " fm-usage" : ""), r.line));
      box.append(a);
      shown.push(r);
    }
    panel.append(box);
  }
  if (!shown.length) {
    const none = el("p", "fm-none", "No result. Press Enter to search the text of each page.");
    panel.append(none);
  }
  const keys = el("p", "fm-keys");
  keys.innerHTML = "<kbd>↑</kbd> <kbd>↓</kbd> move · <kbd>Enter</kbd> open · <kbd>Esc</kbd> close";
  panel.append(keys);
  status.textContent = shown.length === 1 ? "1 result" : `${shown.length} results`;
  open(true);
  select(shown.length ? 0 : -1);
}

function go(url) { location.href = url; }

function onFieldKey(e) {
  if (e.key === "ArrowDown" || (e.ctrlKey && e.key === "n")) {
    e.preventDefault();
    if (panel.hidden) { show(); return; }
    if (shown.length) select((sel + 1) % shown.length);
  } else if (e.key === "ArrowUp" || (e.ctrlKey && e.key === "p")) {
    e.preventDefault();
    if (shown.length) select(sel <= 0 ? shown.length - 1 : sel - 1);
  } else if (e.key === "Enter") {
    if (!panel.hidden && sel >= 0 && shown[sel]) {
      e.preventDefault();
      go(href(shown[sel]));
    }
  } else if (e.key === "Escape") {
    e.preventDefault();
    if (!panel.hidden) open(false);
    else { field.blur(); close(); }
  }
}

function close() {
  document.documentElement.classList.remove("fm-finding");
}

function focusField() {
  document.documentElement.classList.add("fm-finding");
  field.focus();
  field.select();
}

const typing = (t) => t?.matches?.("input, textarea, select, [contenteditable], [contenteditable] *");

function onPageKey(e) {
  const k = e.key.toLowerCase();
  const slash = e.key === "/" && !e.ctrlKey && !e.altKey && !e.metaKey && !typing(e.target);
  const ctrlK = k === "k" && (e.ctrlKey || e.metaKey) && !e.altKey && !e.shiftKey;
  if (!slash && !ctrlK) return;
  e.preventDefault();
  focusField();
}

if (field && form) {
  setup();
  field.addEventListener("focus", () => { load(); if (field.value.trim() && index) show(); });
  field.addEventListener("input", show);
  field.addEventListener("keydown", onFieldKey);
  field.addEventListener("blur", () => setTimeout(() => {
    if (document.activeElement !== field) { open(false); close(); }
  }, 150));
  addEventListener("keydown", onPageKey);
  opener?.addEventListener("click", focusField);
}
