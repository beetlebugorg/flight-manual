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
- The panel is always inside the window, below the field. Its center is the center of the field, when the window is wide enough.
- On a screen of 720 px or less, a search button opens the field over the full width of the top bar, and the pane folds below the selected result.
- With no JavaScript or no WebAssembly, the field is a form that goes to the search page.

The keyboard does each step. No mouse is necessary:

| Key | What it does |
|---|---|
| `/` outside a text field, Ctrl+K, Cmd+K | Puts the focus in the field from each page. No other key of the page has a binding, and a letter always goes to the field that has the focus. |
| Down, Up, Ctrl+N, Ctrl+P | Selects the next or the previous result. The list scrolls to keep it in view. |
| Home, End, Page Down, Page Up | Selects the first or the last result, or the result 5 down or up. |
| Tab, Shift+Tab | Selects the first result of the next or the previous group. |
| Enter | Opens the selected result, or the search page `search/?q=...` with no result. |
| Ctrl+Enter, Cmd+Enter | Opens the selected result in a new tab. |
| Right, at the end of the text | Puts the focus in the pane. There, Tab moves through its parts, and Left or Escape goes back to the field. |
| Ctrl+C in the field with no selected text | Copies the example of the pane. The button Copy does the same. |
| Escape | Clears the field. A second Escape closes the panel and puts the focus back where it was. |

The search page `search/` is the panel as a full page. It has the same engine and the same rows, with these differences:

- Each group shows all its results, with its count. The status line gives the count of results.
- A query with a typo has the line "Did you mean", with a link to the search of the corrected query, such as `lappend` for `lappn`.
- A query that reads as a question (it starts with how, what, why, can, or does, or it ends with "?") has an answer card above the groups: the best section by meaning, as its page shows it, and a line with the reasons, such as a corrected word, the score by meaning, and the count of the words of the question on its page. Of the 5 best pages by meaning, the card takes the one with the most words of the question; with less than two thirds of them, or with no model of the ranking by meaning, there is no card. The card has a fixed height, so nothing moves when its text comes.
- An extension of the site can draw more parts of the page after each query: `fm::panel::onShow PROC` runs PROC with the query and the shown results, `fm::panel::strip` gives the empty row above the list (the ztk site draws a cell for each widget among the results there), and `fm::panel::pick I` selects the result I and opens its pane.
- On a site that sets `fm::panel::runHere 1` (its examples are Tcl), the pane of a command has the box "Run it here": the first example of the command in a field that the reader can change, the button Run (or Ctrl+Enter), and the output. The example runs by itself 600 ms after the pane opens, in a new safe interpreter with a limit of 500,000 compute units, so a loop with no end stops with an error. The output has a fixed height, so a run does not move the pane.
- On a screen of 1100 px or more, the pane is a column at the right of the list, and stays in view while the list scrolls. The docs menu is out of the way. On a narrower screen, the pane folds below the selected result, and no result is selected at the start.
- The query goes into the URL while the reader types, so the address of the page is a link to the results.
- The page has the place of each part before the engine runs, so nothing moves when the results come. With a query, the engine starts at once; with no query, it starts when the page is idle.
- Tab, Home, and End keep their action in the field of the page. Escape clears the field.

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

The search is on by default. The panel is on with `panel 1` in site.fm:

```title="site.fm"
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
| `search_also` | The other sites of the search, with their results in the groups ([Other sites](#other-sites)). |

The slot `{{search}}` of a page template puts the field where the template has it. Each built-in style and the header of the site kit have it at the center of the page, with the same box: 440 px wide (less on a screen under 1200 px), 36 px high, and 12 px from the top of the page. So the field has the same place on each site, whatever the length of the name of the site. The header of the site kit has the links of the site in a sub-bar under the top bar.

To test the search, open the site from a server, because the panel loads its files with `fetch`:

```sh title="Shell"
flight-manual serve
```

## Filters

A word `KIND:` in the field keeps the results of one kind. When the reader types the colon, the word becomes a pill in the field, before the text: a button with the name of the filter and ×. The text after the pill searches inside the filter.

| Filter | What it keeps |
|---|---|
| `command:`, `cmd:` | The commands. |
| `subcommand:`, `sub:` | The subcommands. |
| `option:`, `opt:` | The options. |
| `guide:`, `page:` | The pages. |
| `heading:`, `section:` | The sections of the pages. |
| `in:GROUP` | The pages of a group of the menu, such as `in:reference`. It becomes a pill at the space after it. |

A site adds its own filters with `fm::find::filter NAME PROC` in its extension: `NAME:` keeps the results for which `PROC` gives 1. A word with a name that is not a filter stays a word of the query, and a name with `::`, such as `ztcl::json`, is no filter. Two filters of the same sort (two kinds, two groups) keep a result that one of them keeps. Filters of two sorts keep a result that both keep.

- The first letters of the name of a filter, such as `com`, give the rows "Filter: command" first. Enter, Tab, or a click on the row makes the pill.
- With a filter, the field completes the text: the best completion shows in gray after the text, and Tab or Right puts it in the field. The rows are the completions of the filter: the titles that start with the text first, then the typo matches of the engine. With `option:`, the text `lsort -n` gives the options of `lsort`.
- Backspace at the start of the text, or a click on a pill, takes the pill away. Escape in an empty field takes all the pills away.
- The URL of the search page keeps the filters (`search/?q=command:lsort`), and the search page shows them as pills.
- The label of a pill for a screen reader is "Filter: command, remove".

The program does the same: `flight-manual search _site "command:lsort"` gives the results of the filter, and `flight-manual search -complete _site "command:lso"` gives the completions ([Commands](../reference/commands.md#search)).

### A search field of a page

A page can have more search fields, such as the field of the index of a reference. Each one is a field of the panel, with the same engine, filters, completion, and panel. While the reader types, it also hides the rows of a list of the page that are not results, so the list and the panel agree.

```html title="HTML"
<form class="search fm-search fm-local" role="search" action="../search/" method="get">
  <label class="visually-hidden" for="ref-q">Find a command</label>
  <input id="ref-q" type="search" name="q" placeholder="Find a command"
    data-fm-pills="command:" data-fm-filter=".ref-list li"
    data-fm-group=".ref-area" data-fm-none=".ref-none">
</form>
```

| Attribute | What it does |
|---|---|
| `data-fm-filter` | The CSS selector of the rows of the list. Each row has the names of its entry in `data-name`, in lower case. |
| `data-fm-pills` | The first pills of the field, such as `command:`. |
| `data-fm-group` | The parts of the list that hide when they have no row. |
| `data-fm-none` | The element that shows when no row is a result. |

With no text after the pills, each row shows and the panel stays closed. With no JavaScript, the form goes to the search page.

## Other sites

A site can also search other sites of Flight Manual, such as the sites of ztcl and ztk on beetlebug.org. The key `search_also` names each other site and the URL of its top:

```title="site.fm"
panel        1
search_also  {ztcl https://beetlebug.org/ztcl/ ztk https://beetlebug.org/ztk/}
```

- After the first query, the panel fetches `search.json` of each other site, one time for each load of the page. The browser keeps the files in its cache.
- The results of the other sites join the groups of this site by kind: Commands, Guides, Options, Sections, and Text. A group ranks its results by score, so a relevant command of ztk is next to a relevant command of ztcl. A result of another site shows the name of its site, such as "ztk", in its row. The caps of the groups apply to all the results of a group.
- Each site has its own engine: a copy of the procs of `fm::find` in the namespace `fm::find::site::NAME`, with the index of that site. The scores of the sites use the same rules, so the merge ranks them together.
- A result of another site links to its page on that site. When a query first shows a result of a site, the panel fetches `search.txt` of that site, one time. Then each result of that site shows a snippet of the text of its page with the match marked, as a result of this site does, and its pane shows the heading of the section of the match. Until the text arrives, or when its fetch fails, a result shows the line of its entry.
- The search page has the same groups, with all their results and no caps.
- The status line names the sites that the search searched, such as "12 results in this site and ztk".
- The search needs no server: the sites are on one origin. A fetch that fails, such as on a local build or from another origin with no CORS, drops that site with no error.

The key needs `panel 1`. A URL starts with `https://`, `http://`, or `/`, and gets a `/` at the end.

## How it works

The build writes the index `search.json` and the text `search.txt` ([Search](../reference/search.md) has their format). The index has an entry for each page, each heading, and each command, option, and subcommand of a reference. It also has the pages of each word with its count on each page, the length of each page, the stems, the synonyms, and the first code block of each page and section.

The panel is Tcl. `assets/find.tcl` is the search engine: it parses the query, finds the words of the index for each word of the query, and ranks the entries. `assets/panel.tcl` is the view: the field, the list, the pane, and the keys. The pane draws 50 ms after the last move of the selection, so a fast move through the list draws only the last result. Both run in the WebAssembly build of ztcl in the browser, with the capabilities `dom` and `event` only. A small JavaScript file, `assets/panel.js`, starts ztcl and gives it the files. It also gives the services that ztcl in the browser does not have: the clipboard and a new tab. The same `find.tcl` runs in the `ztcl` program for the quality test.

The browser loads ztcl, the index, and the Tcl files when the page is idle after its load, or on the first use before that: the first focus of the field, `/`, Ctrl+K, or the search button. So the first key finds the engine ready. It loads the model of the ranking by meaning after the engine, and `search.txt` after the first results, for the snippets. The keyword results show first, and the panel shows the query again when the model is ready.

A query of one or two letters shows the names that start with them: the commands first, then the subcommands, the guides, the options, and the sections, each in the order of the alphabet and the shortest first.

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
3. It trains a vector for each page entry (a command, a subcommand, or a guide page), and the token vectors again, so that the mean of the token vectors of each sentence of a page points to the entry of that page. A tenth of the sentences are held out to measure it. Other texts point to a command too, at most 60 for each entry:
   - the title and the line of each option of the command;
   - a sentence of a page or of a Markdown file that names the command in code, such as "Use `lappend` to add an element to a list", with no code;
   - a comment in code, for each command of the next three lines;
   - the synonyms of the site file, each five times.
4. It writes `meaning.json` (format 3): a vector of 64 numbers for each token and for each page, each number as one byte with a scale for each vector. The score of a query for a page is the product of the query vector and the page vector. The query vector is the weighted mean of the vectors of its tokens.

In the browser, `assets/meaning.tcl` computes the score of each page with `ztcl::tensor` (a `gather`, a matrix product, and a sort) when the ztcl of the panel has it. With an older ztcl, it uses loops of Tcl and gives the same order. It also reads format 2, the best 32 pages of each token, of an older build.

The start values come from a fixed seed, and each tensor command adds in a fixed order, so two builds give the same bytes. The training runs in a new interpreter of the build.

The cost of a build is small and has a limit:

1. The build keeps the model in `.fm-cache/meaning-KEY.json` of the source folder. KEY is the SHA-256 of the inputs: the code of the model, the options, the index, and the text of the training. A build with the same inputs reads the file and does not train.
2. The file `.fm-cache/meaninglast-1.txt` keeps the last trained model and a SHA-256 of each file of its text. When at most `reuse` percent of the bytes of the text are new (default 10), the build uses that model again, with the entries of the new index. A page that is not in the new index has no entry, and a new page has no entry until the next training.
3. Else the build trains, with a time limit of `limit` seconds (default 300). After the limit, the build uses the last model, or a model with no token.

The build prints one line about the model: `meaning: trained in 155.8 s`, `meaning: the model of the cache`, `meaning: the last model, with 0.1% of the text new`, or `meaning: the training passed the limit of 300 s; the last model`. Keep `.fm-cache/` out of git, and keep it in the cache of CI with a key that changes on each run and a prefix to restore the last one (`restore-keys`).

In the browser, `assets/meaning.tcl` is a search of its own, and a hook `rank` of the search engine.

The search by meaning, `fm::meaning::search QUERY ?-k N?`, gives the best N pages (default: 10) as JSON:

```json title="Output"
[{"kind":"command","page":"reference/lsearch/","anchor":"","title":"lsearch","score":1.000,"why":["typo: lsrch→lsearch","lsearch"]}]
```

| Key | Value |
|---|---|
| `kind` | The kind of the entry of the page: `command`, `subcommand`, or `guide`. |
| `page` | The path of the page, from the root of the site. |
| `anchor` | Empty: a result is a page. |
| `title` | The title of the entry. |
| `score` | The score by meaning over the best score, from 0 to 1, with 3 decimals. |
| `why` | The reasons: `typo: A→B` for each corrected word, then the tokens of the query that give the most of the score. |

The order is the score, then the order of the entries in the index, so a query gives the same JSON each time. A word that is not a token goes to its forms of the engine, to the tokens with the same letters in another order (`dcit` for `dict`), or to the tokens with most of the same groups of three letters (`lappn` for `lappend`). The forms with the first letter of the word and with its letters in order are first (`lsrch` goes to `lsearch`, not to `march`). The page of a corrected name is first.

The hook `rank` merges the list of the engine and the list of the search by meaning by reciprocal rank fusion. The score of a result is (1 − w) / (K + its place in the list of the engine) + w / (K + its place in the list by meaning), with the weight w and K = 10. A heading or an option has no place by meaning. For a question in plain words (3 words or more), the best pages by meaning that the engine did not find join the results with the key `model`. A query of 1 or 2 words keeps the order of the engine. When the engine has no result, the weight is 0.5 at least.

A query of one word with results, or a query that is the title of a result, keeps the order of the engine, so a name is always first.

`flight-manual search` runs both on a built site ([Commands](../reference/commands.md#search)).

The key `meaning` of the site file:

| Value | What it does |
|---|---|
| `0` | Turns the model off. |
| `1` | The default with `panel 1`: the typos, and no mix by meaning. |
| `{sources {docs src/lib}}` | Adds the Markdown, Tcl, and text files of these folders of the source to the text of the training. |
| `{weight 0.5}` | The weight w of the list by meaning in the merge, from 0 to 1. The default is 0. |
| `{synonyms {{window title} reference/wm/title/}}` | Pairs of a text and a page path: examples of the page that the text of the site does not have. |
| `{steps 60}` | The count of training steps of the token vectors. |
| `{reuse 10}` | The percent of new text, from 0 to 100, under which the build uses the last model again. |
| `{limit 300}` | The time limit of the training, in seconds. |

The numbers on 2026-12-06, with ztcl 1.0.0-beta.11 (main at 703b2a6d, ReleaseSafe) on Linux x86_64, on a machine with other work. The ztcl site has 1,063 pages and `sources {docs src/lib}`, and the ztk site has 826 pages and `sources {docs src/library examples}`. Each site has `weight 0.9`, the best weight on the set of questions to tune (`tests/quality/*-meaning-dev.txt`). The synonyms of the site file come from that set too, and the set `tests/quality/*-meaning.txt` stays held out.

| What | ztcl | ztk |
|---|---|---|
| Build that trains | 100 s (training 88 s), 1.6 GB at most | |
| Build with the model in the cache | 10 s | |
| Build after a change of one Markdown file (0.1% of the text new) | 23 s with beta.10, the last model | |
| `meaning.json` | 526,880 bytes, 375,794 with gzip | 500,160 bytes, 359,419 with gzip |
| Held-out sentences with the right page first | 18% of 2,856 | 24% of 1,479 |
| Typos (`lappn`, `lapend`, `lpapend`, `strng map`, `dcit get`, `foreahc`, `regsbu`, `lsrch`, `strng mp`), right page first | 9 of 9 (the engine alone: 7 of 9) | |
| Names and words (`tests/quality/`), top 1 / top 3 | 36 / 36 of 37, as with no model | 28 / 29 of 29, as with no model |
| Questions to tune, top 1 / top 3 | 18 / 23 of 40 (no model: 8 / 12) | 15 / 19 of 35 (no model: 10 / 15) |
| Held-out questions, top 1 / top 3 | 8 / 9 of 20 (no model: 2 / 4) | 10 / 14 of 19 (no model: 6 / 11) |
| Slowest key of the held-out questions, native, with `ztcl::tensor` | 85 ms (the engine: about 35 ms of it) | 57 ms |

`tools/meaning-quality.tcl` runs the queries of a file with no model and then with the model, and prints both counts:

```sh title="Shell"
ztcl --allow file,channels,clock --tclsh tools/meaning-quality.tcl _site/search.json _site/search.txt _site/meaning.json tests/quality/ztcl-meaning.txt -weight 0.9
```

To turn the model off, write `meaning 0` in the site file.

`tools/meaning-all.tcl` makes the queries from the index of a built site, each with its right page, and prints the counts of each class with no model and with the model:

```sh
ztcl --allow file,channels,clock --tclsh tools/meaning-all.tcl _site/search.json _site/search.txt _site/meaning.json -weight 0.9 -out disagree.tsv -min name=100
```

| Class | The queries |
|---|---|
| `name` | The title of each command, subcommand, option, and guide page that no other entry has. |
| `typo` | Typos of each name of 5 letters or more: two letters in the other order, a letter less, or a letter twice. For a name with `::`, the typos change the last part. A typo that is at one edit from another title is not used. |
| `prefix` | Each name of 6 letters or more less its last letter, when no other title starts with it. |
| `question` | `how do I` and the description of each command, subcommand, and option, with its verb in the base form: "Sorts a list." gives `how do I sort a list`. |

`-out FILE` writes each query where the engine and the model give a different first page. Each line of the file is a place where a better description or a synonym can help. `-min CLASS=PERCENT` gives the exit code 1 when the right first results of a class with the model are below PERCENT.

The files `tests/quality/ztcl-meaning-fresh.txt` and `tests/quality/ztk-meaning-fresh.txt` have 100 questions in plain words for each site. They were written before the results, and they do not change. Use them for the true count of a change.

The model can also have an encoder of subwords: set `enc` to the size of its layer (128) in the options of `fm::meaning::model`. The encoder adds hashed letter trigrams of each word and one layer with ReLU, and gives format 4. It is off by default: on the ztcl site it did not do better than format 3 (the fresh questions: 37 of 100 first, against 41 of 100).

## Test the quality

`tools/search-quality.tcl` runs the queries of a file on the index of a built site, with the search engine of the panel, and checks the first result of each:

```sh title="Shell"
ztcl --allow file,channels,clock --tclsh tools/search-quality.tcl _site/search.json _site/search.txt tests/quality/ztcl.txt -min1 90
```

A file of queries has a line for each query: the query, a tab, and the page of the first result that a reader expects. A `|` separates pages that are all right.

```title="queries.tsv"
lsort	reference/lsort/
sort a list	reference/lsort/
read a file	reference/read/|reference/open/
```

The tool prints each query with a wrong first result. It then prints the count of right first results (top 1), the count of right results in the first three (top 3), and the time of the slowest key. With `-min1 N` or `-min3 N`, it exits with the code 1 under N percent. CI runs it on the ztcl site and the ztk site with the queries of `tests/quality/`. To add a query for a site, add a line to its file.

Next: [Extend the search](extend-search.md).
