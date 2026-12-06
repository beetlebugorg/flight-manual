# SPDX-License-Identifier: MIT
#
# The tokens of a request, and the mentions of a labeled request, for
# text to UI for complex windows (docs/dev/text-to-ui-complex.md).
#
# A labeled request has a tag and a parent for each token. The tags:
#   O       a filler word
#   KB KI   the start and the inside of a kind phrase ("check box")
#   TB TI   a text of the mention of a kind phrase
#   NB NI   a text that names a new node of the kind that its parent
#           implies (a tab name, a menu item, a tool of a toolbar)
#   RB RI   a reference to a node by its text or its kind ("General has")
#   P       a word of a place ("left", "bottom", "rest")
#   C       a count ("two")
#   XB XI   the words of one widget option ("disabled", "width 20")
# The parent of a token is an index: 0 is the virtual token ROOT, and
# token i of the request is i + 1. KB and NB have the head of the
# parent mention (a KB, NB, or RB token, or ROOT). TB, P, and C have the
# head of their own mention, and XB the head of its mention (a KB or an
# NB token). The other tokens, and RB, have -1.
#
# t2t::mentions gives the mentions of t2t::build from the tags and the
# parents, or an error when they do not fit.

namespace eval t2t {
    variable tags {O KB KI TB TI NB NI RB RI P C XB XI}
}

# The tokens of a request: words, quote marks, and the marks . , ; : /
# A mark inside a word stays ("v2.0", "Wi-Fi", "ttk::entry").
proc t2t::tokens {text} {
    set text [string map {“ \" ” \" ‘ ' ’ '} $text]
    regsub -all {(^|\s)'} $text {\1" } text
    regsub -all {'($|\s|[.,;:!?])} $text { "\1} text
    set out {}
    foreach chunk [regexp -all -inline {"|[^\s"]+} $text] {
        if {$chunk eq "\""} {lappend out $chunk; continue}
        set lead {}
        while {[regexp {^([(/])(.+)$} $chunk -> m chunk]} {lappend lead $m}
        set tail {}
        while {[string length $chunk] > 1 && [string first [string index $chunk end] ".,;:!?/)"] >= 0
               && ![regexp {^[.,;:!?/()]+$} $chunk]} {
            set tail [linsert $tail 0 [string index $chunk end]]
            set chunk [string range $chunk 0 end-1]
        }
        if {[regexp {^[.,;:!?/()]+$} $chunk]} {
            lappend out {*}$lead {*}[split $chunk ""] {*}$tail
            continue
        }
        # A slash between two words: "play/pause".
        if {[regexp {^[A-Za-z]+(/[A-Za-z]+)+$} $chunk]} {
            set parts [split $chunk /]
            lappend out {*}$lead [lindex $parts 0]
            foreach p [lrange $parts 1 end] {lappend out / $p}
            lappend out {*}$tail
            continue
        }
        lappend out {*}$lead $chunk {*}$tail
    }
    return $out
}

# The text of a run of tokens: a mark sticks to the word before.
proc t2t::joinWords {toks} {
    regsub -all {\( } [regsub -all { ([.,;:!?)])} [join $toks " "] {\1}] {(}
}

# The spans of the tags: {tag first last} for each B tag and its I tags.
proc t2t::spans {tags} {
    set out {}
    set n [llength $tags]
    for {set i 0} {$i < $n} {incr i} {
        set t [lindex $tags $i]
        if {$t in {KB TB NB RB XB}} {
            set inner "[string index $t 0]I"
            set j $i
            while {$j + 1 < $n && [lindex $tags [expr {$j+1}]] eq $inner} {incr j}
            lappend out [list [string index $t 0] $i $j]
            set i $j
        } elseif {$t in {P C}} {
            lappend out [list $t $i $i]
        } elseif {$t in {KI TI NI RI XI}} {
            error "an inside tag with no start at token $i"
        }
    }
    return $out
}

# The mentions of a labeled request. toks, tags, and parents have one
# entry for each token.
proc t2t::mentions {toks tags parents} {
    set heads {}
    set ms {}
    set order {}
    foreach s [spans $tags] {
        lassign $s kind i j
        set phrase [joinWords [lrange $toks $i $j]]
        switch -- $kind {
            K {
                lassign [kindOf $phrase 1] k plural
                if {$k eq ""} {error "no kind for \"$phrase\""}
                dict set ms [expr {$i+1}] [dict create id [expr {$i+1}] kind $k texts {} count {} place {} parent "" plural $plural optToks {}]
                dict set heads [expr {$i+1}] K
                lappend order [expr {$i+1}]
            }
            N {
                dict set ms [expr {$i+1}] [dict create id [expr {$i+1}] kind "" texts [list $phrase] count {} place {} parent "" plural 0 optToks {}]
                dict set heads [expr {$i+1}] N
                lappend order [expr {$i+1}]
            }
            R {
                dict set heads [expr {$i+1}] [list R $phrase]
            }
        }
    }
    # The parents of the mentions, and the texts, places, and counts.
    set places {}
    foreach s [spans $tags] {
        lassign $s kind i j
        set p [lindex $parents $i]
        set id [expr {$i+1}]
        switch -- $kind {
            K - N {
                if {$p == 0} {
                    set parent root
                } elseif {![dict exists $heads $p]} {
                    error "the parent of token $i is no head"
                } elseif {[lindex [dict get $heads $p] 0] eq "R"} {
                    set parent [list ref [lindex [dict get $heads $p] 1]]
                } else {
                    set parent $p
                }
                if {$parent eq $id} {error "a mention is its own parent"}
                dict set ms $id parent $parent
            }
            T {
                if {![dict exists $ms $p] || [dict get $heads $p] ne "K"} {error "the text at token $i has no kind phrase"}
                dict with ms $p {lappend texts [joinWords [lrange $toks $i $j]]}
            }
            P {
                if {![dict exists $ms $p]} {error "the place at token $i has no mention"}
                dict lappend places $p [lindex $toks $i]
            }
            X {
                if {![dict exists $ms $p]} {error "the option at token $i has no mention"}
                dict with ms $p {lappend optToks [lrange $toks $i $j]}
            }
            C {
                if {![dict exists $ms $p] || [dict get $heads $p] ne "K"} {error "the count at token $i has no kind phrase"}
                set c [countOf [lindex $toks $i]]
                if {$c eq ""} {error "no count for \"[lindex $toks $i]\""}
                dict set ms $p count $c
            }
        }
    }
    dict for {id words} $places {
        set pl [placeOf [join $words " "]]
        if {![llength $pl]} {error "no place for \"$words\""}
        dict set ms $id place $pl
    }
    # A cycle of parents is an error.
    foreach id $order {
        set seen {}
        set cur $id
        while {[string is integer -strict $cur] && [dict exists $ms $cur]} {
            if {$cur in $seen} {error "a cycle of parents"}
            lappend seen $cur
            set cur [dict get $ms $cur parent]
        }
    }
    lmap id $order {dict get $ms $id}
}
