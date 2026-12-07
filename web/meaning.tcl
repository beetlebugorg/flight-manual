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
# `search` is the model alone, as a retriever: the best pages of a query
# by meaning, as JSON. (`hits` gives the same as dicts, with the key raw
# too: the score before the division by the best one.) Each object has the keys kind, page, anchor,
# title, score, and why. The score is the score by meaning over the best
# one, from 0 to 1. The why is a list of the reasons of the result:
# "typo: lsrch→lsearch" for a corrected word, then the tokens of the
# query that give the most of its score. The order is the score, then the
# order of the entries in the index, so it is the same in each run.
#
# `rank` merges the list of the engine and the list of `search` by
# reciprocal rank fusion: the score of a result is
# (1−w)/(K+rank in the engine) + w/(K+rank by meaning), with the weight w
# of the file and K `rrf`. A heading or an option has no rank by meaning.
# The best pages by meaning that the engine did not find join the
# results with the key model. The weight is for a question in plain
# words (3 words or more); a query of 1 or 2 words keeps the order of the
# engine. When the engine has no result, the weight is 0.5 at least, and
# the page of a corrected name ("lappend" for "lappn") goes first.
#
# A name keeps the order of the engine: a query of one word with
# results, or a result whose title is the query. The weight of the file
# is the default; `weight` changes it.
#
# `json` gives the results of a query as JSON, in the order of the view:
# a list of objects with the keys page, anchor, title, kind, group,
# line, score, and model (true for a page that only the model found).

namespace eval fm::meaning {
    variable weight 0
    variable top 0
    variable ids {}
    variable idf {}
    variable near {}
    variable sims {}
    variable cache {}
    variable fixes {}
    variable v 2
    variable enc 0
    variable busy 0
    variable gramsof {}
    variable qwords {}
    # The count of entries by meaning that join the results.
    variable extra 12
    # The constant K of the reciprocal rank fusion.
    variable rrf 10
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
    variable fixes {}
    variable last
    unset -nocomplain last
    set d [ztcl::json parse $json]
    set weight [dict get $d weight]
    variable v [expr {[dict exists $d v] ? [dict get $d v] : 2}]
    set top [expr {[dict exists $d top] ? [dict get $d top] : 0}]
    if {$v >= 3} { vectors $d }
    set ids {}
    set i 0
    foreach w [dict get $d words] { dict set ids $w $i; incr i }
    set idf [dict get $d idf]
    if {$v < 3} {
        binary scan [binary decode base64 [dict get $d near]] su* near
        binary scan [binary decode base64 [dict get $d sims]] cu* sims
    }
    variable grams {}
    variable letters {}
    variable seconds {}
    dict for {w r} $ids {
        if {[llength $w] == 2} { dict lappend seconds [lindex $w 0] [lindex $w 1] }
    }
    dict for {w r} $ids {
        if {![regexp {^[a-z_][a-z0-9_]*$} $w]} { continue }
        foreach g [trigrams $w] { dict lappend grams $g $r }
        dict lappend letters [join [lsort [split $w ""]] ""] $r
    }
    # The entry that names each page in a result: the command or the
    # subcommand of the page, else its first entry with no anchor.
    variable named {}
    set e 0
    foreach x $::fm::find::entries {
        lassign $x kind path anchor
        if {$anchor eq "" && (![dict exists $named $path] || ($kind in {command subcommand} && [lindex $::fm::find::entries [dict get $named $path] 0] ni {command subcommand}))} {
            dict set named $path $e
        }
        incr e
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
# 1 when the engine has the word W, or its stem, in its text.
proc fm::meaning::known {w} {
    if {[dict exists [titlewords] $w]} { return 1 }
    expr {[dict exists $::fm::find::words $w] || [dict exists $::fm::find::words [fm::find::stem $w]]}
}

# 1 when the word W starts a word of a title of the index.
proc fm::meaning::started {w} {
    variable sortedwords
    if {![info exists sortedwords]} { set sortedwords [lsort [dict keys [titlewords]]] }
    set i [lsearch -sorted -bisect $sortedwords $w]
    set next [lindex $sortedwords [expr {$i + 1}]]
    expr {[lindex $sortedwords $i] eq $w || [string first $w $next] == 0}
}

# The words and the names with "::" of the titles of the index, as a
# dict, made at the first call.
proc fm::meaning::titlewords {} {
    variable titlewords
    if {![info exists titlewords]} {
        set titlewords {}
        foreach e $::fm::find::entries {
            foreach w [regexp -all -inline {[a-z_][a-z0-9_]*(?:::[a-z0-9_]+)*} [string tolower [lindex $e 3]]] {
                dict set titlewords $w 1
            }
        }
    }
    return $titlewords
}

# The name of the index for a name with "::" whose last part has a typo
# ("ztcl::rcypto" for ztcl::crypto): the one title of a command with the
# same first parts and a last part at two edits or less, or "".
proc fm::meaning::nstypo {w} {
    variable nsnames
    if {![info exists nsnames]} {
        set nsnames {}
        foreach e $::fm::find::entries {
            set t [string tolower [lindex $e 3]]
            if {[lindex $e 0] in {command subcommand} && [string first :: $t] >= 0 && [llength $t] == 1} { dict set nsnames $t 1 }
        }
        set nsnames [dict keys $nsnames]
    }
    set at [string last :: $w]
    if {$at < 0} { return "" }
    set ns [string range $w 0 $at+1]
    set tail [string range $w $at+2 end]
    set best {}
    set bd 3
    foreach t $nsnames {
        if {[string first $ns $t] != 0 || [string first :: $t [string length $ns]] >= 0} { continue }
        set d [fm::find::distance $tail [string range $t [string length $ns] end] 2]
        if {$d < $bd} { set bd $d; set best [list $t] } elseif {$d == $bd} { lappend best $t }
    }
    if {$bd > 2 || [llength $best] != 1} { return "" }
    lindex $best 0
}

# 1 when the letters of A are in B in order, or the letters of B in A.
proc fm::meaning::inorder {a b} {
    if {[string length $a] > [string length $b]} { lassign [list $b $a] a b }
    set at 0
    foreach c [split $a ""] {
        set at [string first $c $b $at]
        if {$at < 0} { return 0 }
        incr at
    }
    return 1
}

# The forms OUT of a word W that is not a token: the forms with its
# first letter, and with its letters in order ("lsrch" in "lsearch"),
# are better than the other forms ("march").
proc fm::meaning::prefer {w out} {
    variable ids
    if {[dict exists $ids $w] || ![dict size $out]} { return $out }
    set q {}
    dict for {t wt} $out {
        dict set q $t [expr {([string index $t 0] eq [string index $w 0]) + [inorder $w $t]}]
    }
    set qmax [tcl::mathfunc::max {*}[dict values $q]]
    dict for {t x} $q { if {$x < $qmax} { dict unset out $t } }
    return $out
}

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

    if {![dict size $out]} { return [prefer $w [typos $w]] }
    set out [prefer $w $out]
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
    set kept [lmap w $qs { if {$w in $::fm::find::stop} continue; set w }]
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
            set firsts [expr {[dict exists $ids $w] ? [list $w] : [concat [list $w] [dict keys [forms $w 0]]]}]
            set nexts [list $next]
            if {![dict exists $ids $next] && [string length $next] >= 2} {
                foreach t [dict keys [forms $next 1]] { if {$t ni $nexts} { lappend nexts $t } }
            }
            variable seconds
            foreach f $firsts {
                foreach x $nexts {
                    if {[dict exists $ids "$f $x"]} { set pair "$f $x"; break }
                }
                if {$pair ne "" || [dict exists $ids $next] || ![dict exists $seconds $f]} { continue }
                # A short typo of the second word ("strng mp"): a second
                # word of a token of the first with its first letter and
                # its letters in order.
                foreach x [dict get $seconds $f] {
                    if {[string index $x 0] eq [string index $next 0] && [inorder $next $x]} { set pair "$f $x"; break }
                }
                if {$pair ne ""} { break }
            }
        }
        if {$pair ne ""} {
            set f [lindex $pair 0]
            if {$f ne $w && ![dict exists $ids $w]} {
                variable fixes
                dict set fixes "$w $next" $pair
            }
            set forms [dict create $pair 1.0]
            incr i
        } else {
            set forms [forms $w [expr {$open && $i == $n - 1}]]
            # A word that is not a token, and whose best form is not a
            # longer word or its stem, is a typo.
            if {![dict exists $ids $w] && [dict size $forms] && ![known $w]} {
                set t [lindex [lsort -real -decreasing -stride 2 -index 1 $forms] 0]
                if {[string first $w $t] != 0 && $t ne [fm::find::stem $w]} {
                    variable fixes
                    dict set fixes $w $t
                }
            }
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
# The vectors of format 3 (lib/meaning.tcl). With ztcl::tensor, the rows
# are two tensors; else they are lists of bytes, for the loops of
# `dot`.
proc fm::meaning::vectors {d} {
    variable dims [dict get $d dims]
    variable tensor [expr {![catch {package require ztcl::tensor}]}]
    variable tok
    variable tokscale
    variable pents
    variable page
    variable pagescale
    binary scan [binary decode base64 [dict get $d entries]] su* pents
    set n [llength $pents]
    variable entrow {}
    set i 0
    foreach e $pents { dict set entrow $e $i; incr i }
    set tb [binary decode base64 [dict get $d tok]]
    set pb [binary decode base64 [dict get $d page]]
    binary scan [binary decode base64 [dict get $d tokscale]] f* tokscale
    binary scan [binary decode base64 [dict get $d pagescale]] f* pagescale
    set words [llength $tokscale]
    # The encoder of format 4: the subword rows, M, and the layer.
    variable enc [expr {[dict exists $d enc] ? [dict get $d enc] : 0}]
    variable layer {}
    if {$enc} {
        variable buckets [dict get $d grams]
        variable beta [dict get $d beta]
        variable vtok [llength [dict get $d words]]
        foreach k {M W1 b1 W2} {
            binary scan [binary decode base64 [dict get $d $k]] f* x
            dict set layer $k $x
        }
        if {$tensor} {
            set T ::ztcl::tensor
            dict set layer M [$T of [dict get $layer M] -shape [list $dims $dims]]
            dict set layer W1 [$T of [dict get $layer W1] -shape [list $dims $enc]]
            dict set layer b1 [$T of [dict get $layer b1] -shape [list 1 $enc]]
            dict set layer W2 [$T of [dict get $layer W2] -shape [list $enc $dims]]
        }
    }
    if {$tensor} {
        set T ::ztcl::tensor
        set tok [$T mul [$T sub [$T frombytes $tb [list $words $dims]] 128.0] [$T of $tokscale -shape [list $words 1]]]
        set page [$T mul [$T sub [$T frombytes $pb [list $n $dims]] 128.0] [$T of $pagescale -shape [list $n 1]]]
    } else {
        binary scan $tb cu* tok
        binary scan $pb cu* page
    }
}

# The score of each entry for the terms of format 3: q·P, with q the sum
# of the token vectors times their weights over the sum of the weights.
# Gives a dict of the entry number and its score.
proc fm::meaning::dot {terms {words {}}} {
    variable dims
    variable tensor
    variable pents
    variable page
    variable pagescale
    set q [query $terms $words]
    if {$tensor} {
        set sum [::ztcl::tensor flat [::ztcl::tensor linear $q $page]]
    } else {
        set sum {}
        set at 0
        foreach s $pagescale {
            set x 0.0
            foreach qi $q b [lrange $page $at [expr {$at + $dims - 1}]] { set x [expr {$x + $qi * ($b - 128)}] }
            lappend sum [expr {$x * $s}]
            incr at $dims
        }
    }
    set out {}
    foreach id $pents x $sum {
        if {$id != 65535} { dict set out $id $x }
    }
    return $out
}

# The query vector of TERMS (a dict of the token number and its weight)
# and of WORDS, the words of the query for the subword rows of format 4:
# a tensor {1 dims}, or a list without ztcl::tensor. The weights are as
# in `feats` of lib/meaning.tcl.
proc fm::meaning::query {terms {words {}}} {
    variable dims
    variable tensor
    variable tok
    variable tokscale
    variable enc
    set total 0.0
    dict for {r a} $terms { set total [expr {$total + $a}] }
    set feats {}
    set share 0.0
    if {$enc && [llength $words]} {
        variable beta
        variable buckets
        variable vtok
        set share [expr {$total > 0 ? $beta : 1.0}]
        set each [expr {$share / [llength $words]}]
        foreach w $words {
            set rs [grams $w $vtok $buckets]
            foreach r $rs { dict set feats $r [expr {([dict exists $feats $r] ? [dict get $feats $r] : 0.0) + $each / [llength $rs]}] }
        }
    }
    dict for {r a} $terms {
        dict set feats $r [expr {([dict exists $feats $r] ? [dict get $feats $r] : 0.0) + (1.0 - $share) * $a / $total}]
    }
    set rs [dict keys $feats]
    set as [dict values $feats]
    if {$tensor} {
        set T ::ztcl::tensor
        set x [$T matmul [$T of $as -shape [list 1 [llength $as]]] [$T gather $tok $rs]]
        if {!$enc} { return $x }
        variable layer
        set h [$T relu [$T add [$T matmul $x [dict get $layer W1]] [dict get $layer b1]]]
        return [$T add [$T matmul $x [dict get $layer M]] [$T matmul $h [dict get $layer W2]]]
    }
    set x [lrepeat $dims 0.0]
    foreach r $rs a $as {
        set f [expr {$a * [lindex $tokscale $r]}]
        set x [lmap v $x b [lrange $tok [expr {$r * $dims}] [expr {($r + 1) * $dims - 1}]] { expr {$v + $f * ($b - 128)} }]
    }
    if {!$enc} { return $x }
    variable layer
    set h [lmap v [vm $x [dict get $layer W1] $enc] b [dict get $layer b1] { expr {max(0.0, $v + $b)} }]
    lmap a [vm $x [dict get $layer M] $dims] b [vm $h [dict get $layer W2] $dims] { expr {$a + $b} }
}

# The product x·W of the list X and the matrix W (a flat list, a row
# after a row) with COLS columns.
proc fm::meaning::vm {x W cols} {
    set out [lrepeat $cols 0.0]
    set at 0
    foreach xi $x {
        if {$xi != 0} {
            set out [lmap o $out w [lrange $W $at [expr {$at + $cols - 1}]] { expr {$o + $xi * $w} }]
        }
        incr at $cols
    }
    return $out
}

# The hash FNV-1a of 32 bits of the text S, as in lib/meaning.tcl.
proc fm::meaning::fnv {s} {
    set h 2166136261
    foreach c [split $s ""] {
        set h [expr {(($h ^ [scan $c %c]) * 16777619) & 0xFFFFFFFF}]
    }
    return $h
}

# The subword rows of the word W, as in lib/meaning.tcl.
proc fm::meaning::grams {w V H} {
    variable gramsof
    if {[dict exists $gramsof $w]} { return [dict get $gramsof $w] }
    set t "<$w>"
    set out {}
    for {set i 0} {$i + 3 <= [string length $t]} {incr i} {
        set r [expr {$V + [fnv [string range $t $i $i+2]] % $H}]
        if {$r ni $out} { lappend out $r }
    }
    dict set gramsof $w $out
    return $out
}

# The part of each term of TERMS in the score of the entry E of format 3:
# a list of the token number and its part.
proc fm::meaning::parts {terms e} {
    variable pents
    variable entrow
    if {![dict exists $entrow $e]} { return {} }
    set out {}
    dict for {r a} $terms {
        lappend out $r [dict get [dot1 [dict create $r $a] [dict get $entrow $e]] score]
    }
    return $out
}

# The score of one row of P for the terms: a dict with the key score.
proc fm::meaning::dot1 {terms row} {
    variable dims
    variable tensor
    variable page
    variable pagescale
    set q [query $terms]
    if {$tensor} {
        set T ::ztcl::tensor
        return [dict create score [$T item [$T linear $q [$T rows $page $row $row]]]]
    }
    set x 0.0
    foreach qi $q b [lrange $page [expr {$row * $dims}] [expr {($row + 1) * $dims - 1}]] { set x [expr {$x + $qi * ($b - 128)}] }
    dict create score [expr {$x * [lindex $pagescale $row]}]
}

proc fm::meaning::scores {terms {whyvar ""}} {
    variable v
    if {$v >= 3} {
        if {$whyvar ne ""} {
            upvar 1 $whyvar why
            set why {}
        }
        variable qwords
        return [dot $terms $qwords]
    }
    variable top
    variable near
    variable sims
    if {$whyvar ne ""} { upvar 1 $whyvar why }
    set why {}
    set out {}
    set total 0.0
    dict for {r a} $terms {
        set total [expr {$total + $a}]
        set f [expr {$a / 255.0}]
        set at [expr {$r * $top}]
        foreach e [lrange $near $at [expr {$at + $top - 1}]] c [lrange $sims $at [expr {$at + $top - 1}]] {
            if {!$c} { continue }
            dict set out $e [expr {[dict exists $out $e] ? [dict get $out $e] + $f * $c : $f * $c}]
            if {$whyvar ne ""} { dict lappend why $e $r [expr {$f * $c}] }
        }
    }
    if {$total > 0} {
        dict for {e s} $out { dict set out $e [expr {$s / $total}] }
    }
    return $out
}

# The best pages of QUERY by meaning: a list of dicts with the keys
# entry, score (over the best score), and why. At most K.
proc fm::meaning::hits {query k} {
    # The last hits: the hook and the card of the panel ask for the same
    # query at each key.
    variable last
    variable fixes
    if {[info exists last] && [lindex $last 0] eq $query && [lindex $last 1] >= $k} {
        set fixes [lindex $last 2]
        return [lrange [lindex $last 3] 0 [expr {$k - 1}]]
    }
    set out [hits1 $query [expr {max($k, 50)}]]
    set last [list $query [expr {max($k, 50)}] $fixes $out]
    lrange $out 0 [expr {$k - 1}]
}

# The work of `hits`, with no memory of the last query.
proc fm::meaning::hits1 {query k} {
    variable fixes {}
    variable ids
    variable enc
    # The words of the query for the subword rows of the encoder.
    variable qwords {}
    foreach w [regexp -all -inline {[a-z_][a-z0-9_]*} [string tolower $query]] {
        if {[string length $w] >= 3 && $w ni $::fm::find::stop && $w ni $qwords} { lappend qwords $w }
    }
    set terms [terms $query]
    if {![dict size $terms] && !($enc && [llength $qwords])} { return {} }
    set cos [scores $terms why]
    if {![dict size $cos]} { return {} }
    # The order: the score, then the number of the entry.
    set l {}
    dict for {e c} $cos { if {$c > 0} { lappend l [list $e $c] } }
    if {![llength $l]} { return {} }
    set l [lsort -real -decreasing -index 1 [lsort -integer -index 0 $l]]
    # The page of a corrected name ("lsearch" for "lsrch") goes first.
    variable fixes
    set first {}
    dict for {w f} $fixes {
        set e [lsearch -exact -index 3 $::fm::find::entries $f]
        if {$e >= 0 && [lindex $::fm::find::entries $e 2] eq ""} { lappend first $e }
    }
    if {[llength $first]} {
        set top [lindex $l 0 1]
        set l [concat [lmap e $first { list $e $top }] [lmap x $l { if {[lindex $x 0] in $first} continue; set x }]]
    }
    set smax [lindex $l 0 1]
    set words [dict keys $ids]
    set notes {}
    dict for {w f} $fixes { lappend notes "typo: $w\u2192$f" }
    set out {}
    set n 0
    foreach x [lrange $l 0 [expr {$k - 1}]] {
        lassign $x e c
        set by {}
        variable v
        # The reasons of the first 10 only: a panel shows no more, and the
        # parts of each entry cost a product of the terms.
        set mine {}
        if {[incr n] <= 10} {
            set mine [expr {$v >= 3 ? [parts $terms $e] : [dict exists $why $e] ? [dict get $why $e] : {}}]
        }
        foreach {r a} $mine { dict set by [lindex $words $r] [expr {[dict exists $by [lindex $words $r]] ? [dict get $by [lindex $words $r]] + $a : $a}] }
        set best [lmap {t a} [lrange [lsort -real -decreasing -stride 2 -index 1 $by] 0 5] { set t }]
        variable named
        set path [lindex $::fm::find::entries $e 1]
        if {[dict exists $named $path]} { set e [dict get $named $path] }
        lappend out [dict create entry $e score [expr {$c / $smax}] raw $c why [concat $notes $best]]
    }
    return $out
}

# The model alone: the best pages of QUERY by meaning as JSON (see the
# top of the file). The option -k gives the count, 10 by default.
proc fm::meaning::search {query args} {
    set k 10
    foreach {o v} $args {
        if {$o ne "-k" || ![string is integer -strict $v] || $v < 1} {
            error "usage: fm::meaning::search QUERY ?-k N?"
        }
        set k $v
    }
    set out {}
    foreach h [hits $query $k] {
        lassign [lindex $::fm::find::entries [dict get $h entry]] kind page anchor title
        set fields {}
        foreach {key v} [list kind $kind page $page anchor $anchor title $title] { lappend fields "[str $key]:[str $v]" }
        lappend fields "\"score\":[format %.3f [dict get $h score]]"
        lappend fields "\"why\":\[[join [lmap w [dict get $h why] { str $w }] ,]\]"
        lappend out "{[join $fields ,]}"
    }
    return "\[[join $out ,]\]"
}

# The hook `rank` of the engine: the results of QUERY with the score by
# meaning, best first.
proc fm::meaning::rank {query results} {
    variable weight
    variable cache
    variable extra
    variable strong
    variable rrf
    variable busy
    if {$busy} { return $results }
    # A query of one or two words with results, and no word that the
    # index does not know, keeps the order of the engine: the model does
    # not run ("lsort", "dict get", "ztk::photo resiz").
    set lower [string tolower $query]
    set nq [llength [lmap w [regexp -all -inline {\S+} $lower] { if {$w in $::fm::find::stop} continue; set w }]]
    if {$nq < 3 && [llength $results]} {
        set unknown 0
        foreach w [regexp -all -inline {[a-z_][a-z0-9_]*(?:::[a-z0-9_]+)*} $lower] {
            if {$w ni $::fm::find::stop && ![known $w] && ![started $w]} { set unknown 1; break }
        }
        if {!$unknown} { return $results }
    }
    # A query with a typo that the model corrects ("lsarch -regexp"): the
    # engine runs again on the corrected query, and its results replace
    # the results of the engine.
    if {[dict exists $cache $query]} {
        set hits [dict get $cache $query]
    } else {
        set hits [hits $query 50]
        if {[dict size $cache] > 32} { set cache {} }
        dict set cache $query $hits
    }
    variable fixes
    # A name with "::" and a typo in its last part ("ztcl::rcypto").
    foreach w [regexp -all -inline {[a-z_][a-z0-9_]*(?:::[a-z0-9_]+)+} [string tolower $query]] {
        if {[known $w]} { continue }
        set t [nstypo $w]
        if {$t ne ""} { dict set fixes $w $t }
    }
    # A word that starts a word of a title is a word as the reader types
    # it ("ztk::photo resiz"), not a typo: the engine keeps it.
    set fixed {}
    dict for {a b} $fixes { if {![started $a]} { dict set fixed $a $b } }
    if {[dict size $fixed]} {
        set cq [string tolower $query]
        dict for {a b} $fixed {
            set re [regsub -all {[][{}()*+?.\\^$|]} $a {\\&}]
            regsub -all "(^|\\s)${re}(?=\\s|\$)" $cq "\\1$b" cq
        }
        if {$cq ne [string tolower $query]} {
            set busy 1
            set alt [fm::find::find $cq 20]
            set busy 0
            # The results of the corrected query come from the model.
            if {[llength $alt]} { set results [lmap r $alt { dict set r model 1 }] }
        }
    }
    set best 0.0
    foreach r $results { if {[dict get $r score] > $best} { set best [dict get $r score] } }
    if {$nq < 2 && [llength $results] >= 5 && $best >= 40} { return $results }
    foreach r $results {
        if {[dict get $r score] >= $strong} { return $results }
    }
    set few [expr {[llength $results] == 0}]
    if {$nq < 3 && !$few} { return $results }
    set w [expr {$nq >= 3 ? $weight : 0.0}]
    if {$few} { set w [expr {max($w, 0.5)}] }
    if {$w <= 0} { return $results }
    if {![llength $hits]} { return $results }
    # The rank of each page by meaning, from 1.
    set mrank {}
    set n 0
    foreach h $hits {
        set e [dict get $h entry]
        set path [lindex $::fm::find::entries $e 1]
        incr n
        if {![dict exists $mrank $path]} { dict set mrank $path [list $n $h] }
    }
    set sorted [lsort -decreasing -command fm::find::byScore $results]
    set out {}
    set have {}
    set n 0
    foreach r $sorted {
        incr n
        set path [dict get $r page]
        dict set have $path 1
        set s [expr {(1 - $w) / double($rrf + $n)}]
        # A section or an option gets the rank by meaning of its page.
        if {[dict exists $mrank $path]} {
            set s [expr {$s + $w / double($rrf + [lindex [dict get $mrank $path] 0])}]
        }
        dict set r score [expr {1000.0 * $s}]
        lappend out $r
    }
    # The best pages by meaning that the engine did not find: for a
    # question in plain words, or a query with no result of the engine.
    if {$few || $nq >= 3} {
        set n 0
        foreach h $hits {
            if {$n >= $extra} { break }
            set e [dict get $h entry]
            lassign [lindex $::fm::find::entries $e] kind path anchor title line data
            if {[dict exists $have $path]} { continue }
            set g [expr {[dict exists $::fm::find::groupOf $kind] ? $kind : "guide"}]
            set s [expr {1000.0 * $w / double($rrf + [lindex [dict get $mrank $path] 0])}]
            lappend out [dict create kind $kind group [dict get $::fm::find::groupOf $g] page $path \
                anchor $anchor title $title line $line data $data score $s entry $e terms {} model 1]
            dict set have $path 1
            incr n
        }
    }
    lsort -decreasing -command fm::find::byScore $out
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
        lappend fields "\"model\":[expr {[dict exists $r model] ? "true" : "false"}]"
        lappend out "{[join $fields ,]}"
    }
    return "\[[join $out ,]\]"
}
