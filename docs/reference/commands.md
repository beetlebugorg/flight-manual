# Commands

The program `flight-manual` has these commands.

## build

```sh title="Shell"
flight-manual build ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict? ?-watch? ?-time? OUT
```

Builds the site of the site file `FILE` into the folder `OUT`. With no `-site`, the site file is `site.fm` in the current folder. `-root` names the source folder: the folder of the pages and the assets. The default is the folder of the site file. [The site file](site-file.md) says which path is relative to which folder. `-style` replaces the key `style` of the site file: the name of a built-in style or a style folder, such as `-style swiss` ([The style gallery](../guides/gallery.md)).

The build:

1. Reads the site file ([The site file](site-file.md)) and the list of pages.
2. Runs the plugins of the site ([Plugins](plugins.md)), and reads each page with `ztcl::markdown`, with the GitHub extensions: tables, task lists, strike text, and autolinks. Raw HTML in a page goes out as text, or as HTML with `html keep` in the site file (with no tag filter).
3. Gives each heading an anchor (`id`) from its text.
4. Adds the highlight of code, the admonitions, and the boxes of tables ([Templates](templates.md#the-content)).
5. Writes each page as `PATH/index.html` of `OUT`, or as `PATH` for a page path that ends with `.html`, through the page template of the style ([Templates](templates.md)).
6. Writes the search page `search/`, the index `search.json`, and the script `assets/search.js` ([Search](search.md)).
7. Writes `sitemap.xml` with the URL of each page, and `llms.txt` and `llms-full.txt` when the site file has a `summary`.
8. Copies the files of the style to `OUT/assets/`, and the files of the key `assets`.

A link of a page goes to one of these targets:

| Link | The link in the output |
|---|---|
| A Markdown file of the list of pages, with an optional `#anchor` | The relative link to its page. |
| `#anchor` | The anchor of the same page. |
| A file that the build copies | The relative link to the copy. |
| A URL of the site (it starts with the key `url`) | The relative link to its page or file. |
| A file of the source folder that is not part of the site, with the key `repo` | The page of the file in the repository. |
| A URL with a scheme, such as `https:`, or a link that starts with `/` | The same link. |

Each other link is an error. A link to an anchor that the page does not have is an error. The build gives each fault of each page, and then stops with the exit code 1. It writes no file when it finds a fault.

The build also checks the alternative text of each picture, the levels of the headings, and the contrast of the colors of the style ([The checks](checks.md)). A fault of these checks is a warning on the standard error, and `-strict` makes it an error.

The build makes the folder `OUT` and its parents when they do not exist. It writes over the files of `OUT`, and it removes no file. A file of `OUT` that already has the bytes of the build stays as it is, with its time, so a second build into the same folder writes only the files that changed.

| Exit code | Meaning |
|---|---|
| 0 | The site is built. |
| 1 | The site has a fault, or a warning with `-strict`. Each line of the error names the file and the fault. |
| 2 | The command line has a fault, or the site file does not exist. |

Examples:

```console title="Shell"
$ flight-manual build _site
built 4 pages into _site
$ flight-manual build -strict -site examples/basic/site.fm _site
built 4 pages into _site
$ flight-manual build -site ../app/docs/site.fm -root ../app _app
built 40 pages into _app
```

The third command reads the site file of `../app/docs/` and the pages of a checkout in `../app`.

### build -watch

With `-watch`, the build stays on after the first build. Each 300 ms it reads the time and the size of each file that the last build read: the site file, the list of pages, each page, each template and style sheet, each plugin, and each asset. When one changes, or a file of a folder of the site comes or goes, it builds the whole site again and writes it into `OUT`. A site with the key `pdf` gets its pages first. The PDFs follow 1.5 s after the last build, and only the PDFs whose pages changed are set again. It prints one line for each build, with the time and the warnings. A build with a fault prints the fault and keeps the files of the last good build. Stop it with Ctrl-C.

```console title="Shell"
$ flight-manual build -watch _site
built 29 pages into _site
watching the files of the site: stop with Ctrl-C
built 29 pages into _site in 130 ms
```

### build -time

With `-time`, the build prints the seconds of each phase after its summary line, and the pages that took the most time. The clock is a capability of ztcl, so a run with `ztcl --tclsh main.tcl` needs `--allow clock`. The program `flight-manual` has it. The phases:

| Phase | What it times |
|---|---|
| `site` | The site file, the list of pages, the files of the style, and the assets. |
| `plugins` | The plugins: their load, and the hooks `pages` and `files`. |
| `read` | The read of each page file. |
| `markdown` | The Markdown of each page, with the hooks `source` and `html`. |
| `checks` | The checks of each page and of its links. |
| `pdf` | The book and the PDF of each page, with the key `pdf`. |
| `templates` | The page template for each page, and the search page. |
| `search` | `search.json`, `search.txt`, and the panes of the search panel. |
| `meaning` | `meaning.json`: the training of the model, or its cache. |
| `other` | The 404 page, `sitemap.xml`, `llms.txt`, and the style sheets. |
| `write` | The write of the files into `OUT`. |

The time of a page is its read, its Markdown, its checks, and its template. With `-watch`, each build prints the times, with no `write`.

```console title="Shell"
$ flight-manual build -time _site
built 30 pages into _site
time of each phase:
  site          0.01 s
  plugins       0.00 s
  read          0.02 s
  markdown      0.03 s
  checks        0.02 s
  pdf           1.28 s
  templates     0.02 s
  search        0.14 s
  meaning       0.72 s
  other         0.00 s
  write         0.30 s
  all           2.54 s
the 10 slowest pages (read, Markdown, checks, template):
    0.014 s  /reference/site-file/
    0.014 s  /guides/search/
...
```

## serve

```sh title="Shell"
flight-manual serve ?-site FILE? ?-root DIR? ?-style STYLE? ?-port N? ?-no-watch?
```

Builds the site in memory, with no output folder, and serves it on `http://127.0.0.1:N/`. The port is 8000 by default, and `-port 0` takes a free port. The server answers only on the loopback address, and only with the files of the build: a path outside the site is "404 Not Found". The PDFs of a site with the key `pdf` come 1.5 s after the pages, from a cache: a change sets again only the PDF of each changed page, and the book. `-site`, `-root`, and `-style` are the same as for `build`.

`serve` watches the files of the site, as `build -watch` does. After each build, the page in the browser loads again: `serve` adds a small script to each page that it sends, and the script asks the server each second for the number of the build. The files of `build` never have this script. A build with a fault keeps the last good build, and each page shows the fault in a box at its bottom. `-no-watch` serves the first build with no script and no watch.

```console title="Shell"
$ flight-manual serve
built 29 pages in 203 ms
serving http://127.0.0.1:8000/ : stop with Ctrl-C
built 29 pages in 123 ms
```

The plugins of a site get nothing more with `serve` than with `build`: the server is part of the program, and a plugin has no socket.

| Exit code | Meaning |
|---|---|
| 1 | The first build has a fault, or the port is not free. |
| 2 | The command line has a fault, or the site file does not exist. |

## version

```sh title="Shell"
flight-manual version
```

Prints the version, such as `flight-manual 1.0.0-alpha.12`. `--version` is the same command.

## help

```sh title="Shell"
flight-manual help
```

Prints the usage to the standard output, with the exit code 0. `-h` and `--help` are the same command. `flight-manual COMMAND --help` (or `-h`) prints the usage line of `COMMAND` and the text about it.

A flag that the program does not know is an error with the exit code 2. The standard error has the error and then the usage:

```text title="Output"
flight-manual: unknown flag --nosuchflag
usage: flight-manual COMMAND ?arguments?
```

A flag that a command does not know gives the name of the command and the usage line of that command, such as `flight-manual: build: unknown flag -x`. In the usage, `?...?` marks an optional part.

## check

```sh title="Shell"
flight-manual check ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict?
```

Runs the build in memory, with each check of [The checks](checks.md), and writes no file. It prints each warning with its file, and with its line for a Markdown page, and then the count. `-site`, `-root`, and `-style` are the same as for `build`.

```console title="Shell"
$ flight-manual check
flight-manual: warning: docs/index.md:5: the heading h3 "Deep" skips a level after h1
checked 4 pages: 1 warning
```

| Exit code | Meaning |
|---|---|
| 0 | No error, and no warning with `-strict`. |
| 1 | The site has a fault, or a warning with `-strict`. |
| 2 | The command line has a fault, or the site file does not exist. |

## search

```sh title="Shell"
flight-manual search ?-meaning|-keyword|-complete? ?-k N? ?-weight W? OUT QUERY
```

Searches the built site in the folder `OUT` as the search panel does, and prints the best `N` results (default: 10) as JSON. It reads `search.json`, `search.txt`, and `meaning.json` of `OUT`, and runs the engine and the model of the panel (`web/find.tcl` and `web/meaning.tcl`).

| Option | What it does |
|---|---|
| none | The engine and the model, merged as in the panel. Each object has the keys `page`, `anchor`, `title`, `kind`, `group`, `line`, `score`, and `model`. |
| `-meaning` | The model alone. Each object has the keys `kind`, `page`, `anchor`, `title`, `score`, and `why` ([Ranking by meaning](../guides/search.md#ranking-by-meaning)). |
| `-keyword` | The engine alone. `meaning.json` is not necessary. |
| `-weight W` | The weight of the model, from 0 to 1, in place of the weight of `meaning.json`. |
| `-complete` | The best `N` completions of the text after the filters of the query, one on each line: the titles of the results of the filters (the titles that start with the text first, then the typo matches), the filters for the start of the name of one, or the groups of the menu for `in:`. `meaning.json` is not necessary. |

A query can have filters, as in the panel: `command:lsort` (a kind of the index, or a short form such as `cmd:`, `opt:`, `sub:`), `in:reference` (a group of the menu), and the filters of the site ([Search](../guides/search.md#filters)).

```console title="Shell"
$ flight-manual search -meaning -k 1 _site "lsrch"
[{"kind":"command","page":"reference/lsearch/","anchor":"","title":"lsearch","score":1.000,"why":["typo: lsrch→lsearch","lsearch"]}]
$ flight-manual search -complete -k 3 _site "sub:string ma"
string map
string match
```

| Exit code | Meaning |
|---|---|
| 0 | The results are on the standard output. |
| 2 | The command line has a fault, or a file of `OUT` does not exist. |

Next: [The site file](site-file.md).
