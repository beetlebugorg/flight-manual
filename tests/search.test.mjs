// SPDX-License-Identifier: MIT
//
// The results of fixed queries on the index of examples/basic. Build the
// site first:
//
//   build/flight-manual build -site examples/basic/site.fm _site
//   node tests/search.test.mjs _site/search.json
import { readFileSync } from "node:fs";
import { load, search, words } from "../web/search.js";

const index = load(readFileSync(process.argv[2] || "tests/expected/basic/search.json", "utf8"));
const cases = [
  // A word of a title: that page first.
  ["install", ["install/", "/#"]],
  // The words of a heading: the link goes to the heading.
  ["site file", ["guide/first-site/#the-site-file", "/#"]],
  // The last word is a prefix, so a query gives results as it is typed.
  ["platf", ["install/"]],
  // A word that ends with a space is a whole word.
  ["platf ", []],
  // Each word must be on the page.
  ["proc linux", []],
  ["proc", ["guide/first-site/"]],
  // Case and punctuation do not count.
  ["FLIGHT-manual", ["", "install/", "guide/first-site/"]],
  ["", []],
];
let fail = 0;
for (const [q, want] of cases) {
  const got = search(index, q).map((r) => r.page + (r.anchor ? "#" + r.anchor : ""));
  // A wanted entry "/#" matches each other result after the first ones.
  const ok = want.includes("/#") ? want.slice(0, -1).every((w, i) => got[i] === w)
    : JSON.stringify(got) === JSON.stringify(want);
  if (!ok) { fail++; console.log(`FAIL ${JSON.stringify(q)}: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`); }
}
// A common word has no pages in the index. A query of common words only
// gives the pages with the word in the title or a heading.
{
  const raw = JSON.parse(readFileSync(process.argv[2] || "tests/expected/basic/search.json", "utf8"));
  raw.common = ["install"];
  delete raw.words.install;
  const got = search(load(raw), "install").map((r) => r.page);
  if (got[0] !== "install/") { fail++; console.log(`FAIL common: got ${JSON.stringify(got)}`); }
  if (search(load(raw), "install proc").length !== 1) { fail++; console.log("FAIL common and other"); }
}
if (JSON.stringify(words("Ünïcode ztcl::markdown a")) !== JSON.stringify(["ünïcode", "ztcl", "markdown"])) { fail++; console.log("FAIL words"); }
console.log(`search: ${cases.length + 3 - fail} of ${cases.length + 3} passed`);
process.exit(fail ? 1 : 0);
