# Search

This guide shows what the search gives a reader, how a site turns it on, and how it works.

## What the reader gets

Each page of a site with the panel has a search field at the center of the top bar. Try it on this site: press `/` and type `serach panel`.

- `/`, Ctrl+K, and Cmd+K put the focus in the field from each page. On a screen of 720 px or less, a search button opens the field over the full width of the top bar.
- The results drop down while the reader types, with no page load and no server.
- The results are in groups: Commands, Guides, Options, Sections, then Text. An exact name, such as `lsort` or `wm title`, is always the first result.
- A result shows its title, its group, and one line: the usage line of a command, or a snippet of the text of its page with the match marked. A site can add a preview for a kind of result ([Extend the search](extend-search.md)).
- Down and Up (also Ctrl+N and Ctrl+P) move, Enter opens the selected result, and Escape closes the panel. Enter with no result opens the search page, `search/?q=...`, with all the results.
- With no JavaScript or no WebAssembly, the field is a form that goes to the search page.

The search finds a page from what a reader types:

| The reader types | The search finds |
|---|---|
| `lso` | `lsort`: the last word is the start of a word while the reader types. |
| `lsrot`, `comobox` | `lsort`, `ttk::combobox`: a word of 4 letters or more can have a typo. |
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

The build writes the index `search.json` and the text `search.txt` ([Search](../reference/search.md) has their format). The index has an entry for each page, each heading, and each command, option, and subcommand of a reference. It also has the pages of each word with its count on each page, the length of each page, the stems, and the synonyms.

The panel is Tcl. `assets/find.tcl` is the search engine: it parses the query, finds the words of the index for each word of the query, and ranks the entries. `assets/panel.tcl` is the view: the field, the panel, the keys, and the previews. Both run in the WebAssembly build of ztcl in the browser, with the capabilities `dom` and `event` only. A small JavaScript file, `assets/panel.js`, starts ztcl and gives it the files. The same `find.tcl` runs in the `ztcl` program for the quality test.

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

The weight of a word is 1 for the same word, 0.9 for the same stem, 0.8 for a synonym, 0.7 for a prefix, 0.6 for a typo of one edit, 0.45 for two edits, and 0.5 for a part of a command name.

[Search](../reference/search.md#speed) has the sizes of the files and the time of a key.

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
