# The site file

The site file, `site.fm` by default, names the pages and the look of a site. It has the form of `ztcl.project`: one key and its value on each line. A value in braces can go on more lines. A line that starts with `#` is a comment.

```title="site.fm"
format  1
title   Basic
url     https://example.com/basic/
description {A small site of Flight Manual.}
assets  {docs/images images}
pages {
    group Start
    docs/index.md
    docs/install.md
    group Guide
    docs/guide/first-site.md  guide/first-site/  "A first site"
}
```

A key that is not in this list is an error. A key can be in the file one time.

The paths of the keys `docs`, `assets`, and the pages are relative to the source folder: the folder of the option `-root` of `build`, or the folder of the site file. The paths of `pages` (a file), `style` (a folder), and `plugins` are relative to the folder of the site file.

## The keys

| Key | Value | Default |
|---|---|---|
| `format` | `1`. It must be the first key. | none: the key must be there |
| `title` | The name of the site. It is the text of the link to the start page, and the end of the title of each page. | none: the key must be there |
| `url` | The URL of the site, with `http://` or `https://` and a `/` at the end. Each page has a canonical link to this URL and its page path. | none: the key must be there |
| `lang` | The language of the pages, for `<html lang>`. | `en` |
| `description` | The meta description of a page with no paragraph. A page with a paragraph has the text of its first paragraph, cut at 160 characters. | empty |
| `docs` | The folder of the pages. With no `pages`, each `.md` file in it is a page. The default page path of a file is its path in this folder. | `docs` |
| `pages` | The list of pages (below), or the name of a file that has the list. A value of one word that ends with `.fm` is a file. | each `.md` file of `docs`, in the order of their paths |
| `style` | The look of the site: the name of a built-in style (`modern`, `manual`, `swiss`, `book`, or `beetlebug`), or a style folder ([Templates](templates.md)). A relative path is relative to the folder of the site file, and can start with `..`. An absolute path stays as it is. The option `-style` of the command line replaces it. | `modern` |
| `search` | The kind of search. `json` (or `1`) is the search page `search/`, the index `search.json`, and the form of the slot `{{search}}`. `0` turns the search off. ([Search](search.md)) | `json` |
| `redirects` | The old paths of a site that moved: pairs of an old path of the output and a target. An old path is a folder that ends with `/`, such as `user/old/`, or a file `.html`, such as `docs.html`. A target is a page file of the site, such as `docs/user/new.md`, or a URL. The build writes a page at each old path, or at `index.html` of the folder, that sends the reader to the URL of the target. An old path that is the path of a page or of another file of the site, or a target that is not a page file or a URL, is an error. ([examples/redirects](https://github.com/beetlebugorg/flight-manual/blob/main/examples/redirects/site.fm)) | none |
| `notfound` | A Markdown file for the text of the page `404.html` at the top of the output, relative to the source folder. The file is not a page of the menu. ([The page not found](#the-page-not-found)) | a heading "Page not found" and a link to the start page |
| `html` | Raw HTML of a page. `escape` writes it as text. `keep` writes it as HTML, also `<iframe>` and `<script>` (no tag filter of GitHub): use it only when each page comes from a person that you trust, because a `<script>` of a page then runs in the browser of each reader. | `escape` |
| `repo` | The URL of the repository of the source folder, such as `https://github.com/NAME/REPO`. A link to a file of the source folder that is not part of the site goes to its page in the repository: `REPO/blob/BRANCH/PATH`, or `REPO/tree/BRANCH/PATH` for a folder. With no `repo`, such a link is an error. | none |
| `links` | The links of the top bar and the footer of a style with the slot `{{links}}`, such as `beetlebug`: pairs of a text and a target. A target is a page file of the site, such as `docs/install.md`, or a URL. A page file that is not a page of the site is an error. | none |
| `license` | The license of the site for the slot `{{license}}`. The style `beetlebug` shows it in the footer after the title. It is one name, such as `BSD-2-Clause`, or groups of three: a label, a name, and a URL or `{}`, such as `license {Code BSD-2-Clause https://example.org/LICENSE Docs {CC BY 4.0} {}}`. A group shows its label, then its name as a link to the URL. | none |
| `glyph` | The glyph of the brand, one word of at most 6 characters such as `tcl`, for the slot `{{glyph}}`. The style `beetlebug` shows it in a box before the title in the top bar. | none |
| `imagesize` | The width and the height of the card image in pixels, such as `imagesize {2400 1260}`. With the key `image`, the page has `og:image:width` and `og:image:height`. | none |
| `imagealt` | The text for a screen reader of the card image. With the key `image`, the page has `og:image:alt`. | none |
| `siblings` | The links to sibling sites in the top bar of a style with the slot `{{siblings}}`, such as `beetlebug`: pairs of a text and a URL, such as `siblings {ztk https://beetlebug.org/ztk/}`. | none |
| `code_languages` | The code languages of the examples of the site: pairs of an id and a name, such as `code_languages {zig Zig c C}`. The first is the default. The reader picks one for the whole site, with the menu of the slot `{{code-lang}}` or with a tab of a group of tabs. It is not the spoken language of the pages ([Code language](../guides/code-language.md)). | none |
| `footer` | The links of the footer of a style with the slot `{{footer}}`, such as `beetlebug`: pairs of a text and a target, as in `links`. | the links of `links` |
| `branch` | The branch of the links of `repo`. | `main` |
| `summary` | The summary of the site for `llms.txt` and `llms-full.txt`. With no summary, the build does not write them. | none |
| `logo` | A file `.svg` or `.png` of the site: the logo. The build copies it to `assets/`, and the slot `{{logo}}` of the built-in styles shows it at 26 px before the name of the site. | none |
| `icons` | Files `.svg`, `.png`, or `.ico` of the site: the icons of the tab and of the home screen. The build copies each to `assets/` and gives each page a link to each one. They replace the icon of the style. The name gives the kind: `apple-touch-icon.png` is the icon of the home screen of a phone, and `favicon-32.png` has the size 32 by 32. | the icon of the style |
| `image` | The picture of the card of a link in a chat or on a social site, as a URL or a path of the site, such as `social.png`. With `image`, each page has the meta tags `og:` of the title, the description, the URL, and the picture, and a large card for `twitter:card`. The build does not copy the file: give it a pair in `assets`. | none: no card |
| `parts` | The form of a part of a group of the menu (`group NAME/PART`). `labels`: the part is a small heading in the group. `details`: the part is a group of its own after the group, with the class `sub`, closed except on a page of the part. A group is then open only on a page of the group that is in no part. | `labels` |
| `plugins` | The plugin files of the site ([Plugins](plugins.md)). A name `fm:PATH` is a plugin of Flight Manual, such as `fm:web/text2ui/plugin.tcl` ("Make a widget", [Text to UI](https://github.com/beetlebugorg/flight-manual/blob/main/docs/dev/text-to-ui.md)). | none |
| `allow` | The capabilities of the plugins: `file` gives them the files of the source folder. | none |
| `panel` | `1` turns on the panel of the search field: the best results drop down while the reader types ([Search](../guides/search.md)). It needs the search. | `0` |
| `meaning` | The model of the words of the panel, for typos and the ranking by meaning: `0` turns it off, and `1` or a dict of the keys `sources`, `weight` (default 0), `steps`, and `synonyms` turns it on ([Search](../guides/search.md#ranking-by-meaning)). It needs `panel 1`. | `1` with `panel 1` |
| `groups` | The order of the first groups of the results of the search, such as `{Commands Guides}`. The other groups follow in the order of the menu. | the order of the menu |
| `search_also` | The other sites of the search: pairs of a name and the URL of the top of the site, such as `{ztcl https://beetlebug.org/ztcl/ ztk https://beetlebug.org/ztk/}`. The panel and the search page show the results of each site in the groups of this site, ranked by score, with the name of the site in the row ([Search](../guides/search.md#other-sites)). A name has letters, digits, `.`, `_`, and `-`. A URL starts with `https://`, `http://`, or `/`, and gets a `/` at the end. It needs `panel 1`. | none |
| `ztcl` | A folder of the source with a newer `ztcl-host.wasm` and `ztcl.mjs` for the panel. | the files of Flight Manual |
| `wasm` | A served folder of the site with its own `ztcl.mjs` and `ztcl-host.wasm` for the panel, such as `playground`. With `wasm`, the build copies no ztcl file, and the browser takes the files that the site loads in other places from its cache. | none: the files of `ztcl` |
| `ztk` | A served folder of the site with the WebAssembly build of ztk: `ztk.js`, `ztk.wasm`, `ztcl.mjs`, and `fonts/`, such as `play`. The panel then runs in `ztk.wasm` and draws live ztk widgets ([Search](search.md)). The build copies no ztcl file. | none |
| `preload` | A list of files of the site that the browser fetches early, as paths from the top of the site, such as `{assets/fonts/Inter-Regular-Latin1.woff2}`. List only the files that the first view of most pages uses. The type of a file comes from its extension: a font gets `as=font` with `crossorigin`, `.wasm` and other data get `as=fetch`, and a module gets `modulepreload`. With `panel 1`, the build also preloads `ztcl.mjs`, `ztcl-host.wasm`, and `search.json` of the panel with a low priority, with the same fetch mode as the loader, so each file has one request. | none |
| `synonyms` | Other words for words of a query, as a dict of a word and a list, such as `{checkbox checkbutton regex regexp}`. A query of the word also finds its other words. ([Search](search.md)) | none |
| `reference` | A folder of a command reference in the format of ztcl, and the folder of its pages, such as `{docs/reference reference}`. Each command, option, and subcommand of the files `.tcl` of the folder is an entry of the index of the search, with the anchor of each option. A file whose name starts with `_` is not read. ([Search](search.md)) | none |
| `kinds` | The order of the kinds of the entries of the search, such as `{command heading}`. The other kinds follow in their default order. A name that is not a kind adds one, for the page key `entry`. ([Search](search.md)) | `command option subcommand guide heading text` |
| `pdf` | The PDF output: the book of the pages of the menu and a PDF of each page, with the keys of [The PDF](#the-pdf). `pdf {}` turns it on with the defaults. ([Make a PDF book](../guides/pdf.md)) | none: no PDF |
| `assets` | Pairs of a source and a folder of the output. A source file goes into the folder: `{docs/guide/bell.png guide}` writes `guide/bell.png`. The files of a source folder go into the folder, with their paths: `{docs/images images}`. Only the pages and the assets go to the output, so a picture next to a page needs a pair too. | none |

## The PDF

The value of `pdf` is a list of keys and values. Each key is optional. A key that is not in this list is an error.

| Key | Value | Default |
|---|---|---|
| `title` | The title of the book, on its title page and in the information of the PDF. | the title of the site |
| `subtitle` | The line under the title on the title page. | none |
| `author` | The author on the title page. | none |
| `publisher` | The publisher at the foot of the title page. | none |
| `edition` | The edition on the copyright page, such as `Version 0.2.0`. | none |
| `pages` | `0` writes no PDF for each page and no link on the pages: only the book. A big site sets it to keep the build short. The PDF of a page is set in parallel, and only when its page changed. | `1` |
| `license` | The license line at the foot of the copyright page. A new line in the text starts a new line. | none |
| `size` | The width and the height of a page in inches, from `3x4` to `12x15`. | `6x9` |
| `skip` | A list of pages, each as in the list of pages, such as `skip {docs/index.md}`. A page of the list is not in the book, and has no PDF of its own and no link to one. It is for a page that a book cannot set, such as a landing page of raw HTML. A page that is not in the list of pages is an error. | none |
| `cover` | A PNG or a JPEG beside the site file, such as `cover {book/cover.png}`. It is the first page of the book and fills it, so give it the shape of the page. In a book with right and left pages a blank page follows it. With `recto 0` in `pdf.style`, a book for the screen, the contents follow the cover at once: the half title and the title page say what the cover says, and they stay only with a `license`. The PDF of one page has no cover. | none |
| `file` | The name of the book at the top of the output, with `.pdf` and no folder. | the title, in lowercase with `-` for each space, and `.pdf` |

```title="site.fm"
pdf {
    title     {Flight Manual}
    publisher beetlebug
    license   {The text of this book is under the license CC BY-NC-SA 4.0.}
    size      6x9
}
```

## The list of pages

The list has one page on each line:

```title="site.fm"
FILE ?PATH? ?LABEL?
```

- `FILE` is a Markdown file, relative to the source folder. It can be outside the folder `docs`, such as `README.md` at the top of a project.
- `PATH` is the page path: `""` for the start page, a folder that ends with `/`, or a file that ends with `.html`. The default is the path of the file in the folder `docs`, with no `.md`, as a folder. `README.md` and `index.md` are the page of their folder. So `docs/install.md` is the page `install/`, and `docs/index.md` is the start page. A file outside the folder `docs` has its path from the source folder: `README.md` is the start page, and `CHANGELOG.md` is the page `CHANGELOG/`.
- `LABEL` is the text of the page in the menu. The default is the first heading of the page. To give a label with the default path, write the path: `docs/install.md install/ "Get it"`.

A word with spaces goes in quotes or braces, as in Tcl. The line `group NAME` starts a group of the menu, and each page after it is in the group. A file or a page path can be in the list one time.

A line `URL "" LABEL`, with a URL that starts with `https://` or `http://`, is a menu item that goes to another site, such as `https://github.com/NAME/REPO/releases "" Releases`. It is in the menu at its place in the list, in its group. It is not a page: it has no output, no entry in the search, no pager link, and no chapter in the PDF.

The line `group NAME numbered` starts a group of numbered pages, as in a gamebook. The pages of all numbered groups have one count from 1, in the order of the list. The menu shows the number before the label of each such page, in a `<span class="num">`. The link of the pager to such a page says "Go to N" and its label, in place of "Previous" or "Next":

```title="site.fm"
pages {
    docs/index.md
    group {Everyday tasks} numbered
    docs/load.md
    docs/print.md
    group Repairs numbered
    docs/nozzle.md
}
```

Here `load.md` is page 1, `print.md` page 2, and `nozzle.md` page 3. The start page has no number.

The order of the list is the order of the menu.

## The page not found

Each build writes `404.html` at the top of the output. GitHub Pages, and a server set up for it, show this page for each address that has no file. The page has the page template of the style, with the menu and the search field, and the text of the key `notfound`.

The server shows the page at any path, such as `/guide/old/`, so a relative link of the page goes to the wrong place. Each link and asset of `404.html` is absolute: the value of `url` and the path, such as `https://example.com/basic/install/`. The page has `<meta name="robots" content="noindex">` and no canonical link. It is not in the menu, the search, the sitemap, or `llms.txt`.

A page of the list with the path `404.html`, or a file of a plugin or of `assets` that goes to `404.html`, is an error.

## Examples

Each key is in a site file of `examples/`, which CI builds with `-strict`:

| Key | Example |
|---|---|
| `format`, `title`, `url`, `description` | each example |
| `redirects` | [redirects/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/redirects/site.fm) |
| `notfound` | [basic/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/basic/site.fm) |
| `lang` | [style/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/style/site.fm) |
| `docs` | the default `docs`: [plugin/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/plugin/site.fm) |
| `pages` | [basic/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/basic/site.fm), [readme/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/readme/site.fm) |
| `style` | [style/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/style/site.fm) |
| `assets` | [basic/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/basic/site.fm) |
| `search` | `search 0`: [commands/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/commands/site.fm) |
| `links`, `license` | [styles/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/styles/site.fm) |
| `repo`, `branch`, `summary` | [readme/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/readme/site.fm) |
| `pdf` | [site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/site.fm) of Flight Manual |
| `plugins`, `allow` | [api/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/api/site.fm), [plugin/site.fm](https://github.com/beetlebugorg/flight-manual/blob/main/examples/plugin/site.fm) |

[Examples](../examples.md) shows each site.

Next: [Styles and templates](templates.md).
