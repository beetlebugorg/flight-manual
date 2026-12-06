# Extend the search

This guide adds to the search of a site with a plugin: entries and synonyms at build time, and hooks of the query, the ranking, and the preview of each kind of result in the browser. Read [Extend a site with a plugin](extend.md) first.

A plugin can have two hooks for the search:

| Hook | When it runs | What it does |
|---|---|---|
| `search INDEX` | At build time, in the safe interpreter of the plugin | Changes the entries, the kinds, and the synonyms of the index. |
| `searchext` | At build time, one time | Gives the Tcl of the panel and its data files, which run in the browser. |

## Add entries and synonyms at build time

The hook `search` gets a dict with three keys and gives the dict:

- `entries`: a list of dicts with the keys `kind`, `page`, `anchor`, `title`, `line`, and `data`;
- `kinds`: the kinds in their order;
- `synonyms`: a dict of a word and a list of its other words.

This plugin adds an entry for each key of a site file, and a synonym:

```tcl
proc search {index} {
    foreach key {title url pages} {
        dict lappend index entries [dict create kind option page reference/site-file/ \
            anchor $key title "site key $key" line "The key $key of the site file." data ""]
    }
    dict set index synonyms config {site}
    return $index
}
```

A kind that is not in `kinds` goes at the end. The text of `data` goes with the entry to the browser, for a preview.

## Change a query or the ranking in the browser

The hook `searchext` gives a dict with these keys. Each key is optional:

| Key | Value |
|---|---|
| `script` | Tcl that runs in the browser after `find.tcl` and `panel.tcl`. The build writes it to `assets/search-ext.tcl`. |
| `tcl` | The served paths of more Tcl files to run, in order. |
| `data` | Pairs of a served file and a proc. The panel gives the text of the file to the proc before the first query. |
| `copy` | Pairs of a source (`site:PATH` or `fm:PATH`) and an output path, for the files of `tcl` and `data`. |

The loader fetches all the files at the same time as the index. The Tcl runs in the same interpreter as the search engine, with the capabilities `dom` and `event` only.

A hook `query` gets the query and gives a query. This one sends "now" to the command `clock`:

```tcl
proc searchext {} {
    dict create script {
        proc my::query {q} { regsub {^now$} $q clock }
        fm::find::hook query my::query
    }
}
```

A hook `rank` gets the query and each candidate result, and gives the results with new scores. The panel sorts them again by score. A result is a dict with the keys `kind`, `group`, `page`, `anchor`, `title`, `line`, `data`, `score`, `entry`, and `terms`:

```tcl
proc my::rank {query results} {
    lmap r $results {
        if {[string match reference/* [dict get $r page]]} { dict incr r score 5 }
        set r
    }
}
fm::find::hook rank my::rank
```

## Add a preview for a kind of result

`fm::panel::preview KIND PROC` sets the preview of each result of a kind. The panel calls PROC with an empty element below the line of the result, the result, and the query. PROC fills the element with `dom`. The panel shows the text of the results first, and draws the previews at the next turn of the event loop, for the shown results only. Without a preview, a result shows its line: the usage line of a command, or the snippet of the text of its page.

```tcl
proc my::preview {el r query} {
    set pre [dom create pre]
    dom text $pre [dict get $r data]
    dom append $el $pre
}
fm::panel::preview command my::preview
```

An error of a preview goes to the console of the browser, and the result stays.

## The extensions of the ztcl site and the ztk site

- The ztcl site ([sites/ztcl/ztcl.tcl](https://github.com/beetlebugorg/flight-manual/blob/main/sites/ztcl/ztcl.tcl), the procs `z::search` and `z::searchext`): the data of each command is a short example of the reference with its result. The preview of a command shows the example and the result. A query hook sends "current time" and "now" to `clock`.
- The ztk site: the preview of a widget command draws the widget with ztk, and the static picture of the widget is the fallback.

Next: [Search](../reference/search.md).
