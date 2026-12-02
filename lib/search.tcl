# SPDX-License-Identifier: MIT
#
# The search index of a site, with no access to the host. `index` reads
# the HTML of each page and gives the text of search.json:
#
#   v       1, the format of the index
#   pages   a list of [page path, title, description] for each page
#   heads   a list of [page number, anchor, text] for each heading of
#           level 2 and 3
#   words   a map of each word to the pages that have it: the page
#           numbers in order, each as the step from the number before it
#           in base 36, joined with ","
#   common  the words that more than half of the pages have, when the
#           site has 20 pages or more. They are not in `words`, and a
#           query does not use them.
#
# A word is a run of letters, digits, and "_", in lower case, of 2 to 32
# characters. The page script web/search.js reads the index and finds
# the pages that have each word of a query.

namespace eval fm::search {}

# A JSON string.
proc fm::search::str {text} {
    set text [string map {\\ \\\\ \" \\\" \n \\n \r \\r \t \\t} $text]
    regsub -all {[\x00-\x1f]} $text {} text
    return "\"$text\""
}

# The plain text of HTML: no tags, and the entities of ztcl::markdown as
# their characters.
proc fm::search::text {html} {
    regsub -all {<[^>]*>} $html " " text
    return [string map {&lt; < &gt; > &quot; \" &#39; ' &amp; &} $text]
}

# The words of a text, each one time.
proc fm::search::words {text} {
    set out [dict create]
    foreach w [regexp -all -inline {\w{2,32}} [string tolower $text]] {
        dict set out $w 1
    }
    return [dict keys $out]
}

proc fm::search::b36 {n} {
    set digits 0123456789abcdefghijklmnopqrstuvwxyz
    if {$n == 0} { return 0 }
    set out ""
    while {$n > 0} {
        set out [string index $digits [expr {$n % 36}]]$out
        set n [expr {$n / 36}]
    }
    return $out
}

# PAGES is a list of dicts with the keys page, title, description, and
# body (the HTML of the page).
proc fm::search::index {pages} {
    set plist {}
    set heads {}
    set post [dict create]
    set i 0
    foreach p $pages {
        set body [dict get $p body]
        lappend plist "\[[str [dict get $p page]],[str [text [dict get $p title]]],[str [text [dict get $p description]]]\]"
        foreach {- id inner} [regexp -all -inline {<h[23] id="([^"]*?)">(.*?)</h[23]>} $body] {
            lappend heads "\[$i,[str [text $id]],[str [string trim [regsub -all {\s+} [text $inner] " "]]]\]"
        }
        foreach w [words "[dict get $p title] [text $body]"] {
            dict lappend post $w $i
        }
        incr i
    }
    set common {}
    set out {}
    foreach w [lsort [dict keys $post]] {
        set list [dict get $post $w]
        if {$i >= 20 && [llength $list] * 2 > $i} {
            lappend common [str $w]
            continue
        }
        set last 0
        set steps {}
        foreach n $list {
            lappend steps [b36 [expr {$n - $last}]]
            set last $n
        }
        lappend out "[str $w]:[str [join $steps ,]]"
    }
    return "{\"v\":1,\n\"pages\":\[[join $plist ,\n]\],\n\"heads\":\[[join $heads ,\n]\],\n\"common\":\[[join $common ,]\],\n\"words\":{[join $out ,\n]}}\n"
}
