# The style gallery

Flight Manual has five built-in styles. This page shows the same sample site in each style. Choose a style to see it in the frame, and put its line in the site file.

| Style | The look | The line of the site file |
|---|---|---|
| `modern` | The default: a clean page in the fonts of the system, a top bar that stays in view, the menu at the left, and the table of contents at the right. | `style modern` |
| `manual` | A technical reference manual of the 1950s: typewriter text, headings in a grotesque, numbered sections, tables ruled like a form, labels "Table N." and "Figure N.", off-white paper with red ink, and notes in the margin. | `style manual` |
| `swiss` | The International Typographic Style: one grotesque, heavy black rules, numbered groups in the menu, headings of level 3 that hang in a left column, and one red accent. | `style swiss` |
| `book` | A calm page for long reading: a serif on ivory paper, one column of about 66 characters, headings in small capitals, and quiet columns for the menu and the table of contents. | `style book` |
| `beetlebug` | The docs sites of ztcl and ztk: the header of the beetlebug site kit with the menu of the projects and a theme button, the links of the key `links` in a bar under the header and in the footer, warm gray paper with a rust accent (the Ember colors of ztcl), Inter and IBM Plex Mono, and numbered sections. | `style beetlebug` |

Each style has a light and a dark theme that follow the system, the search field, the links of the headings, and rules for print. The build checks the contrast of each style. The fonts of `manual`, `swiss`, `book`, and `beetlebug` are files of the style, under the SIL Open Font License, so a page looks the same on each computer.

<div class="gallery">
<div class="gallery-pick" role="group" aria-label="Style of the sample site">
<button type="button" data-style="modern" aria-pressed="false">modern</button>
<button type="button" data-style="manual" aria-pressed="true">manual</button>
<button type="button" data-style="swiss" aria-pressed="false">swiss</button>
<button type="button" data-style="book" aria-pressed="false">book</button>
<button type="button" data-style="beetlebug" aria-pressed="false">beetlebug</button>
</div>
<p class="gallery-key">The line of the site file: <code id="gallery-key">style manual</code>. <a id="gallery-open" href="../../gallery/manual/">Open the sample site in the style manual</a>.</p>
<iframe id="gallery-frame" title="The sample site in the style manual" src="../../gallery/manual/" loading="lazy"></iframe>
</div>
<style>
.gallery-pick { display: flex; flex-wrap: wrap; gap: .5rem; margin: 1.5rem 0 .75rem; }
.gallery-pick button { min-width: 6rem; }
.gallery-pick button[aria-pressed="true"] { font-weight: 700; outline: 2px solid var(--focus); outline-offset: 1px; }
.gallery iframe { display: block; width: 100%; height: 44rem; max-height: 80vh; border: 1px solid var(--line-strong, var(--line)); background: #fff; }
</style>
<script>
for (const b of document.querySelectorAll(".gallery-pick button")) {
  b.addEventListener("click", () => {
    const s = b.dataset.style, url = "../../gallery/" + s + "/";
    for (const o of document.querySelectorAll(".gallery-pick button")) o.setAttribute("aria-pressed", String(o === b));
    const f = document.getElementById("gallery-frame");
    f.src = url;
    f.title = "The sample site in the style " + s;
    document.getElementById("gallery-key").textContent = "style " + s;
    const a = document.getElementById("gallery-open");
    a.href = url;
    a.textContent = "Open the sample site in the style " + s;
  });
}
</script>

The sample site is [examples/styles](https://github.com/beetlebugorg/flight-manual/tree/main/examples/styles) of the repository. Build it in a style of your choice with the option `-style`:

```sh title="Shell"
flight-manual build -site examples/styles/site.fm -style swiss out
```

To change a built-in style, copy its folder of `styles/` into your site, change it, and name the folder in the site file. [Give a site its look](style.md) tells how.

Next: [Search](search.md).
