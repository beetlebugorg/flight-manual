# Styles and templates

A style gives the look of a site. The key `style` of the site file names a built-in style or a style folder. Flight Manual has five built-in styles. [The style gallery](../guides/gallery.md) shows each of them:

| Style | The look |
|---|---|
| `modern` | The default: a menu at the left, the table of contents at the right, a top bar that stays in view, and the fonts of the system. |
| `manual` | A technical reference manual of the 1950s: typewriter text (Courier Prime), headings in a grotesque (Libre Franklin), numbered sections, tables ruled like a form, the labels "Table N." and "Figure N.", and notes in the margin. |
| `swiss` | The International Typographic Style: one grotesque (Inter), heavy black rules, numbered groups in the menu, hanging headings of level 3, and one red accent. |
| `book` | A calm page for long reading: a serif (Source Serif 4) on ivory paper, one narrow column, and headings in small capitals. |
| `beetlebug` | The look of the docs sites of ztcl and ztk: the header of the beetlebug site kit with the menu of the projects and a theme button, the links of the key `links` in a bar under the header and in the footer, warm gray paper with a rust accent (the Ember colors of ztcl), Inter and IBM Plex Mono, and numbered sections. |

Each built-in style has a light and a dark theme that follow the system. The fonts of a style are in its folder `fonts/`, with their licenses (SIL Open Font License 1.1).

A style folder has:

- `page.html`: the template of the body of each page.
- `head.html`: more lines for the `<head>` of each page. It is optional.
- Each other file, such as a style sheet or a picture. The build copies these files to `assets/` of the output, with their paths in the style folder. Each `.css` file at the top of the style folder gets a `<link rel="stylesheet">` in each page, in the order of the names.
- `pdf.style`: the look of the PDF of the site. It is optional, and the build does not copy it. [Make a PDF book](../guides/pdf.md#the-look-of-the-pdf) has its keys.
- `pdf/`: the fonts of `pdf.style`, in the format TrueType. The build does not copy them.
- `favicon.svg`, `favicon.png`, or `favicon.ico`: the icon of the site. Each page gets a `<link rel="icon">` to the first of them in the order of the names. The key `icons` of the site file replaces it. With no icon, a browser asks the server for `/favicon.ico`.

A template that the style does not have comes from the style `modern`.

A style folder can be outside the folder of the site, for example a style that several sites share: `style ../shared/look`, or an absolute path.

## The fonts of the built-in styles

Each font is under the SIL Open Font License 1.1. A style has a subset of each font for the Latin-1 characters, in the format WOFF2 in `fonts/` for the pages and in the format TrueType in `pdf/` for the PDF, and the license next to it. The PDF of `swiss` and `book` has its code in IBM Plex Mono, a font of Flight Manual.

| Style | Font | Source |
|---|---|---|
| `manual` | Courier Prime, copyright 2015 The Courier Prime Project Authors | [github.com/quoteunquoteapps/CourierPrime](https://github.com/quoteunquoteapps/CourierPrime) |
| `manual` | Libre Franklin, copyright 2020 The Libre Franklin Project Authors | [github.com/googlefonts/Libre-Franklin](https://github.com/googlefonts/Libre-Franklin) |
| `swiss` | Inter, copyright 2020 The Inter Project Authors | [github.com/rsms/inter](https://github.com/rsms/inter) |
| `book` | Source Serif 4, copyright 2014 The Source Serif 4 Project Authors | [github.com/adobe-fonts/source-serif](https://github.com/adobe-fonts/source-serif) |
| `beetlebug` | Inter, copyright 2020 The Inter Project Authors | [github.com/rsms/inter](https://github.com/rsms/inter) |
| `beetlebug` | IBM Plex Mono, copyright 2017 IBM Corp. | [github.com/IBM/plex](https://github.com/IBM/plex) |

## The page

Flight Manual writes the start of each page outside the templates: `<html lang>`, the character set, the viewport, the `<title>`, the meta description, the canonical link, the link to the icon, and the links to the style sheets. Then it writes `head.html`, and then the body from `page.html`.

## The slots

A template is HTML with slots, such as `{{title}}`. A slot has no logic. The build puts the value of each slot in its place. A slot with a name that is not in this table is an error.

| Slot | Value |
|---|---|
| `{{content}}` | The HTML of the page. |
| `{{title}}` | The title of the page: its first heading, or the title of the site. |
| `{{site}}` | The title of the site. |
| `{{root}}` | The relative link to the top of the site, such as `../`. It is empty on a page at the top. |
| `{{nav}}` | The menu (below). |
| `{{toc}}` | The table of contents of the page: a `<nav class="toc" aria-label="On this page">` with the headings of level 2, each with its headings of level 3. It is empty on a page with less than two such headings. |
| `{{pager}}` | The links to the previous and the next page of the list: a `<nav class="pager">` with `<a class="prev" rel="prev">` and `<a class="next" rel="next">`. Each link has a `<span>` with the word Previous or Next, then the label of the page. |
| `{{logo}}` | The logo of the key `logo`: an `<img class="mark" alt="">` before the name, or empty with no logo. |
| `{{glyph}}` | The key `glyph` in a `<span class="bb-glyph" aria-hidden="true">`, or empty with no key `glyph`. A screen reader reads the title of the site after it. |
| `{{search}}` | The search form: a `<form class="search" role="search">` with a field that sends the query to the search page. It is empty with `search 0`. |
| `{{repo}}` | A link `<a class="repo">` with the GitHub mark to the key `repo`, with the name "GitHub" for a screen reader. It is empty when `repo` is not a repository on github.com. The mark is the GitHub mark of [Octicons](https://github.com/primer/octicons) (MIT), with no change: GitHub permits the mark only as a link to GitHub. |
| `{{links}}` | A link `<a>` for each pair of the key `links`, in order, with no element around them. The link to the page itself has `aria-current="page"`. It is empty with no key `links`. |
| `{{siblings}}` | A link `<a class="bb-sib">` for each pair of the key `siblings`, in order, with no element around them. It is empty with no key `siblings`. The style `beetlebug` puts it before `{{repo}}`, and hides it on a phone. |
| `{{code-lang}}` | The menu of the code language, for the key `code_languages`: a `<label class="fm-code-lang" hidden>` with a code icon, the word "Code:", and a `<select class="fm-code-lang-select">` with an option for each language. `web/code-lang.js` shows it. It is empty with no key `code_languages`. The style `beetlebug` puts it before `{{repo}}` ([Code language](../guides/code-language.md)). |
| `{{license}}` | ` · ` and the key `license`, for the end of a line such as `{{site}}{{license}}`, or empty with no key `license`. A key of groups of three has ` · `, the label, and the name for each group, the name as a link `<a>` when the group has a URL. |
| `{{footer}}` | A link `<a>` for each pair of the key `footer`, as `{{links}}` does, or the links of `{{links}}` with no key `footer`. |
| `{{bookpdf}}` | A link `<a class="book-pdf">` to the PDF of the whole site, or empty with no key `pdf`. |
| `{{lang}}` | The value of the key `lang`. |
| `{{url}}` | The full URL of the page. |

## The menu

The menu has the pages of the list in their order. The pages before the first group are a `<ul>`. Each group is a `<details>` element with the name of the group in its `<summary>` and its pages in a `<ul>`. The group of the current page is open. A group with the name `GROUP/PART` is a part of `GROUP`: its pages are in the `<details>` of `GROUP`, after a `<p class="part">` with the name `PART`. The link of the current page has `aria-current="page"`. The menu needs no script.

## The content

The build changes the HTML of `ztcl::markdown` in these places:

- Each head cell of a table is `<th scope="col">`, and each table is in a `<div class="table">`, so a wide table can scroll.
- A quote that starts with `[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, or `[!CAUTION]`, as on GitHub, is `<blockquote class="alert KIND">`, with a `<p class="alert-title">` that has the kind as a word, such as Note.
- A fenced code block in a language that `ztcl::highlight` knows has its tokens in `<span>` elements with a class: `tok-c` a comment, `tok-s` a string, `tok-k` a keyword, `tok-n` a number or a literal, `tok-v` a variable or a builtin, `tok-f` a function, `tok-t` a type, and `tok-p` the key of a JSON object. In a diff, an added line is `tok-a`, a removed line is `tok-d`, and the lines about the files are `tok-c`. In a session, a prompt is `tok-q`, and the results have no spans. A block in another language has no spans.

## The colors

The style sheet of `modern` has its colors in custom properties of `:root`, and a second set in `@media screen and (prefers-color-scheme: dark)`. So a page has a light and a dark theme with no script. With `screen` in the query, a page that prints from a dark screen has the light colors. Without it, light text comes on white paper, or as a pale gray in a browser that darkens it. `tools/contrast.tcl` checks each pair of a text color and its background in each theme, and also on paper when the rules of `@media print` change a color: 4.5 to 1 or more for text, and 3 to 1 or more for the focus ring and the lines of the admonitions (WCAG 2.2 AA). It checks these properties when a style sheet has them:

| Text | Background |
|---|---|
| `--text`, `--muted`, `--link` | `--bg` |
| `--code-text`, `--text`, `--muted`, `--link`, and the token colors `--tok-c`, `--tok-s`, `--tok-k`, `--tok-n`, `--tok-v`, `--tok-p`, `--tok-f`, `--tok-t`, `--tok-a`, `--tok-d` | `--code-bg` |
| `--text`, `--link` | `--note-bg`, `--warn-bg` |
| `--focus`, `--note-line`, `--warn-line` (3 to 1) | `--bg` |

```sh title="Shell"
ztcl --allow file,channels --tclsh tools/contrast.tcl styles/modern/site.css
```

## The rules of the page template

A page template must keep these rules. The build gives an error for each rule that `page.html` breaks:

- The slot `{{content}}` is in a `<main>` element with an `id`.
- A `<nav>` element has a name (`aria-label`).
- The first link of the template goes to the `<main>` element: `href="#ID"` with the `id` of `<main>`.

The build also writes each head cell of a table as `<th scope="col">`.

## Example

[examples/style](https://github.com/beetlebugorg/flight-manual/tree/main/examples/style) has a style folder with `page.html`, `head.html`, `site.css`, and `favicon.svg`. Its templates use each slot. [Examples](../examples.md#style-a-style-of-its-own) has a picture of it.

Next: [Search](search.md).
