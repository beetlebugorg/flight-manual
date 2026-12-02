# Styles and templates

A style gives the look of a site. The key `style` of the site file names a built-in style or a folder of the site. Flight Manual has one built-in style, `modern`.

A style folder has:

- `page.html`: the template of the body of each page.
- `head.html`: more lines for the `<head>` of each page. It is optional.
- Each other file, such as a style sheet or a picture. The build copies these files to `assets/` of the output, with their paths in the style folder. Each `.css` file at the top of the style folder gets a `<link rel="stylesheet">` in each page, in the order of the names.

A template that the style does not have comes from the style `modern`.

## The page

Flight Manual writes the start of each page outside the templates: `<html lang>`, the character set, the viewport, the `<title>`, the meta description, the canonical link, and the links to the style sheets. Then it writes `head.html`, and then the body from `page.html`.

## The slots

A template is HTML with slots, such as `{{title}}`. A slot has no logic. The build puts the value of each slot in its place. A slot with a name that is not in this table is an error.

| Slot | Value |
|---|---|
| `{{content}}` | The HTML of the page. |
| `{{title}}` | The title of the page: its first heading, or the title of the site. |
| `{{site}}` | The title of the site. |
| `{{root}}` | The relative link to the top of the site, such as `../`. It is empty on a page at the top. |
| `{{nav}}` | The menu: a `<ul>` for each group of the list of pages, after a `<p class="group">` with the name of the group. The link of the page has `aria-current="page"`. |
| `{{lang}}` | The value of the key `lang`. |
| `{{url}}` | The full URL of the page. |

## The rules of the page template

A page template must keep these rules. The build gives an error for each rule that `page.html` breaks:

- The slot `{{content}}` is in a `<main>` element with an `id`.
- A `<nav>` element has a name (`aria-label`).
- The first link of the template goes to the `<main>` element: `href="#ID"` with the `id` of `<main>`.

The build also writes each head cell of a table as `<th scope="col">`.
