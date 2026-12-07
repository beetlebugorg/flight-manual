# SPDX-License-Identifier: MIT
#
# The scope of a request of text to UI, before the parse. The program
# has one or two widgets of six kinds. So a request with a count, or for
# a thing that is not one of the kinds, needs a check of its own:
#
# - A count of 2 before a plural kind word ("two buttons", "a pair of
#   checkboxes", "2 sliders") is two widgets of that kind. The parse
#   reads the request with the count as "a" and the kind word singular,
#   and the program has the first widget two times. "side by side",
#   "next to each other", and "in a row" put them in a row.
# - A count of 3 or more is out of scope, with a message.
# - A noun of a thing that is not a widget of the program ("a form", "a
#   menu", "a table") is out of scope when the request has no kind word,
#   or when an article comes right before the noun or one word before
#   it. So "a button that says Open menu" stays a button.
#
# check gives {ok "" ""}, {twin REQUEST ROW}, or {out MESSAGE ""}.

namespace eval t2u::scope {
    variable counts {
        two 2 2 2 pair 2 both 2 couple 2 three 3 3 3 four 4 4 4 five 5 5 5
        six 6 6 6 seven 7 7 7 eight 8 8 8 nine 9 9 9 ten 10 10 10 several 3
        many 3 multiple 3 some 3
    }
    variable plurals {
        buttons button btns btn labels label captions caption entries entry
        fields field textboxes textbox inputs input checkboxes checkbox
        checkbuttons checkbutton radios radio radiobuttons radiobutton
        sliders slider scales scale spinboxes spinbox spinners spinner
        textareas textarea dropdowns dropdown comboboxes combobox
        listboxes listbox progressbars progressbar frames frame panels panel
        separators separator dividers divider
    }
    variable things {
        form forms page pages menu menus table tables
        list lists tab tabs dialog dialogs toolbar toolbars image images
        picture pictures icon icons chart charts graph graphs tree trees
        canvas scrollbar
        navbar sidebar card cards grid modal popup
    }
    variable names {
        button buttons label labels entry {text fields} checkbutton checkboxes
        radiobutton {radio buttons} scale sliders text {text areas}
        spinbox spinboxes combobox dropdowns listbox listboxes
        progressbar {progress bars} labelframe {group boxes} frame frames
        separator separators
    }
}

# Whether the word i of LOW is in a kind phrase of two words.
proc t2u::scope::inKind {low i} {
    foreach {k ws} $::t2u::kindWords {
        foreach p $ws {
            if {[llength $p] == 2 && ($p eq [lrange $low $i-1 $i] || $p eq [lrange $low $i $i+1])} {return 1}
        }
    }
    return 0
}

proc t2u::scope::check {text} {
    variable counts; variable plurals; variable things
    set toks [t2u::tokens $text]
    set low [lmap t $toks {string tolower $t}]
    set inq 0
    set q [lmap t $toks {if {$t eq "\""} {set inq [expr {!$inq}]; expr 2} else {set inq}}]
    set kinds 0
    foreach t $low qi $q {
        if {$qi == 0 && ([t2u::search::kindToken $t] || [dict exists $plurals $t])} {incr kinds}
    }
    set n [llength $low]
    for {set i 0} {$i < $n} {incr i} {
        if {[lindex $q $i] != 0} continue
        set w [lindex $low $i]
        # A count before a plural kind word, with up to two words between.
        if {[dict exists $counts $w]} {
            # A count of items with no names: "a dropdown with three
            # colors". The program has no words for the items.
            if {[lindex $low $i+1] in {options items choices values entries colors colours sizes}} {
                return [list out "Name each item of the list, as in \"a dropdown with Red, Green and Blue\"." ""]
            }
            for {set j [expr {$i + 1}]} {$j < min($n, $i + 4)} {incr j} {
                set k [lindex $low $j]
                if {![dict exists $plurals $k] || [string index $k end] ne "s"} continue
                set c [dict get $counts $w]
                set kind [t2u::kindOf [dict get $plurals $k]]
                if {$c > 2} {
                    set name [dict get $::t2u::scope::names $kind]
                    set say [expr {$c == 3 && $w ni {3 three} ? "more than two" : $w}]
                    return [list out "I can make two $name at most. [string totitle $say] $name are not supported yet." ""]
                }
                # The request again, with "a" and the singular kind word.
                set rest [lreplace $toks $j $j [dict get $plurals $k]]
                set first $i
                if {$w eq "pair" && [lindex $low $i-1] eq "a"} {incr first -1}
                if {$w eq "pair" && [lindex $low $i+1] eq "of"} {set rest [lreplace $rest $i+1 $i+1]}
                if {$w eq "couple" && [lindex $low $i+1] eq "of"} {set rest [lreplace $rest $i+1 $i+1]}
                set rest [lreplace $rest $first $i a]
                set req [t2u::joinText $rest]
                set row [regexp -nocase {side by side|next to each other|in a row|beside each other} $text]
                regsub -nocase -all {side by side|next to each other|in a row|beside each other} $req "" req
                return [list twin [string trim $req] $row]
            }
        }
        # A word of a kind phrase is not a thing: "a dropdown list".
        if {$w in $things && ![inKind $low $i]} {
            set art [expr {[lindex $low $i-1] in {a an the some} || [lindex $low $i-2] in {a an the some}}]
            if {!$kinds || $art} {
                return [list out "I can make buttons, labels, text fields, text areas, spinboxes, checkboxes, radio buttons, dropdowns, listboxes, sliders, progress bars, frames, group boxes, and separators. A $w is not supported yet." ""]
            }
        }
    }
    list ok "" ""
}

# The parse of a request with the check of the scope: {program
# confidence unknown alternatives message}. PARSE is a command prefix
# that gets a request and gives {program confidence unknown
# alternatives}. A request out of scope gives the program "" and the
# message.
proc t2u::scope::parse {parse text} {
    set parse [list t2u::opts::parse $parse]
    # The words of the options are not things: "the image star".
    lassign [check [t2u::joinText [lindex [t2u::opts::strip [t2u::tokens $text]] 0]]] kind a b
    switch -- $kind {
        out {return [list "" 0.0 {} {} $a]}
        twin {
            # Two widgets of the kind. When the request names two texts
            # ("two buttons: Yes and No"), the parse has two widgets, and
            # the second gets the kind of the first.
            lassign [{*}$parse $a] p conf unknown
            lassign [lindex $p 1] w1 w2
            if {$w2 eq ""} {set w2 $w1} else {dict set w2 kind [dict get $w1 kind]}
            if {[lindex $p 0] eq "row" && !$b} {set b 1}
            return [list [t2u::canon $w1 $w2 [expr {$b ? "right" : "below"}]] $conf $unknown {} ""]
        }
    }
    lappend r {*}[{*}$parse $text] ""
}
