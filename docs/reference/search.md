# Search

A site has a search that needs no server. The build makes an index of the words of each page, and a script of the search page finds the pages of a query in the index. The key `search 0` of the site file turns the search off.

## The parts

| Part | What it is |
|---|---|
| `search.json` | The index. |
| `search/` | The search page: a form, a line with the count of results (`role="status"`), and the list of results. |
| `assets/search.js` | The script of the search page, a JavaScript module. |
| `{{search}}` | The slot of the form in the header of each page. The form sends the query to the search page as `?q=`. |

With no JavaScript, the search page says that the search needs JavaScript. Each other page works with no script. The search page loads the index with `fetch`, so it works on a server and not from a file on the disk.

## The index

A word is a run of letters, digits, and `_`, in lower case, of 2 to 32 characters. `ztcl::markdown` is two words: `ztcl` and `markdown`. The index has:

- each page: its path, its title, and its meta description;
- each heading of level 2 and 3: its page, its anchor, and its text;
- each word and the pages that have it. A list of pages is the steps between the page numbers in base 36, so a word of each page costs about two bytes for each page.

On a site of 20 pages or more, a word of more than half of the pages is a common word, such as "the". The index lists the common words with no pages, and a query skips them. A query of common words only gives the pages with each word in the title or in a heading.

The index of the 337 Markdown files of `docs/` of ztcl (2.4 MB of text) is 516 KB. The server sends it compressed.

## A query

A page is a result when it has each word of the query. The last word also matches each word that starts with it, so the results show while the reader types. A query that ends with a space has only whole words.

The order of the results is the score of each page: 4 for each word of the query in the title, and 2 for each word in the heading with the most words of the query. Pages with the same score are in the order of the menu. The link of a result goes to that heading, when a heading has a word of the query.

`tests/search.test.mjs` checks the results of fixed queries on the index of `examples/basic`.

Next: [Plugins](plugins.md).
