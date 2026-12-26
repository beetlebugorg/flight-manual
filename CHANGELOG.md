# Changelog

## Unreleased

### Added

- Color for code in 18 languages in place of four. C, C++, Go, Rust, Python, JavaScript, TypeScript, YAML, TOML, HTML, CSS, SQL, Markdown, and diffs are new. The classes of the spans stay, so a style of today still works. New ones are `tok-f` for a function, `tok-t` for a type, and `tok-a` and `tok-d` for the lines of a diff (#234).
- Color for the commands of a session, such as `% puts hi` in a `tcl` block or `$ ls` in a `console` block. The prompts are soft and stay out of a copy, and the results are plain (#234).

### Changed

- The build needs ztcl 1.0.0-beta.30 or later, for `ztcl::highlight`.
- A variable in a string has its own color, and a type of Zig has one (#234).

### Fixed

- A link to a page of the key `skip` of `pdf` goes to that page on the web. It was an unknown link, which a build with `-strict` refuses.
- The style `beetlebug` shows the colors of code. It had no rule for them, so each code block was plain (#234).
- A page that prints from a dark screen has dark text on white paper, in each built-in style. In `book`, `manual`, and `swiss` the text was nearly white, and in the others a pale gray when the browser prints no backgrounds. The check of the contrast now sees such a fault in a style of your own: give the dark colors with `@media screen and (prefers-color-scheme: dark)` (#234).
- The check of the contrast reads each `:root` block of a style. It read only the first one, so it did not see a color that a later block changes.
- The search has code as it stands. The index had a space at each colored part, such as `"pad" }}` for `"pad"}}`.

## v1.0.0-alpha.12 (2026-12-25)

### Added

- The key `cover` of `pdf`: a PNG or a JPEG that is the first page of the book and fills it, such as `cover {book/cover.png}`. A book had no cover. In a book with right and left pages a blank page follows the cover. A book for the screen, with `recto 0` in `pdf.style`, starts its contents right after the cover: the half title and the title page say what the cover says, so they stay only with a `license`, whose line is on the copyright page.
- The key `skip` of `pdf`: a list of pages that are not in the book and have no PDF of their own, such as `skip {docs/index.md}`. A landing page of raw HTML came out as pages of markup.
- An SVG with a picture or a style sheet inside goes into the PDF as the file `NAME.png`, `NAME.jpg`, or `NAME.jpeg` beside it, and the build warns when there is none. The book drew such an SVG as black boxes.
- A WebP picture of a page goes into the PDF as the file `NAME.jpg`, `NAME.jpeg`, or `NAME.png` beside it. The book cannot read WebP, so a site with WebP pictures had a book with no pictures.

## v1.0.0-alpha.11 (2026-12-20)

### Added

- The site key `code_languages`, such as `code_languages {zig Zig c C}`, and the slot `{{code-lang}}`: the reader picks the code language of the examples for the whole site. A group of tabs with a label for each language opens the tab of the choice, an element with `data-code-lang` shows only for its language, and the choice stays from page to page in `localStorage`. With no script, a page shows the default. The search marks each entry of one language with its name. The keys `languages` and `lang` stay for the spoken language of the pages ([Code language](docs/guides/code-language.md)).

### Changed

- The results of the other sites of `search_also` join the groups of this site (Commands, Guides, Options, Sections, Text), ranked by score with the results of this site. A row of another site shows the name of its site. The groups "In NAME" and their rows "N more in NAME" are gone.

### Fixed

- The check of a PDF made a copy of the file for each object and ran regexps on all of the file. It now reads only bounded parts of the file: on a site of 60 pictures of 0.5 MB, the check takes 90 thousand compute units in place of 8 million (#230).

## v1.0.0-alpha.10 (2026-12-19)

### Fixed

- The keys of the search for a screen reader (`fm-help`) showed as text over the top bar on a site with a style of its own: `panel.css` hides them on each style.

## v1.0.0-alpha.9 (2026-12-19)

### Added

- The site key `glyph` and the slot `{{glyph}}`: the style `beetlebug` shows the glyph of the brand, such as `tcl`, in a box before the title in the top bar (#208).
- The site key `siblings` and the slot `{{siblings}}`: the style `beetlebug` shows a link to each sibling site, such as `ztk`, before the GitHub mark in the top bar (#209).
- The site key `footer` and the slot `{{footer}}`: the links of the footer of the style `beetlebug`, with the links of `links` when the key is not there. The key `license` can have groups of three, a label, a name, and a URL, such as the license of the code and the license of the docs, each name a link to its license (#210).
- A line `URL "" LABEL` of the list of pages is a menu item that goes to another site, such as the releases of a project. It has no page, no search entry, and no PDF chapter (#211).

- The site keys `imagesize` and `imagealt`: with the key `image`, a page has the tags `og:image:width`, `og:image:height`, and `og:image:alt` (beetlebugorg/ztcl#2109).
- The style `beetlebug` has the grip of the menu: a handle on the right edge of the menu at a width of 960 pixels or more sets its width, and the page keeps the width (beetlebugorg/ztcl#2109).

### Changed

- The search ranks a nested command name: the words of a query that are the last parts of a name with `::`, such as `usb request` for `web::usb::request` or `train bpe` for `ztcl::train::bpe`, count as the exact name. A query with `::`, such as `web::`, matches no title without `::`, so the commands come first. A section of a changelog comes after the commands and the guides, unless the query is its title (#231).

- A screen reader reads each option of a command row of the search panel as "option -file, writes the PDF to this file": the name of the option and its summary in the reference. The search has an entry for each option of a subcommand of the reference, as for the options of a command (#228).
- A screen reader reads a result row of a command in the search panel as a sentence: the name, the kind, the description of its page, and the usage line in words ("optional dash file with file"), not the `?` marks of the usage line (#227).
- `templates/repo/` takes issues with forms in place of Discussions: ISSUES.md (was DISCUSSIONS.md) and the forms Bug, Idea, and Question in `.github/ISSUE_TEMPLATE/`. `settings.md` turns Discussions off.

### Fixed

- In the PDF of one page, each link to another page goes to that page on the site, at the `url` of the site file. Before, each such link was an unknown link target, so `build -strict` failed on a site whose pages link to each other (#229).
- With VoiceOver, the search field keeps the focus while the user types: the first result is marked, but it is not the active option until a key of the list. A screen reader hears the count of results, the first title, and the keys of the search (#226).
- A long code span in a table cell wraps at its spaces. Before, the table grew wider than the page (#225).

## v1.0.0-alpha.8 (2026-12-09)

- A second Escape in the empty field of the panel gives the focus back to the element that had it before, as the docs say. It gave the error `can't read "field"` and kept the focus in the field. `tests/browser.mjs` checks it.
- The search shows the code of the programming language of the page (ztcl#2050). The hook `search` gives the data of an entry in more languages with the key `langs`, and the language of `data` with the key `lang`. The panel reads `data-lang` of `<body>`: the pane and "Run it here" show the code of that language, and a note when an entry has no example in it. The pane of a command shows its example after the part of its page.
- The search can also search other sites of Flight Manual. The key `search_also` of the site file names each site and its URL. After the first query, the panel fetches `search.json` of each site, and shows its results in a group "In NAME" after the groups of this site. The search page shows the same groups with all their results. A fetch that fails drops that site with no error.
- A result of another site shows a snippet of the text of its page, with the match marked. The panel fetches `search.txt` of a site when a query first shows a result of that site.
- `flight-manual COMMAND --help` and `-h` print the usage of the command and exit 0. An unknown flag prints `flight-manual: unknown flag FLAG` and the usage, and exits 2, as ztcl does. `tests/help.sh` checks the form in CI.
- `tools/kit-check.tcl` compares the copy of the site kit in `style/kit/` with https://beetlebug.org/kit/, in CI on each push and once each day. The edits of Flight Manual in the copy are in blocks `local: start` to `local: end`, and the check skips them.
- The README has the sections of the other projects: a bold line, the Docs link, Install, Example, Documentation, Status, Contributing, Contact, and License. Each version section of this changelog has its date, and the release reads `## vVERSION (YYYY-MM-DD)`.
- `templates/repo/` has the shared file set of a project: WRITING.md, CONTRIBUTING.md, DISCUSSIONS.md, SECURITY.md, CHANGELOG.md, README.md, the three discussion forms, the issue config, and `settings.md` with the repository settings. The shared text of each file is between the lines `shared: start` and `shared: end`, with `{NAME}`, `{REPO}`, and `{LICENSE}` for the project.
- `tools/repo-check.tcl ROOT` compares a repository with `templates/repo/`: the files, the shared text, the headings of the changelog, and with `-github OWNER/REPO` the settings. [Check a site](https://beetlebug.org/flight-manual/guides/check/) has the job of CI for a repository.
- A group of the list of pages can be numbered: `group {Everyday tasks} numbered`. The pages of all numbered groups have one count, the menu shows the number before the label, and the pager says "Go to N" and the label.
- Each build writes `404.html` at the top of the output, with the page template, the menu, and the search field. Each of its links and assets has an absolute URL from the key `url`. The key `notfound` gives a Markdown file for its text.
- The built-in style `beetlebug` has the look of the docs sites of ztcl and ztk: the header of the beetlebug site kit, the page of ztcl, and the fonts Inter and IBM Plex Mono (SIL Open Font License 1.1). A number of a numbered group is in a column before the label of the menu.
- The style `beetlebug` has the theme button of the site kit: Auto, Light, or Dark, stored in `localStorage` under the key `beetlebug-theme`, the key of each beetlebug site. A script in the head sets the theme before the first paint.
- The key `links` of the site file gives the links of the top bar and the footer, and the key `license` the name of the license, with the slots `{{links}}` and `{{license}}`. The style `beetlebug` shows the links in a bar under the header, at the top of the menu on a phone, and in the footer after Home, with `TITLE · LICENSE` at the left of the footer. The link to the page itself has `aria-current="page"`.
- The style `beetlebug` has a `pdf.style`: Inter for the text and the headings, IBM Plex Mono for the code, and the Ember colors of its web pages. The book of this site is in it, and the picture of the book on the page "Make a PDF book" is new.
- The project menu of the style `beetlebug` and of `style/kit/` ends above the bottom of the part of the window that shows, also on a phone whose browser bars come and go (`100dvh`), and scrolls inside.
- The key `redirects` of the site file keeps the old links of a site that moved: for each pair of an old path and a page file or a URL, the build writes a page at the old path that sends the reader to the new page. The new example `redirects` has four.
- `flight-manual build -time` prints the seconds of each phase of the build (the site file, the plugins, the read, the Markdown, the checks, the PDFs, the templates, the search, the meaning model, and the write) and the 10 slowest pages. A run with `ztcl --tclsh main.tcl` needs `--allow clock`.
- The build calls the hooks of a plugin through an alias into its safe interpreter, with no copy of the page as text: the build of the ztcl site is 15% faster. `serve` and `build -watch` free the plugins of the last build.
- The build writes only the files of `OUT` whose bytes change. A second build of the ztcl site into the same folder writes in 0.9 s, from 10 s on Windows.

## v1.0.0-alpha.7 (2026-12-09)

The seventh alpha. The search panel shows the whole preview of a command again.

- The search panel reads the variables of `fm::find` by their full names. In ztcl at Tcl 9.1, the preview of a command stopped after its usage line, with no description, example, or options.
- The output of `web/panel.tcl`, such as the error of a preview, goes to the console of the browser.
- A test finds a variable with a relative namespace name in `web/*.tcl`.

## v1.0.0-alpha.6 (2026-12-09)

The sixth alpha. The action reports the build in GitHub Actions.

- In GitHub Actions, the build step of the action makes each warning `FILE:LINE: TEXT` an annotation of that line. It ends with one line of numbers: the pages, the PDFs, the files, the size, the warnings, and the time. The summary of the job gets the same numbers in a table, with the list of warnings.
- Each step of the action has a name, so the log of a run says what each step does.

## v1.0.0-alpha.5 (2026-12-07)

The fifth alpha. The tag v1.0.0-alpha.4 has no release: its check of the changelog failed. Flight Manual knows no project site, the search page goes through the hook `page`, and the search panel closes when the field loses the focus.

- The ztcl site is no longer in Flight Manual: its site file, pages, style, and plugin are in the ztcl repository. Flight Manual has no project of its own in `sites/`, other than Hangar Floor.
- The search page goes through the hook `page` of a plugin, as each other page does. A plugin that fills the header of each page, such as the sub-bar of links of the ztk site, fills the header of the search page too.
- The search panel closes when the field loses the focus, or on a click outside the field and the panel. The handler of these events failed with `can't read "field"`, so the panel stayed open, and Escape did nothing until a click in the field again. `tests/browser.mjs -panel` checks a click on the text of the page, a click on a link, and a move of the focus to a link.

## v1.0.0-alpha.3 (2026-12-07)

The third alpha. The top bar has the search field in the center, the links of the site in a sub-bar, and the GitHub mark.

- The ztcl site (`sites/ztcl/`) reads the links of its sub-bar from `docs/site/kit/links.tsv` of the ztcl checkout, in the order of that file, on each page and on each page of the site kit. ztk has the same file. A ztcl checkout with no such file keeps the old links. The plugin writes `try/` only when the checkout has `docs/site/try/index.html`.
- The slot `{{repo}}`: the GitHub mark as a link to the key `repo` of the site, with the name "GitHub", when `repo` is a repository on github.com. Each built-in style has it at the right of the top bar. The header of the site kit has it between the site flip and the theme button, in place of the text link GitHub of the sub-bar. A plugin gets the same link with `fm::repolink`.
- The name of the site in the top bar keeps its descenders. Its line was the height of the font, and the clip of a long name cut the bottom of g, j, p, q, and y. `tests/browser.mjs -bar` checks that the text box of the brand is inside each box that clips it.
- The search field is at the center of the page in each built-in style and in the header of the site kit, with the same width, height, and top offset on each site. The two side columns of the top bar have the same width, so the brand and the controls do not move the field. Below 1200 px the field gets narrower first. Each page keeps the place of the scroll bar (`scrollbar-gutter: stable`), so a short page and a long page have the same center.
- The header of the site kit (`style/`, `sites/ztcl/`) has two bars. The top bar has the brand at the left, the search field in the center, and the site flip and the theme button at the right. A sub-bar of 34 px under it has the links of the site in the center, in a smaller font. Both bars stay at the top of the page. On a screen of 720 px or less, the header is one bar as before.
- `tests/browser.mjs -bar URL`: checks the place of the search field and of its panel, the sub-bar, the overlap of the parts of the top bar, the horizontal scroll at 320 and 390 px, and the order of Tab in the header.
- "Make a widget" makes a group box (`labelframe`), a frame, and a separator, and knows each option of each.
- The search build is about 10 times faster on a site with long code blocks, such as the ztk site. A regexp with a capture group over a long match made each later regexp of ztcl slow (ztcl#1859). The output is the same. CI checks the memory and the time of a build with the search on a made site of 600 pages (`tools/build-limits.tcl`).
- "Make a widget" makes a progress bar, and knows each option of a slider and a progress bar.
- "Make a widget" makes a dropdown (`ttk::combobox`) and a listbox, and knows each option of a check box, a radio button, a dropdown, and a listbox.

## v1.0.0-alpha.2 (2026-12-07)

The second alpha. The release has the GitHub Action of `action.yml`, and the search panel has filters as pills and completion in the field.

- The search is faster. The engine tests a flag in place of the text of a dict for each page, and makes the pattern of a query of one or two letters one time. The model of the ranking by meaning does not run for a query of one or two known words with results. In the WebAssembly panel at 4x CPU, the median key on the ztcl site goes from 137 to 77 ms.
- A search field of a page (`data-fm-filter`): a field of the panel, with first pills such as `command:`, that also hides the rows of a list of the page that are not results. The index of the reference of the ztcl site uses it in place of its own filter.
- "Make a widget" makes a text area (`text`) and a spinbox, and knows each option of an entry, a text area, and a spinbox.
- "Make a widget" knows each option of a button and a label: the option table `lib/text2ui/options.tcl` has the options of each widget command of ztk, with the English of each option. Rules take the option words out before the model reads the request. The code uses ttk by default, and the classic widget when a request asks for it. A chip shows what each word does. `text2ui.tcl coverage` checks that each option has an English, a train phrase, a frozen case, and a chip.
- The files of the ztk site (`sites/ztk/`) and its check `tests/ztk-sheet.tcl` moved to the ztk repository (`docs/site/fm/`, `tools/site.tcl`, `tools/site-sheet.tcl`). ztk builds its site with Flight Manual at a pinned commit.
- `sitemap.xml` lists the pages that a plugin writes with the hook `files`, such as a landing page: each `index.html` with a `<title>` that is not a redirect.
- The GitHub Action of `action.yml`: `uses: beetlebugorg/flight-manual@VERSION` downloads the program of the release for the runner, checks it against `SHA256SUMS`, keeps it in the cache, and builds the site, with the inputs `version`, `site`, `out`, `args`, `check`, and `archive`. A release with no `-` in its version moves the major tag, such as `v1`. The guide "Deploy to GitHub Pages" has the workflow of a site.
- Filters in the search field: `command:lsort`, `opt:-u`, `in:reference`, and the filters of a site (`fm::find::filter`). A filter becomes a pill in the field. The field completes the text from the filter, as gray text that Tab or Right accepts. The URL of the search page keeps the filters. `flight-manual search` takes the same filters, and `flight-manual search -complete` gives the completions.

## v1.0.0-alpha.1 (2026-12-06)

The first release: a docs site and a PDF book from a folder of Markdown files and one site file. The program is one file with the Tcl runtime of ztcl in it, for Linux and macOS on x86_64 and arm64. This is an alpha: the keys of the site file, the slots of a template, and the hooks of a plugin can change before 1.0.0.

### The program

- `flight-manual build OUT`: a site from a folder of Markdown files and a site file, with the page template of a style, the title and the meta description of each page, the links between pages, the anchors of the headings, and the copied assets. Each dead link and each missing anchor is an error. `-strict` makes each warning an error, and `-root DIR` sets the source folder.
- `flight-manual check`: the checks of a build with no output folder. A warning of a Markdown page names its line.
- `flight-manual serve`: the site in memory on 127.0.0.1, built again after each change, and the page in the browser loads again. `build -watch` builds again after each change.
- `flight-manual search ?-meaning|-keyword? OUT QUERY`: the search of the panel on a built site, with the results as JSON.
- `flight-manual help` and `flight-manual version`.
- The option `-style` of `build`, `serve`, and `check` replaces the key `style` of the site file.

### Pages

- The menu in groups and parts, the table of contents of a page, and the links to the previous and the next page. The site key `parts details` makes each part of a group a closed group of its own. The page key `open` opens the group of a page that is not in the menu, and the page key `within` shows a page in the menu only on the pages below a path.
- The highlight of code in Tcl, the shell, Zig, and JSON, the admonitions of GitHub, and tables that scroll on a narrow screen.
- A fenced code block can have a title: `title="site.fm"` shows "File: site.fm", and the titles `Shell`, `Output`, and `Folder` show as they are. Each built-in style shows it as a label or a tab of at least 12 px, and the PDF shows it above the block. The build warns about a block of a site file with no title.
- A heading h2 to h4 with an id has a link to its own anchor, at the end of the text. It shows when the pointer is over the heading or the link has the focus, and always on a screen with no hover. The search index, the table of contents, and the PDF do not have it.
- The key `html` of the site file: `html keep` writes the raw HTML of a page as HTML. The default `escape` writes it as text.
- `sitemap.xml`, `llms.txt`, and `llms-full.txt`.
- The site keys `repo`, `branch`, `summary`, `plugins`, `allow`, `logo`, `icons`, and `image`, and the slot `{{logo}}`.
- The site key `preload` lists files of the first view, such as fonts. With `panel 1`, the pages preload the files of the search panel with a low priority.

### Styles

- Four built-in styles. `modern` has a top bar that stays in view, a light and a dark theme, a tint for the current page, and a color for each kind of admonition. `manual` is a technical reference manual of the 1950s, with numbered sections, form tables, and notes in the margin. `swiss` is the International Typographic Style. `book` is a serif for long reading. The page "The style gallery" shows each style on the sample site `examples/styles`.
- A site can give a style folder of its own with its templates and style sheets, also outside the folder of the site file. A style can have an icon (`favicon.svg`, `favicon.png`, or `favicon.ico`).
- `tools/contrast.tcl` checks the contrast of each pair of colors of a style sheet.

### Search

- An index made at build time (`search.json`), the search page `search/`, and the form of the slot `{{search}}`. The search needs no server.
- The index has an entry for each command, option, subcommand, guide page, and heading, with its kind, its anchor, and one line of text. The site key `reference` reads a command reference in the format of ztcl as data, the site key `kinds` sets the order of the kinds, and the page keys `entry`, `kind`, and `usage` give the kind and the usage line of a page.
- The panel of the search field (`panel 1`): the best results drop down while the reader types, in groups (`groups`), with an exact command name first. The engine is in Tcl (`web/find.tcl`) and runs in the WebAssembly build of ztcl. It finds a word by a prefix, a typo of one or two edits, its stem, a synonym (`synonyms`), a short form of a name (`lsrch` for `lsearch`), and a part of a command name, and ranks with BM25. A query of one or two letters shows the names that start with them, and a name of more words that the query starts comes first (`canvas creat` gives `canvas create`).
- The panel shows a snippet of each result with the match in bold, and a pane with a part of the page of the selected result: the description, the usage, the options, and the examples of a command, or the section of a match. The keys: Up, Down, Home, End, Page Up, Page Down, Tab, Enter, Ctrl+Enter, Escape, `/`, and Ctrl+K or Cmd+K. The panel stays inside the window.
- With `panel 1`, the search page is the panel as a full page: all the results in their groups with counts, the line "Did you mean" for a typo, the pane as a column at the right on a wide screen, the keys of the panel, and the query in the URL. A query that reads as a question gets an answer card: the best section by meaning, with the reasons.
- The search page has a strip above the list for an extension of the site (`fm::panel::onShow`, `fm::panel::strip`, and `fm::panel::pick`). The pane of a command can have the box "Run it here": the first example in a field to change and run, in a safe child interpreter with a compute limit (`fm::panel::runHere`).
- The plugin `fm:web/text2ui/plugin.tcl` adds "Make a widget" to the panel and to pages (fence `make-widget`): a request in words gives ztk code, the live widget, and the JSON. The lamplighter walks in and lights the widget, and with prefers-reduced-motion the widget fades in.
- The ranking by meaning (`meaning`, on with `panel 1`): the build trains a model of the text of the site (word2vec on the tensors of `ztcl::tensor`), with the same bytes on each build, and writes `meaning.json`. The model fixes typos that the engine does not find and answers questions in plain words. The build keeps the model in `.fm-cache/` by the SHA-256 of its inputs. `meaning 0` turns it off.
- The plugin hooks `search` and `searchext` add entries, synonyms, and scripts of the panel.
- `tools/search-quality.tcl`, `tools/meaning-quality.tcl`, and `tools/meaning-all.tcl` check the first results of fixed queries and of queries made from the index of a site.

### PDF

- The key `pdf` of the site file: a book of the pages of the menu, with the front matter, the contents, a part for each group, and a chapter for each page, and a PDF of each page, set with `ztcl::typeset`. The build checks the structure of each PDF, keeps the PDFs in a cache, and sets them on threads. `serve` and `build -watch` write them too.
- The PDF has the look of the style of the site: the file `pdf.style` of a style folder gives the fonts, the sizes, the colors, and the form of the headings, the tables, the code blocks, and the folios. Each built-in style has one. With a ztcl that is older than the keys of the look, the error of the PDF says to update ztcl.
- The link to the PDF of a page is a document icon with the word PDF at the right end of the first heading. The start page links the book (slot `bookpdf`). The key `pages` of `pdf` turns off the PDF of each page.
- The ranking by meaning gives an option or a section the rank by meaning of its page, so a question that the engine answers with an option keeps it near the top. `tools/meaning-all.tcl` makes a question only from a description that starts with a verb. The floors of CI have a margin under the measure on the live index.
- A name of more words that the query starts comes first: `canvas creat` gives canvas create, not canvas. On the ztk site, the right first result for a name less its last letter goes from 39% to 100%.

### Plugins

- A plugin is a Tcl file of a site that runs in a safe child interpreter, with the hooks `pages`, `source`, `fence`, `link`, `html`, `nav`, `head`, `page`, `files`, `search`, and `searchext`. The key `allow file` gives a plugin the files of the source folder, and a path `site:PATH` of `fm::read`, `fm::files`, and `fm::kind` is below the folder of the site file. The command `fm::searchparts ROOT` gives a plugin the search field and the lines of its head, for a page of the hook `files`.

### Checks

- The alternative text of each picture, the levels of the headings, and the contrast of the colors of the style give warnings, and `-strict` makes them errors.
- `tests/browser.mjs` checks a built site in a headless Chromium: the light, the dark, and the phone view, the keyboard, the search, and no console error or failed request.

### Docs

- The docs in four parts: Start, Guides, Reference, and Explanation, built by Flight Manual. The reference has each command, each key of the site file, each slot of a template, and each hook of a plugin with an example, and an entry for each error of the build.
- The section Write good documentation: the voice, the page, reference and examples, a review checklist, and instructions for an agent, with the templates of `templates/`.
- Seven examples in `examples/`, built and compared in CI: basic, readme, commands, api, plugin, style, and styles.
- The logo of Flight Manual in `brand/`.

### The release

- An archive for each platform (`x86_64-linux`, `aarch64-linux`, `x86_64-macos`, `aarch64-macos`) with the program, the licenses of Flight Manual and of ztcl, and `SHA256SUMS`. A tag `vVERSION` runs `.github/workflows/release.yml`, which also writes the formula of the Homebrew tap: `brew install beetlebugorg/tap/flight-manual`.
