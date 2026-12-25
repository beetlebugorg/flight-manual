# SPDX-License-Identifier: MIT
#
# The reader of the site file (site.fm) and of the list of pages, with no
# access to the host.
#
# The site file has the form of ztcl.project: one key and its value on
# each line. A value in braces can go on more lines. A line that starts
# with "#" is a comment. `parse` checks each key and gives a dict with
# each key of the site, with the default value of each key that the file
# does not have.
#
# The list of pages has one page on each line: the Markdown file, then
# the page path and the label in the menu, both optional. A line
# "group NAME" starts a group of the menu, and "group NAME numbered" a
# group of numbered pages. `pagelist` gives a list of dicts with the keys
# src, page, group, and label, and number for a page of a numbered
# group. An empty label means the first heading of the page. The pages
# of all numbered groups have one count from 1, in the order of the
# list. A line "URL {} LABEL" is a menu item that goes to another
# site: a dict with the keys url, group, and label, and no page.

namespace eval fm::sitefile {
    # Each key of format 1 and its default value. A key with no default
    # must be in the file.
    variable defaults {
        format      {}
        title       {}
        url         {}
        lang        en
        description {}
        docs        docs
        pages       {}
        style       modern
        assets      {}
        search      1
        html        escape
        repo        {}
        branch      main
        summary     {}
        logo        {}
        icons       {}
        image       {}
        imagesize   {}
        imagealt    {}
        parts       labels
        plugins     {}
        allow       {}
        panel       0
        groups      {}
        ztcl        {}
        reference   {}
        kinds       {}
        synonyms    {}
        wasm        {}
        ztk         {}
        preload     {}
        pdf         {}
        meaning     {}
        search_also {}
        notfound    {}
        redirects   {}
        links       {}
        license     {}
        glyph       {}
        siblings    {}
        code_languages {}
        footer      {}
    }
}

# Splits TEXT into records of complete Tcl words. Each record is a list
# of the line number and the words.
proc fm::sitefile::records {text where} {
    set out {}
    set buf ""
    set start 0
    set n 0
    foreach line [split $text \n] {
        incr n
        if {$buf eq ""} {
            set trim [string trim $line]
            if {$trim eq "" || [string index $trim 0] eq "#"} { continue }
            set start $n
            set buf $line
        } else {
            append buf \n $line
        }
        if {[info complete $buf\n]} {
            if {[catch {llength $buf}]} {
                return -code error -errorcode {FM SITE} "$where:$start: a line is not a list of words"
            }
            lappend out [list $start $buf]
            set buf ""
        }
    }
    if {$buf ne ""} {
        return -code error -errorcode {FM SITE} "$where:$start: a brace or a quote has no end"
    }
    return $out
}

proc fm::sitefile::fail {where line msg} {
    return -code error -errorcode {FM SITE} "$where:$line: $msg"
}

# Reads the text of a site file. WHERE is its name in the messages.
proc fm::sitefile::parse {text {where site.fm}} {
    variable defaults
    set site [dict create]
    set lines [dict create]
    foreach rec [records $text $where] {
        lassign $rec line words
        if {[llength $words] != 2} {
            fail $where $line "each line is a key and one value: $words"
        }
        lassign $words key value
        if {![dict exists $defaults $key]} {
            fail $where $line "unknown key \"$key\" of format 1"
        }
        if {[dict exists $site $key]} {
            fail $where $line "the key \"$key\" is twice in the file"
        }
        dict set site $key $value
        dict set lines $key $line
    }
    if {![dict exists $site format]} {
        fail $where 1 "the first key must be \"format 1\""
    }
    if {[dict get $site format] ne "1"} {
        fail $where [dict get $lines format] "format [dict get $site format] is not known: must be 1"
    }
    foreach key {title url} {
        if {![dict exists $site $key] || [dict get $site $key] eq ""} {
            fail $where 1 "the key \"$key\" is missing"
        }
    }
    set url [dict get $site url]
    if {![regexp {^https?://[^/]+/} $url] || [string index $url end] ne "/"} {
        fail $where [dict get $lines url] "url must start with http:// or https:// and end with \"/\": $url"
    }
    if {[dict exists $site assets] && [llength [dict get $site assets]] % 2} {
        fail $where [dict get $lines assets] "assets is a list of pairs: a source and its folder in the output"
    }
    if {[dict exists $site allow]} {
        foreach cap [dict get $site allow] {
            if {$cap ne "file"} {
                fail $where [dict get $lines allow] "the capability \"$cap\" of a plugin is not known: must be file"
            }
        }
    }
    if {[dict exists $site repo] && ![regexp {^https?://} [dict get $site repo]]} {
        fail $where [dict get $lines repo] "repo must start with http:// or https://"
    }
    # The links of the top bar and the footer: pairs of a text and a
    # target, a page file or a URL. The build checks that a page file is
    # a page of the site.
    if {[dict exists $site links]} {
        set v [dict get $site links]
        if {[catch {llength $v} n] || $n % 2} {
            fail $where [dict get $lines links] "links is a list of pairs: a text and a page file or a URL"
        }
        foreach {text to} $v {
            if {[string trim $text] eq "" || [string trim $to] eq "" || [regexp {\s} $to]} {
                fail $where [dict get $lines links] "a link of links has a text and a page file or a URL with no space: \"$text\" \"$to\""
            }
        }
    }
    # The glyph of the brand: one short word, such as tcl.
    if {[dict exists $site glyph]} {
        set v [dict get $site glyph]
        if {[catch {llength $v} n] || $n != 1 || [string length $v] > 6} {
            fail $where [dict get $lines glyph] "glyph is one word of at most 6 characters, such as tcl"
        }
    }
    # The links to the sibling sites of the top bar: pairs of a text and
    # a URL.
    if {[dict exists $site siblings]} {
        set v [dict get $site siblings]
        if {[catch {llength $v} n] || $n % 2} {
            fail $where [dict get $lines siblings] "siblings is a list of pairs: a text and a URL"
        }
        foreach {text to} $v {
            if {[string trim $text] eq "" || ![regexp {^https?://\S+$} $to]} {
                fail $where [dict get $lines siblings] "a link of siblings has a text and a URL with no space: \"$text\" \"$to\""
            }
        }
    }
    # The code languages of the pages: pairs of an id and a name, such as
    # {zig Zig c C}. The first is the default. The keys `languages` and
    # `lang` stay for the spoken language of the pages.
    if {[dict exists $site code_languages]} {
        set v [dict get $site code_languages]
        if {[catch {llength $v} n] || $n % 2 || $n == 0} {
            fail $where [dict get $lines code_languages] "code_languages is a list of pairs: an id and a name, such as {zig Zig c C}"
        }
        set seen {}
        foreach {id name} $v {
            if {![regexp {^[a-z][a-z0-9+#_-]*$} $id] || [string trim $name] eq "" || $id in $seen} {
                fail $where [dict get $lines code_languages] "a code language has a unique id of lower-case letters, digits, +, #, _, or -, and a name: \"$id\" \"$name\""
            }
            lappend seen $id
        }
    }
    # The links of the footer: pairs of a text and a page file or a URL,
    # as links.
    if {[dict exists $site footer]} {
        set v [dict get $site footer]
        if {[catch {llength $v} n] || $n % 2} {
            fail $where [dict get $lines footer] "footer is a list of pairs: a text and a page file or a URL"
        }
        foreach {text to} $v {
            if {[string trim $text] eq "" || [string trim $to] eq "" || [regexp {\s} $to]} {
                fail $where [dict get $lines footer] "a link of footer has a text and a page file or a URL with no space: \"$text\" \"$to\""
            }
        }
    }
    # The redirect pages: pairs of an old path of the output and a page
    # file or a URL. An old path is a folder that ends with "/" or a
    # file .html, with no "/" at its start and no "..". The build checks
    # the page files and the other files of the output.
    if {[dict exists $site redirects]} {
        set v [dict get $site redirects]
        set l [dict get $lines redirects]
        if {[catch {llength $v} n] || $n % 2} {
            fail $where $l "redirects is a list of pairs: an old path and a page file or a URL"
        }
        foreach {old new} $v {
            if {![regexp {^[^/\s"<>?#][^\s"<>?#]*(/|\.html?)$} $old] || [regexp {(^|/)\.\.?(/|$)} $old]} {
                fail $where $l "an old path of redirects is a folder that ends with \"/\" or a file .html, from the top of the site: $old"
            }
            if {$new eq "" || [regexp {\s} $new]} {
                fail $where $l "the target of the old path $old of redirects is a page file or a URL with no space"
            }
        }
    }
    # The logo and the icons: files of the site of a known kind.
    if {[dict exists $site logo] && [dict get $site logo] ne ""} {
        if {[llength [dict get $site logo]] != 1 || ![regexp {\.(svg|png)$} [dict get $site logo]]} {
            fail $where [dict get $lines logo] "logo is one file .svg or .png"
        }
    }
    if {[dict exists $site icons]} {
        foreach f [dict get $site icons] {
            if {![regexp {\.(svg|png|ico)$} $f]} {
                fail $where [dict get $lines icons] "an icon is a file .svg, .png, or .ico: $f"
            }
        }
    }
    if {[dict exists $site image] && [llength [dict get $site image]] > 1} {
        fail $where [dict get $lines image] "image is one URL"
    }
    # The size of the card image, a width and a height in pixels.
    if {[dict exists $site imagesize] && [dict get $site imagesize] ne ""} {
        set v [dict get $site imagesize]
        if {[catch {llength $v} n] || $n != 2 || ![regexp {^[1-9][0-9]*$} [lindex $v 0]] || ![regexp {^[1-9][0-9]*$} [lindex $v 1]]} {
            fail $where [dict get $lines imagesize] "imagesize is a width and a height in pixels: $v"
        }
    }
    if {[dict exists $site parts] && [dict get $site parts] ni {labels details}} {
        fail $where [dict get $lines parts] "parts must be labels or details"
    }
    # The kinds of search: json (also 1), the index of lib/search.tcl, or
    # 0 for none.
    if {[dict exists $site search]} {
        switch -- [dict get $site search] {
            0 {}
            1 - json { dict set site search 1 }
            default { fail $where [dict get $lines search] "search must be json, 1, or 0" }
        }
    }
    # The panel of the search field: 1 or 0. It needs the search.
    if {[dict exists $site panel]} {
        if {[dict get $site panel] ni {0 1}} {
            fail $where [dict get $lines panel] "panel must be 1 or 0"
        }
        if {[dict get $site panel] && [dict exists $site search] && ![dict get $site search]} {
            fail $where [dict get $lines panel] "panel 1 needs the search: remove search 0"
        }
    }
    # The command reference of the search: a folder, and the folder of
    # its pages (default reference/).
    if {[dict exists $site reference] && [llength [dict get $site reference]] > 2} {
        fail $where [dict get $lines reference] "reference is a folder and the folder of its pages"
    }
    if {[dict exists $site ztcl] && [llength [dict get $site ztcl]] > 1} {
        fail $where [dict get $lines ztcl] "ztcl is one folder"
    }
    if {[dict exists $site ztk] && [llength [dict get $site ztk]] > 1} {
        fail $where [dict get $lines ztk] "ztk is one folder"
    }
    # Raw HTML of a page: escape (the default) writes it as text, and
    # keep writes it as HTML.
    if {[dict exists $site html] && [dict get $site html] ni {escape keep}} {
        fail $where [dict get $lines html] "html must be escape or keep"
    }
    # The ranking by meaning (lib/meaning.tcl): 0 turns it off, and 1 or a
    # dict of its keys turns it on. It is on by default with the panel (panel 1).
    if {[dict exists $site meaning] && [dict get $site meaning] ni {0 1}} {
        set v [dict get $site meaning]
        set l [dict get $lines meaning]
        if {[catch {dict size $v}]} { fail $where $l "meaning is 0 or a list of keys and values" }
        dict for {k x} $v {
            if {$k ni {sources weight steps synonyms reuse limit}} {
                fail $where $l "unknown key \"$k\" of meaning: must be sources, weight, steps, synonyms, reuse, or limit"
            }
            if {$k eq "weight" && !([string is double -strict $x] && $x >= 0 && $x <= 1)} {
                fail $where $l "the weight of meaning is a number from 0 to 1"
            }
            if {$k eq "reuse" && !([string is double -strict $x] && $x >= 0 && $x <= 100)} {
                fail $where $l "the reuse of meaning is a percent from 0 to 100"
            }
            if {$k eq "limit" && !([string is integer -strict $x] && $x >= 1 && $x <= 86400)} {
                fail $where $l "the limit of meaning is a count of seconds from 1 to 86400"
            }
            if {$k eq "synonyms" && ([catch {llength $x} n] || $n % 2)} {
                fail $where $l "the synonyms of meaning are pairs of a text and a page path"
            }
            if {$k eq "steps" && !([string is integer -strict $x] && $x >= 1 && $x <= 1000)} {
                fail $where $l "the steps of meaning is an integer from 1 to 1000"
            }
        }
    }
    # The PDF output: a dict of the book, or none.
    if {[dict exists $site pdf]} {
        set v [dict get $site pdf]
        set l [dict get $lines pdf]
        if {[catch {dict size $v}]} { fail $where $l "pdf is a list of keys and values" }
        dict for {k x} $v {
            if {$k ni {title subtitle author publisher edition license size file pages skip cover}} {
                fail $where $l "unknown key \"$k\" of pdf: must be title, subtitle, author, publisher, edition, license, size, file, pages, skip, or cover"
            }
        }
        if {[dict exists $v size] && ![regexp {^\d+(\.\d+)?x\d+(\.\d+)?$} [dict get $v size]]} {
            fail $where $l "the size of pdf is the width and the height in inches, such as 6x9"
        }
        if {[dict exists $v size]} {
            lassign [split [dict get $v size] x] pw ph
            if {$pw < 3 || $pw > 12 || $ph < 4 || $ph > 15} {
                fail $where $l "the size of pdf is from 3x4 to 12x15 inches"
            }
        }
        if {[dict exists $v pages] && [dict get $v pages] ni {0 1}} {
            fail $where $l "the pages of pdf is 0 or 1"
        }
        if {[dict exists $v skip] && [catch {llength [dict get $v skip]}]} {
            fail $where $l "the skip of pdf is a list of pages, such as skip {docs/index.md}"
        }
        if {[dict exists $v cover] && ![regexp -nocase {^[^:]+\.(png|jpe?g)$} [dict get $v cover]]} {
            fail $where $l "the cover of pdf is a PNG or a JPEG, such as cover {book/cover.png}"
        }
        if {[dict exists $v file] && ![regexp {^[A-Za-z0-9._-]+\.pdf$} [dict get $v file]]} {
            fail $where $l "the file of pdf is a name that ends with .pdf, with no folder"
        }
    }
    # The other sites of the search: pairs of a name and the URL of the
    # top of the site, from the root of the host or with its origin. The
    # URL gets a "/" at the end.
    if {[dict exists $site search_also]} {
        set v [dict get $site search_also]
        set l [dict get $lines search_also]
        if {[catch {llength $v} n] || $n % 2} { fail $where $l "search_also is pairs of a name and a URL" }
        if {!([dict exists $site panel] && [dict get $site panel])} { fail $where $l "search_also needs the panel: add panel 1" }
        set fixed {}
        foreach {name url} $v {
            if {![regexp {^[A-Za-z0-9._-]+$} $name]} {
                fail $where $l "the name of a site of search_also is letters, digits, \".\", \"_\", and \"-\": $name"
            }
            if {![regexp {^(https?://[^/\s"<>]+)?/[^\s"<>]*$} $url]} {
                fail $where $l "the URL of a site of search_also starts with https://, http://, or /: $url"
            }
            if {![string match */ $url]} { append url / }
            lappend fixed $name $url
        }
        dict set site search_also $fixed
    }
    dict for {key value} $defaults {
        if {![dict exists $site $key]} { dict set site $key $value }
    }
    dict set site lines $lines
    return $site
}

# True when the value of the key pages is the name of a file of pages.
proc fm::sitefile::pagesfile {value} {
    expr {[string first \n $value] < 0 && [llength $value] == 1 && [string match *.fm $value]}
}

# The page path of a Markdown file SRC in the folder DOCS of pages: the
# path in DOCS without ".md", as a folder. README.md and index.md are the
# page of their folder.
proc fm::sitefile::pagepath {src docs} {
    set path $src
    if {$docs ne "" && [string match $docs/* $src]} {
        set path [string range $src [string length $docs/] end]
    }
    set path [regsub {\.md$} $path ""]
    set name [lindex [split $path /] end]
    if {$name in {README index}} {
        set dir [fm::url::dir $path]
        if {$dir eq ""} { return "" }
        return $dir/
    }
    return $path/
}

# Reads a list of pages. DOCS is the folder of the pages, for the default
# page path.
proc fm::sitefile::pagelist {text docs {where pages}} {
    set out {}
    set group ""
    set numbered 0
    set count 0
    set seen [dict create]
    foreach rec [records $text $where] {
        lassign $rec line words
        if {[lindex $words 0] eq "group"} {
            if {[llength $words] ni {2 3} || ([llength $words] == 3 && [lindex $words 2] ne "numbered")} {
                fail $where $line "a group line is \"group NAME ?numbered?\""
            }
            set group [lindex $words 1]
            set numbered [expr {[llength $words] == 3}]
            continue
        }
        if {[llength $words] < 1 || [llength $words] > 3} {
            fail $where $line "a page line is \"FILE ?PATH? ?LABEL?\": $words"
        }
        lassign $words src page label
        if {[regexp {^https?://} $src]} {
            if {[llength $words] != 3 || $page ne "" || [string trim $label] eq "" || [regexp {\s} $src]} {
                fail $where $line "a menu item of another site is \"URL {} LABEL\": $words"
            }
            lappend out [dict create url $src group $group label $label]
            continue
        }
        if {![string match *.md $src]} {
            fail $where $line "a page is a Markdown file (.md): $src"
        }
        if {[llength $words] < 2} { set page [pagepath $src $docs] }
        if {$page ne "" && ![string match */ $page] && ![string match *.html $page]} {
            fail $where $line "a page path is \"\", a folder that ends with \"/\", or a file .html: $page"
        }
        if {[string match /* $page] || [string match *..* $page]} {
            fail $where $line "a page path is relative and has no \"..\": $page"
        }
        if {[dict exists $seen src $src]} {
            fail $where $line "the file $src is twice in the list"
        }
        if {[dict exists $seen page $page]} {
            fail $where $line "the page path \"$page\" is twice in the list"
        }
        dict set seen src $src 1
        dict set seen page $page 1
        set p [dict create src $src page $page group $group label $label]
        if {$numbered} { dict set p number [incr count] }
        lappend out $p
    }
    return $out
}
