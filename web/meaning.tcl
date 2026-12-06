# SPDX-License-Identifier: MIT
#
# The ranking by meaning, in Tcl, with no access to the host. It adds a
# hook `rank` to the search engine of web/find.tcl. The panel of the
# search field runs it in the WebAssembly build of ztcl, and
# tools/meaning-quality.tcl runs it with the `ztcl` program.
#
# `load` reads meaning.json (the format is at the top of lib/meaning.tcl)
# and adds the hook. The tokens of a query come from `expand` of the
# engine, so a typo, a stem, or a prefix finds the tokens of the model
# that the engine finds. A command of two words ("wm title") is one
# token. The weight of each token is its idf.
#
# `rank` mixes two scores of each result, each from 0 to 1: the score of
# the engine over its best score, and the score by meaning of the page of
# the result over the best score by meaning. The weight of the file
# (`weight` changes it) is the part of the score by meaning; the weight 0
# turns the ranking off. A heading or an option gets half of the score of
# its page. The best pages by meaning that the engine did not find go in
# too. A name keeps the order of the engine: a query of one word, or a
# result whose title is the query.
#
# `json` gives the results of a query as JSON: a list of objects with
# the keys page, anchor, title, kind, group, line, and score.

namespace eval fm::meaning {
    variable weight 0
    variable top 0
    variable ids {}
    variable idf {}
    variable near {}
    variable sims {}
    variable cache {}
    # The count of entries by meaning that join the results.
    variable extra 12
    # The lowest score of an entry that joins the results.
    variable floor 0.5
    # The score of the engine for a title that is the query: a result
    # with this score or more keeps the order of the engine.
    variable strong 1000
}

# Reads the text of meaning.json. Gives the count of the tokens.
proc fm::meaning::load {json} {
    variable weight
    variable top
    variable ids
    variable idf
    variable near
    variable sims
    variable cache {}
    set d [ztcl::json parse $json]
    set weight [dict get $d weight]
    set top [dict get $d top]
    set ids {}
    set i 0
    foreach w [dict get $d words] { dict set ids $w $i; incr i }
    set idf [dict get $d idf]
    binary scan [binary decode base64 [dict get $d near]] su* near
    binary scan [binary decode base64 [dict get $d sims]] cu* sims
    hook
    return $i
}

# Adds `rank` to the hooks of the engine, one time.
proc fm::meaning::hook {} {
    if {"fm::meaning::rank" ni [dict get $::fm::find::hooks rank]} {
        fm::find::hook rank fm::meaning::rank
    }
}

# Sets the weight of the ranking: a number from 0 to 1.
proc fm::meaning::weight {w} {
    variable weight
    set weight $w
}

# The tokens of the model for the word W of a query, with their weights:
# the forms of `expand` of the engine with the best weight, and their
# stems.
proc fm::meaning::forms {w open} {
    variable ids
    set exp [fm::find::expand $w $open]
    set out {}
    if {[dict exists $ids $w]} { dict set out $w 1.0 }
    set st [fm::find::stem $w]
    if {[dict exists $ids $st] && ![dict exists $out $st]} { dict set out $st 0.95 }
    dict for {k wt} $exp {
        foreach t [list $k [fm::find::stem $k]] {
            if {[dict exists $ids $t] && (![dict exists $out $t] || [dict get $out $t] < $wt)} {
                dict set out $t $wt
            }
        }
    }
    if {![dict size $out]} { return {} }
    # The best forms only: a prefix of a word as the reader types it has
    # many words, and their mean has no meaning.
    set best [tcl::mathfunc::max {*}[dict values $out]]
    set keep {}
    dict for {t wt} $out {
        if {$wt >= $best - 0.05 && [dict size $keep] < 6} { dict set keep $t $wt }
    }
    return $keep
}

# The tokens of QUERY and their weights: a dict of the token number and
# its weight, the weight of the form times the idf of the token.
proc fm::meaning::terms {query} {
    variable ids
    variable idf
    set qs [fm::find::words [string tolower $query]]
    set kept [lmap w $qs { expr {$w in $::fm::find::stop ? [continue] : $w} }]
    if {[llength $kept]} { set qs $kept }
    set open [expr {![regexp {\s$} $query]}]
    set n [llength $qs]
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        set w [lindex $qs $i]
        # A command of two words.
        if {$i + 1 < $n && [dict exists $ids "$w [lindex $qs $i+1]"]} {
            set forms [dict create "$w [lindex $qs $i+1]" 1.0]
            incr i
        } else {
            set forms [forms $w [expr {$open && $i == $n - 1}]]
        }
        if {![dict size $forms]} { continue }
        set k [expr {1.0 / [dict size $forms]}]
        dict for {t wt} $forms {
            set r [dict get $ids $t]
            set a [expr {$k * $wt * max(1, [lindex $idf $r])}]
            dict set out $r [expr {[dict exists $out $r] ? [dict get $out $r] + $a : $a}]
        }
    }
    return $out
}

# The score by meaning of the entries for the tokens TERMS of `terms`: a
# dict of the entry number and its score, from 0 to 1. It is the weighted
# mean of the cosines of the tokens to the entry, so it ranks the entries
# as the cosine of the mean of the token vectors does. An entry that is
# not in the best entries of a token counts 0 for that token.
proc fm::meaning::scores {terms} {
    variable top
    variable near
    variable sims
    set out {}
    set total 0.0
    dict for {r a} $terms {
        set total [expr {$total + $a}]
        set f [expr {$a / 255.0}]
        set at [expr {$r * $top}]
        foreach e [lrange $near $at [expr {$at + $top - 1}]] c [lrange $sims $at [expr {$at + $top - 1}]] {
            if {!$c} { continue }
            dict set out $e [expr {[dict exists $out $e] ? [dict get $out $e] + $f * $c : $f * $c}]
        }
    }
    if {$total > 0} {
        dict for {e s} $out { dict set out $e [expr {$s / $total}] }
    }
    return $out
}

# The hook `rank` of the engine: the results of QUERY with the score by
# meaning, best first.
proc fm::meaning::rank {query results} {
    variable weight
    variable cache
    variable extra
    variable floor
    variable strong
    if {$weight <= 0} { return $results }
    # A name keeps the order of the engine: a query of one word (a name,
    # or the prefix of a name as the reader types it), or a result with
    # the query as its title.
    if {[llength [fm::find::words $query]] < 2} { return $results }
    foreach r $results {
        if {[dict get $r score] >= $strong} { return $results }
    }
    set terms [terms $query]
    if {![dict size $terms]} { return $results }
    if {[dict exists $cache $terms]} {
        set cos [dict get $cache $terms]
    } else {
        set cos [scores $terms]
        if {[dict size $cache] > 32} { set cache {} }
        dict set cache $terms $cos
    }
    # The score of each page by meaning, over the best score by meaning,
    # and the best score of the engine.
    set top [lsort -real -decreasing -stride 2 -index 1 $cos]
    set smax [lindex $top 1]
    set bypage {}
    foreach {e c} $top {
        set path [lindex $::fm::find::entries $e 1]
        if {![dict exists $bypage $path]} { dict set bypage $path [expr {$c / $smax}] }
    }
    set kmax 0.0
    foreach r $results { if {[dict get $r score] > $kmax} { set kmax [dict get $r score] } }
    set out {}
    set have {}
    foreach r $results {
        set path [dict get $r page]
        dict set have $path 1
        set m [expr {[dict exists $bypage $path] ? [dict get $bypage $path] : 0.0}]
        # A heading or an option of a page gets half of the score of its page.
        if {[dict get $r anchor] ne ""} { set m [expr {$m / 2}] }
        set k [expr {$kmax > 0 ? [dict get $r score] / $kmax : 0.0}]
        dict set r score [expr {100.0 * ((1 - $weight) * $k + $weight * $m)}]
        lappend out $r
    }
    # The best entries by meaning that the engine did not find.
    set n 0
    foreach {e c} $top {
        set c [expr {$c / $smax}]
        if {$c < $floor || $n >= $extra} { break }
        lassign [lindex $::fm::find::entries $e] kind path anchor title line data
        if {[dict exists $have $path]} { continue }
        set g [expr {[dict exists $::fm::find::groupOf $kind] ? $kind : "guide"}]
        lappend out [dict create kind $kind group [dict get $::fm::find::groupOf $g] page $path \
            anchor $anchor title $title line $line data $data score [expr {100.0 * $weight * $c}] entry $e terms {}]
        incr n
    }
    lsort -decreasing -command {apply {{a b} {
        expr {[dict get $a score] < [dict get $b score] ? -1 : [dict get $a score] > [dict get $b score]}
    }}} $out
}

# A JSON string.
proc fm::meaning::str {s} {
    set s [string map {\\ \\\\ \" \\\" \n \\n \r \\r \t \\t} $s]
    regsub -all {[\x00-\x1f]} $s {} s
    return "\"$s\""
}

# The results of QUERY as JSON, in the order of the view: at most LIMIT.
proc fm::meaning::json {query {limit 10}} {
    set out {}
    foreach r [lrange [fm::find::flat $query $limit] 0 [expr {$limit - 1}]] {
        set fields {}
        foreach k {page anchor title kind group line} {
            lappend fields "[str $k]:[str [dict get $r $k]]"
        }
        lappend fields "\"score\":[format %.2f [dict get $r score]]"
        lappend out "{[join $fields ,]}"
    }
    return "\[[join $out ,]\]"
}
