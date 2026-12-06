# SPDX-License-Identifier: MIT
#
# The UI program of text to UI: the closed words, the tokens of a
# request, the features of a token, the program, its canonical form,
# and the ztk Tcl code of a program.
#
# A program has one widget, or two widgets and one relation. A widget
# has the slots kind, text, color, size, and weight. The model and the
# rules give a raw program {w1 w2 rel}: w1 and w2 are dicts in the
# order of the request, and rel is the place of w2 next to w1 (below,
# above, left, right, or none). canon turns it into the canonical
# program {layout widgets}: the widgets in the order of the window, and
# the layout single, col, or row. Two programs are equal when their
# canonical strings are equal.

namespace eval t2u {
    variable kinds {button label entry checkbutton radiobutton scale}
    # The words and phrases of each kind. A request names a kind with one
    # of these; a typo of one word is a match too (fuzzy).
    variable kindWords {
        button {button btn {push button} pushbutton}
        label {label caption {text label}}
        entry {entry {text field} {text box} textbox {input field} {input box} input field}
        checkbutton {checkbox {check box} checkbutton {tick box}}
        radiobutton {{radio button} radio radiobutton {option button}}
        scale {slider scale {range slider}}
    }
    # The colors of ztk, in the values of the modern theme of ztk.
    variable colors {
        red #dc2626 orange #ea580c yellow #facc15 green #16a34a
        teal #0d9488 blue #2563eb purple #7c3aed pink #db2777
        gray #6b7280 black #111827 white #ffffff brown #92400e
    }
    variable colorSyn {grey gray violet purple crimson red cyan teal}
    variable sizeWords {
        big large large large huge large giant large bigger large larger large
        small small tiny small little small smaller small mini small
    }
    variable weightWords {bold bold bolded bold heavy bold}
    variable rels {none below above left right}
    # The tags of the model: a slot, or a relation word of a place.
    variable tags {O K T C S B RB RA RL RR}
}

# The class of a word in the closed lists, for a feature of the model:
# kind, color, size, weight, rel (a word of a place), cue (a word before
# a text), or none. A word of 4 letters or more matches with one edit,
# by the index of the words with one letter deleted.
namespace eval t2u {
    variable relWordList {below under beneath underneath bottom above over
        top left right next beside after}
    variable cueWordList {says saying say word words text labeled labelled
        called named reading reads titled title caption showing displaying
        shows marked phrase placeholder}
    variable classOf {}
    variable delIndex {}
    variable classCache {}
}
proc t2u::buildClasses {} {
    variable kindWords; variable colors; variable colorSyn; variable sizeWords
    variable weightWords; variable relWordList; variable cueWordList
    variable classOf; variable delIndex
    set add {{w c} {
        upvar classOf classOf delIndex delIndex
        if {![dict exists $classOf $w]} {dict set classOf $w $c}
        if {[string length $w] >= 4} {
            for {set i 0} {$i < [string length $w]} {incr i} {
                dict lappend delIndex [string replace $w $i $i] $c
            }
        }
    }}
    foreach {k ws} $kindWords {foreach w $ws {foreach x [split $w " "] {apply $add $x kind}}}
    foreach {c v} $colors {apply $add $c color}
    foreach {c v} $colorSyn {apply $add $c color}
    foreach {w v} $sizeWords {apply $add $w size}
    foreach {w v} $weightWords {apply $add $w weight}
    foreach w $relWordList {apply $add $w rel}
    foreach w $cueWordList {apply $add $w cue}
}
proc t2u::lexClass {word} {
    variable classOf; variable delIndex; variable classCache
    if {$classOf eq ""} buildClasses
    set w [string tolower $word]
    if {[dict exists $classCache $w]} {return [dict get $classCache $w]}
    set c none
    if {[dict exists $classOf $w]} {
        set c [dict get $classOf $w]
    } elseif {[string length $w] >= 4} {
        # One edit: a delete from the word, the word itself as a delete of
        # a list word, or the same delete of both.
        if {[dict exists $delIndex $w]} {set c [lindex [dict get $delIndex $w] 0]}
        for {set i 0} {$c eq "none" && $i < [string length $w]} {incr i} {
            set d [string replace $w $i $i]
            if {[dict exists $classOf $d] && [string length $d] >= 4} {set c [dict get $classOf $d]}
            if {$c eq "none" && [dict exists $delIndex $d]} {set c [lindex [dict get $delIndex $d] 0]}
        }
    }
    dict set classCache $w $c
    return $c
}

# The tokens of a request: words, quote marks, and the marks . , ; :
# A single quote at the edge of a word is a quote mark.
proc t2u::tokens {text} {
    set text [string map {“ \" ” \" ‘ ' ’ '} $text]
    regsub -all {(^|\s)'} $text {\1" } text
    regsub -all {'($|\s|[.,;:!?])} $text { "\1} text
    # A mark inside a word stays: "v1.2", "Wi-Fi", "$20".
    set out {}
    foreach chunk [regexp -all -inline {"|[^\s"]+} $text] {
        if {$chunk eq "\""} {lappend out $chunk; continue}
        set tail {}
        while {[regexp {^(.*[^.,;:])([.,;:])$} $chunk -> chunk m]} {set tail [linsert $tail 0 $m]}
        if {[regexp {^[.,;:]+$} $chunk]} {lappend out {*}[split $chunk ""]} else {lappend out $chunk}
        lappend out {*}$tail
    }
    return $out
}

# FNV-1a of a string, in 31 bits.
proc t2u::hash {s} {
    set h 2166136261
    foreach c [split $s ""] {
        scan $c %c n
        set h [expr {(($h ^ $n) * 16777619) & 0xffffffff}]
    }
    expr {$h & 0x7fffffff}
}

# The skeleton of a word: the consonants with no repeats, so "buton"
# and "button" have one skeleton.
proc t2u::skeleton {w} {
    set w [regsub -all {[aeiouy]} $w ""]
    regsub -all {(.)\1+} $w {\1}
}

# The feature ids of each token: a list of K ids in 1..V-1 for each
# token. Id 0 is the padding row. The features are the lower word, two
# prefixes, two suffixes, the skeleton, the shape, whether the token is
# inside quotes, and the class of the word in the closed lists.
variable t2u::K 9
namespace eval t2u {variable featMemo {}}
proc t2u::features {toks V} {
    set out {}
    set inq 0
    set i 0
    variable featMemo
    foreach t $toks {
        set lw [string tolower $t]
        if {$t eq "\""} {set inq [expr {!$inq}]}
        set mk "$t\x00[expr {$i == 0}]\x00$inq\x00$V"
        if {[dict exists $featMemo $mk]} {
            lappend out [dict get $featMemo $mk]
            incr i
            continue
        }
        set shape [expr {[string is upper -strict [string index $t 0]] ? "C" : "c"}]
        if {[string is upper -strict $t]} {set shape U}
        if {[regexp {[0-9]} $t]} {append shape 9}
        if {[regexp {^[^a-z0-9]+$} $lw]} {set shape P}
        if {$i == 0} {append shape ^}
        set fs [list w:$lw p2:[string range $lw 0 1] p3:[string range $lw 0 2] \
            s2:[string range $lw end-1 end] s3:[string range $lw end-2 end] \
            k:[skeleton $lw] h:$shape q:$inq c:[lexClass $lw]]
        set ids {}
        foreach f $fs {lappend ids [expr {[hash $f] % ($V - 1) + 1}]}
        dict set featMemo $mk $ids
        lappend out $ids
        incr i
    }
    return $out
}

# The text of a run of tokens: a mark . , ; : sticks to the word before.
proc t2u::joinText {toks} {
    regsub -all { ([.,;:])} [join $toks " "] {\1}
}

# The edit distance of two short strings.
proc t2u::edits {a b} {
    set la [string length $a]; set lb [string length $b]
    set prev {}
    for {set j 0} {$j <= $lb} {incr j} {lappend prev $j}
    for {set i 1} {$i <= $la} {incr i} {
        set cur [list $i]
        set ca [string index $a [expr {$i-1}]]
        for {set j 1} {$j <= $lb} {incr j} {
            set cost [expr {$ca ne [string index $b [expr {$j-1}]]}]
            set v [expr {min([lindex $prev $j]+1, [lindex $cur end]+1, [lindex $prev [expr {$j-1}]]+$cost)}]
            # A swap of two letters is one edit.
            if {$i > 1 && $j > 1 && $ca eq [string index $b [expr {$j-2}]] &&
                [string index $a [expr {$i-2}]] eq [string index $b [expr {$j-1}]]} {
                set v [expr {min($v, [lindex $prev2 [expr {$j-2}]] + 1)}]
            }
            lappend cur $v
        }
        set prev2 $prev
        set prev $cur
    }
    lindex $prev end
}

# The value of a phrase in a table {value {phrase ...} ...} or a flat
# map {word value ...}, with one edit allowed for a word of 4 letters or
# more. Gives "" for no match.
proc t2u::lookup {table phrase {flat 0}} {
    set phrase [string tolower [string trim $phrase]]
    if {$phrase eq ""} {return ""}
    set pairs {}
    if {$flat} {
        foreach {w v} $table {lappend pairs $w $v}
    } else {
        foreach {v ws} $table {foreach w $ws {lappend pairs $w $v}}
    }
    foreach {w v} $pairs {if {$w eq $phrase} {return $v}}
    set n [string length $phrase]
    if {$n >= 4} {
        # One edit, or two for two long words.
        foreach {w v} $pairs {
            set lim [expr {$n >= 7 && [string length $w] >= 7 ? 2 : 1}]
            if {[string length $w] >= 4 && [edits $w $phrase] <= $lim} {return $v}
        }
    } elseif {$n == 3 && [string is alpha $phrase] && $phrase ni {
        can old ink pin gay any and the for you not new one two get put add
        set let way say saw see use had has was are its but all our out how
        who why ask own tin min}} {
        # A word of 4 letters with one letter less: "gey", "tal".
        foreach {w v} $pairs {
            if {[string length $w] != 4} continue
            for {set i 0} {$i < 4} {incr i} {
                if {[string replace $w $i $i] eq $phrase} {return $v}
            }
        }
    }
    # The last word of a phrase of two words or more.
    set parts [split $phrase " "]
    if {[llength $parts] > 1} {return [lookup $table [lindex $parts end] $flat]}
    return ""
}

# The lookups keep their answers, because a fuzzy match costs an edit
# distance for each word of a list.
namespace eval t2u {variable memo {}}
proc t2u::memo {kind phrase script} {
    variable memo
    if {[dict exists $memo $kind $phrase]} {return [dict get $memo $kind $phrase]}
    set v [uplevel 1 $script]
    dict set memo $kind $phrase $v
    return $v
}
proc t2u::kindOf {phrase} {
    memo kind $phrase {lookup $::t2u::kindWords $phrase}
}
proc t2u::colorOf {phrase} {
    memo color $phrase {
        lookup [concat [dict map {k v} $::t2u::colors {set k}] $::t2u::colorSyn] $phrase 1
    }
}
proc t2u::sizeOf {phrase} {memo size $phrase {lookup $::t2u::sizeWords $phrase 1}}
proc t2u::weightOf {phrase} {memo weight $phrase {lookup $::t2u::weightWords $phrase 1}}

# A widget dict with the default slots.
proc t2u::widget {args} {
    dict merge {kind label text "" color "" size normal weight normal} $args
}

# The canonical program of a raw program {w1 w2 rel}.
proc t2u::canon {w1 w2 rel} {
    if {$w2 eq ""} {return [list single [list $w1]]}
    switch -- $rel {
        above {return [list col [list $w2 $w1]]}
        left {return [list row [list $w2 $w1]]}
        right {return [list row [list $w1 $w2]]}
        default {return [list col [list $w1 $w2]]}
    }
}

# The canonical string of a program, for the exact match.
proc t2u::progString {prog} {
    lassign $prog layout ws
    set parts {}
    foreach w $ws {
        set s [dict get $w kind]
        foreach k {text color size weight} {
            set v [dict get $w $k]
            if {$v ne "" && $v ne "normal"} {append s " $k=[list $v]"}
        }
        lappend parts $s
    }
    return "$layout: [join $parts { | }]"
}

# The ztk Tcl code of a program: one command for each widget, and one
# pack. ztk picks a text color that can be read on the background.
proc t2u::code {prog} {
    variable colors
    lassign $prog layout ws
    set lines {}
    set names {}
    set i 0
    foreach w $ws {
        set name .w[incr i]
        lappend names $name
        dict with w {}
        set opts {}
        set after {}
        # A widget with no text gets the name of its kind, so it does not
        # draw as an empty box.
        if {$text eq ""} {
            set text [dict get {button Button label Label checkbutton Check radiobutton Option entry "" scale ""} $kind]
        }
        if {$text ne ""} {
            switch -- $kind {
                entry {set after "$name insert 0 [list $text]"}
                scale {lappend opts -label [list $text]}
                default {lappend opts -text [list $text]}
            }
        }
        if {$kind eq "scale"} {lappend opts -orient horizontal}
        if {$color ne ""} {lappend opts -background [dict get $colors $color]}
        if {$size ne "normal" || $weight ne "normal"} {
            set px [dict get {normal 13 large 20 small 10} $size]
            set f [list TkDefaultFont $px]
            if {$weight eq "bold"} {lappend f bold}
            lappend opts -font [list $f]
        }
        lappend lines [string trimright "$kind $name [join $opts]"]
        if {$after ne ""} {lappend lines $after}
    }
    set side [expr {$layout eq "row" ? "left" : "top"}]
    lappend lines "pack [join $names] -side $side -padx 8 -pady 4"
    join $lines \n
}

# A JSON string.
proc t2u::jstr {s} {
    set m {\\ \\\\ \" \\\" \n \\n \t \\t \r \\r}
    return "\"[string map $m $s]\""
}

# The JSON of a result: the program, the code, the confidence, and the
# words of the request that the model does not know.
proc t2u::json {prog conf unknown} {
    lassign $prog layout ws
    set wj {}
    foreach w $ws {
        set f {}
        foreach k {kind text color size weight} {lappend f "[jstr $k]:[jstr [dict get $w $k]]"}
        lappend wj "{[join $f ,]}"
    }
    set uj [join [lmap u $unknown {jstr $u}] ,]
    return "{\"program\":{\"layout\":[jstr $layout],\"widgets\":\[[join $wj ,]\]},\"code\":[jstr [code $prog]],\"confidence\":[format %.3f $conf],\"unknown_words\":\[$uj\]}"
}
