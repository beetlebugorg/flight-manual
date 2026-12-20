// SPDX-License-Identifier: MIT
//
// The search of a site of Flight Manual, with no server. The build writes
// search.json (lib/search.tcl has its format), and the search page loads
// this module. `search` gives the pages that have each word of a query,
// best first. The last word of a query also matches each word that
// starts with it, so the results show while the reader types. The score
// of a page counts the words of the query in its title (4 each) and in
// its headings (2 each), and a page with the same score stays in the
// order of the menu. A heading with the most words of the query is the
// target of the link.

const WORD = /[\p{L}\p{N}_]{2,32}/gu;

export function words(text) {
  return (text.toLowerCase().match(WORD) || []);
}

// The page numbers of a list of steps in base 36. Format 3 adds ";" and
// the counts of the word on the pages, which this script does not use.
function decode(list) {
  let n = 0;
  return list.split(";")[0].split(",").map((s) => (n += parseInt(s, 36)));
}

export function load(json) {
  const index = typeof json === "string" ? JSON.parse(json) : json;
  index.keys = Object.keys(index.words).sort();
  index.common = new Set(index.common);
  index.headsOf = index.pages.map(() => []);
  for (const [page, id, text, lang] of index.heads) index.headsOf[page].push({ id, text, lang: lang || "", words: words(text) });
  index.titleWords = index.pages.map(([, title]) => words(title));
  return index;
}

// The pages of the words that start with PREFIX, or of the word itself.
function pagesOf(index, word, prefix) {
  const out = new Set();
  if (!prefix) {
    if (word in index.words) for (const n of decode(index.words[word])) out.add(n);
    return out;
  }
  let lo = 0, hi = index.keys.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if (index.keys[mid] < word) lo = mid + 1; else hi = mid;
  }
  for (let i = lo; i < index.keys.length && index.keys[i].startsWith(word); i++) {
    for (const n of decode(index.words[index.keys[i]])) out.add(n);
  }
  return out;
}

function has(list, word, prefix) {
  return list.some((w) => (prefix ? w.startsWith(word) : w === word));
}

// The pages with the word W in their title or in a heading.
function namedBy(index, w, prefix) {
  const set = new Set();
  index.titleWords.forEach((tw, n) => {
    if (has(tw, w, prefix) || index.headsOf[n].some((h) => has(h.words, w, prefix))) set.add(n);
  });
  return set;
}

// The results of QUERY: a list of {page, title, description, anchor,
// heading, lang}, at most LIMIT of them. LANG is the name of the code
// language of the heading, or "". A heading with the anchor "" is a
// title of the page in a code language (data-code-lang of an <h1>).
export function search(index, query, limit = 20) {
  const qs = words(query);
  if (qs.length === 0) return [];
  const open = !/\s$/.test(query);
  const all = qs.map((w, i) => ({ w, prefix: open && i === qs.length - 1 }));
  let terms = all.filter((t) => !index.common.has(t.w));
  // A query of common words only: the index has no pages for them, so
  // the pages with each word in the title or in a heading are the
  // results.
  const named = terms.length === 0;
  if (named) terms = all;
  let found = null;
  for (const t of terms) {
    const set = named ? namedBy(index, t.w, t.prefix) : pagesOf(index, t.w, t.prefix);
    found = found === null ? set : new Set([...found].filter((n) => set.has(n)));
    if (found.size === 0) return [];
  }
  const out = [];
  for (const n of found) {
    let score = 0;
    for (const t of terms) if (has(index.titleWords[n], t.w, t.prefix)) score += 4;
    let best = null, bestCount = 0;
    for (const h of index.headsOf[n]) {
      const count = terms.filter((t) => has(h.words, t.w, t.prefix)).length;
      if (count > bestCount) { best = h; bestCount = count; }
    }
    score += 2 * bestCount;
    const [page, title, description] = index.pages[n];
    out.push({ n, score, page, title, description, anchor: best ? best.id : "", heading: best ? best.text : "", lang: best ? best.lang : "" });
  }
  out.sort((a, b) => b.score - a.score || a.n - b.n);
  return out.slice(0, limit).map(({ n, score, ...r }) => r);
}

// The search page: a form with the query, and a list of the results. The
// element #search-results has the URL of the index (data-index) and the
// relative link to the top of the site (data-root).
async function start() {
  const list = document.getElementById("search-results");
  const status = document.getElementById("search-status");
  const input = document.getElementById("search-q");
  if (!list || !status || !input) return;
  const root = list.dataset.root || "";
  let index;
  try {
    const r = await fetch(list.dataset.index);
    index = load(await r.json());
  } catch (e) {
    status.textContent = "The search index did not load.";
    return;
  }
  const show = () => {
    const q = input.value;
    const results = search(index, q);
    list.replaceChildren();
    for (const r of results) {
      const li = document.createElement("li");
      const a = document.createElement("a");
      a.href = root + r.page + (r.anchor ? "#" + r.anchor : "");
      a.textContent = r.heading ? (r.anchor ? `${r.title}: ${r.heading}` : r.heading) : r.title;
      li.append(a);
      if (r.lang) {
        const m = document.createElement("span");
        m.className = "fm-code-lang-mark";
        m.textContent = r.lang;
        li.append(" ", m);
      }
      if (r.description) {
        const p = document.createElement("p");
        p.textContent = r.description;
        li.append(p);
      }
      list.append(li);
    }
    status.textContent = words(q).length === 0 ? "" :
      results.length === 0 ? "No page has these words." :
      results.length === 1 ? "1 page" : `${results.length} pages`;
  };
  const q = new URLSearchParams(location.search).get("q");
  if (q) input.value = q;
  input.addEventListener("input", show);
  input.form.addEventListener("submit", (e) => { e.preventDefault(); show(); history.replaceState(null, "", "?q=" + encodeURIComponent(input.value)); });
  show();
}

if (typeof document !== "undefined") start();
