# Extend the search

This guide adds to the search of a site with a plugin: entries and synonyms at build time, and hooks of the query, the ranking, and the preview of each kind of result in the browser. Read [Extend a site with a plugin](extend.md) first.

A plugin can have two hooks for the search:

| Hook | When it runs | What it does |
|---|---|---|
| `search INDEX` | At build time, in the safe interpreter of the plugin | Changes the entries, the kinds, and the synonyms of the index. |
| `searchext` | At build time, one time | Gives the Tcl of the panel and its data files, which run in the browser. |

## Add entries and synonyms at build time

The hook `search` gets a dict with three keys and gives the dict:

- `entries`: a list of dicts with the keys `kind`, `page`, `anchor`, `title`, `line`, and `data`, and the optional key `langs` ([Code in more than one programming language](#code-in-more-than-one-programming-language));
- `kinds`: the kinds in their order;
- `synonyms`: a dict of a word and a list of its other words.

This plugin adds an entry for each key of a site file, and a synonym:

```tcl title="plugins/search.tcl"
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

## Code in more than one programming language

A site with a menu of the programming language, such as the menu Language of ztcl, puts the name of the chosen language in the attribute `data-lang` of `<body>`. The hook `search` then gives the data of an entry in each language:

- the key `lang` of the dict: the language of the `data` of the entries, such as `Tcl`;
- the key `langs` of an entry: a dict of a language and the data of the entry in that language, in the same form as `data`, such as `CODE => RESULT`.

The panel reads `data-lang` each time it shows a pane. A command in that language shows the code of that language in the pane and in "Run it here" of the search page, with its result. "Run it here" runs only the language of `lang`, so in another language it shows the code and the result with no button Run. An entry with no data in the language of the page shows its `data`, with a note that says that the entry has no example in that language. With no `lang`, or with no `data-lang`, the panel shows `data`.

The data of each language makes the index larger. A site with many such entries sets `fm::panel::langData` in its `searchext` instead: a proc that gets a result and the name of a language, and gives the data of the result in that language, or "" when it has none. The proc can make the code from a file of `data`, such as a template of each language, when the pane needs it.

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

```tcl title="plugins/search.tcl"
proc searchext {} {
    dict create script {
        proc my::query {q} { regsub {^now$} $q clock }
        fm::find::hook query my::query
    }
}
```

A hook `rank` gets the query and each candidate result, and gives the results with new scores. The panel sorts them again by score. A result is a dict with the keys `kind`, `group`, `page`, `anchor`, `title`, `line`, `data`, `score`, `entry`, and `terms`:

```tcl title="plugins/search.tcl"
proc my::rank {query results} {
    lmap r $results {
        if {[string match reference/* [dict get $r page]]} { dict incr r score 5 }
        set r
    }
}
fm::find::hook rank my::rank
```

## Change the pane of a kind of result

By default, the pane shows the part of the page of the result from `pane/N.txt`, as the page shows it. `fm::panel::preview KIND PROC` sets the pane of each result of a kind in its place. The panel calls PROC with the element of the pane, the result, and the query. PROC fills the element with `dom`. The pane already has the title and the group of the result. The panel calls PROC for the selected result only, 50 ms after the last move of the selection.

`fm::panel::enter KIND PROC` gives Enter on a selected result of a kind to PROC in place of its link. The panel calls PROC with the result and the query. "Make a widget" uses it: Enter lights the widget in the pane.

With no part of the page, as on a site that writes its own index, the defaults of Flight Manual are:

- `command`, `subcommand`, and `option`: the usage line, and the `data` of the entry as a terminal, or its data in the language of the page. A `data` of the form `CODE => RESULT` shows the code after a prompt, and the result below it.
- Each other kind: a snippet of the text of the page with the match marked, and the `data` of the entry as a code block. The build puts the first code block of each page and section in its `data`.

`fm::panel::codeBlock EL TEXT ?TERM? ?OUT?` adds a code block with a button Copy to EL, as a terminal with TERM 1. A button with the attribute `data-fm-copy` copies the value of the attribute. Give each part that the reader can use a place in the order of Tab, such as `tabindex 0`, so that the keyboard reaches it.

This preview shows the data of an entry of the kind `recipe` as a code block, and a line below it:

```tcl title="plugins/search.tcl"
proc my::preview {el r query} {
    fm::panel::codeBlock $el [dict get $r data]
    set p [dom create p]
    dom text $p "Ingredients: [dict get $r line]"
    dom append $el $p
}
fm::panel::preview recipe my::preview
```

An error of a preview goes to the console of the browser, and the pane keeps the title.

Next: [Search](../reference/search.md).
