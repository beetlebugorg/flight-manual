# Search

This guide turns the search of a site on or off, and tests it.

## The search is on

Each site has a search. The build writes:

- `search.json`, an index of the words of each page;
- the page `search/`, with a search box and the results;
- a search box in the header of each page, from the slot `{{search}}`.

The search runs in the browser of the reader. It needs no server, and no request leaves the site. The results show while the reader types.

## Test it

The search page loads its index with `fetch`, so open the site from a server and not from the disk:

```sh
flight-manual build _site
python3 -m http.server -d _site 8000
```

Open `http://127.0.0.1:8000/search/?q=install`.

## Turn it off

```
search  0
```

With `search 0`, the build writes no index and no search page, and the slot `{{search}}` is empty.

## How it finds a page

A query is a list of words. A page must have each word, and the last word can be the start of a word. The title of a page counts more than a heading, and a heading more than the text. [Search](../reference/search.md) has the format of the index and the rules of a query.

Next: [Check a site](check.md).
