# Make a PDF book

This guide turns on the PDF output of a site: one book of all the pages, and a PDF of each page.

## Turn it on

Add the key `pdf` to site.fm:

```title="site.fm"
pdf {
    subtitle  {Docs sites from Markdown}
    publisher beetlebug
    license   {The text of this book is under the license CC BY-NC-SA 4.0.}
}
```

`pdf {}` turns it on with the defaults. Each key of `pdf` is in [the site file](../reference/site-file.md#the-pdf).

The build then writes:

- the book, `flight-manual.pdf` at the top of the site, with the name of the title of the site;
- the PDF of each page, in the folder of the page, with the last name of its path: the page `guides/pdf/` has `guides/pdf/pdf.pdf`, and the start page has `flight-manual-start.pdf`;
- a link "PDF" with a small document icon at the right end of the first heading of each page: the PDF of that page. The start page and the footer of the Beetlebug style link the book. The key `pages` of `pdf` turns the PDF of each page off.

## The book

The book has the pages of the menu, in the order of the menu:

- the half title, the title page, and the copyright page with the line of `license`;
- the contents, with each page and its headings;
- a part for each group of the menu, with the name of the group;
- a chapter for each page, with its headings numbered.

![Ten pages of the book of this site in the style beetlebug: the title page, the copyright page, the contents, a part, four chapters, a page with a picture, and a page of notes](../images/pdf-book.png)

The key `cover` of `pdf` gives the book a cover: `cover {book/cover.png}`. The picture, a PNG or a JPEG beside the site file, is the first page and fills it. Make it in the shape of the page, with 300 pixels for each inch when the book goes to a printer: 1800 by 2700 pixels for `6x9`.

A page that a book cannot set, such as a landing page of raw HTML, stays out with the key `skip` of `pdf`: `skip {docs/index.md}`. Such a page has no PDF of its own.

The front matter and the contents have roman page numbers. Each part and each chapter opens on a right-hand page, the pages have running heads, and the inner margin is wider than the outer one. The default page is 6 by 9 inches, the size of a trade book.

## The look of the PDF

The PDF has the look of the style of the site. Each built-in style has its own look:

| Style | The PDF |
|---|---|
| `modern` | IBM Plex Serif for the text, IBM Plex Sans for the headings, and IBM Plex Mono for the code. The section numbers, the links, and the bar of a note are blue. The label "Table N.M" goes above each table. |
| `manual` | Typewritten text (Courier Prime) and headings in bold capitals of a grotesque (Libre Franklin), the chapter titles too, each with its section number and a red rule above it. Each table is ruled like a form, with the label "Table N.M". Each code block has a frame. The folios are "Page 3-2": the section, then the page in it. |
| `swiss` | Inter for the text and the headings, the section number before each heading, a red rule above each heading of level 2, and the label "Table N.M". |
| `book` | Source Serif 4 for the text and the headings, with the section numbers in the margin in dark red. |
| `beetlebug` | Inter for the text and the headings, and IBM Plex Mono for the code, in the Ember colors of its web pages: the section numbers before the headings and the links in rust, each code block in a frame with a bar on the left, and each note in a beige box with a rust bar. |

A style folder of your own has the file `pdf.style` for the look of its PDF. With no such file, the PDF has the default look: IBM Plex, in gray and black. The fonts of Flight Manual are in `fonts/`, under the SIL Open Font License 1.1.

`pdf.style` is a Tcl dict. A line that starts with `#` is a comment. The build reads the file as data, and does not run it. The keys are:

- `base`: a built-in style. Its look comes first, and the keys of this file replace parts of it.
- `fonts`: each face and its font file, in the format TrueType, relative to the style folder. `fm:fonts/FILE` is a font of Flight Manual. The faces are `serif` (the text), `italic`, `bold`, `bolditalic`, `sans` (the headings), `sansbold`, `mono` (the code), and `monobold`. A face with no font falls back to a near face.
- `style`: the keys of the page style of `ztcl::typeset`: the sizes, the colors (`#rrggbb`), the form of the headings, the tables, the code blocks, and the folios. `inner` and `outer` less than 1 are parts of the width of the page. The page of the reference of `ztcl::typeset` has each key.

For example, a style folder with the look of `manual` and a blue accent:

```
# The PDF of our docs.
base manual
style {
    accent #1f4e8c
    link   #1f4e8c
}
```

Use dark text on a light page: the PDF is for print. The book and the PDF of each page have the same look. The build gives the same bytes each time for the same pages and the same style.

A picture of a page (`![text](path)` alone on a line) is a figure with a caption. A PNG and a JPEG go in as images, and an SVG goes in as vectors. The book cannot read WebP. For a picture `NAME.webp`, put `NAME.jpg` or `NAME.png` beside it: the website shows the WebP, and the book takes the other file. With no such file, the figure has no picture and the build warns. The book draws only a plain SVG: shapes and text with their colors as attributes. For an SVG with a picture or a style sheet inside, put `NAME.png` or `NAME.jpg` beside it in the same way. With no such file, the build warns. A line of raw HTML is not in the book, and a long line of code wraps with a mark.

## Check it

The build checks each PDF: the header, the table of the objects, the trailer, and the count of the pages. A fault is an error. A line wider than the text, a code line wider than the text, and a message of the layout are warnings, and errors with `-strict`.

Open the book in a PDF reader, and read the contents and a few chapters.

Next: [Move from another generator](move.md).
