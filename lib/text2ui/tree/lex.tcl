# SPDX-License-Identifier: MIT
#
# The lexicon of text to UI for complex windows (docs/dev/text-to-ui-complex.md):
# the words of the kinds, the places, and the counts.
#
# The interface to the path of one or two widgets is t2t::kindOf,
# t2t::placeOf, and t2t::countOf, and the read of t2u::kindWords. When
# lib/text2ui/lex.tcl is loaded, each phrase of t2u::kindWords whose
# kind is a kind of this grammar is a kind phrase here too, so a word
# that the other path adds needs no copy. A phrase matches with one
# edit for a word of 4 letters or more, and a plural matches its kind.

namespace eval t2t {
    # The leaves and the containers of the tree.
    variable leaves {button label entry password checkbutton radiobutton
        scale combobox spinbox progressbar listbox text canvas separator item}
    variable containers {window col row group tabs tab split toolbar form
        buttons menubar menu}
    # The words of each kind. A word that is a kind of the other path
    # (t2u::kindWords) is added at the first lookup.
    variable kindWords {
        button {button btn {push button} pushbutton}
        label {label caption heading title {status label} {status line} {status bar} {text label}}
        entry {entry {text field} {text box} textbox {input field} {input box} input field {text input} {line edit}}
        password {{password field} {password box} {password entry} {password input}}
        checkbutton {checkbox {check box} checkbutton {tick box} toggle switch}
        radiobutton {{radio button} radio radiobutton {option button}}
        scale {slider scale {range slider} {seek bar}}
        combobox {combobox {combo box} dropdown {drop down} {drop-down} {select box} {dropdown list} {pick list} {choice box}}
        spinbox {spinbox {spin box} {number field} {number box} spinner stepper}
        progressbar {{progress bar} progressbar {loading bar} meter gauge}
        listbox {list listbox {list box} sidebar}
        text {{text area} textarea {text widget} {text editor} {text box area} editor {multiline text}}
        canvas {canvas {album art} {cover art} artwork picture image photo {drawing area} preview thumbnail avatar {image area}}
        separator {separator divider line rule}
        item {item {menu item} {menu entry} {menu option} {menu command}}
        group {group {group box} groupbox section box frame panel labelframe {label frame} fieldset area pane}
        tabs {tabs {tab view} notebook {tabbed pane} tabbed}
        tab {tab {tab page}}
        split {{split view} {paned window} panedwindow splitter {split pane} split}
        toolbar {toolbar {tool bar} {top bar} {action bar} ribbon}
        form {form}
        buttons {{button bar} {button row} {row of buttons} {button strip}}
        menubar {{menu bar} menubar {menus bar} {main menu}}
        menu {menu {drop menu} {pull-down menu} {pulldown menu}}
        window {window dialog screen app application page view}
    }
    # The kinds of the other path that this grammar knows.
    variable sharedKinds {button label entry checkbutton radiobutton scale
        combobox spinbox progressbar listbox text}
    # A place on the axis of the parent, and the side of a bar.
    variable placeWords {
        left {left {on the left} {to the left} {at the left} {left side} {left-hand} leftmost west}
        right {right {on the right} {to the right} {at the right} {right side} {right-hand} rightmost east {right aligned} {right-aligned} {aligned right}}
        top {top {at the top} {on top} {up top} {top edge} above header north}
        bottom {bottom {at the bottom} {on the bottom} {bottom edge} below footer south {down below}}
        fill {fill fills filling {the rest} rest remaining {the remaining space} expand expands expanding stretch stretches {takes the rest} {takes up the rest} {all the space} {the rest of the space}}
        center {center centre centered centred middle {in the middle}}
    }
    variable countWords {one 1 two 2 three 3 four 4 five 5 six 6 seven 7
        eight 8 nine 9 ten 10 pair 2 couple 2 both 2 single 1 several 3}
    variable kindTable {}
    variable kindDel {}
    variable kindMemo {}
}

# The table of each phrase and its kind, with the words of t2u::kindWords.
proc t2t::kindTable {} {
    variable kindTable; variable kindWords; variable sharedKinds; variable kindDel
    if {$kindTable ne ""} {return $kindTable}
    set pairs {}
    foreach {k ws} $kindWords {foreach w $ws {dict set pairs $w $k}}
    if {[info exists ::t2u::kindWords]} {
        foreach {k ws} $::t2u::kindWords {
            if {$k ni $sharedKinds} continue
            foreach w $ws {if {![dict exists $pairs $w]} {dict set pairs $w $k}}
        }
    }
    set kindTable $pairs
    # The phrases of one word of 4 letters or more, by each delete of a
    # letter, for one edit.
    dict for {w k} $pairs {
        if {[string first " " $w] >= 0 || [string length $w] < 4} continue
        for {set i 0} {$i < [string length $w]} {incr i} {
            dict lappend kindDel [string replace $w $i $i] $w
        }
    }
    return $kindTable
}

# The singular of a word: "buttons" is "button", "boxes" is "box".
proc t2t::singular {w} {
    if {[regexp {^(.*(?:ss|sh|ch|x))es$} $w -> s]} {return $s}
    if {[regexp {^(.*[^aeiou])ies$} $w -> s]} {return ${s}y}
    if {[regexp {^(.*[^s])s$} $w -> s]} {return $s}
    return $w
}

# The kind of a phrase, or "". With -plural, gives {KIND PLURAL}.
proc t2t::kindOf {phrase {withPlural 0}} {
    variable kindMemo
    set p [string tolower [string trim [regsub -all {\s+} $phrase " "]]]
    if {[dict exists $kindMemo $p]} {
        set r [dict get $kindMemo $p]
    } else {
        set r [kindLookup $p]
        dict set kindMemo $p $r
    }
    if {$withPlural} {return $r}
    lindex $r 0
}
proc t2t::kindLookup {p} {
    set table [kindTable]
    if {$p eq ""} {return {"" 0}}
    # The words of a programmer: "ttk::entry", "an entry widget".
    regsub {^(ttk|tk)::} $p "" p
    if {[regexp {^(.+) widgets$} $p -> base]} {
        set r [kindLookup $base]
        return [list [lindex $r 0] 1]
    }
    regsub { widget$} $p "" p
    if {[dict exists $table $p]} {return [list [dict get $table $p] 0]}
    set words [split $p " "]
    set last [lindex $words end]
    set sing [lreplace $words end end [singular $last]]
    if {$sing ne $words && [dict exists $table [join $sing " "]]} {
        return [list [dict get $table [join $sing " "]] 1]
    }
    # One edit of the last word, singular or plural.
    foreach {cand plural} [list $words 0 $sing 1] {
        set w [lindex $cand end]
        if {[string length $w] < 4} continue
        set head [lrange $cand 0 end-1]
        foreach m [editMatches $w] {
            set full [join [concat $head [list $m]] " "]
            if {[dict exists $table $full]} {return [list [dict get $table $full] $plural]}
        }
    }
    return {"" 0}
}

# The words of the kind table at one edit from w: a delete from w, w as
# a delete of a word, a change of one letter, or a swap.
proc t2t::editMatches {w} {
    variable kindDel
    set table [kindTable]
    set out {}
    if {[dict exists $table $w]} {lappend out $w}
    if {[dict exists $kindDel $w]} {lappend out {*}[dict get $kindDel $w]}
    for {set i 0} {$i < [string length $w]} {incr i} {
        set d [string replace $w $i $i]
        if {[dict exists $table $d] && [string length $d] >= 4} {lappend out $d}
        if {[dict exists $kindDel $d]} {
            # A change of one letter at i: the same delete of both.
            foreach x [dict get $kindDel $d] {
                if {[string length $x] == [string length $w]} {lappend out $x}
            }
        }
    }
    for {set i 0} {$i < [string length $w] - 1} {incr i} {
        set s [string replace $w $i [expr {$i+1}] "[string index $w [expr {$i+1}]][string index $w $i]"]
        if {[dict exists $table $s]} {lappend out $s}
    }
    return $out
}

# The place of a phrase, or "". A phrase of two places, such as "bottom
# right", gives both: {bottom right}.
proc t2t::placeOf {phrase} {
    variable placeWords
    set p [string tolower [string trim [regsub -all {[\s-]+} $phrase " "]]]
    foreach {k ws} $placeWords {if {$p in $ws} {return $k}}
    set out {}
    foreach w [split $p " "] {
        if {$w in {the at on in of to side corner aligned align hand edge and}} continue
        set k ""
        foreach {pk ws} $placeWords {if {$w in $ws} {set k $pk; break}}
        if {$k eq "" && [string length $w] >= 4} {
            foreach {pk ws} $placeWords {
                foreach x $ws {
                    if {[string first " " $x] < 0 && [string length $x] >= 4 && [t2t::near $w $x]} {set k $pk; break}
                }
                if {$k ne ""} break
            }
        }
        if {$k ne "" && $k ni $out} {lappend out $k}
    }
    return $out
}

# Whether two words are one edit apart.
proc t2t::near {a b} {
    set la [string length $a]; set lb [string length $b]
    if {abs($la - $lb) > 1} {return 0}
    if {$a eq $b} {return 1}
    if {$la == $lb} {
        set diff {}
        for {set i 0} {$i < $la} {incr i} {
            if {[string index $a $i] ne [string index $b $i]} {lappend diff $i}
        }
        if {[llength $diff] == 1} {return 1}
        if {[llength $diff] == 2 && [lindex $diff 1] == [lindex $diff 0] + 1} {
            lassign $diff i j
            return [expr {[string index $a $i] eq [string index $b $j] && [string index $a $j] eq [string index $b $i]}]
        }
        return 0
    }
    if {$la < $lb} {lassign [list $b $a] a b}
    for {set i 0} {$i < [string length $a]} {incr i} {
        if {[string replace $a $i $i] eq $b} {return 1}
    }
    return 0
}

# The count of a word, or "".
proc t2t::countOf {word} {
    variable countWords
    set w [string tolower $word]
    if {[string is digit -strict $w] && $w > 0 && $w < 100} {return [scan $w %d]}
    if {[dict exists $countWords $w]} {return [dict get $countWords $w]}
    return ""
}

# The value of a key of a dict, or a default.
proc t2t::dget {d key default} {
    if {[dict exists $d $key]} {return [dict get $d $key]}
    return $default
}

# Whether a kind is a container.
proc t2t::isContainer {kind} {expr {$kind in $::t2t::containers}}
