# SPDX-License-Identifier: MIT
#
# The rule parser of text to UI: the baseline of the model, and the
# fallback when no model file is there. It reads the tokens from left
# to right with a state of the current widget:
#
# - A kind phrase starts a new widget when the current widget has a
#   kind, or when a relation word came after its last slot.
# - The color, size, and weight words wait in a pending list. A kind
#   word gives them to its widget. A boundary (and, with, a comma, a
#   period, a relation word) or the end gives them to the current widget.
# - A text cue (says, labeled, the words, ...) or a quote mark starts a
#   text. The text runs to a stop word. A capital word that is in no list
#   next to a kind word is a text too.
# - A relation word followed by "it", "that", or the end is the place of
#   the second widget. A relation word followed by a new widget is the
#   place of the first widget, so the relation turns around.

namespace eval t2u::rules {
    variable cues {says saying say word words text labeled labelled called
        named reading reads titled title caption showing displaying shows
        marked label phrase placeholder for :}
    variable stops {and with in that which is colored color colour on to of
        it its the a an one below under above over beneath underneath next
        beside left right top bottom please make put add then plus also
        written typed font background size . , ; : at after painted make
        has have down right bright add put}
    variable relWords {
        below below under below beneath below underneath below bottom below
        down below above above top above over above left left right right
        next right beside right after right
    }
    variable bounds {and with , . ; plus then also}
}

# Whether the token ends a text: a stop word, a cue, a quote, or a
# word of the lists in lower case.
proc t2u::rules::ends {t} {
    variable stops; variable cues
    set l [string tolower $t]
    if {$t eq "\""} {return 1}
    # A capital word is part of a text: "Add item", "Red".
    if {[string is upper -strict [string index $t 0]]} {return 0}
    if {$l in $stops || [iscue $l]} {return 1}
    if {$t eq $l && ([t2u::colorOf $l] ne "" || [t2u::sizeOf $l] ne "" ||
        [t2u::weightOf $l] ne "" || [t2u::kindOf $l] ne "")} {return 1}
    return 0
}

# A cue word, with one edit for a word of 5 letters or more.
proc t2u::rules::iscue {l} {
    variable cues
    if {$l in $cues} {return 1}
    if {[string length $l] >= 5} {
        foreach c $cues {if {[string length $c] >= 5 && [t2u::edits $c $l] <= 1} {return 1}}
    }
    return 0
}

proc t2u::rules::kindAt {toks i} {
    # The longest kind phrase at i: two words, then one.
    foreach n {2 1} {
        set seg [lrange $toks $i [expr {$i + $n - 1}]]
        if {[llength $seg] < $n || "\"" in $seg} continue
        set p [join $seg]
        set k [t2u::lookup $::t2u::kindWords [string tolower $p]]
        # The fuzzy match of the last word is only for one word.
        if {$k ne "" && ($n == 1 || [t2u::lookup $::t2u::kindWords [string tolower $p]] eq $k)} {
            if {$n == 2 && [t2u::kindOf [lindex $toks $i+1]] ne "" &&
                [t2u::kindOf [lindex $toks $i]] eq ""} {
                # "push button": the first word must be part of the phrase.
                set exact 0
                foreach {v ws} $::t2u::kindWords {foreach w $ws {if {$w eq [string tolower $p]} {set exact 1}}}
                if {!$exact} continue
            }
            return [list $k $n]
        }
    }
    return {}
}

proc t2u::rules::parse {text} {
    variable cues; variable stops; variable relWords; variable bounds
    set toks [t2u::tokens $text]
    set lt [lmap t $toks {string tolower $t}]
    set ws {}
    set cur -1
    set pending {}
    set rel none
    set relAfter 0
    set fresh 0
    set n [llength $toks]
    set i 0
    proc new {} {
        upvar ws ws cur cur
        lappend ws [dict create kind "" text "" color "" size normal weight normal]
        set cur [expr {[llength $ws] - 1}]
    }
    proc give {} {
        upvar ws ws cur cur pending pending
        if {$cur < 0} new
        foreach {k v} $pending {
            set w [lindex $ws $cur]
            dict set w $k $v
            lset ws $cur $w
        }
        set pending {}
    }
    proc settext {t} {
        upvar ws ws cur cur relAfter relAfter fresh fresh
        if {$cur < 0 || [dict get [lindex $ws $cur] text] ne "" || $relAfter || $fresh} {
            set fresh 0
            if {$cur >= 0 && $relAfter} {set relAfter 0}
            new
        }
        set w [lindex $ws $cur]
        dict set w text $t
        lset ws $cur $w
    }
    while {$i < $n} {
        set t [lindex $toks $i]
        set l [lindex $lt $i]
        if {$t eq "\""} {
            set j [lsearch -start [expr {$i+1}] -exact $toks \"]
            if {$j < 0} {set j $n}
            give
            settext [join [lrange $toks $i+1 $j-1]]
            set i [expr {$j + 1}]
            continue
        }
        set kn [kindAt $lt $i]
        if {[llength $kn] && [lsearch -exact {text label caption} $l] >= 0 && [lindex $lt $i-1] in {the with} &&
            [lindex $lt $i+1] ni {"" . , and with that which}} {
            # "the text X", "the label X": a cue.
            set kn {}
        }
        if {[llength $kn]} {
            lassign $kn k len
            if {$cur < 0 || [dict get [lindex $ws $cur] kind] ne "" || $relAfter || $fresh} {
                new
                set relAfter 0
                set fresh 0
            }
            set w [lindex $ws $cur]
            dict set w kind $k
            lset ws $cur $w
            give
            incr i $len
            # A text right after the kind: a word that is in no list.
            set nx [lindex $toks $i]
            if {$nx ne "" && [string tolower $nx] ni $stops && [string tolower $nx] ni $cues &&
                [t2u::colorOf $nx] eq "" && [t2u::sizeOf $nx] eq "" && [t2u::weightOf $nx] eq "" &&
                ![dict exists $relWords [string tolower $nx]] && [string is alnum [string index $nx 0]]} {
                set j $i
                while {$j < $n && ![ends [lindex $toks $j]]} {incr j}
                settext [join [lrange $toks $i $j-1]]
                set i $j
            }
            continue
        }
        # "with X on it", "has X in it", "with X written on it".
        if {$l in {with has}} {
            set j [expr {$i + 1}]
            set k $j
            while {$k < $n && ![ends [lindex $toks $k]]} {incr k}
            if {$k > $j && ([lrange $lt $k $k+1] in {{on it} {in it}} || [lindex $lt $k] in {written typed})} {
                give
                settext [join [lrange $toks $j $k-1]]
                set i $k
                if {[lindex $lt $i] in {written typed}} {incr i}
                incr i 2
                continue
            }
        }
        if {[iscue $l]} {
            # Skip "the" and more cue words, then read the text.
            set j [expr {$i + 1}]
            while {$j < $n && ([iscue [lindex $lt $j]] || [lindex $lt $j] in {the a of is it})} {incr j}
            if {[lindex $toks $j] eq "\""} {set i $j; continue}
            set k $j
            while {$k < $n && ![ends [lindex $toks $k]]} {incr k}
            if {$k > $j} {
                give
                settext [join [lrange $toks $j $k-1]]
                set i $k
                continue
            }
        }
        if {[set c [t2u::colorOf $l]] ne "" && $l ni $stops} {lappend pending color $c; incr i; continue}
        if {[set s [t2u::sizeOf $l]] ne ""} {lappend pending size $s; incr i; continue}
        if {[t2u::weightOf $l] ne ""} {lappend pending weight bold; incr i; continue}
        if {$l in {right down} && [dict exists $relWords [lindex $lt $i+1]]} {incr i; continue}
        set r [t2u::lookup $relWords $l 1]
        if {$r ne "" && ![dict exists $relWords $l]} {
            # A typo of a relation word: 5 letters or more, the same first letter.
            set ok 0
            dict for {w v} $relWords {if {$v eq $r && [string index $w 0] eq [string index $l 0] && [string length $l] >= 5} {set ok 1}}
            if {!$ok || $l in $stops} {set r ""}
        }
        if {$l eq "after" && [lindex $lt $i+1] ne "it"} {set r ""}
        if {$r ne ""} {
            set prevw [lindex $lt $i-1]
            # The words after the relation word.
            set j [expr {$i + 1}]
            while {$j < $n && [lindex $lt $j] in {of the to its}} {incr j}
            set nx [lindex $lt $j]
            set tail 0
            foreach x {it that} {if {$nx ne "" && [t2u::edits $nx $x] <= 1 && [string length $nx] <= 4} {set tail 1}}
            if {$prevw in {the its} && $nx ne "of"} {set tail 1}
            if {$tail || $nx in {it that "" . , and first some please} || [lindex $lt $j-1] eq "its" ||
                ($nx in {left right top bottom} && $j + 1 >= $n)} {
                if {$rel eq "none"} {set rel $r}
            } elseif {$cur >= 0} {
                set rel [dict get {below above above below left right right left} $r]
            }
            give
            set relAfter 1
            set i $j
            continue
        }
        if {$l in $bounds} {give}
        if {$cur >= 0 && $l in {add put .}} {set fresh 1}
        # "add Quit under it", "and Press here above": a text in no list
        # after a boundary is a new label.
        if {$i > 0 && [lindex $lt $i-1] in {and add put also plus} && ![ends $t] &&
            [string is alnum -strict [string index $t 0]] && [t2u::kindOf $l] eq "" &&
            $l ni {a an the one some}} {
            set k $i
            while {$k < $n && ![ends [lindex $toks $k]]} {incr k}
            give
            new
            set w [lindex $ws $cur]
            dict set w text [join [lrange $toks $i $k-1]]
            lset ws $cur $w
            set i $k
            continue
        }
        # A capital word in no list before a kind word: "Stop button".
        if {[string is upper [string index $t 0]] && [string is alpha -strict [string index $t 0]] && $i > 0 &&
            $l ni $stops && $l ni $cues && [llength [kindAt $lt [expr {$i+1}]]]} {
            set j $i
            give
            set pending {}
            new
            set w [lindex $ws $cur]
            dict set w text $t
            lset ws $cur $w
            set k [lindex [kindAt $lt [expr {$i+1}]] 0]
            dict set w kind $k
            lset ws $cur $w
            incr i [expr {1 + [lindex [kindAt $lt [expr {$i+1}]] 1]}]
            continue
        }
        incr i
    }
    give
    set ws [lmap w $ws {
        if {[dict get $w kind] eq ""} {dict set w kind label}
        set w
    }]
    set w1 [lindex $ws 0]
    set w2 [lindex $ws 1]
    if {$w1 eq ""} {set w1 [t2u::widget]}
    if {$w2 ne "" && $rel eq "none"} {set rel below}
    t2u::canon $w1 $w2 $rel
}
