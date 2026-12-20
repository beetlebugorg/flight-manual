# Search

A site has a search that needs no server. The build makes an index of the words of each page, and a script of the search page finds the pages of a query in the index. The key `search 0` of the site file turns the search off.

## The parts

| Part | What it is |
|---|---|
| `search.json` | The index. |
| `search/` | The search page: a form, a line with the count of results (`role="status"`), and the list of results. |
| `assets/search.js` | The script of the search page, a JavaScript module. |
| `{{search}}` | The slot of the form in the header of each page. The form sends the query to the search page as `?q=`. |

With `panel 1`, these parts take the place of `assets/search.js`:

| Part | What it is |
|---|---|
| `search.txt` | The plain text of each page on one line, in the order of the pages of the index, for the snippets. The character U+2029 ends each paragraph, item, row, heading, and code block, and " — " separates the cells of a row. |
| `pane/N.txt` | The parts of the page N of the index for the pane: a Tcl dict of an anchor and HTML. The anchor "" is the top of the page, with its sections Usage, Options, Arguments, Subcommands, and Examples. Each other anchor is its section. A part is about 2,400 characters, and ends at the end of an element. It has no script, no style, no event attribute, and no id. The panel loads the file of a page when the pane first shows a result of the page. |
| `assets/panel.js` | The loader, a small JavaScript module on each page. It starts ztcl and gives it the files, and has no logic of the search. |
| `assets/find.tcl` | The search engine in Tcl: the words of a query, the match, the ranking, the groups, and the snippets. |
| `assets/panel.tcl` | The panel, its pane, and its keys, in Tcl. It fills the search page too. |
| `meaning.json`, `assets/meaning.tcl` | The model of the ranking by meaning, and its hook `rank` in Tcl ([Ranking by meaning](../guides/search.md#ranking-by-meaning)). The key `meaning 0` turns them off. |
| `assets/search-ext.tcl` | The Tcl of the hook `searchext` of the plugins, when it has a script. |
| `data-also` | The names and the URLs of the key `search_also`, as words with a space between them, on the form of the slot `{{search}}` and on `#fm-page` of the search page. After the first query, the loader fetches `search.json` of each site, and `assets/panel.tcl` searches it ([Other sites](../guides/search.md#other-sites)). |
| `data-fm-also-text` | Set by `assets/panel.tcl` on the element of `data-also`: the names of the other sites with a result, as words with a space between them. The loader fetches `search.txt` of each name one time, for the snippets of the results of that site. |
| `assets/panel.css` | The look of the field and the panel, with the colors of the style. On a screen of 720 px or less, the field is a button that opens it over the full width of the top bar. |
| `assets/ztcl.mjs`, `assets/ztcl-host.wasm` | ztcl in the browser. `web/ztcl/PIN` of Flight Manual has their version and their SHA-256. With the key `wasm`, the site serves them, and the build does not copy them. |

With no JavaScript, the search page says that the search needs JavaScript. Each other page works with no script. The search page loads the index with `fetch`, so it works on a server and not from a file on the disk.

## The index

A word is a run of letters, digits, and `_`, in lower case, of 2 to 32 characters. `ztcl::markdown` is two words: `ztcl` and `markdown`.

An entry is a thing that a result can name. Its kind is one of these, in this order by default:

| Kind | Entries |
|---|---|
| `command` | A page with the key `usage`, a page of a command of the reference, and a command of the reference with no page of the site. The line is its synopsis or its usage. |
| `option` | An option of a command of the reference. The anchor is the name of the option, as the reference pages of ztcl and ztk have it. |
| `subcommand` | A subcommand of a command of the reference, such as `dict get`, on the page `reference/dict/get/`. |
| `guide` | Each other page. The line is its description. |
| `heading` | Each heading of level 2 and 3, with its anchor. The line is the title of its page. |
| `text` | A page that has the words of the query in its text. These are the words of the index, and they have no entries. |

The key `kinds` of the site file changes the order and adds kinds, and the page key `entry` gives the kind of a page. The key `reference` names a folder of a command reference in the format of ztcl (`docs/reference/*.tcl` of ztcl and ztk). The build reads the files as data and runs none of their code: it takes `command`, `synopsis`, `summary`, `option`, and `subcommand`, and skips each other declaration.

The index has:

- `v`: 3, the format;
- `groups`: the names of the groups of the search page, in their order;
- `pages`: each page, with its path, its title, its meta description, the number of its group, and the usage line of a command;
- `heads`: each heading of level 2 and 3, with its page, its anchor, and its text, and the name of its code language for a site with the key `code_languages`. A title of the page in a code language (an `<h1>` with `data-code-lang`) is a heading with the anchor `""`;
- `lang`: the programming language of the data of the entries, when the hook `search` gives it;
- `kinds` and `entries`: the kinds of the entries in their order, and each entry, with its kind, its page, its anchor, its title, one line of text, its data when it has data, its data in other languages when it has them, and the name of its code language when it has one ([Code language](../guides/code-language.md));
- `words`: each word and the pages that have it. A list of pages is the steps between the page numbers in base 36, then `;` and the count of the word on each page, one base-36 digit for each page (at most 35);
- `common`: the common words;
- `lens`: the count of the words of each page;
- `stems`: each stem and the words of the index with that stem, such as `sort` and `sorted sorting sorts`;
- `synonyms`: each word and its other words, from the key `synonyms` of the site file and the hook `search`.

On a site of 20 pages or more, a word of more than half of the pages is a common word, such as "the". The index lists the common words with no pages. A common word does not limit the pages of a query.

## A query

[Search](../guides/search.md#how-it-works) has the rules of the panel: the words of a query, their forms, and the scores. The search page with no panel (`assets/search.js`) uses simpler rules. A page is a result when it has each word of the query, and the last word also matches each word that starts with it. The score of a page is 4 for each word of the query in the title, and 2 for each word in the heading with the most words of the query.

## The panel

The field and the panel follow the combobox pattern of ARIA: `role="combobox"`, `aria-expanded`, and `aria-activedescendant` on the field, a listbox with a `role="group"` for each group, and a status line with the count of results. Each result is a link, so a click or a tap opens it. The pane is a `role="region"` with the label "Preview". [Search](../guides/search.md#what-the-reader-gets) has the keys.

## Live widgets

With the site key `ztk`, the loader runs the same Tcl in `ztk.wasm` of that folder, with the grants `dom` and `dom-html`, and sets `fm::panel::live` to 1 before it runs the files. The site then loads one WebAssembly module for the panel and for its live examples. An extension of the site draws ztk widgets with these procs:

| Command | Description |
|---|---|
| `fm::panel::liveBox CODE W H ?DONE?` | Gives a new element of W by H CSS pixels. The loader puts a canvas in it with a live window of CODE, in a new instance of the module with a limit of 50,000,000 compute units and 64 MB. It calls DONE with ok (1 or 0), the result or the error, and the output of `puts`. The instance ends when the element leaves the page. Gives "" with no `ztk`. |
| `fm::panel::onLive PROC` | Adds PROC to the procs that run when the fonts of ztk come and when the color scheme of the page changes, such as a strip of pictures of `ztk::snapshot`. |
| `fm::panel::langData` | A variable: a proc that gets a result and the name of a programming language (`data-lang` of `<body>`), and gives the data of the result in that language, or "" when it has none. With "", the panel uses the key `langs` of the entry ([Code in more than one programming language](../guides/extend-search.md#code-in-more-than-one-programming-language)). |
| `fm::panel::runWindow` | A variable: a proc that gets a result and gives 1 when its example draws a window. "Run it here" then shows the live window of the run. With "", each run shows it. |
| `fm::panel::runWrap` | A variable: a proc that gets the code of "Run it here" and gives the code to run in the live window, such as the code with a `pack` of each widget that the code did not show. With "", the code runs as it is. |

With `ztk`, "Run it here" runs the example in a live window in place of a safe interpreter. The panel interpreter has `after` of ztk, a limit of 4,000,000,000 compute units, and a limit of 256 MB.

## Speed

Measured on 2026-12-06 with a headless Chromium on Linux x86_64, the cache empty, on the ztcl docs site (1,059 pages):

| File | Bytes | With gzip |
|---|---|---|
| `ztcl-host.wasm` | 2,553,259 | 913,227 |
| `ztcl.mjs` | 61,507 | 17,884 |
| `find.tcl` | 23,576 | 7,004 |
| `panel.tcl` | 20,567 | 6,152 |
| `panel.js` | 5,955 | 2,387 |
| `search.json` | 2,019,022 | 411,773 |
| `search.txt`, after the first results | 3,016,673 | 605,825 |

With the key `wasm`, the site serves `ztcl-host.wasm` and `ztcl.mjs` for its playground too, so a reader of the playground has them in the cache.

| | First result after the first focus | A key, most | A key, worst |
|---|---|---|---|
| Desktop | 505 ms | 13 to 70 ms | 92 ms |
| Desktop, CPU 4 times slower | 2,124 ms | 55 to 300 ms | 363 ms |

The worst keys are a query of one or two letters, which match many words.

`tests/find.test` checks the search engine on a small index, `tests/search.test.mjs` checks `assets/search.js`, and `tools/search-quality.tcl` checks the first results of the queries of `tests/quality/` on the indexes of the ztcl site and the ztk site.

Next: [Plugins](plugins.md).
