# Code language

This guide shows the examples of a site in more than one programming language, such as Zig and C. The reader picks the code language one time, and each page of the site then shows that language. This is the code language of the examples. It is not the spoken language of the pages: the keys `languages` and `lang` stay for the spoken language and for a translation of the site.

## Name the languages

Add the key `code_languages` to the site file. It has pairs of an id and a name. The first language is the default.

```tcl
code_languages {zig Zig c C}
```

An id has lower-case letters, digits, `+`, `#`, `_`, or `-`. The name shows in the menu and in the results of the search.

## Write the parts of each language

A page has two kinds of parts for a language. A plugin writes them in the HTML of the page ([Extend a site with a plugin](extend.md)), because Markdown has no such syntax.

A group of tabs has a tab for each language. The label of each tab is the name or the id of its language. The tab of the default is checked:

```html
<div class="tabs">
  <input type="radio" name="t-open" id="t-open-zig" checked><label for="t-open-zig">Zig</label>
  <div class="tab">... the Zig form ...</div>
  <input type="radio" name="t-open" id="t-open-c"><label for="t-open-c">C</label>
  <div class="tab">... the C form ...</div>
</div>
```

An element with the attribute `data-code-lang` shows only when its language is the choice. Use it for a part that is not in a tab, such as the title of the page:

```html
<h1 data-code-lang="zig">Map.open</h1>
<h1 data-code-lang="c">geo_open</h1>
```

The style sheet of the style gives the look of the tabs. The style `beetlebug` has the classes `.tabs` and `.tab`.

## How the choice works

Each page gets these parts with the key `code_languages`:

- The attribute `data-code-lang` of `<html>` is the default.
- A short script in the head reads the choice of the reader from `localStorage`, with the key `fm-code-lang`, and sets the attribute before the first paint.
- A style hides each element of the body with another `data-code-lang`.
- The script `assets/code-lang.js` opens the tab of the choice in each group of tabs, and shows the menu of the slot `{{code-lang}}`.

The menu is in the top bar of the style `beetlebug`. It shows a code icon, "Code:", and the name of the language. A template of another style can put the slot `{{code-lang}}` in its top bar ([Templates](../reference/templates.md)).

A change of the menu, or a click on a tab of a language, sets the choice for the whole site. The next page opens in the same language. The script never reads or sets the attribute `lang` or a link `hreflang`: they are for the spoken language.

With no script, a page shows the default language: the `<h1>` of the default, and the checked tab. A click on another tab opens it with CSS only. The menu stays hidden.

## The search

The search finds the words of each language. The results mark each entry of one language with its name, such as "Function · Zig":

- the title of the page in each language: each `<h1>` with `data-code-lang`;
- each heading of level 2 and 3 in a tab of a language, or in an element with `data-code-lang`.

The panel of the search field also gets the name of the chosen language as the attribute `data-code-lang` of `<body>`. It shows the data of an entry in that language ([Extend the search](extend-search.md#code-in-more-than-one-programming-language)).
