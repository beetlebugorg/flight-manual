# The checks of a build

`flight-manual build` checks each page and the style of a site. Some faults stop the build, and the others are warnings. With `-strict`, each warning is an error too, and the build writes no file.

## Errors

These faults stop each build:

- A link to a page, a file, or a URL of the site that does not exist.
- A link to an anchor that the page does not have.
- A page template that breaks a rule of [Styles and templates](templates.md#the-rules-of-the-page-template).
- A key of the site file that is not known, or a value that is not valid.

## Warnings

| Check | The fault |
|---|---|
| Alternative text | A picture of the Markdown with no text, such as `![](pic.png)`. A picture that is only decoration has an empty title: `![](pic.png "")`. On a page of a plugin, an `<img>` with no `alt` attribute. |
| Headings | A heading that is more than one level below the heading before it, such as an h4 after an h2. The first heading of a page must be an h1. |
| Contrast | A pair of colors of a style sheet of the style below its least ratio: 4.5 to 1 for text, and 3 to 1 for the focus ring and the lines of a control (WCAG 2.2 AA). [Styles and templates](templates.md#the-colors) lists the pairs. The check reads each `.css` file of the style folder, in the light and the dark theme. |

A warning names the file and the fault:

```
flight-manual: warning: docs/index.md: the heading h3 "Deep" skips a level after h1
```

These checks are the base of the accessibility work of the design. A check of the built pages in a browser (`flight-manual check`) is a later stage.

Next: [How a build works](../explanation/build.md).
