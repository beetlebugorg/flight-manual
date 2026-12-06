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

![Ten pages of the book of this site: the title page, the copyright page, the contents, a part, four chapters, a page of a table, and a chapter of tables](../images/pdf-book.png)

The front matter and the contents have roman page numbers. Each part and each chapter opens on a right-hand page, the pages have running heads, and the inner margin is wider than the outer one. The default page is 6 by 9 inches, the size of a trade book.

The text is IBM Plex Serif, the headings are IBM Plex Sans, and the code is IBM Plex Mono. The fonts are in `fonts/` of Flight Manual, under the SIL Open Font License 1.1.

A picture of a page (`![text](path)` alone on a line) is a figure with a caption. A PNG and a JPEG go in as images, and an SVG goes in as vectors. A line of raw HTML is not in the book, and a long line of code wraps with a mark.

## Check it

The build checks each PDF: the header, the table of the objects, the trailer, and the count of the pages. A fault is an error. A line wider than the text, a code line wider than the text, and a message of the layout are warnings, and errors with `-strict`.

Open the book in a PDF reader, and read the contents and a few chapters.

Next: [Move from another generator](move.md).
