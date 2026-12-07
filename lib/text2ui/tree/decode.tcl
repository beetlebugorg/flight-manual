# SPDX-License-Identifier: MIT
#
# The search and the check of text to UI for complex windows
# (docs/dev/text-to-ui-complex.md). The model gives the probability of
# each tag of each token and of each parent of each token. The search
# does not take only the best of each:
#
# 1. A beam of tag sequences goes from the first token to the last, with
#    the rules of the tags (an inside tag follows its start tag).
# 2. For each sequence, each token with a parent picks the best parent
#    that the grammar allows: a kind phrase, a name, or ROOT for a kind
#    phrase or a name; a kind phrase for a text or a count; a kind
#    phrase or a name for a place or an option. A second parent with a probability of
#    a fifth of the first or more gives a variant.
# 3. The mentions of each candidate go through the build. A candidate
#    stays only when the build gives a tree, the code of the tree parses
#    back to the same tree, and each word of the lexicon in the request
#    (a kind, a place, or a count) is in a mention.
# 4. The candidates with the same tree join. The best tree is the
#    answer. A tree with a probability of a quarter of the best or more
#    is an alternative, with the part where it differs.

namespace eval t2t::decode {
    variable beam 8
    variable tagNames $::t2t::tags
    # The tags that each tag can follow.
    variable after {KI {KB KI} TI {TB TI} NI {NB NI} RI {RB RI} XI {XB XI}}
}

# The beam of tag sequences: a list of {score tags}.
proc t2t::decode::tagBeam {tagProbs} {
    variable beam; variable tagNames; variable after
    set B [list [list 0.0 {}]]
    foreach probs $tagProbs {
        set best [::tcl::mathfunc::max {*}$probs]
        set next {}
        foreach {score seq} [concat {*}$B] {
            set prev [lindex $seq end]
            set i 0
            foreach p $probs tag $tagNames {
                if {$p < 1e-4 || $p < $best * 1e-3} continue
                if {[dict exists $after $tag] && $prev ni [dict get $after $tag]} continue
                lappend next [list [expr {$score + log($p)}] [concat $seq [list $tag]]]
            }
        }
        set B [lrange [lsort -real -decreasing -index 0 $next] 0 [expr {$beam - 1}]]
        if {![llength $B]} {return {}}
    }
    return $B
}

# The parents of a tag sequence: a list of variants {score parents}.
proc t2t::decode::parents {tags parentProbs} {
    set heads {}
    set kb {}
    set n [llength $tags]
    for {set i 0} {$i < $n} {incr i} {
        set tag [lindex $tags $i]
        if {$tag in {KB NB RB}} {lappend heads [expr {$i+1}]}
        if {$tag eq "KB"} {lappend kb [expr {$i+1}]}
    }
    set base {}
    set score 0.0
    set alts {}
    for {set i 0} {$i < $n} {incr i} {
        set tag [lindex $tags $i]
        switch -- $tag {
            KB - NB {set allowed [concat 0 [lmap h $heads {expr {$h == $i+1 ? [continue] : $h}}]]}
            TB - C {set allowed $kb}
            P - XB {
                set allowed {}
                foreach h $heads {if {[lindex $tags $h-1] in {KB NB}} {lappend allowed $h}}
            }
            default {lappend base -1; continue}
        }
        if {![llength $allowed]} {return {}}
        set pp [lindex $parentProbs $i]
        set ranked [lsort -real -decreasing -index 1 [lmap a $allowed {list $a [lindex $pp $a]}]]
        lassign [lindex $ranked 0] a p
        lappend base $a
        set score [expr {$score + log(max($p, 1e-9))}]
        if {[llength $ranked] > 1} {
            lassign [lindex $ranked 1] a2 p2
            if {$p2 >= $p / 5.0} {lappend alts [list $i $a2 [expr {log(max($p2, 1e-9)) - log(max($p, 1e-9))}]]}
        }
    }
    set out [list [list $score $base]]
    foreach alt [lrange $alts 0 3] {
        lassign $alt i a d
        lappend out [list [expr {$score + $d}] [lreplace $base $i $i $a]]
    }
    return $out
}

# Whether each word of the lexicon in the request is in a mention.
proc t2t::decode::explained {toks tags} {
    foreach w $toks tag $tags {
        if {$tag ne "O"} continue
        set c [t2t::model::wordClass $w]
        if {$c eq "count" && [string tolower $w] eq "one"} continue
        if {$c in {kind container}} {
            if {[t2t::kindOf $w] eq "window"} continue
            return 0
        }
    }
    return 1
}

# The result of a request with the model m: a dict with tree, code,
# confidence, alternatives, and message.
proc t2t::decode::run {m text} {
    set toks [t2t::tokens $text]
    if {![llength $toks]} {return [dict create tree "" message "The request is empty."]}
    set pr [lindex [t2t::model::predict $m [list [dict create toks $toks]]] 0]
    search $toks [dict get $pr tags] [dict get $pr parents]
}

proc t2t::decode::search {toks tagProbs parentProbs} {
    set trees {}
    set why {}
    foreach cand [tagBeam $tagProbs] {
        lassign $cand ts tags
        if {![explained $toks $tags]} {dict incr why "a word of the lexicon with no part"; continue}
        foreach pv [parents $tags $parentProbs] {
            lassign $pv ps parents
            if {[catch {t2t::build [t2t::mentions $toks $tags $parents]} tree]} {
                dict incr why $tree
                continue
            }
            if {[catch {t2t::parse [t2t::emit $tree]} back] || $back ne $tree} {
                dict incr why "the round trip"
                continue
            }
            set s [expr {$ts + $ps}]
            if {[dict exists $trees $tree]} {
                set old [dict get $trees $tree score]
                set mx [expr {max($old, $s)}]
                dict set trees $tree score [expr {$mx + log(exp($old - $mx) + exp($s - $mx))}]
            } else {
                dict set trees $tree [dict create score $s tags $tags parents $parents]
            }
        }
    }
    if {![dict size $trees]} {
        set msg "I cannot make a window of this request."
        set unknown [lmap w $toks {
            expr {[t2t::model::wordClass $w] eq "none" && [string is alpha -strict $w] && [string length $w] > 3 ? $w : [continue]}
        }]
        return [dict create tree "" code "" confidence 0.0 alternatives {} message $msg reasons $why]
    }
    set ranked [lsort -real -decreasing -index 1 [lmap {t d} $trees {list $t [dict get $d score]}]]
    set mx [lindex $ranked 0 1]
    set z 0.0
    foreach r $ranked {set z [expr {$z + exp([lindex $r 1] - $mx)}]}
    set best [lindex $ranked 0 0]
    set alts {}
    foreach r [lrange $ranked 1 end] {
        lassign $r t s
        set p [expr {exp($s - $mx) / $z}]
        if {$p >= 0.25 / $z} {lappend alts [dict create tree $t confidence $p part [diff $best $t]]}
    }
    dict create tree $best code [t2t::emit $best] confidence [expr {1.0 / $z}] \
        alternatives [lrange $alts 0 2] message "" tags [dict get $trees $best tags] \
        parents [dict get $trees $best parents]
}

# The first part where two trees differ: {path node-of-a node-of-b}.
proc t2t::decode::diff {a b {path {}}} {
    lassign [t2t::parts $a] ka oa ca
    lassign [t2t::parts $b] kb ob cb
    if {$ka ne $kb || $oa ne $ob || [llength $ca] != [llength $cb]} {return [list $path $a $b]}
    set i 0
    foreach x $ca y $cb {
        if {$x ne $y} {return [diff $x $y [concat $path $i]]}
        incr i
    }
    return {}
}
