# SPDX-License-Identifier: MIT
#
# The search engine of a site, in Tcl, with no access to the host. The
# panel of the search field (web/panel.tcl) runs it in the WebAssembly
# build of ztcl, and tools/search-quality.tcl runs it with the `ztcl`
# program. Both run the same code.
#
# `load` reads search.json (the format is at the top of lib/search.tcl),
# and `text` reads search.txt, the plain text of each page on one line.
# `find` gives the results of a query, best first.
#
# The words of a query. A word is a run of letters, digits, and "_", in
# lower case. A query of more than one word drops the common English
# words ("a", "the", "to"), so "sort a list" is "sort list". Each word
# matches the words of the index in these forms, each with a weight:
#
#   exact     the same word                                    1.0
#   synonym   a word of the key `synonyms` of the index        0.8
#   stem      the same stem: "sorting" and "sorts" are "sort"  0.9
#   prefix    a word that starts with it (the last word only,
#             while the reader types)                          0.7
#   typo      for a word of 4 letters or more with no exact
#             match: an edit distance of 1, or of 2 for a word
#             of 7 letters or more. A swap of two letters is
#             one edit ("lsrot" is "lsort").                   0.6
#   part      a word of a command name that has it ("sort" in
#             "lsort"), for a word of 3 letters or more        0.5
#
# The score of an entry. Each word of the query must match the title of
# the entry, its line, or (for a page) the text of its page. The score
# adds:
#
#   1000  the title is the query (an exact name, such as "wm title");
#         The words of the query that are the last parts of a name
#         with "::" count too ("usb request" is web::usb::request). A
#         query with "::" is a name: a title with no "::" is not it;
#    300  the title is one word, and the query is a typo of it or a part
#         of it;
#    100  the title has the query as a phrase;
#     60  times the mean weight of the words of the query in the title,
#         when the title has each word;
#     15  times the part of the words of the query in the line;
#     10  times the BM25 score of the page of the entry, over its text,
#         divided by the best BM25 score of the query;
#      5  for a command or a subcommand;
#   -150  for a section of a changelog, unless the query is its title.
#
# An entry with no word of the query in its title or line, but with each
# word in the text of its page, goes to the group Text.
#
# The groups. A result is in the group of its kind: Commands (command and
# subcommand), Guides, Options, Sections (headings), and Text. The group
# of the best result goes first, so an exact command name is the first
# result. `hook` adds a proc of a site: a hook `query` gets the query and
# gives the query, and a hook `rank` gets the query and the results and
# gives the results.
#
# Filters. A word KIND: in the query, such as "command:lsort", keeps the
# results of that kind only: a kind of the index (command, subcommand,
# option, guide, heading, text) or a short form of one (cmd, sub, opt,
# page, section). "in:GROUP" keeps the results of the pages of a group
# of the menu, such as "in:reference". A site adds its own filters with
# `filter`, such as widget: on the ztk site. Two filters of the same
# sort (two kinds, two groups, two filters of the site) keep a result
# that one of them keeps; filters of two sorts keep a result that both
# keep. A word with a name that is not a filter stays a word of the
# query. With filters, the entries whose title starts with the text
# come first, then the other results of `find`. `complete` gives the
# titles that complete the text after the filters.

package require ztcl::json

namespace eval fm::find {
    # The index: the pages, their lengths in words, the entries, the
    # words of the title of each entry, the entries of each word of a
    # title, the words of the index with their pages, the sorted words,
    # the stems, the synonyms, and the text of each page.
    variable pages {}
    variable lens {}
    variable avglen 1
    # Each entry is a list of its kind, page, anchor, title, line, data,
    # title in lower case, and data in other languages (a dict).
    variable entries {}
    # The programming language of the data of the entries (the key lang
    # of the index), or "".
    variable lang ""
    variable tokens {}
    variable byToken {}
    variable nameTokens {}
    # The sorted words of the titles of the entries.
    variable tkeys {}
    variable words {}
    variable keys {}
    variable stems {}
    variable synonyms {}
    variable text {}
    variable pageOf {}
    variable panes 0
    variable common {}
    # The words of the line of each entry, and the entry of each page.
    variable lineTokens {}
    variable pageEntry {}
    # The caches: the decoded pages of each word, the expansions of each
    # word of a query, and the words of the index by their first letter.
    variable decoded {}
    variable bmCache {}
    variable expanded {}
    variable buckets {}
    variable partOf {}
    # The hooks of the site.
    variable hooks {query {} rank {}}
    # The words of a request that a page rarely has: a query with more
    # words does not need them, but they add to the score.
    variable soft {make create new add build get set show use using want need write widget command function}
    variable stop {a an the to of in on for and or with how do i is it my by from as at be can what which}
    variable groupOf {command Commands subcommand Commands guide Guides option Options heading Sections text Text}
    variable order {Commands Guides Options Sections Text}
    variable caps {Commands 6 Guides 4 Options 3 Sections 4 Text 3}
    # The short forms of the kinds of the filters.
    variable kindAlias {cmd command cmds command commands command sub subcommand subcommands subcommand
        opt option opts option options option page guide pages guide guides guide
        section heading sections heading sec heading headings heading}
    # The filters of the site: a name and the proc that gets a result and
    # gives 1 to keep it (`filter`).
    variable siteFilters {}
    # The group of the menu of each page.
    variable menuOf {}
    # The kinds of the entries of the index.
    variable kindNames {}
    # The value of each variable above, before a load or a hook of the
    # site, for `site`.
    variable initial {}
    foreach v [info vars [namespace current]::*] {
        if {![array exists $v] && [namespace tail $v] ne "initial"} { dict set initial [namespace tail $v] [set $v] }
    }
    unset v
}

# Makes the engine of another site NAME, the namespace
# fm::find::site::NAME, and gives the namespace. It has a copy of each
# proc of fm::find and the first value of each variable, with no hook and
# no filter of this site. Each name fm::find:: in the body of a proc is
# the name in the namespace of the copy. Its `load` reads the index of
# that site, and its `find` gives the results of that site.
proc fm::find::site {name} {
    variable initial
    set ns ::fm::find::site::$name
    if {[namespace exists $ns]} { namespace delete $ns }
    namespace eval $ns {}
    dict for {v value} $initial { set ${ns}::$v $value }
    foreach p [info procs ::fm::find::*] {
        set tail [namespace tail $p]
        if {$tail eq "site"} { continue }
        set params {}
        foreach a [info args $p] {
            lappend params [expr {[info default $p $a d] ? [list $a $d] : $a}]
        }
        proc ${ns}::$tail $params [string map [list fm::find:: [string range $ns 2 end]::] [info body $p]]
    }
    return $ns
}

# The words of a text.
proc fm::find::words {text} {
    regexp -all -inline {\w{1,32}} [string tolower $text]
}

# The stem of a word: a short form for the English endings, so that
# "sorting", "sorted", and "sorts" are "sort". lib/search.tcl has the same
# rules.
proc fm::find::stem {w} {
    set n [string length $w]
    if {$n <= 3} { return $w }
    if {[regexp {^(.+[^aeiou])ies$} $w -> b]} { return ${b}y }
    if {$n > 5 && [regexp {^(.+?)(ing|ed)$} $w -> b]} {
        # A double letter at the end: "running" is "run".
        if {[regexp {^(.*)([bdgklmnprt])\2$} $b -> c d]} { return $c$d }
        return $b
    }
    if {[regexp {^(.+(?:ss|sh|ch|x|z))es$} $w -> b]} { return $b }
    if {[regexp {^(.+[^su])s$} $w -> b]} { return $b }
    return $w
}

# Adds the proc NAME to the hooks of KIND: query or rank.
proc fm::find::hook {kind name} {
    variable hooks
    dict lappend hooks $kind $name
}

# Reads the text of search.json. Gives the count of the pages.
proc fm::find::load {json} {
    variable pages
    variable lens
    variable avglen
    variable entries
    variable tokens
    variable byToken
    variable nameTokens
    variable words
    variable keys
    variable stems
    variable synonyms
    variable pageOf
    variable common
    variable lineTokens
    variable pageEntry
    variable decoded {}
    variable bmCache {}
    variable expanded {}
    variable buckets {}
    variable partOf {}
    variable titles
    unset -nocomplain titles
    set d [ztcl::json parse $json]
    set pages {}
    set pageOf {}
    set n 0
    variable menuOf {}
    set gnames [expr {[dict exists $d groups] ? [dict get $d groups] : {}}]
    foreach p [dict get $d pages] {
        lassign $p path title desc g usage
        lappend pages [list $path $title $desc $usage]
        if {[string is integer -strict $g] && $g >= 0 && $g < [llength $gnames]} { set g [lindex $gnames $g] }
        dict set menuOf $path $g
        dict set pageOf $path $n
        incr n
    }
    # The headings of each page, in order: a list of the anchor and the
    # text, for the section of a match.
    variable headsOf {}
    variable entryAt {}
    if {[dict exists $d heads]} {
        foreach h [dict get $d heads] {
            lassign $h hn anchor htext
            dict lappend headsOf $hn [list $anchor $htext]
        }
    }
    variable panes [expr {[dict exists $d panes] && [dict get $d panes]}]
    # The programming language of the data of the entries, or "".
    variable lang [expr {[dict exists $d lang] ? [dict get $d lang] : ""}]
    set lens [expr {[dict exists $d lens] ? [dict get $d lens] : [lrepeat $n 100]}]
    set sum 0
    foreach l $lens { incr sum $l }
    set avglen [expr {$n ? max(1.0, double($sum) / $n) : 1.0}]
    set kinds [dict get $d kinds]
    set entries {}
    set tokens {}
    set byToken {}
    set nameTokens {}
    set lineTokens {}
    set pageEntry {}
    set i 0
    foreach e [dict get $d entries] {
        lassign $e k path anchor title line data langs mark
        set kind [lindex $kinds $k]
        if {$kind eq ""} { set kind guide }
        set tw [words $title]
        lappend entries [list $kind $path $anchor $title $line $data [string tolower [string trim $title]] $langs $mark]
        lappend tokens $tw
        lappend lineTokens [words $line]
        if {$anchor eq "" && $kind ne "heading" && ![dict exists $pageEntry $path]} { dict set pageEntry $path $i }
        if {![dict exists $entryAt $path#$anchor]} { dict set entryAt $path#$anchor $i }
        foreach t [lsort -unique $tw] {
            dict lappend byToken $t $i
            if {$kind in {command subcommand}} { dict set nameTokens $t 1 }
        }
        incr i
    }
    set nameTokens [dict keys $nameTokens]
    variable kindNames [lsort -unique [lmap e $entries { lindex $e 0 }]]
    variable tkeys [lsort [dict keys $byToken]]
    set words [dict get $d words]
    set keys [dict keys $words]
    set stems [expr {[dict exists $d stems] ? [dict get $d stems] : {}}]
    set synonyms [expr {[dict exists $d synonyms] ? [dict get $d synonyms] : {}}]
    set common {}
    foreach w [dict get $d common] { dict set common $w 1 }
    return $n
}

# Reads search.txt: the plain text of each page, one page on each line.
proc fm::find::text {data} {
    variable text
    set text [split $data \n]
}

# The pages of the word W of the index: a dict of the page number and
# the count of the word on the page.
proc fm::find::postings {w} {
    variable words
    variable decoded
    if {[dict exists $decoded $w]} { return [dict get $decoded $w] }
    set out {}
    if {[dict exists $words $w]} {
        lassign [split [dict get $words $w] ";"] steps tfs
        set n 0
        set i 0
        foreach s [split $steps ,] {
            incr n [b36 $s]
            set tf [string index $tfs $i]
            dict set out $n [expr {$tf eq "" ? 1 : [b36 $tf]}]
            incr i
        }
    }
    dict set decoded $w $out
    return $out
}

# The BM25 score of each page for the word W of the index, with a weight
# of 1: a dict of the page number and the score.
proc fm::find::bm25 {w} {
    variable bmCache
    variable lens
    variable avglen
    variable pages
    if {[dict exists $bmCache $w]} { return [dict get $bmCache $w] }
    set post [postings $w]
    set df [dict size $post]
    set out {}
    if {$df} {
        set npages [llength $pages]
        set idf [expr {log(1.0 + ($npages - $df + 0.5) / ($df + 0.5))}]
        dict for {n tf} $post {
            dict set out $n [expr {$idf * $tf * 2.2 / ($tf + 1.2 * (0.25 + 0.75 * [lindex $lens $n] / $avglen))}]
        }
    }
    dict set bmCache $w $out
    return $out
}

# A number in base 36.
proc fm::find::b36 {s} {
    set v 0
    foreach c [split $s ""] {
        set v [expr {$v * 36 + [string first $c 0123456789abcdefghijklmnopqrstuvwxyz]}]
    }
    return $v
}

# The edit distance of A and B, with a swap of two letters as one edit,
# or MAX + 1 when it is more than MAX.
proc fm::find::distance {a b max} {
    set la [string length $a]
    set lb [string length $b]
    if {abs($la - $lb) > $max} { return [expr {$max + 1}] }
    set prev2 {}
    set prev {}
    for {set j 0} {$j <= $lb} {incr j} { lappend prev $j }
    for {set i 1} {$i <= $la} {incr i} {
        set cur [list $i]
        set ca [string index $a [expr {$i - 1}]]
        set low $i
        for {set j 1} {$j <= $lb} {incr j} {
            set cb [string index $b [expr {$j - 1}]]
            set cost [expr {$ca eq $cb ? 0 : 1}]
            set v [expr {min([lindex $prev $j] + 1, [lindex $cur end] + 1, [lindex $prev [expr {$j - 1}]] + $cost)}]
            if {$i > 1 && $j > 1 && $ca eq [string index $b [expr {$j - 2}]] && [string index $a [expr {$i - 2}]] eq $cb} {
                set v [expr {min($v, [lindex $prev2 [expr {$j - 2}]] + 1)}]
            }
            lappend cur $v
            if {$v < $low} { set low $v }
        }
        if {$low > $max} { return [expr {$max + 1}] }
        set prev2 $prev
        set prev $cur
    }
    return [lindex $prev end]
}

# The words of the index for the word W of a query: a dict of each word
# and its weight. OPEN is 1 when W is the last word and the reader still
# types it.
proc fm::find::expand {w open} {
    variable words
    variable keys
    variable stems
    variable synonyms
    variable expanded
    variable buckets
    variable partOf
    variable nameTokens
    variable common
    variable byToken
    set key $w/$open
    if {[dict exists $expanded $key]} { return [dict get $expanded $key] }
    set out {}
    set exact [expr {[dict exists $words $w] || [dict exists $common $w] || [dict exists $byToken $w]}]
    if {$exact} { dict set out $w 1.0 }
    if {[dict exists $synonyms $w]} {
        foreach s [dict get $synonyms $w] { if {![dict exists $out $s]} { dict set out $s 0.8 } }
    }
    set st [stem $w]
    if {$st ne $w && [dict exists $words $st] && ![dict exists $out $st]} { dict set out $st 0.9 }
    if {[dict exists $stems $st]} {
        foreach s [dict get $stems $st] { if {![dict exists $out $s]} { dict set out $s 0.9 } }
    }
    if {$open} {
        # A word of one or two letters: the words of the titles only. A
        # longer word: the 10 words of the index with the most pages.
        variable tkeys
        set from [expr {[string length $w] < 3 ? $tkeys : $keys}]
        set i [lsearch -sorted -bisect $from $w]
        if {$i < 0 || [lindex $from $i] ne $w} { incr i }
        set found {}
        for {set c 0} {$i < [llength $from] && $c < 400} {incr i; incr c} {
            set k [lindex $from $i]
            if {[string first $w $k] != 0} { break }
            if {![dict exists $out $k]} {
                lappend found [list $k [expr {[dict exists $words $k] ? [string length [dict get $words $k]] : 0}]]
            }
        }
        foreach kc [lrange [lsort -integer -decreasing -index 1 $found] 0 9] { dict set out [lindex $kc 0] 0.7 }
        # The words of the titles that start with W count too.
        if {$from ne $tkeys} {
            set i [lsearch -sorted -bisect $tkeys $w]
            if {$i < 0 || [lindex $tkeys $i] ne $w} { incr i }
            for {set c 0} {$i < [llength $tkeys] && $c < 16} {incr i; incr c} {
                set k [lindex $tkeys $i]
                if {[string first $w $k] != 0} { break }
                if {![dict exists $out $k]} { dict set out $k 0.7 }
            }
        }
    }
    set n [string length $w]
    # A typo: only when no word has the same form or starts with W (or W
    # is rare, below), for a
    # word of 4 letters or more, with 2 edits for 8 letters or more, and
    # no edit of the first letter. A swap of two letters is one edit. The
    # word that the reader still types is near the start of a word of a
    # title: "lappn" is near "lappen" of lappend.
    # A word of the text of one or two pages, and of no title, can be a
    # typo there too, such as the word "messgebox" of a changelog: the
    # typo pass runs for it as well.
    set rare [expr {$exact && ![dict exists $byToken $w] && [dict exists $words $w] && [dict size [postings $w]] <= 2}]
    if {(!$exact || $rare) && $n >= 4 && ([dict size $out] <= $rare)} {
        set max [expr {$n >= 8 ? 2 : 1}]
        # The typos of the words of the titles: the names that a reader
        # types.
        # The parts of a name count too, when the index has them as
        # words: "messagebox" of tk_messageBox.
        if {![dict size $buckets]} {
            set seen {}
            foreach k [dict keys $byToken] {
                foreach part [list $k {*}[split $k _:-]] {
                    if {[dict exists $seen $part] || [string length $part] < 4} { continue }
                    if {$part ne $k && ![dict exists $words $part]} { continue }
                    if {$part ne $k} { dict lappend partOf $part $k }
                    dict set seen $part 1
                    dict lappend buckets [string index $part 0] $part
                }
            }
        }
        set c [string index $w 0]
        set cands [expr {[dict exists $buckets $c] ? [dict get $buckets $c] : {}}]
        set abbrev {}
        foreach k [lsearch -all -inline -regexp $cands "^[join [lmap ch [split $w {}] { regsub -all {\W} $ch {\\&} }] .*]"] { dict set abbrev $k 1 }
        foreach k $cands {
            if {[dict exists $out $k]} { continue }
            set kn [string length $k]
            # A typo of the whole word counts more than a typo of its start.
            set whole [expr {abs($kn - $n) <= $max ? [distance $w $k $max] : $max + 1}]
            if {$whole <= $max} {
                dict set out $k [expr {$whole == 1 ? 0.4 : 0.3}]
                continue
            }
            # An abbreviation: each letter of W in order in a word of at
            # most twice its length, such as "lsrch" for lsearch.
            if {$kn > $n && $kn <= 2 * $n && [dict exists $abbrev $k]} {
                dict set out $k 0.3
                continue
            }
            if {!$open || $kn <= $n} { continue }
            set d [expr {$max + 1}]
            foreach len [list $n [expr {$n + 1}] [expr {$n - 1}]] {
                if {$len > $kn} { continue }
                set d [expr {min($d, [distance $w [string range $k 0 $len-1] $max])}]
            }
            if {$d <= $max} { dict set out $k [expr {$d == 1 ? 0.35 : 0.25}] }
        }
        # A name with a part that the typo found: tk_messagebox for
        # "messgebox".
        foreach {k wt} $out {
            if {$wt >= 0.5 || ![dict exists $partOf $k]} { continue }
            foreach t [dict get $partOf $k] {
                if {![dict exists $out $t]} { dict set out $t $wt }
            }
        }
    }
    if {$n >= 3} {
        foreach part [lsort -unique [list $w $st]] {
            if {[string length $part] < 3} { continue }
            foreach t $nameTokens {
                if {$t ne $part && [string first $part $t] >= 0 && ![dict exists $out $t]} { dict set out $t 0.5 }
            }
        }
    }
    dict set expanded $key $out
    return $out
}

# The best weight of the words LIST in the expansions EXP, or 0.
proc fm::find::best {list exp} {
    set b 0
    foreach t $list {
        if {[dict exists $exp $t]} {
            set v [dict get $exp $t]
            if {$v > $b} { set b $v }
        }
    }
    return $b
}

# The results of QUERY, best first: a list of dicts with the keys kind,
# group, page, anchor, title, line, data, score, entry, and terms (the
# words of the index that matched, for the snippet).
proc fm::find::find {query {limit 20}} {
    variable hooks
    variable entries
    variable tokens
    variable byToken
    variable pages
    variable pageOf
    variable lens
    variable avglen
    variable stop
    variable soft
    variable groupOf
    variable lineTokens
    variable pageEntry
    # The filters of the query, such as command:.
    set f [parse $query]
    if {[dict get $f on]} { return [filtered $f $limit] }
    foreach h [dict get $hooks query] { set query [$h $query] }
    set q [string trim [regsub -all {\s+} [string tolower $query] " "]]
    set qs [words $q]
    if {![llength $qs] || [string length $q] < 1} { return {} }
    # One or two letters: the names that start with them.
    if {[llength $qs] == 1 && [string length $q] <= 2 && ![regexp {\s$} $query]} { return [short $q [expr {$limit * 3}]] }
    set kept [lmap w $qs { if {$w in $stop} continue; set w }]
    if {[llength $kept]} { set qs $kept }
    set open [expr {![regexp {\s$} $query]}]
    set last [expr {[llength $qs] - 1}]
    # The soft words of the query, when it has other words.
    set opt [lmap w $qs { expr {$w in $soft ? 1 : 0} }]
    if {[lsearch -exact $opt 0] < 0} { set opt [lrepeat [llength $qs] 0] }
    set qn [join [lmap w $qs o $opt { if {$o} continue; set w }] " "]
    set glued [string map {" " ""} $qn]
    # The expansions of each word, the BM25 score of each page for each
    # word, and the pages that have each word.
    variable common
    set exps {}
    set npages [llength $pages]
    set bm {}
    set i 0
    foreach w $qs {
        set short [expr {$open && $i == $last && [string length $w] < 3}]
        set exp [expand $w [expr {$open && $i == $last}]]
        lappend exps $exp
        # A word of one or two letters that the reader still types
        # matches the titles only: the text of the pages has too many
        # words that start with it.
        if {$short} {
            lappend bm *
            incr i
            continue
        }
        set score {}
        # The pages of the words before this one: a page outside them is
        # no result, so only they count.
        # A test of `$within ne ""` compares the text of the dict, so a
        # flag tells if the pages are limited.
        set limited [info exists allowed]
        set within [expr {$limited ? $allowed : {}}]
        set isOpen [expr {$open && $i == $last}]
        # The words that start with the word that the reader still types:
        # the 3 with the most pages count in the text too ("lapp" finds
        # the pages that use lappend).
        set inText {}
        if {$isOpen} {
            set pre {}
            dict for {k wt} $exp { if {$wt == 0.7} { lappend pre [list $k [dict size [postings $k]]] } }
            foreach kc [lrange [lsort -integer -decreasing -index 1 $pre] 0 2] { dict set inText [lindex $kc 0] 1 }
        }
        dict for {k wt} $exp {
            if {$isOpen && $wt == 0.7 && ![dict exists $inText $k]} { continue }
            set b [bm25 $k]
            if {$limited && [dict size $within] < [dict size $b]} {
                dict for {n -} $within {
                    if {![dict exists $b $n]} { continue }
                    set s [expr {$wt * [dict get $b $n]}]
                    if {![dict exists $score $n] || [dict get $score $n] < $s} { dict set score $n $s }
                }
                continue
            }
            dict for {n s} $b {
                if {$limited && ![dict exists $within $n]} { continue }
                set s [expr {$wt * $s}]
                if {![dict exists $score $n] || [dict get $score $n] < $s} { dict set score $n $s }
            }
        }
        # A common word is on most pages: it does not limit the pages.
        if {![dict size $score] && [dict exists $common $w]} { set score * }
        if {[lindex $opt $i]} { set score * }
        if {$score ne "*" && [dict size $score]} { set allowed $score }
        lappend bm $score
        incr i
    }
    set bm [lsearch -all -inline -not -exact $bm *]
    # The pages with each word, and their BM25 score.
    set pageScore {}
    set first [expr {[llength $bm] ? [lindex $bm 0] : {}}]
    dict for {n s} $first {
        set total $s
        foreach other [lrange $bm 1 end] {
            if {![dict exists $other $n]} { set total -1; break }
            set total [expr {$total + [dict get $other $n]}]
        }
        if {$total >= 0} { dict set pageScore $n $total }
    }
    # The 150 best pages only.
    if {[dict size $pageScore] > 150} {
        set pageScore [dict create {*}[concat {*}[lrange [lsort -real -decreasing -stride 2 -index 1 $pageScore] 0 299]]]
    }
    set top 0.0
    dict for {n s} $pageScore { if {$s > $top} { set top $s } }
    # The candidate entries: the entries with a word of the query in the
    # title, and the entry of each page of pageScore.
    set cands {}
    foreach exp $exps {
        dict for {k -} $exp {
            if {[dict exists $byToken $k]} { foreach e [dict get $byToken $k] { dict set cands $e 1 } }
        }
    }
    foreach n [dict keys $pageScore] {
        set path [lindex $pages $n 0]
        if {[dict exists $pageEntry $path]} { dict set cands [dict get $pageEntry $path] 1 }
    }
    # A name with "::" that the reader still types, such as "ztcl::m":
    # the entries whose title starts with it.
    if {$open && [string first :: $q] >= 0 && [string first " " $q] < 0} {
        variable titles
        if {![info exists titles]} { set titles [lmap en $entries { lindex $en 6 }] }
        foreach e [lsearch -all -glob $titles [string map {* \\* ? \\? [ \\[ ] \\] \\ \\\\} $q]*] { dict set cands $e 1; dict set named $e 1 }
    }
    set nq [llength $qs]
    set colons [expr {[string first :: $q] >= 0}]
    if {![info exists named]} { set named {} }
    set rows {}
    foreach e [dict keys $cands] {
        lassign [lindex $entries $e] kind path anchor title line data lt
        set tw [lindex $tokens $e]
        set lw [lindex $lineTokens $e]
        set tsum 0.0
        set tall 1
        set lhit 0
        set any 1
        set hit 0
        set terms {}
        foreach exp $exps o $opt {
            set bt [best $tw $exp]
            set bl [best $lw $exp]
            if {$bt > 0} { set tsum [expr {$tsum + $bt}] } elseif {!$o} { set tall 0 }
            if {$bl > 0} { incr lhit }
            if {$bt == 0 && $bl == 0} { if {!$o} { set any 0 } } else { incr hit }
        }
        set n [expr {[dict exists $pageOf $path] ? [dict get $pageOf $path] : -1}]
        set pageLevel [expr {$anchor eq "" && $kind ne "heading"}]
        set ps [expr {$pageLevel && [dict exists $pageScore $n] ? [dict get $pageScore $n] : 0.0}]
        if {[dict exists $named $e]} { set any 1 }
        if {!$any && $ps == 0} { continue }
        set score 0.0
        # The title is the query, also with no common words ("The JIT"
        # for "jit"), or the query with no spaces ("tree view").
        set tn [join [lmap w $tw { if {$w in $stop} continue; set w }] " "]
        set tail [string map {" " ""} [regsub {^.*::} $lt ""]]
        # The words of the query are the last parts of a name with "::":
        # "usb request" is web::usb::request.
        set parts [split [string map {:: \u0000} $lt] \u0000]
        set tailOf [expr {[llength $parts] > 1 && [join [lrange $parts end-[expr {$nq - 1}] end] " "] eq $qn}]
        # A query with "::" is a name: a title with no "::" is not it.
        set plain [expr {$colons && [string first :: $lt] < 0}]
        # A query with "::" names a namespace: a name with "::" that does
        # not have that namespace as one of its parts ("ztk::webview" for
        # "web::") comes after the names that have it.
        if {$colons && !$plain} {
            set qparts [lmap p [split [string map {:: \u0000} [string trimright $q :]] \u0000] { if {$p eq ""} continue; set p }]
            set head [lindex $qparts 0]
            if {$head ne "" && ![regexp -- "(^|\[^a-z0-9_\])[regsub -all {\W} $head {\\&}]::" $lt]} {
                set score [expr {$score - 300}]
            }
        }
        if {$lt eq $q} {
            set score [expr {$score + ($kind eq "heading" ? 450 : 2000)}]
        } elseif {!$plain && ($tn eq $qn || $tailOf || ($nq > 1 && $tail eq $glued))} {
            set score [expr {$score + ($kind eq "heading" ? 400 : 1000)}]
        }
        # A section of a changelog comes after the commands and guides,
        # unless the query is its title.
        if {$kind eq "heading" && ([string match changelog* $path] || [string match "changelog*" $lt]) && $lt ne $q && [lindex [split $lt ›] end] ne " $q"} {
            set score [expr {$score - 150}]
        }
        # The name after a namespace is the query: "json" is ztcl::json.
        if {$lt ne $q && [string match *::$q $lt]} { set score [expr {$score + 500}] }
        # The name of a command is a word of the query: "read" of "read a
        # file".
        if {$nq > 1 && $kind in {command subcommand} && $lt in $qs} { set score [expr {$score + 200}] }
        if {[llength $tw] == 1 && $tall && $nq == 1 && ($tsum == 0.4 || $tsum == 0.3 || $tsum == 0.5) && [string length [lindex $qs 0]] >= 4} {
            set score [expr {$score + 300}]
        }
        if {$lt ne $q && [string first $q $lt] >= 0} { set score [expr {$score + 100}] }
        set score [expr {$score + ($tall ? 60.0 : 40.0) * $tsum / $nq}]
        set score [expr {$score + 15.0 * $lhit / $nq}]
        # Each word in the title or the line: "sort a list" and lsort,
        # whose line is "lsort ?OPTION ...? LIST".
        if {$any && $nq > 1} { set score [expr {$score + 20}] }
        if {$top > 0} { set score [expr {$score + 10.0 * $ps / $top}] }
        if {$kind in {command subcommand}} { set score [expr {$score + 5}] }
        # An option comes after a command, unless the query names an option.
        if {$kind eq "option" && [string first - $q] < 0} { set score [expr {$score - 15}] }
        set score [expr {$score - min([string length $lt], 40) / 20.0}]
        # A title that starts with the query that the reader still types:
        # a name, such as array for "arr", more than a title of words.
        if {$open && [string first $q $lt] == 0} {
            # A name of more words that the query starts ("canvas creat"
            # for canvas create) comes before the command of its first
            # word, which has the bonus of a name in the query.
            set score [expr {$score + ([string first " " $lt] < 0 ? ($kind eq "command" ? 120 : 60) : ([string first " " $q] > 0 && $kind in {subcommand option command} ? 250 : 30))}]
        }
        set group [dict get $groupOf [expr {[dict exists $groupOf $kind] ? $kind : "guide"}]]
        if {!$hit} { set group Text }
        lappend rows [list $score $e $kind $group $path $anchor $title $line $data]
    }
    set rows [lsort -real -decreasing -index 0 [lsort -integer -index 1 $rows]]
    set out {}
    set seen {}
    set terms {}
    foreach exp $exps { lappend terms {*}[dict keys $exp] }
    foreach r $rows {
        lassign $r score e kind group path anchor title line data
        set key $path#$anchor|$title
        if {[dict exists $seen $key]} { continue }
        dict set seen $key 1
        lappend out [dict create kind $kind group $group page $path anchor $anchor title $title \
            line $line data $data score $score entry $e terms $terms]
    }
    # A hook `rank` gets each candidate with its score, and gives the
    # results in a new order, with new scores.
    if {[llength [dict get $hooks rank]]} {
        foreach h [dict get $hooks rank] { set out [$h $query $out] }
        set out [lsort -decreasing -command fm::find::byScore $out]
    }
    return [lrange $out 0 [expr {$limit * 3 - 1}]]
}

# Adds the filter NAME of the site: NAME: in a query keeps the results
# for which PROC, with the result (a dict of `find`), gives 1.
proc fm::find::filter {name proc} {
    variable siteFilters
    dict set siteFilters [string tolower $name] $proc
}

# The kind of the filter NAME: a kind of the index, "site" for a filter
# of the site, "in", or "" when NAME is no filter.
proc fm::find::filterKind {name} {
    variable kindNames
    variable kindAlias
    variable siteFilters
    set name [string tolower $name]
    if {$name eq "in"} { return in }
    if {[dict exists $siteFilters $name]} { return site }
    if {[dict exists $kindAlias $name]} { set name [dict get $kindAlias $name] }
    if {$name in $kindNames} { return $name }
    return ""
}

# The names of the filters: the kinds of the index, the filters of the
# site, and in.
proc fm::find::filterNames {} {
    variable kindNames
    variable siteFilters
    concat $kindNames [dict keys $siteFilters] in
}

# The groups of the menu, in their order.
proc fm::find::menuGroups {} {
    variable menuOf
    set out {}
    dict for {p g} $menuOf { if {$g ne "" && $g ni $out} { lappend out $g } }
    return $out
}

# The filters of the query QUERY: a dict with the text with no filters
# (text), the kinds (kinds), the groups of the menu (groups), the
# filters of the site (site), each in lower case, and 1 when the query
# has a filter (on). A word NAME:REST with a name of a filter is a
# filter, and REST stays a word of the text; for in:, REST is the group.
# A name with "::", such as ztcl::json, is no filter.
proc fm::find::parse {query} {
    set kinds {}
    set groups {}
    set site {}
    set text {}
    foreach w [regexp -all -inline {\S+} $query] {
        if {[regexp {^([A-Za-z]+):([^:].*)?$} $w -> name rest]} {
            set k [filterKind $name]
            if {$k eq "in"} {
                if {$rest ne ""} { lappend groups [string tolower $rest] }
                continue
            } elseif {$k eq "site"} {
                lappend site [string tolower $name]
            } elseif {$k ne ""} {
                lappend kinds $k
            }
            if {$k ne ""} {
                if {$rest ne ""} { lappend text $rest }
                continue
            }
        }
        lappend text $w
    }
    set text [join $text " "]
    # The space at the end of the query: the last word is whole.
    if {$text ne "" && [regexp {\s$} $query]} { append text " " }
    dict create text $text kinds [lsort -unique $kinds] groups [lsort -unique $groups] \
        site [lsort -unique $site] on [expr {[llength $kinds] + [llength $groups] + [llength $site] > 0}]
}

# 1 when the result R passes the filters F (a dict of `parse`).
proc fm::find::passes {f r} {
    variable menuOf
    variable siteFilters
    if {[llength [dict get $f kinds]] && [dict get $r kind] ni [dict get $f kinds]} { return 0 }
    if {[llength [dict get $f groups]]} {
        set g [string tolower [expr {[dict exists $menuOf [dict get $r page]] ? [dict get $menuOf [dict get $r page]] : ""}]]
        set ok 0
        foreach want [dict get $f groups] {
            if {$g ne "" && [string first $want $g] == 0} { set ok 1; break }
        }
        if {!$ok} { return 0 }
    }
    if {[llength [dict get $f site]]} {
        set ok 0
        foreach name [dict get $f site] {
            if {[{*}[dict get $siteFilters $name] $r]} { set ok 1; break }
        }
        if {!$ok} { return 0 }
    }
    return 1
}

# The result of the entry E, with the group of its kind.
proc fm::find::entryResult {e {score 0}} {
    variable entries
    variable groupOf
    lassign [lindex $entries $e] kind path anchor title line data
    dict create kind $kind group [dict get $groupOf [expr {[dict exists $groupOf $kind] ? $kind : "guide"}]] \
        page $path anchor $anchor title $title line $line data $data score $score entry $e terms {}
}

# The entries that pass the filters F and whose title starts with the
# text T (in lower case), at most N: the shortest titles first, then in
# the order of the alphabet. A title also matches by a word after the
# first, or by the name after "::": "-u" gives "lsort -unique", and "co"
# gives ttk::combobox.
proc fm::find::prefixed {f t n} {
    variable entries
    set rows {}
    set i -1
    foreach en $entries {
        incr i
        set lt [lindex $en 6]
        if {$t ne "" && [string first $t $lt] != 0 && [string first " $t" $lt] < 0 && [string first ::$t $lt] < 0} { continue }
        set r [entryResult $i]
        if {![passes $f $r]} { continue }
        lappend rows [list [expr {[string first $t $lt] == 0 ? 0 : 1}] [string length $lt] $lt $i]
    }
    set out {}
    set rows [lsort -command {apply {{a b} {
        foreach k {0 1} { set d [expr {[lindex $a $k] - [lindex $b $k]}]; if {$d} { return $d } }
        string compare [lindex $a 2] [lindex $b 2]
    }}} $rows]
    foreach row [lrange $rows 0 [expr {$n - 1}]] {
        lappend out [entryResult [lindex $row 3] [expr {1000.0 - [lindex $row 1]}]]
    }
    return $out
}

# The results of a query with the filters F: the entries whose title
# starts with the text, then the results of `find` of the text (with
# the typo matches of the engine) that pass the filters.
proc fm::find::filtered {f limit} {
    set n [expr {$limit * 3}]
    set t [string tolower [string trimleft [dict get $f text]]]
    set out [prefixed $f [string trimright $t] $n]
    set seen {}
    foreach r $out { dict set seen [dict get $r entry] 1 }
    if {[string trim $t] ne "" && [llength $out] < $n} {
        foreach r [find [dict get $f text] [expr {$limit * 10}]] {
            if {[dict exists $seen [dict get $r entry]] || ![passes $f $r]} { continue }
            # Each word of the text is a word of the title, or near one
            # (a typo): the other results match only the text of their
            # page, or a part of the text.
            set terms [dict get $r terms]
            set tw [lindex $::fm::find::tokens [dict get $r entry]]
            set near 0
            foreach w $tw { if {$w in $terms} { incr near } }
            if {$near < min([llength [words $t]], [llength $tw])} { continue }
            dict set seen [dict get $r entry] 1
            lappend out $r
            if {[llength $out] >= $n} { break }
        }
    }
    return $out
}

# The completions of the query QUERY, at most N: the texts that can
# take the place of the text after the filters. For a query with
# filters, the titles of the results of `filtered` (by the prefix first,
# then the typo matches); for the name of a filter that the reader still
# types, such as "com", the filters ("command:"); for in:, the groups of
# the menu ("in:Reference").
proc fm::find::complete {query {n 8}} {
    set words [regexp -all -inline {\S+} $query]
    set last [lindex $words end]
    set open [expr {![regexp {\s$} $query]}]
    if {$open && [regexp {^in:(.*)$} $last -> g]} {
        set out {}
        foreach m [menuGroups] {
            if {[string first [string tolower $g] [string tolower $m]] == 0} { lappend out in:$m }
        }
        return [lrange $out 0 [expr {$n - 1}]]
    }
    set out {}
    # The name of a filter that the reader still types.
    if {$open && [llength $words] == 1 + [llength [lsearch -all -regexp [lrange $words 0 end-1] {^[A-Za-z]+:}]] &&
            [string first : $last] < 0 && [string length $last] >= 2} {
        foreach name [filterNames] {
            if {[string first [string tolower $last] $name] == 0} { lappend out $name: }
        }
    }
    set f [parse $query]
    if {[dict get $f on]} {
        foreach r [filtered $f [expr {$n / 3 + 1}]] {
            set t [dict get $r title]
            if {$t ni $out} { lappend out $t }
        }
    }
    return [lrange $out 0 [expr {$n - 1}]]
}

# The entries whose title starts with the letters Q, then the entries
# with a word of the title that starts with them, at most N: the
# commands first, then the subcommands, the guides, the options, and the
# sections, each by the length of the title, then in the order of the
# alphabet. The query of one or two letters is too short for the words
# of the text.
proc fm::find::short {q n} {
    variable entries
    variable groupOf
    set rank {command 0 subcommand 1 guide 2 option 3 heading 4}
    set rows {}
    set e 0
    # The pattern is made one time: a new pattern for each entry costs a
    # compile of the expression for each entry.
    set re "\[ :_.-\][regsub -all {\W} $q {\\&}]"
    foreach en $entries {
        lassign $en kind path anchor title line data lower
        set k [expr {[dict exists $rank $kind] ? [dict get $rank $kind] : 2}]
        if {[string first $q $lower] == 0} {
            lappend rows [list $k [string length $lower] $lower $e]
        } elseif {[regexp -- $re $lower]} {
            # A word of the title starts with Q: after the titles that
            # start with it, such as "dict append" for "ap".
            lappend rows [list [expr {$k + 5}] [string length $lower] $lower $e]
        }
        incr e
    }
    set rows [lsort -integer -index 0 [lsort -integer -index 1 [lsort -index 2 $rows]]]
    set out {}
    set seen {}
    set score 1000.0
    foreach row $rows {
        set e [lindex $row 3]
        lassign [lindex $entries $e] kind path anchor title line data
        if {[dict exists $seen $path#$anchor|$title]} { continue }
        dict set seen $path#$anchor|$title 1
        set group [dict get $groupOf [expr {[dict exists $groupOf $kind] ? $kind : "guide"}]]
        lappend out [dict create kind $kind group $group page $path anchor $anchor title $title \
            line $line data $data score $score entry $e terms [list $q]]
        set score [expr {$score - 1}]
        if {[llength $out] >= $n} { break }
    }
    return $out
}

proc fm::find::byScore {a b} {
    expr {[dict get $a score] < [dict get $b score] ? -1 : [dict get $a score] > [dict get $b score] ? 1 : 0}
}

# The results of `find` in their groups, at most the cap of each group:
# a list of a group name and its results. The group of the best result
# goes first. With CAPPED 0, a group has each of its results: the search
# page shows them all.
proc fm::find::groups {results {capped 1}} {
    variable order
    variable caps
    # A result of another site has the key `site`: its own engine tidied
    # it. The merge of the sites ranks by score, as the rows stand.
    set own [tidy [lmap r $results { if {[dict exists $r site]} continue; set r }]]
    set other [lmap r $results { if {![dict exists $r site]} continue; set r }]
    if {[llength $other]} {
        set results [lsort -decreasing -real -index 0 [lmap r [concat $own $other] { list [dict get $r score] $r }]]
        set results [lmap x $results { lindex $x 1 }]
    } else {
        set results $own
    }
    set by {}
    foreach r $results {
        set g [dict get $r group]
        if {$capped && [dict exists $by $g] && [llength [dict get $by $g]] >= [expr {[dict exists $caps $g] ? [dict get $caps $g] : 4}]} { continue }
        dict lappend by $g $r
    }
    set names [concat $order [lmap g [dict keys $by] { if {$g in $order} continue; set g }]]
    if {[llength $results]} {
        set g [dict get [lindex $results 0] group]
        set names [linsert [lsearch -all -inline -not -exact $names $g] 0 $g]
    }
    set out {}
    foreach g $names {
        if {[dict exists $by $g]} { lappend out $g [dict get $by $g] }
    }
    return $out
}

# The results with no section that repeats its page: a section with the
# title of its page, or with the title of another result of its page, is
# not a result. Two results with the same title show the title of their
# parent first: the page of a section, or the page of the parent folder
# of a page, such as "Guides › Search". A command keeps its name.
proc fm::find::tidy {results} {
    variable pages
    variable pageOf
    set seen {}
    foreach r $results {
        if {[dict get $r anchor] eq ""} { dict set seen [dict get $r page]|[string tolower [dict get $r title]] 1 }
    }
    set out {}
    set count {}
    foreach r $results {
        set path [dict get $r page]
        set t [string tolower [dict get $r title]]
        if {[dict get $r anchor] ne ""} {
            set pt [expr {[dict exists $pageOf $path] ? [string tolower [lindex $pages [dict get $pageOf $path] 1]] : ""}]
            if {[dict exists $seen $path|$t] || $t eq $pt} { continue }
            dict set seen $path|$t 1
        }
        lappend out $r
        dict incr count $t
    }
    lmap r $out {
        # A command keeps its name: the parent goes before a section or
        # a page.
        if {[dict get $count [string tolower [dict get $r title]]] > 1
            && ([dict get $r anchor] ne "" || [dict get $r kind] ni {command subcommand option})} {
            set parent [parent $r]
            if {$parent ne ""} { dict set r title "$parent › [dict get $r title]" }
        }
        set r
    }
}

# The title of the parent of the result R: the page of a section, else
# the page of the parent folder, else the name of the folder.
proc fm::find::parent {r} {
    variable pages
    variable pageOf
    set path [dict get $r page]
    if {[dict get $r anchor] ne "" && [dict exists $pageOf $path]} { return [lindex $pages [dict get $pageOf $path] 1] }
    set parts [lmap x [split [string trimright $path /] /] { if {$x eq ""} continue; set x }]
    if {[llength $parts] < 2} { return "" }
    set up [join [lrange $parts 0 end-1] /]/
    if {[dict exists $pageOf $up]} { return [lindex $pages [dict get $pageOf $up] 1] }
    set name [string map {- " " _ " "} [lindex $parts end-1]]
    return [string toupper $name 0 0]
}

# The count of the results of each group: a dict of the group and the
# count.
proc fm::find::counts {results} {
    set out {}
    foreach r $results { dict incr out [dict get $r group] }
    return $out
}

# Up to N entries whose title has a word near a word of QUERY, with an
# edit distance of 1 or 2: the results of "Did you mean". The results
# have the form of `find`, in the group "Did you mean".
proc fm::find::suggest {query {n 3}} {
    variable byToken
    variable entries
    variable buckets
    if {![dict size $buckets]} {
        foreach k [dict keys $byToken] { dict lappend buckets [string index $k 0] $k }
    }
    set near {}
    foreach w [words [string tolower $query]] {
        if {[string length $w] < 3} { continue }
        set cands {}
        foreach c [lsort -unique [list [string index $w 0] [string index $w 1]]] {
            if {[dict exists $buckets $c]} { lappend cands {*}[dict get $buckets $c] }
        }
        foreach k $cands {
            if {abs([string length $k] - [string length $w]) > 2} { continue }
            set d [distance $w $k 2]
            if {$d <= 2} { lappend near [list $k $d] }
        }
    }
    set out {}
    set seen {}
    foreach kd [lsort -integer -index 1 $near] {
        foreach e [dict get $byToken [lindex $kd 0]] {
            lassign [lindex $entries $e] kind path anchor title line data
            if {[dict exists $seen $title] || $kind eq "heading"} { continue }
            dict set seen $title 1
            lappend out [dict create kind $kind group "Did you mean" page $path anchor $anchor title $title \
                line $line data $data score 0 entry $e terms [lindex $kd 0]]
            if {[llength $out] >= $n} { return $out }
        }
    }
    return $out
}

# The query QUERY with each word that is a typo in its place: the text
# of "Did you mean", or "" when the query has no typo. A word of three
# letters or more is a typo when no word of the index is the same, and no
# word of the RESULTS of `find` starts with it. Its place is the word of
# the results with the smallest edit distance, 1 or 2, to the word or to
# the start of it; else the word of the index with the smallest edit
# distance. Of two with the same distance, the one with more entries.
proc fm::find::correct {query results} {
    variable byToken
    variable buckets
    if {![dict size $buckets]} {
        foreach k [dict keys $byToken] { dict lappend buckets [string index $k 0] $k }
    }
    set terms {}
    foreach r $results { foreach t [dict get $r terms] { dict set terms $t 1 } }
    set out {}
    set changed 0
    foreach w [split [string trim [string tolower $query]]] {
        if {$w eq ""} { continue }
        set ok [expr {[string length $w] < 3 || ![regexp {^\w+$} $w] || [dict exists $byToken $w]}]
        if {!$ok} {
            foreach t [dict keys $terms] {
                if {[string equal -length [string length $w] $w $t]} { set ok 1; break }
            }
        }
        if {$ok} { lappend out $w; continue }
        set best ""
        set bd 3
        set bn 0
        # A word of the results first: the engine found it for this word,
        # as the word or as the start of it.
        set len [string length $w]
        foreach t [dict keys $terms] {
            set d [expr {min([distance $w $t 2], [distance $w [string range $t 0 $len-1] 2])}]
            if {$d > 2} { continue }
            set n [expr {[dict exists $byToken $t] ? [llength [dict get $byToken $t]] : 0}]
            if {$d < $bd || ($d == $bd && $n > $bn)} { lassign [list $t $d $n] best bd bn }
        }
        if {$best ne ""} { lappend out $best; set changed 1; continue }
        foreach c [lsort -unique [list [string index $w 0] [string index $w 1]]] {
            if {![dict exists $buckets $c]} { continue }
            foreach k [dict get $buckets $c] {
                if {abs([string length $k] - [string length $w]) > 2} { continue }
                set d [distance $w $k 2]
                if {$d > 2} { continue }
                set n [llength [dict get $byToken $k]]
                if {$d < $bd || ($d == $bd && $n > $bn)} { lassign [list $k $d $n] best bd bn }
            }
        }
        if {$best eq ""} { lappend out $w; continue }
        lappend out $best
        set changed 1
    }
    expr {$changed ? [join $out " "] : ""}
}

# The results of `groups` in the order of the view: the first result of
# the view is the first of this list.
proc fm::find::flat {query {limit 20}} {
    set out {}
    foreach {g rs} [groups [find $query $limit]] { lappend out {*}$rs }
    return $out
}

# The section of the first match of the result R in the text of its
# page: a dict with the anchor and the text of the heading before the
# match, and the data of the entry of that heading, or an empty dict.
proc fm::find::section {r} {
    variable text
    variable pageOf
    variable headsOf
    variable entries
    variable entryAt
    set path [dict get $r page]
    if {![dict exists $pageOf $path]} { return {} }
    set n [dict get $pageOf $path]
    set body [string tolower [lindex $text $n]]
    if {$body eq "" || ![dict exists $headsOf $n]} { return {} }
    set at -1
    foreach t [dict get $r terms] {
        if {[regexp -indices -- "\\m[regsub -all {\W} $t {\\&}]\\M" $body m] && ($at < 0 || [lindex $m 0] < $at)} {
            set at [lindex $m 0]
        }
    }
    if {$at < 0} { return {} }
    set best {}
    set from 0
    foreach h [dict get $headsOf $n] {
        lassign $h anchor htext
        set i [string first [string tolower $htext] $body $from]
        if {$i < 0 || $i > $at} { break }
        set from [expr {$i + 1}]
        set best [dict create anchor $anchor heading $htext data ""]
    }
    if {[dict size $best] && [dict exists $entryAt $path#[dict get $best anchor]]} {
        dict set best data [lindex $entries [dict get $entryAt $path#[dict get $best anchor]] 5]
    }
    return $best
}

# A snippet of the text of the page of the result R: a list of the text
# before the match, the match, and the text after it. The line of the
# result when the page has no text or no match.
proc fm::find::snippet {r {width 90}} {
    variable text
    variable pageOf
    set path [dict get $r page]
    set body ""
    if {[dict exists $pageOf $path]} { set body [lindex $text [dict get $pageOf $path]] }
    set at -1
    if {$body ne ""} {
        set lower [string tolower $body]
        foreach t [dict get $r terms] {
            if {[regexp -indices -- "\\m[regsub -all {\W} $t {\\&}]\\M" $lower m] && ($at < 0 || [lindex $m 0] < $at)} {
                lassign $m at end
            }
        }
    }
    if {$at < 0} { return [list [dict get $r line] "" ""] }
    # The snippet starts at the start of the sentence, the paragraph, or
    # the row of the match, when it is near; else at a word, after "…".
    # In search.txt, U+2029 ends a paragraph, an item, or a row.
    set from [expr {max(0, $at - $width / 2)}]
    set pre [string range $body $from [expr {$at - 1}]]
    if {[regexp -indices {.*(?:[.!?:]\s|\u2029\s*)} $pre m]} {
        set pre [string range $pre [expr {[lindex $m 1] + 1}] end]
    } elseif {$from > 0} {
        set pre "…[regsub {^\S*\s} $pre {}]"
    }
    set post [string range $body [expr {$end + 1}] [expr {$end + $width}]]
    if {$end + $width < [string length $body]} { set post "[regsub {\s\S*$} $post {}]…" }
    set map [list \u2029 " · "]
    list [string map $map [string trimleft $pre]] [string range $body $at $end] [string trimright [string map $map $post] " ·"]
}
