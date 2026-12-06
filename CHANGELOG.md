# Changes

## v0.1.0

The first version: a docs site from a folder of Markdown files.

- The menu of the beetlebug projects comes from one source: each page of the style `beetlebug`, of the docs site, and of the ztcl and ztk sites loads `https://beetlebug.org/kit/menu.js`, which puts `menu.html` of the site kit in the menu. The header keeps a short menu, the home link and the link of the site, for a page with no script. A new project goes in the menu of all sites with no change here.
- The search of the panel is a search engine in Tcl (`web/find.tcl`), in the WebAssembly build of ztcl, with a wide field at the center of the top bar. It finds a word by a prefix, a typo of one or two edits, its stem, a synonym, and a part of a command name, and ranks with BM25 over the text of each page, with an exact name first. A result shows a snippet of its page with the match marked. The index has format 3 (counts, lengths, stems, synonyms, and data), and `search.txt` has the text of each page. The plugin hooks `search` and `searchext` add entries, synonyms, and hooks of the query, the ranking, and the preview of each kind of result. The site keys `wasm` and `synonyms`. `tools/search-quality.tcl` checks the first results of the queries of `tests/quality/` in CI. The ztcl site turns it on, with a preview of a command that shows its example and the result. The drop-down in JavaScript (`panel js`) is gone.
- The sizes of the beetlebug sites: the style `beetlebug` and the docs site take the frame, the side margin, the width of the text, the body text, and the headings from the size properties of the site kit (`--wrap`, `--gutter`, `--measure`, `--fs-body`, `--fs-h1` and the others). A click from another beetlebug site moves nothing. `style/site/sizes.css` sets them on the docs site, after the colors.
- The hook `page` of a plugin: it changes the whole HTML of a page, after the templates. The ztcl site uses it to mark the link Reference in the header of the pages of the command reference.
- The hook `nav` of a plugin: it changes the HTML of the menu of a page. The ztcl site uses it for the commands of the reference in the menu. The ztcl site now builds the docs of ztcl, with the pages, the header, the footer, the links of the reference, the icon of the PDF, and the unreleased entries of the changelog of the last build of `tools/build-docs.py`.
- The docs site has the header of the beetlebug site kit in `style/`: the menu of the beetlebug projects, the links of the site, and the theme button (Auto, Light, or Dark). `style/kit/` is a copy of the kit. The colors are the palette of `modern`, and the search field is at the top of the menu.
- The PDF output (`pdf` in the site file): a book of the pages of the menu, with the front matter, the contents, a part for each group, and a chapter for each page, and a PDF of each page, set with `ztcl::typeset` in IBM Plex. Each page links its PDF and the book, and the build checks the structure of each PDF. The docs site has its book.
- The entries of the index of the search (format 2): each command, option, subcommand, guide page, and heading, with its kind, its anchor, and one line of text. The site key `reference` reads a command reference in the format of ztcl as data, the site key `kinds` sets the order of the kinds and adds kinds, and the page key `entry` gives the kind of a page.
- The panel of the search field (`panel 1`): the best results drop down while the reader types, in groups (`groups`), with an exact command name first. Up, Down, Enter, Escape, `/`, and Ctrl+K or Cmd+K. The panel is a Tcl script that runs in the WebAssembly build of ztcl, with only the capabilities `dom` and `event`, and loads on the first use. The page keys `kind` and `usage`, and the site key `ztcl`. The docs site turns it on.
- The logo of Flight Manual in `brand/`: an open book with a gold light along its spine, the icons, the social picture, and the tool that writes the SVG files. The docs site and the README show it, and the style `modern` has its icon. The site keys `logo`, `icons`, and `image`, and the slot `{{logo}}`.
- The site key `parts details`: each part of a group of the menu is a closed group of its own, as in the old ztk site, and the page key `open` opens the group of a page that is not in the menu. The ztk site uses both, and its menu is the same as before.
- The key `html` of the site file: `html keep` writes the raw HTML of a page as HTML. The default `escape` writes it as text.
- `flight-manual check`: the checks of a build with no output folder. A warning of a Markdown page names its line. The help text has no `pdf` until it exists.
- `flight-manual serve`: the site in memory on 127.0.0.1, built again after each change, and the page in the browser loads again. `build -watch` builds again after each change.
- The site of ztk in `sites/ztk/`, and its compare with `tools/build-docs.py` of ztk.
- The page key `within`: the menu shows the page only on the pages below a path.
- The site of Hangar Floor in `sites/hangar-floor/`, and its compare with `tools/build-site.tcl` of Hangar Floor.
- The compare explains a link to `index.html` that is `./` in the new site, and the skip link.
- The project files: README, CONTRIBUTING, SECURITY, PROCESS, AGENTS, WRITING, DISCUSSIONS, the forms of the discussions, and CI.
- `flight-manual help` and `flight-manual version`.
- `flight-manual build`: a site of plain pages from a folder of Markdown files and a site file, with the page template of a style, the title and the meta description of each page, the links between pages, the anchors of the headings, and the copied assets. Each dead link and each missing anchor is an error.
- The built-in style `modern`, and the example `examples/basic`.
- The menu in groups and parts, the table of contents of a page, and the links to the previous and the next page.
- The highlight of code in Tcl, the shell, Zig, and JSON, the admonitions of GitHub, and tables that scroll on a narrow screen.
- Search with no server: an index made at build time (`search.json`), the search page `search/`, and the form of the slot `{{search}}`.
- Plugins: Tcl files of a site that run in a safe child interpreter, with the hooks `pages`, `source`, `fence`, `link`, `html`, `head`, and `files`. The key `allow file` gives them the files of the source folder.
- `build -root DIR`, the keys `repo`, `branch`, `summary`, `plugins`, and `allow`, `sitemap.xml`, and `llms.txt` and `llms-full.txt`.
- The ztcl docs site in `sites/ztcl/`, and `tools/compare-sites.tcl` and `tools/compare-ztcl.sh`, which compare it with the build of `tools/build-docs.py` of ztcl.
- The docs site of Flight Manual, built by Flight Manual (`site.fm`, `.github/workflows/docs.yml`), the user pages Install, A first site, Deploy to GitHub Pages, and Move from another generator, and a release workflow for Linux on x86_64.
- The icon of a style (`favicon.svg`, `favicon.png`, or `favicon.ico`), and an icon for the style `modern`.
- `tests/browser.mjs`: a check of a built site in a headless Chromium, which CI runs on the docs site.
- The docs in four parts: Start, Guides, Reference, and Explanation, with the pages What Flight Manual is, Write the pages, Give a site its look, Search, Check a site, Extend a site with a plugin, and How a build works.
- Six examples in `examples/`, built and compared in CI: basic, readme, commands, api, plugin, and style, with the page Examples and pictures from `tools/example-shots.sh`. The reference has an example for each key, slot, and hook, and an entry for each error of the build.
- The section Write good documentation: the voice, the page, reference and examples, a review checklist, and instructions for an agent, with the templates of `templates/`.
- `tools/compare-sites.tcl -url URL` counts the link differences that Flight Manual makes on purpose (a full URL of the site as a relative link, and a bare URL as a link) apart from the rest, and exits with 1 for a difference of another kind.
- Fixes of the docs from a reader test: a page outside the folder `docs`, the default page path, a label with the default path, an asset of one file, the output folder, and the form of a warning with `-strict`.
- The built-in style `beetlebug`: the look of the docs sites of ztcl and ztk. The ztcl site of `sites/ztcl/` has the same pixels as the site of `build-docs.py` on 9 of 10 pages, and the key `class` of a page gives the class of its `<body>`.
- The checks of a build: the alternative text of each picture, the levels of the headings, and the contrast of the colors of the style give warnings, and `build -strict` makes them errors.
- A light and a dark theme in `modern`, and `tools/contrast.tcl`, which checks the contrast of each pair of colors of a style sheet.
