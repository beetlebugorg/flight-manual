# Search

This guide shows what the search gives a reader, how a site turns it on, and how it works.

## What the reader gets

Each page of a site with the panel has a search field at the center of the top bar. Try it on this site: press `/` and type `serach panel`.

- The results drop down while the reader types, with no page load and no server.
- The results are in groups: Commands, Guides, Options, Sections, then Text. An exact name, such as `lsort` or `wm title`, is always the first result. Each group shows its count, and a group with more results ends with a row that opens the search page.
- Each result shows its title with the match in bold, a tag with its kind, and one line: the usage line of a command, or a snippet of the text of its page with the match marked.
- A query with no result shows the titles that are near its words, such as `lsort` for `lsrto`.
- The pane at the right of the list shows a small part of the page of the selected result, as the page shows it: for a command, its description, its usage, the table of its options, and its examples with their results; for a section, the section with its lists, tables, and code. For a match in the text of a page, the pane shows the section of the match. A link at the end opens the page.
- A page and its first section with the same title are one result. Two results with the same title show the title of their parent first, such as "Guides › Search".
- The line of a result has two lines at most, and starts at the start of the sentence or the paragraph of the match.
- The panel is always inside the window, below the field.
- On a screen of 720 px or less, a search button opens the field over the full width of the top bar, and the pane folds below the selected result.
- With no JavaScript or no WebAssembly, the field is a form that goes to the search page.

The keyboard does each step. No mouse is necessary:

| Key | What it does |
|---|---|
| `/`, Ctrl+K, Cmd+K | Puts the focus in the field from each page. |
| Down, Up, Ctrl+N, Ctrl+P | Selects the next or the previous result. The list scrolls to keep it in view. |
| Home, End, Page Down, Page Up | Selects the first or the last result, or the result 5 down or up. |
| Tab, Shift+Tab | Selects the first result of the next or the previous group. |
| Enter | Opens the selected result, or the search page `search/?q=...` with no result. |
| Ctrl+Enter, Cmd+Enter | Opens the selected result in a new tab. |
| Right, at the end of the text | Puts the focus in the pane. There, Tab moves through its parts, and Left or Escape goes back to the field. |
| `c` in the pane, Ctrl+C in the field with no selected text | Copies the example of the pane. The button Copy does the same. |
| Escape | Clears the field. A second Escape closes the panel and puts the focus back where it was. |

The field and the list follow the combobox pattern of ARIA, so a screen reader reads the selected result and its line. A line at the bottom of the panel shows the keys.

The search finds a page from what a reader types:

| The reader types | The search finds |
|---|---|
| `lso` | `lsort`: the last word is the start of a word while the reader types. |
| `lsrot`, `comobox`, `lappn` | `lsort`, `ttk::combobox`, `lappend`: a word of 4 letters or more can have a typo, also while the reader types it. |
| `lsrch`, `messgebox` | `lsearch`, `tk_messageBox`: the letters of a short form in order, and a typo of a part of a name. |
| `sorting` | the pages of "sort", "sorted", and "sorts": the English endings do not count. |
| `sort a list` | `lsort`: "a" is a common word, and "sort" is a part of the name `lsort`. |
| `ttk::combobox`, `combobox`, `combo box` | `ttk::combobox`: the name, the name after `::`, and the name with a space. |
| `make a button`, `text widget` | `button`, `text`: words of a request, such as "make" and "widget", are not needed. |

## Turn it on

The search is on by default. The panel is on with `panel 1` in the site file:

```
panel   1
groups  {Commands Guides}
```

| Key | What it does |
|---|---|
| `search 0` | Turns the search off: no index, no search page, and an empty slot `{{search}}`. |
| `panel 1` | Turns the panel of the search field on. |
| `groups` | The order of the first groups of the search page. |
| `reference` | A command reference in the format of ztcl: each command, option, and subcommand is an entry. |
| `synonyms` | Other words for a word, such as `{checkbox checkbutton}`. |
| `wasm` | A folder of the site with its own `ztcl.mjs` and `ztcl-host.wasm`, such as `playground`. |

The slot `{{search}}` of a page template puts the field where the template has it. A template of the site kit has it after the logo, at the center of the top bar.

To test the search, open the site from a server, because the panel loads its files with `fetch`:

```sh
flight-manual serve
```

## How it works

The build writes the index `search.json` and the text `search.txt` ([Search](../reference/search.md) has their format). The index has an entry for each page, each heading, and each command, option, and subcommand of a reference. It also has the pages of each word with its count on each page, the length of each page, the stems, the synonyms, and the first code block of each page and section.

The panel is Tcl. `assets/find.tcl` is the search engine: it parses the query, finds the words of the index for each word of the query, and ranks the entries. `assets/panel.tcl` is the view: the field, the list, the pane, and the keys. The pane draws 50 ms after the last move of the selection, so a fast move through the list draws only the last result. Both run in the WebAssembly build of ztcl in the browser, with the capabilities `dom` and `event` only. A small JavaScript file, `assets/panel.js`, starts ztcl and gives it the files. It also gives the services that ztcl in the browser does not have: the clipboard and a new tab. The same `find.tcl` runs in the `ztcl` program for the quality test.

The browser loads ztcl, the index, and the Tcl files on the first use: the first focus of the field, `/`, Ctrl+K, or the search button. It loads `search.txt` after the first results, for the snippets. The other page loads need no file of the search.

The ranking of an entry adds these scores:

| Score | When |
|---|---|
| 2000 | The title is the query. A heading gets 450. |
| 1000 | The title is the query with no common words ("The JIT" for `jit`), or with no spaces (`tree view` for `ttk::treeview`). |
| 500 | The name after `::` is the query (`json` for `ztcl::json`). |
| 200 | The name of a command is a word of a query of more words (`read` for `read a file`). |
| 100 | The title has the query as a phrase. |
| up to 60 | The words of the query in the title, by their weight. |
| up to 15 | The words of the query in the line of the entry. |
| up to 10 | The BM25 score of the text of the page. |

The weight of a word is 1 for the same word, 0.9 for the same stem, 0.8 for a synonym, 0.7 for a prefix, 0.4 for a typo of one edit, 0.3 for two edits, 0.35 for a typo in the start of a word while the reader types it, and 0.5 for a part of a command name. A typo counts only when no word has the same form or starts with the word, never in the first letter, and with 2 edits only for a word of 8 letters or more.

[Search](../reference/search.md#speed) has the sizes of the files and the time of a key.

## Ranking by meaning

A query with a typo that the engine does not find, such as `lappn` or `dcit get`, or a question in plain words, such as "wait for some time", often has no word of the title of the right page. The panel also has a model of the words of the site: the build trains it on the text of the site, and the panel uses it in the browser. It is on by default with `panel 1`.

How the build trains it (`lib/meaning.tcl`):

1. It splits the text of each page and of each source file into tokens. A Tcl name stays whole (`lsort`, `ttk::combobox`, and a command of two words such as `wm title`). An English word goes to its stem, and the common English words go out.
2. It trains a vector of 64 numbers for each of the 4,096 most used tokens, with the skip-gram model with negative sampling (word2vec): two tokens near each other in the text get near vectors. The gradients are written by hand on the tensors of `ztcl::tensor`.
3. It trains a vector for each page entry (a command, a subcommand, or a guide page), and the token vectors again, so that the mean of the token vectors of each sentence of a page points to the entry of that page. A tenth of the sentences are held out to measure it.
4. It writes `meaning.json`: the 32 best entries of each token and their scores, as bytes.

The start values come from a fixed seed, and each tensor command adds in a fixed order, so two builds give the same bytes. The training runs in a new interpreter of the build.

The build keeps the model in `.fm-cache/meaning-KEY.json` of the source folder. KEY is the SHA-256 of the inputs: the code of the model, the options, the index, and the text of the training. A build with the same inputs reads the file and does not train, so only a change of the text trains again. Keep `.fm-cache/` out of git, and keep it in the cache of CI.

In the browser, `assets/meaning.tcl` adds a hook `rank` to the search engine:

- A typo. A word that is not a token and that the engine does not know goes to the tokens with the same letters in another order (`dcit` for `dict`) or with most of the same groups of three letters (`lappn` for `lappend`). When the engine has no result, the model gives its best pages, with the page of the corrected name first.
- Meaning. With a weight over 0, the score of each result mixes the score of the engine and the score by meaning of its page, each from 0 to 1. The weight counts in full for a query of 3 words or more, and by half for 2 words.

A query of one word with results, or a query that is the title of a result, keeps the order of the engine, so a name is always first.

The key `meaning` of the site file:

| Value | What it does |
|---|---|
| `0` | Turns the model off. |
| `1` | The default with `panel 1`: the typos, and no mix by meaning. |
| `{sources {docs src/lib}}` | Adds the Markdown, Tcl, and text files of these folders of the source to the text of the training. |
| `{weight 0.5}` | The part of the score by meaning in the ranking, from 0 to 1. The default is 0. |
| `{steps 60}` | The count of training steps of the token vectors. |

The numbers on 2026-12-06, with ztcl 1.0.0-beta.10 on Linux x86_64. The ztcl site has 1,059 pages and `sources {docs src/lib}`:

| What | ztcl | ztk |
|---|---|---|
| Time of a build that trains | 2 min 16 s (the site alone: 11 s) | 1 min 12 s for the model, with 40 steps |
| Time of a build with the model in the cache | 20 s | |
| `meaning.json` | 580,965 bytes, 355,622 with gzip | 575,921 bytes |
| Held-out sentences with the right page first | 19% of 2,856, from 1,058 pages | 22% of 1,479, from 826 pages |
| Typos (`lappn`, `lapend`, `lpapend`, `strng map`, `dcit get`, `foreahc`, `regsbu`), right page in the first 3 | 7 of 7 (the engine alone: 6 of 7, no result for `lappn`) | |
| Names and words (`tests/quality/`), top 1 with the model | 96%, as with no model | 96%, as with no model |
| Questions in plain words, top 1 / top 3, weight 0.5 | 10% / 20%, as with no model | 31% / 36% (no model: 31% / 57%) |

The mix by meaning does not help yet, so its default weight is 0.

`tools/meaning-quality.tcl` runs the queries of a file with no model and then with the model, and prints both counts:

```sh
ztcl --allow file,channels,clock --tclsh tools/meaning-quality.tcl _site/search.json _site/search.txt _site/meaning.json tests/quality/ztcl-meaning.txt -weight 0.5
```

To turn the model off, write `meaning 0` in the site file.

## Test the quality

`tools/search-quality.tcl` runs the queries of a file on the index of a built site, with the search engine of the panel, and checks the first result of each:

```sh
ztcl --allow file,channels,clock --tclsh tools/search-quality.tcl _site/search.json _site/search.txt tests/quality/ztcl.txt -min1 90
```

A file of queries has a line for each query: the query, a tab, and the page of the first result that a reader expects. A `|` separates pages that are all right.

```
lsort	reference/lsort/
sort a list	reference/lsort/
read a file	reference/read/|reference/open/
```

The tool prints each query with a wrong first result. It then prints the count of right first results (top 1), the count of right results in the first three (top 3), and the time of the slowest key. With `-min1 N` or `-min3 N`, it exits with the code 1 under N percent. CI runs it on the ztcl site and the ztk site with the queries of `tests/quality/`. To add a query for a site, add a line to its file.

Next: [Extend the search](extend-search.md).
