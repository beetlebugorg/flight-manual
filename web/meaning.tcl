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
# `rank` helps the engine in two ways:
#
# - A typo. A word that is not a token and that the engine does not know
#   goes to the tokens with the same letters, or with most of its
#   trigrams ("lappn" and "dcit" for lappend and dict). When the engine
#   has no result, the model gives its best pages, with the page of the
#   corrected name first, and each such result has the key model.
# - Meaning. With a weight over 0, it mixes two scores of each result,
#   each from 0 to 1: the score of the engine over its best score, and
#   the score by meaning of the page of the result over the best score by
#   meaning. The weight is the part of the score by meaning, for a query
#   of 3 words or more, and half of it for 2 words. A heading or an
#   option gets half of the score of its page.
#
# A name keeps the order of the engine: a query of one word with
# results, or a result whose title is the query. The weight of the file
# is the default; `weight` changes it.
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
    variable grams {}
    variable letters {}
    dict for {w r} $ids {
        if {![regexp {^[a-z_][a-z0-9_]*$} $w]} { continue }
        foreach g [trigrams $w] { dict lappend grams $g $r }
        dict lappend letters [join [lsort [split $w ""]] ""] $r
    }
    hook
    return $i
}

# The trigrams of the word W, with "^" before it and "$" after it, each
# one time.
proc fm::meaning::trigrams {w} {
    set w ^$w\$
    set out {}
    for {set i 0} {$i + 2 < [string length $w]} {incr i} {
        set g [string range $w $i $i+2]
        if {$g ni $out} { lappend out $g }
    }
    return $out
}

# The tokens of the model for a word W that is not a token and that the
# engine does not know: a typo. A token with the same letters in another
# order ("dcit" for dict) has the weight 0.9. A token that shares the
# trigrams of W has the weight 0.8 times its Dice coefficient
# (2 × shared / (count of W + count of the token)), when it is 0.4 or
# more ("lappn" for lappend). Gives at most 3 tokens.
proc fm::meaning::typos {w} {
    variable fixed
    variable grams
    variable letters
    variable ids
    if {[string length $w] < 4} { return {} }
    set out {}
    set key [join [lsort [split $w ""]] ""]
    if {[dict exists $letters $key]} {
        foreach r [dict get $letters $key] { dict set out $r 0.9 }
    }
    set mine [trigrams $w]
    set shared {}
    foreach g $mine {
        if {[dict exists $grams $g]} { foreach r [dict get $grams $g] { dict incr shared $r } }
    }
    set words [dict keys $ids]
    dict for {r n} $shared {
        set d [expr {2.0 * $n / ([llength $mine] + [llength [trigrams [lindex $words $r]]])}]
        if {$d >= 0.4 && (![dict exists $out $r] || [dict get $out $r] < 0.8 * $d)} { dict set out $r [expr {0.8 * $d}] }
    }
    set best [lrange [lsort -real -decreasing -stride 2 -index 1 $out] 0 5]
    set keep {}
    foreach {r wt} $best { dict set keep [lindex $words $r] $wt }
    if {[dict size $keep]} { lappend fixed [lindex [dict keys $keep] 0] }
    return $keep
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
    if {![dict size $out]} { return [typos $w] }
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
        # A command of two words, also with a typo in the first word
        # ("strng map").
        set pair ""
        if {$i + 1 < $n} {
            set next [lindex $qs $i+1]
            set firsts [expr {[dict exists $ids $w] ? [list $w] : [concat [list $w] [dict keys [typos $w]]]}]
            foreach f $firsts {
                if {[dict exists $ids "$f $next"]} { set pair "$f $next"; break }
            }
        }
        if {$pair ne ""} {
            set forms [dict create $pair 1.0]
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
    variable strong
    # A query of one word or two words is often a name: it gets less of
    # the score by meaning. A name keeps the order of the engine: a
    # query of one word with 5 results or more and a word of the query in
    # a title (a score of 40 or more), or a result with the query as its
    # title.
    set nq [llength [lmap w [fm::find::words $query] { expr {$w in $::fm::find::stop ? [continue] : $w} }]]
    set best 0.0
    foreach r $results { if {[dict get $r score] > $best} { set best [dict get $r score] } }
    set few [expr {[llength $results] < 5 || $best < 40}]
    if {$nq < 2 && !$few} { return $results }
    variable fixed {}
    set terms [terms $query]
    if {![dict size $terms]} { return $results }
    # The model adds its own results only when the engine has none.
    set few [expr {[llength $results] == 0}]
    if {$nq < 2 && !$few} { return $results }
    foreach r $results {
        if {[dict get $r score] >= $strong} { return $results }
    }
    set w [expr {$nq >= 3 ? $weight : $nq == 2 ? $weight / 2 : 0.0}]
    if {$few} { set w [expr {max($w, 0.5)}] }
    if {$w <= 0} { return $results }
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
        dict set r score [expr {100.0 * ((1 - $w) * $k + $w * $m)}]
        lappend out $r
    }
    # The entry whose title is the word of a typo ("lappend" for
    # "lappn") goes first among the results of the model.
    if {$few && [llength $fixed]} {
        set boost {}
        foreach t $fixed {
            set e [lsearch -exact -index 3 $::fm::find::entries $t]
            if {$e >= 0} { lappend boost $e [expr {2.0 * $smax}] }
        }
        set top [concat $boost $top]
    }
    # The best entries by meaning that the engine did not find.
    set n 0
    foreach {e c} $top {
        set c [expr {$c / $smax}]
        if {!$few || $n >= $extra} { break }
        lassign [lindex $::fm::find::entries $e] kind path anchor title line data
        if {[dict exists $have $path]} { continue }
        set g [expr {[dict exists $::fm::find::groupOf $kind] ? $kind : "guide"}]
        lappend out [dict create kind $kind group [dict get $::fm::find::groupOf $g] page $path \
            anchor $anchor title $title line $line data $data score [expr {100.0 * $w * $c}] entry $e terms {} model 1]
        dict set have $path 1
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
