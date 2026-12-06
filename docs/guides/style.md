# Give a site its look

This guide gives a site its look: a built-in style, a style sheet of your own, or a full style folder.

## The built-in styles

With no key `style`, a site has the built-in style `modern`: a menu at the left, the table of contents at the right, a light and a dark theme, and one column on a phone. Three more built-in styles have a look of their own. Add this line to site.fm to choose one:

```title="site.fm"
style  manual
```

- `manual`: a technical reference manual of the 1950s, with numbered sections and notes in the margin.
- `swiss`: the International Typographic Style, with heavy rules and one red accent.
- `book`: a serif on ivory paper, for long reading.

[The style gallery](gallery.md) shows each style on the same sample site. To try a style with no change of the site file, give it on the command line:

```sh title="Shell"
flight-manual serve -style book
```

## Add a style sheet

Make a style folder with one `.css` file, and name the folder in site.fm:

```title="site.fm"
style  look
```

```text title="Folder"
my-site/
  site.fm
  look/
    site.css
```

The folder has no `page.html`, so the page template comes from `modern`. The build copies `look/site.css` to `assets/site.css` and links it from each page. Each `.css` file at the top of the folder gets a link, in the order of the names. The style sheet of `modern` is not part of the site, so a style sheet of your own gives all of the look.

Start from `styles/modern/site.css` of the repository: copy it to the folder, and change the colors of `:root` and of the dark theme.

## The colors and the contrast

The build reads the custom properties of each style sheet, such as `--text` and `--bg`, and checks the contrast of each pair that a reader sees: 4.5 to 1 for text, and 3 to 1 for the focus ring. A pair with too little contrast is a warning. [Styles and templates](../reference/templates.md#the-colors) lists the pairs.

## A page template

Add `page.html` to the folder to change the markup of each page. A template has slots, such as `{{content}}` and `{{nav}}`, and must keep three rules: a skip link first, a `<main>` with an id, and a `<nav>` with a name. Copy `styles/modern/page.html` and change it.

Add `head.html` for more lines in the `<head>` of each page, such as a font or a script.

## A style of another folder

A style folder can be outside the folder of the site, so that several sites use one style. Name it with a relative path, which can start with `..`, or with an absolute path. Add this line to site.fm:

```title="site.fm"
style  ../shared-style/look
```

## The icon

Put `favicon.svg`, `favicon.png`, or `favicon.ico` in the folder. Each page links to it.

Next: [The style gallery](gallery.md).
