# SPDX-License-Identifier: MIT
#
# The UI program of text to UI: the closed words, the tokens of a
# request, the features of a token, the program, its canonical form,
# and the ztk Tcl code of a program.
#
# A program has one widget, or two widgets and one relation. A widget
# has the slots kind, text, color, size, and weight, and a dict of
# options (the end of this file). The model and the
# rules give a raw program {w1 w2 rel}: w1 and w2 are dicts in the
# order of the request, and rel is the place of w2 next to w1 (below,
# above, left, right, or none). canon turns it into the canonical
# program {layout widgets}: the widgets in the order of the window, and
# the layout single, col, or row. Two programs are equal when their
# canonical strings are equal.

namespace eval t2u {
    variable kinds {button label entry checkbutton radiobutton scale text spinbox combobox listbox progressbar
        labelframe frame separator}
    # The words and phrases of each kind. A request names a kind with one
    # of these; a typo of one word is a match too (fuzzy).
    variable kindWords {
        button {button btn {push button} pushbutton}
        label {label caption {text label}}
        entry {entry {text field} {text box} textbox {input field} {input box} input field}
        checkbutton {checkbox {check box} checkbutton {tick box}}
        radiobutton {{radio button} radio radiobutton {option button}}
        scale {slider scale {range slider}}
        text {{text area} textarea {text editor}}
        spinbox {spinbox {spin box} spinner {number field} {number box} {number input} stepper {numeric field}}
        combobox {combobox {combo box} dropdown {drop down} {dropdown list} {select box} {choice box}}
        listbox {listbox {list box} {scrolling list}}
        progressbar {{progress bar} progressbar {loading bar} {progress meter} {progress indicator}}
        labelframe {{group box} labelframe {label frame} {labeled frame} {labelled frame} fieldset}
        frame {frame panel {empty frame}}
        separator {separator divider {divider line} {separator line}}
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
    if {$phrase in $::t2u::realWords} {
        # A real word that is one edit from a word of the lists.
    } elseif {$n >= 4} {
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

# Real words of English that are one edit from a word of the lists
# ("light" and "right", "bed" and "red"), so a fuzzy match skips them.
namespace eval t2u {
    variable realWords {light night might sight tight fight lights sold told
        cold fold hold gold mold bride pride ride rid wide tide hide
        lift lest best rest test west nest pest vest belt bell
        fright freight weight height eight sign slim slip
        sliver silver clear cleat smell smart start stark skill tin
        bin pin win yell well sell tell cell fell dell hell jell}
}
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

# The value of a key of a dict, or a default.
proc t2u::dget {d k default} {
    if {[dict exists $d $k]} {return [dict get $d $k]}
    return $default
}

# A widget dict with the default slots.
proc t2u::widget {args} {
    dict merge {kind label text "" color "" size normal weight normal opts {}} $args
}

# The canonical program of a raw program {w1 w2 rel}.
proc t2u::canon {w1 w2 rel} {
    lassign [opts::attach $w1 $w2] w1 w2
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
        foreach {k v} [dict get [opts::clean $w] opts] {append s " $k=[list $v]"}
        lappend parts $s
    }
    return "$layout: [join $parts { | }]"
}

# The ztk Tcl code of a program: the commands of each widget, and its
# pack. The look is ttk by default (ttk::button), and the classic widget
# when a widget has the option look=classic. A ttk widget takes its
# color and its font through a style of its own (W1.TButton), as a ttk
# widget of Tk does; ztk then picks a text color that can be read on the
# background. The kinds with no ttk widget (text, listbox) are classic.
namespace eval t2u {
    # kind -> {ttk command, classic command, style class, how the text
    # goes in: -text, insert, placeholder, set, or label (a label before
    # the widget)}.
    variable kindCode {
        button {ttk::button button TButton -text}
        label {ttk::label label TLabel -text}
        entry {ttk::entry entry TEntry placeholder}
        checkbutton {ttk::checkbutton checkbutton TCheckbutton -text}
        radiobutton {ttk::radiobutton radiobutton TRadiobutton -text}
        scale {ttk::scale scale TScale label}
        text {text text "" insert}
        spinbox {ttk::spinbox spinbox TSpinbox label}
        combobox {ttk::combobox ttk::combobox TCombobox placeholder}
        listbox {listbox listbox "" label}
        progressbar {ttk::progressbar ttk::progressbar TProgressbar label}
        labelframe {ttk::labelframe labelframe TLabelframe -text}
        frame {ttk::frame frame TFrame ""}
        separator {ttk::separator ttk::separator TSeparator ""}
    }
    # The text of a widget with no text, so it does not draw as an
    # empty box.
    variable kindText {button Button label Label checkbutton Check radiobutton Option}
}
proc t2u::code {prog} {
    variable colors; variable kindCode; variable kindText
    lassign $prog layout ws
    set lines {}
    set packs {}
    set i 0
    foreach w $ws {
        set name .w[incr i]
        set kind [dict get $w kind]
        set text [dict get $w text]
        set color [dict get $w color]
        set size [dict get $w size]
        set weight [dict get $w weight]
        set o [dict get [opts::clean $w] opts]
        lassign [dict get $kindCode $kind] tcmd ccmd cls how
        # A kind with only a ttk command (a dropdown, a progress bar) is
        # never classic: its look goes in a style.
        set classic [expr {[t2u::dget $o look ""] eq "classic" || ($tcmd eq $ccmd && ![string match ttk::* $tcmd])}]
        # An option that the ttk widget has not, and its style has not,
        # makes the widget classic: "a button with a hover color".
        foreach k [dict keys $o] {
            if {!$classic && [dict exists $::t2u::options $ccmd $k] && ![dict exists $::t2u::options $tcmd $k] &&
                $k ni {foreground relief borderwidth anchor justify wraplength font}} {set classic 1}
        }
        set cmd [expr {$classic ? $ccmd : $tcmd}]
        set opts {}
        set pre {}
        set after {}
        set pk {}
        if {$text eq "" && [dict exists $kindText $kind]} {set text [dict get $kindText $kind]}
        if {$how eq "label" && $classic && $kind eq "scale"} {set how -label}
        if {$text ne ""} {
            switch -- $how {
                -text - -label {lappend opts $how [list $text]}
                placeholder {lappend opts -placeholder [list $text]}
                insert {lappend after "$name insert [expr {$kind eq "text" ? "end" : 0}] [list $text]"}
                set {lappend after "$name set [list $text]"}
                label {
                    lappend pre "[expr {$classic ? "label" : "ttk::label"}] ${name}l -text [list $text]"
                    lappend packs ${name}l {}
                }
            }
        }
        # The font: 10, 13, or 20 pixels, and bold.
        set font ""
        if {$size ne "normal" || $weight eq "bold"} {
            set font [list TkDefaultFont [dict get {normal 13 large 20 small 10} $size]]
            if {$weight eq "bold"} {lappend font bold}
        }
        set hex [expr {$color eq "" ? "" : [dict get $colors $color]}]
        set long [expr {$kind in {scale progressbar}}]
        if {$long} {
            set orient [t2u::dget $o orient horizontal]
            lappend opts -orient $orient
            set len [dict get {normal 200 large 300 small 120} $size]
            if {[dict exists $o width]} {
                set len [dict get $o width]
                if {$len < 50} {set len [expr {$len * 10}]}
            }
            if {[dict exists $o length]} {set len [dict get $o length]}
            lappend opts -length $len
            set font ""
        } elseif {[dict exists $o width]} {
            lappend opts -width [dict get $o width]
        }
        # A frame has no content, so it gets a size to show.
        if {$kind in {frame labelframe}} {
            if {![dict exists $o width]} {lappend opts -width 160}
            if {![dict exists $o height]} {lappend opts -height 80}
        }
        if {$kind eq "separator"} {
            set orient [t2u::dget $o orient horizontal]
            lappend opts -orient $orient
            lappend pk -fill [expr {$orient eq "horizontal" ? "x" : "y"}]
            set font ""
        }
        # The look: the options of a classic widget, or a style.
        set style {}
        if {$hex ne ""} {
            if {$classic || $kind eq "label"} {
                lappend opts -background $hex
            } elseif {$kind in {entry spinbox combobox}} {
                lappend style -fieldbackground $hex
            } else {
                lappend style -background $hex
            }
        }
        if {$font ne ""} {
            if {$classic || $kind in {label entry spinbox combobox}} {
                lappend opts -font [list $font]
            } else {
                lappend style -font [list $font]
            }
        }
        foreach {k v} $o {
            switch -- $k {
                show {
                    # A classic spinbox has no -show.
                    if {[dict exists $::t2u::options $cmd show]} {lappend opts -show $v}
                }
                values {
                    if {[dict exists $::t2u::options $cmd values]} {
                        lappend opts -values [list $v]
                    } elseif {$kind eq "listbox"} {
                        # A listbox has no -values: its items go in with insert.
                        lappend after "$name insert end [join [lmap x $v {list $x}]]"
                    }
                }
                from - to {lappend opts -$k $v}
                increment - resolution {lappend opts -$k $v}
                value {
                    if {$kind eq "radiobutton"} {
                        # The value of a radio button goes in at the end.
                    } elseif {$kind eq "progressbar" || ($kind eq "scale" && !$classic)} {
                        lappend opts -value $v
                    } else {
                        lappend after "$name set $v"
                    }
                }
                checked {
                    if {$kind eq "checkbutton"} {
                        set var [t2u::dget $o variable check$i]
                        lappend pre "set $var [list [t2u::dget $o onvalue 1]]"
                        lappend opts -variable $var
                    }
                }
                variable {
                    # The variable of a radio button goes in at the end,
                    # and the variable of a checked check button with
                    # checked.
                    if {$kind ne "radiobutton" && !($kind eq "checkbutton" && [t2u::dget $o checked 0])} {
                        lappend opts -variable $v
                    }
                }
                state {
                    if {$classic} {lappend opts -state $v} else {lappend after "$name state $v"}
                }
                padding {
                    if {!$classic && $kind in {button label checkbutton radiobutton labelframe frame}} {
                        lappend opts -padding $v
                    } else {
                        lappend pk -ipadx $v -ipady $v
                    }
                }
                mode {lappend opts -mode $v}
                width - orient - checked - look - length {}
                default {
                    # An option of the table: on the command, in the style
                    # of a ttk widget, or not at all.
                    if {[dict exists $colors $v] && $k ni {text}} {set v [dict get $colors $v]}
                    set type [t2u::dget [t2u::dget [t2u::dget $::t2u::options $cmd {}] $k {}] type ""]
                    if {$type eq "image"} {lappend pre "image create photo $v -width 16 -height 16"}
                    if {$type eq "string"} {set v [list $v]}
                    if {$k eq "labelwidget"} {
                        # The label widget is a sibling of the frame.
                        lappend pre "[expr {$classic ? "label" : "ttk::label"}] .$v -text [list [string totitle $v]]"
                        set v .$v
                    }
                    if {[t2u::dget [t2u::dget $::t2u::options $cmd {}] $k {}] ne "" &&
                        [dict get $::t2u::options $cmd $k type] eq "command" && [info commands ::$v] eq ""} {
                        lappend pre "proc $v args {return 1}"
                    }
                    if {$k eq "font"} {
                        if {[llength $v] == 1} {lappend v [dict get {normal 13 large 20 small 10} $size]}
                        if {$weight eq "bold"} {lappend v bold}
                        set v [list $v]
                        set i0 [lsearch -exact $opts -font]
                        if {$i0 >= 0} {set opts [lreplace $opts $i0 $i0+1]}
                        set i0 [lsearch -exact $style -font]
                        if {$i0 >= 0} {set style [lreplace $style $i0 $i0+1]}
                    }
                    if {[dict exists $::t2u::options $cmd $k]} {
                        lappend opts -$k $v
                    } elseif {!$classic && $k in {foreground relief borderwidth anchor justify wraplength font}} {
                        lappend style -$k $v
                    }
                }
            }
        }
        if {[llength $style] && ![dict exists $o style]} {
            set sname W$i.[expr {$long ? "[string totitle [t2u::dget $o orient horizontal]]." : ""}]$cls
            lappend pre "ttk::style configure $sname [join $style]"
            lappend opts -style $sname
        }
        if {$kind eq "radiobutton"} {
            set val [t2u::dget $o value [expr {$text eq "" ? $i : $text}]]
            set var [t2u::dget $o variable choice]
            if {[t2u::dget $o checked 0]} {lappend pre "set $var [list $val]"}
            lappend opts -variable $var -value [list $val]
        }
        lappend lines {*}$pre [string trimright "$cmd $name [join $opts]"] {*}$after
        lappend packs $name $pk
    }
    set side [expr {$layout eq "row" ? "left" : "top"}]
    set extra 0
    foreach {n pk} $packs {if {$pk ne ""} {set extra 1}}
    if {!$extra} {
        lappend lines "pack [join [dict keys $packs]] -side $side -padx 8 -pady 4"
    } else {
        foreach {n pk} $packs {lappend lines [string trimright "pack $n -side $side -padx 8 -pady 4 [join $pk]"]}
    }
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
        set o {}
        foreach {k v} [dict get [opts::clean $w] opts] {lappend o "[jstr $k]:[jstr $v]"}
        lappend f "\"options\":{[join $o ,]}"
        lappend wj "{[join $f ,]}"
    }
    set uj [join [lmap u $unknown {jstr $u}] ,]
    return "{\"program\":{\"layout\":[jstr $layout],\"widgets\":\[[join $wj ,]\]},\"code\":[jstr [code $prog]],\"confidence\":[format %.3f $conf],\"unknown_words\":\[$uj\]}"
}

# The options of a widget in text to UI: the words of a request that set
# a value other than the kind, the text, the color, the size, and the
# weight. Examples: "disabled", "width 20", "from 0 to 100", "checked",
# "with options Red, Green and Blue", "vertical", "half full".
#
# The options are a closed grammar, so rules find them before the parse
# (strip). Each rule matches a run of tokens outside quotes and gives
# {key value}. strip takes the run out of the request, with a connector
# word before it ("with", "and", "that is", a comma). So the model and
# the search read only the words of the kind, the text, the look, and
# the place. canon (lex.tcl) then gives each option to a widget whose
# kind takes it (attach). A word right after a cue of a text ("says
# Disabled") is a text, and no rule takes it.
#
# The keys are the names of the options of Tk (state, relief, font), and
# four of text to UI: look (classic), checked (1), step, and lines (a
# count of lines: it makes an entry a text box, and goes in as height).
# The keys of the option table (options.tcl) with an English go through
# a rule of the table (generic). The canonical string has the keys of
# the list keys first, then the others in the order of their names.

namespace eval t2u::opts {
    variable keys {look show width height from to increment resolution value
        orient checked values state padding mode}
    # The kinds that take each option.
    variable takes {
        look *
        show {entry spinbox combobox}
        width *
        from {scale spinbox}
        to {scale spinbox}
        step {scale spinbox}
        increment {spinbox}
        resolution {scale}
        value {scale spinbox progressbar radiobutton}
        orient {scale progressbar separator}
        checked {checkbutton radiobutton}
        values {combobox listbox spinbox}
        padding {button label checkbutton radiobutton labelframe frame entry}
        mode {progressbar}
    }
    # The options of the request in the parse: {key value index} with the
    # index of the token in the request after the strip, and the index of
    # the first token of the second widget (-1 when not known).
    variable pending {}
    variable split -1
    # The words of each option, for the chips of a page: {word role}.
    variable found {}
    variable connectors {with and , that is which it's its having has plus ranging ranges going in}
}

# The number of a token, or "".
proc t2u::opts::num {t} {
    set t [string tolower $t]
    if {[regexp {^-?[0-9]+(\.[0-9]+)?$} $t]} {return [expr {$t + 0}]}
    return ""
}

# A rule at token i of the lower tokens lt: {length key value} or "".
proc t2u::opts::match {lt i} {
    set w [lindex $lt $i]
    set w1 [lindex $lt $i+1]
    set w2 [lindex $lt $i+2]
    set w3 [lindex $lt $i+3]
    set n1 [num $w1]
    set n2 [num $w2]
    # The look.
    if {$w in {classic old-style unthemed non-themed}} {
        set l [expr {$w1 in {look style tk theme} ? 2 : 1}]
        return [list $l look classic]
    }
    if {$w eq "old" && $w1 in {style school}} {return {2 look classic}}
    if {$w eq "in" && $w1 in {classic old-style}} {return [list [expr {$w2 in {look style tk theme} ? 3 : 2}] look classic]}
    if {$w eq "in" && $w1 eq "old" && $w2 eq "style"} {return {3 look classic}}
    if {$w eq "in" && $w1 eq "the" && $w2 in {classic old-style} && $w3 in {look style}} {return {4 look classic}}
    if {$w eq "plain" && $w1 eq "tk"} {return {2 look classic}}
    if {$w eq "the" && $w1 in {classic old-style} && $w2 in {look style}} {return {3 look classic}}
    if {$w in {without no not} && $w1 eq "ttk"} {return {2 look classic}}
    if {$w in {ttk themed}} {return {1 look ttk}}
    # The state.
    if {$w in {disabled inactive unclickable}} {return {1 state disabled}}
    if {$w in {grayed greyed} && $w1 eq "out"} {return {2 state disabled}}
    if {$w eq "not" && $w1 in {clickable enabled active}} {return {2 state disabled}}
    if {$w in {checked ticked preselected pre-selected selected}} {
        set l [expr {$w1 eq "by" && $w2 eq "default" ? 3 : 1}]
        return [list $l checked 1]
    }
    if {$w eq "already" && $w1 in {checked ticked selected}} {return {2 checked 1}}
    if {$w eq "on" && $w1 eq "by" && $w2 eq "default"} {return {3 checked 1}}
    if {$w in {unchecked unticked unselected}} {return {1 checked 0}}
    if {$w eq "not" && $w1 in {checked ticked selected}} {return {2 checked 0}}
    if {$w eq "off" && $w1 eq "by" && $w2 eq "default"} {return {3 checked 0}}
    # A password field: "password" before a word of an entry, or after
    # an article. The run takes only "password".
    if {$w eq "password" && $w1 ne "box" && ([t2u::kindOf $w1] eq "entry" || [t2u::lexClass $w1] eq "kind")} {return {1 show *}}
    if {$w eq "password" && $w1 eq "box"} {return {2 show * field}}
    if {$w eq "password" && [lindex $lt $i-1] in {a an one}} {return {1 show * field}}
    if {$w in {masked hidden} && $w1 in {input text characters entry field}} {return {1 show *}}
    if {$w in {that which} && $w1 in {hides masks} && $w2 in {the its} && $w3 in {text input}} {return {4 show *}}
    # "blue text": the color of the text, when no text follows and the
    # word "text" is not of a kind ("a red text field").
    if {[t2u::colorOf $w] ne "" && $w1 eq "text" && ![regexp {^[A-Z"]} [lindex $::t2u::opts::curToks $i+2]] &&
        $w2 ni {saying that reading which labeled called named field box area input entry editor}} {
        return [list 2 foreground [t2u::colorOf $w]]
    }
    # "with blue text": the color of the text, when no text follows.
    if {$w in {with in} && [t2u::colorOf $w1] ne "" && $w2 eq "text" && ![regexp {^[A-Z"]} [lindex $::t2u::opts::curToks $i+3]] &&
        [lindex $lt $i+3] ni {saying that reading which labeled called named}} {
        return [list 3 foreground [t2u::colorOf $w1]]
    }
    # The width.
    if {$w eq "width" && $n1 ne ""} {return [list 2 width $n1]}
    if {$w eq "width" && $w1 eq "of" && $n2 ne ""} {return [list 3 width $n2]}
    if {$w in {a} && $w1 eq "width" && $w2 eq "of" && [num $w3] ne ""} {return [list 4 width [num $w3]]}
    if {[num $w] ne "" && $w1 in {characters chars letters pixels px columns} && $w2 eq "wide"} {
        return [list 3 width [num $w]]
    }
    if {[num $w] ne "" && $w1 eq "wide"} {return [list 2 width [num $w]]}
    if {$w eq "extra" && $w1 eq "wide"} {return {2 width 40}}
    if {$w eq "wide"} {return {1 width 30}}
    if {$w eq "narrow"} {return {1 width 8}}
    # The lines of a text box.
    if {[num $w] ne "" && $w1 in {lines rows} && [num $w] >= 2} {
        set l [expr {$w2 in {tall high} ? 3 : 2}]
        return [list $l lines [num $w]]
    }
    if {$w in {multiline multi-line}} {return {1 lines 5}}
    if {$w eq "multi" && $w1 eq "line"} {return {2 lines 5}}
    # The range, the step, and the value.
    if {$w in {from} && $n1 ne "" && $w2 in {to through -} && [num $w3] ne ""} {
        return [list 4 range [list $n1 [num $w3]]]
    }
    if {$w eq "between" && $n1 ne "" && $w2 eq "and" && [num $w3] ne ""} {
        return [list 4 range [list $n1 [num $w3]]]
    }
    if {$w eq "range" && $n1 ne "" && $w2 in {to - through} && [num $w3] ne ""} {
        return [list 4 range [list $n1 [num $w3]]]
    }
    if {$w eq "range" && $w1 eq "of" && $n2 ne "" && $w3 in {to - through} && [num [lindex $lt $i+4]] ne ""} {
        return [list 5 range [list $n2 [num [lindex $lt $i+4]]]]
    }
    if {$w eq "a" && $w1 eq "range" && $w2 eq "of" && [num $w3] ne "" && [lindex $lt $i+4] in {to - through} &&
        [num [lindex $lt $i+5]] ne ""} {
        return [list 6 range [list [num $w3] [num [lindex $lt $i+5]]]]
    }
    if {[regexp {^(-?[0-9]+)-([0-9]+)$} $w -> a b] && [lindex $lt $i-1] in {from range of}} {
        return [list 1 range [list $a $b]]
    }
    if {$w in {min minimum} && $n1 ne ""} {return [list 2 from $n1]}
    if {$w in {max maximum} && $n1 ne ""} {return [list 2 to $n1]}
    if {$w eq "up" && $w1 eq "to" && $n2 ne ""} {return [list 3 to $n2]}
    if {$w in {step increment} && $n1 ne ""} {return [list 2 step $n1]}
    if {$w in {steps increments} && $w1 eq "of" && $n2 ne ""} {
        set l [expr {[lindex $lt $i-1] eq "in" ? 3 : 3}]
        return [list $l step $n2]
    }
    if {$w eq "in" && $w1 in {steps increments} && $w2 eq "of" && [num $w3] ne ""} {return [list 4 step [num $w3]]}
    if {$w in {set starting starts} && $w1 in {to at} && $n2 ne ""} {return [list 3 value $n2]}
    if {$w eq "at" && $n1 ne "" && ![regexp {^(the|its|it)$} $w2]} {
        set l [expr {$w2 in {% percent} ? 3 : 2}]
        if {$w2 in {% percent} && $w3 in {full done complete}} {incr l}
        return [list $l value $n1]
    }
    if {$w in {value default} && $n1 ne ""} {return [list 2 value $n1]}
    if {$w eq "value" && $w1 eq "of" && $n2 ne ""} {return [list 3 value $n2]}
    if {[regexp {^([0-9]+)%$} $w -> v] && $w1 in {full done complete}} {return [list 2 value $v]}
    if {[num $w] ne "" && $w1 eq "percent" && $w2 in {full done complete}} {return [list 3 value [num $w]]}
    if {$w eq "half" && $w1 in {full done way complete}} {return {2 value 50}}
    if {$w eq "halfway"} {return {1 value 50}}
    if {$w in {a one} && $w1 eq "quarter" && $w2 in {full done}} {return {3 value 25}}
    if {$w eq "three" && $w1 eq "quarters" && $w2 in {full done}} {return {3 value 75}}
    if {$w in {full complete} && [lindex $lt $i-1] in {is it's}} {return {1 value 100}}
    if {$w eq "empty" && [lindex $lt $i-1] in {is it's}} {return {1 value 0}}
    # The orientation.
    if {$w in {vertical vertically upright}} {return {1 orient vertical}}
    if {$w in {horizontal horizontally}} {return {1 orient horizontal}}
    # The mode of a progress bar.
    if {$w in {indeterminate busy bouncing}} {return {1 mode indeterminate}}
    # The padding.
    if {$w in {padded}} {return {1 padding 12}}
    if {$w eq "padding" && $n1 ne ""} {return [list 2 padding $n1]}
    if {[num $w] ne "" && $w1 in {px pixels} && $w2 in {padding of}} {
        set l [expr {$w2 eq "of" && $w3 eq "padding" ? 4 : 3}]
        return [list $l padding [num $w]]
    }
    if {$w in {lots extra plenty} && $w1 in {of padding} } {
        set l [expr {$w1 eq "of" && $w2 eq "padding" ? 3 : 2}]
        return [list $l padding 20]
    }
    if {$w in {some a} && $w1 in {padding little}} {
        if {$w1 eq "padding"} {return {2 padding 12}}
        if {$w2 eq "padding"} {return {3 padding 4}}
    }
    if {$w eq "padding"} {return {1 padding 12}}
    return ""
}

# The values of a list after a cue: "with options Red, Green and Blue".
# Gives {length values} with at least one value, or "".
proc t2u::opts::listAt {toks lt i} {
    set w [lindex $lt $i]
    set w1 [lindex $lt $i+1]
    set start -1
    if {$w in {values options choices items entries} && $w1 ni {. ,}} {set start [expr {$i + 1}]}
    if {$w in {the} && $w1 in {values options choices items entries}} {set start [expr {$i + 2}]}
    if {$w in {listing lists offering} } {set start [expr {$i + 1}]}
    if {$start < 0} {return ""}
    if {[lindex $lt $start] eq ":"} {incr start}
    set vals {}
    set cur {}
    set j $start
    set n [llength $toks]
    set inq 0
    set last 0
    while {$j < $n} {
        set t [lindex $toks $j]
        set l [lindex $lt $j]
        if {$t eq "\""} {set inq [expr {!$inq}]; incr j; continue}
        if {!$inq && $l in {, and or}} {
            # A comma after the last item ends the list: "Red, Green and
            # Blue, filled on open by loadItems".
            if {$l eq "," && $last && $cur ne ""} break
            if {$l in {and or}} {set last 1}
            if {$cur ne ""} {lappend vals [t2u::joinText $cur]; set cur {}}
            incr j
            continue
        }
        # The last item ends at a word in lower case after a capital:
        # "Small, Medium and Large that wraps around".
        if {!$inq && $last && $cur ne "" && [regexp {^[A-Z0-9]} [lindex $cur 0]] && [regexp {^[a-z]} $t]} break
        if {!$inq && ($l in {. ; please below above under beneath next beside to with that which where}
            || [t2u::kindOf $l] ne "" && $cur eq ""
            || [llength $cur] >= 3)} break
        lappend cur $t
        incr j
    }
    if {$cur ne ""} {lappend vals [t2u::joinText $cur]}
    # A trailing "and" or comma stays in the request.
    while {$j > $start && [lindex $lt $j-1] in {, and or}} {incr j -1}
    if {![llength $vals]} {return ""}
    list [expr {$j - $i}] $vals
}

# The strip of a request: {tokens options words}. tokens are the tokens
# with the runs of the options out, and a word of a kind in place of a
# run that had it ("password box" gives "field"). options is a list of {key value
# index}, with the index of the next token in the new list. words is
# {word role} for each word of an option, for the chips.
proc t2u::opts::strip {toks} {
    variable connectors
    variable curToks $toks
    set lt [lmap t $toks {string tolower $t}]
    set cues $::t2u::cueWordList
    set out {}
    set opts {}
    set words {}
    set inq 0
    set n [llength $toks]
    for {set i 0} {$i < $n} {incr i} {
        set t [lindex $toks $i]
        if {$t eq "\""} {set inq [expr {!$inq}]; lappend out $t; continue}
        set m ""
        set prev [lindex $lt $i-1]
        if {!$inq} {
            # The longest rule: "disabled text color" is one option.
            set m [match $lt $i]
            set g [generic $toks $lt $i]
            if {$g ne "" && ($m eq "" || [lindex $g 0] > [lindex $m 0])} {set m $g}
            # One word after a cue of a text is a text: "says Disabled".
            if {$m ne "" && $prev in $cues && [lindex $m 0] == 1} {set m ""}
            # A word with a capital inside the request is a text: "Step 1".
            if {$m ne "" && $i > 0 && [string is upper -strict [string index $t 0]]} {set m ""}
            if {$m eq "" && $prev ni $cues} {
                set lm [listAt $toks $lt $i]
                if {$lm ne ""} {set m [list [lindex $lm 0] values [lindex $lm 1]]}
            }
        }
        if {$m eq ""} {lappend out $t; continue}
        lassign $m len key val repl
        # The connector words before the run go too: "with", ", and".
        set numFirst [regexp {^[0-9]} [lindex $toks $i]]
        # An article before a run that ends a phrase goes too: "showing the
        # error bitmap". Before a noun it stays: "a disabled button".
        set after [string tolower [lindex $toks $i+$len]]
        if {$repl eq "" && $after in {"" , . ; and with plus then please} && [string tolower [lindex $out end]] in {a an the}} {
            set out [lrange $out 0 end-1]
        }
        while {[llength $out] && (([lindex $out end] in $connectors &&
            !([lindex $out end] eq "," && [llength $out] == 1)) ||
            ($numFirst && [lindex $out end] in {a an} && [string tolower [lindex $out end-1]] in {with and has having}))} {
            set out [lrange $out 0 end-1]
        }
        foreach x [lrange $toks $i [expr {$i + $len - 1}]] {lappend words [list $x $key]}
        if {$key eq "range"} {
            lappend opts [list from [lindex $val 0] [llength $out]] [list to [lindex $val 1] [llength $out]]
        } else {
            lappend opts [list $key $val [llength $out]]
        }
        lappend out {*}$repl
        incr i [expr {$len - 1}]
    }
    # A request that ends with a connector after a strip: "a slider with".
    while {[llength $out] > 1 && [string tolower [lindex $out end]] in {with and , having}} {
        set out [lrange $out 0 end-1]
    }
    list $out $opts $words
}

# The widget commands of each kind: the ttk command first.
namespace eval t2u {
    variable kindCmds {
        button {ttk::button button} label {ttk::label label}
        entry {ttk::entry entry} checkbutton {ttk::checkbutton checkbutton}
        radiobutton {ttk::radiobutton radiobutton} scale {ttk::scale scale}
        text {text} spinbox {ttk::spinbox spinbox} combobox {ttk::combobox}
        listbox {listbox} progressbar {ttk::progressbar}
        labelframe {ttk::labelframe labelframe} frame {ttk::frame frame}
        separator {ttk::separator}
    }
}

# Whether a widget of KIND takes the option KEY: by the list takes, or
# by the option table, in the ttk or the classic command.
proc t2u::opts::takes {kind key {val ""}} {
    variable takes
    # A separator has no width.
    if {$key eq "width" && $kind eq "separator"} {return 0}
    if {[dict exists $takes $key]} {
        set ok [dict get $takes $key]
        return [expr {$ok eq "*" || $kind in $ok}]
    }
    foreach c [dict get $::t2u::kindCmds $kind] {
        if {![dict exists $::t2u::options $c $key]} continue
        # The value fits the type of the option of this kind: a spinbox
        # wraps on or off, a text wraps by word or char.
        set t [dict get $::t2u::options $c $key type]
        if {$val ne "" && $t eq "boolean" && $val ni {0 1}} {return 0}
        if {$val ne "" && $t eq "enum" && $val in {0 1}} {return 0}
        if {$key eq "state" && $val eq "readonly" && $kind ni {entry spinbox combobox}} {return 0}
        if {$key eq "state" && $val eq "active" && $kind ni {button label checkbutton radiobutton}} {return 0}
        return 1
    }
    return 0
}

# The index of the English of the option table: the first word of each
# phrase -> {words option kind}, with kind pre (a value after), post (a
# value before), adj (the word is the value), on, or off.
namespace eval t2u::opts {variable index {}}
proc t2u::opts::index {} {
    variable index
    if {[dict size $index]} {return $index}
    set seen {}
    dict for {cmd opts} $::t2u::options {
        dict for {name e} $opts {
            set type [dict get $e type]
            if {[dict exists $seen $name/$type] || $type in {"" slot}} continue
            dict set seen $name/$type 1
            foreach p [t2u::dget $e phrases {}] {
                set how [expr {[dict get $e type] eq "boolean" ? "on" : "pre"}]
                dict lappend index [lindex $p 0] [list $p $name $how]
            }
            foreach p [t2u::dget $e off {}] {dict lappend index [lindex $p 0] [list $p $name off]}
            foreach p [t2u::dget $e post {}] {dict lappend index "#post" [list $p $name post]}
            foreach {p v} [t2u::dget $e adj {}] {dict lappend index [lindex $p 0] [list $p $name adj $v]}
        }
    }
    # The longest phrase first.
    dict for {k l} $index {
        dict set index $k [lsort -command {apply {{a b} {expr {[llength [lindex $b 0]] - [llength [lindex $a 0]]}}}} $l]
    }
    return $index
}

# A value of an option of TYPE at token i: {length value} or "".
namespace eval t2u::opts {
    variable anchors {n n north n top n ne ne northeast ne e e east e right e
        se se southeast se s s south s bottom s sw sw southwest sw w w west w
        left w nw nw northwest nw center center centre center middle center}
    variable fonts {courier helvetica times arial georgia verdana monospace
        serif sans-serif tkfixedfont tkdefaultfont tkheadingfont tktextfont
        tkcaptionfont tksmallcaptionfont tkmenufont}
    variable stopWords {a an the and with that which it its below above under
        over next to left right please button label on in at of for by is are
        be has have from as or but this then there here also some all}
    variable cursors {arrow hand1 hand2 watch crosshair xterm fleur cross
        circle clock dot pencil plus question_arrow sb_h_double_arrow
        sb_v_double_arrow top_left_arrow tcross umbrella target heart spider}
}
proc t2u::opts::value {type toks lt i e} {
    variable anchors; variable fonts; variable stopWords; variable cursors
    set w [lindex $lt $i]
    set t [lindex $toks $i]
    if {$w eq ""} {return ""}
    switch -- $type {
        color {
            if {[regexp {^#[0-9a-f]{6}$} $w]} {return [list 1 $w]}
            set c [t2u::colorOf $w]
            if {$c ne "" && [string length $w] >= 3} {return [list 1 $c]}
        }
        distance - int - ms - chars {
            if {[regexp {^-?[0-9]+$} $w]} {
                set l 1
                if {[lindex $lt $i+1] in {px pixels pixel ms milliseconds chars characters}} {incr l}
                return [list $l $w]
            }
        }
        anchor {
            set two "$w [lindex $lt $i+1]"
            set m {{top left} nw {top right} ne {bottom left} sw {bottom right} se
                {upper left} nw {upper right} ne {lower left} sw {lower right} se}
            if {[dict exists $m $two]} {return [list 2 [dict get $m $two]]}
            if {[dict exists $anchors $w]} {return [list 1 [dict get $anchors $w]]}
        }
        justify {
            if {$w in {left right center}} {return [list 1 $w]}
            if {$w eq "centre"} {return {1 center}}
        }
        enum - relief - bitmap {
            if {$w in [dict get $e values] || ($type eq "relief" && $w in {flat raised sunken groove ridge solid})} {
                return [list 1 $w]
            }
            if {$type eq "bitmap" && $w in {error info question warning hourglass questhead gray12 gray25 gray50 gray75}} {
                return [list 1 $w]
            }
        }
        format {
            if {[regexp {^%[-0-9.]*[a-z]$} $t]} {return [list 1 $t]}
        }
        char {
            set m {star * stars * asterisk * asterisks * dot • dots • bullet • bullets •}
            if {[dict exists $m $w]} {return [list 1 [dict get $m $w]]}
            if {[string length $t] == 1 && ![string is alnum $t] && $t ni {, . ; : \"}} {return [list 1 $t]}
        }
        font {
            if {[string tolower $w] in $fonts} {
                set v [list $t]
                set l 1
                if {[regexp {^[0-9]+$} [lindex $lt $i+1]]} {lappend v [lindex $lt $i+1]; incr l}
                return [list $l $v]
            }
        }
        cursor {
            if {$w in $cursors} {return [list 1 $w]}
            set syn {hand hand2 pointer hand2 pointing hand2 hourglass watch busy watch
                text xterm i-beam xterm ibeam xterm cross crosshair move fleur}
            if {[dict exists $syn $w]} {return [list 1 [dict get $syn $w]]}
        }
        string {
            # Words in quotes, or one word.
            if {$t eq "\""} {
                set j [expr {$i + 1}]
                while {$j < [llength $toks] && [lindex $toks $j] ne "\""} {incr j}
                if {$j < [llength $toks] && $j > $i + 1} {
                    return [list [expr {$j - $i + 1}] [t2u::joinText [lrange $toks $i+1 $j-1]]]
                }
                return ""
            }
            if {[regexp {^[A-Za-z][A-Za-z0-9_]*$} $t] && $w ni $stopWords && [t2u::kindOf $w] eq ""} {
                return [list 1 $t]
            }
        }
        image - variable - command - name {
            if {[regexp {^[A-Za-z_][A-Za-z0-9_.:]*$} $t] && $w ni $stopWords && [t2u::kindOf $w] eq ""} {
                return [list 1 $t]
            }
        }
    }
    return ""
}

# The words that can be a value before the words of its option: "left
# justified", "a sunken border", "a hand2 cursor", "red on hover".
namespace eval t2u::opts {variable postWords {}}
proc t2u::opts::postWords {} {
    variable postWords; variable cursors
    if {[dict size $postWords]} {return $postWords}
    foreach w [concat {hand pointer pointing hourglass busy i-beam ibeam cross move left right center centre flat raised sunken groove ridge solid
        error info question warning hourglass questhead gray12 gray25 gray50 gray75} $cursors \
        [dict keys $::t2u::colors] [dict keys $::t2u::colorSyn]] {dict set postWords $w 1}
    return $postWords
}

# A rule of the option table at token i: {length key value} or "".
proc t2u::opts::generic {toks lt i} {
    set a [genericPre $toks $lt $i]
    set b [genericPost $toks $lt $i]
    if {$b ne "" && ($a eq "" || [lindex $b 0] > [lindex $a 0])} {return $b}
    return $a
}
proc t2u::opts::genericPre {toks lt i} {
    set idx [index]
    set w [lindex $lt $i]
    if {[dict exists $idx $w]} {
        foreach c [dict get $idx $w] {
            lassign $c p name how v
            set n [llength $p]
            if {[lrange $lt $i [expr {$i + $n - 1}]] ne $p} continue
            switch -- $how {
                on {return [list $n $name 1]}
                off {return [list $n $name 0]}
                adj {return [list $n $name $v]}
            }
            set j [expr {$i + $n}]
            # Words between the phrase and the value: "relief of raised".
            while {[lindex $lt $j] in {of to is = : set at the}} {incr j}
            # The value of each type of the option: "value small" of a
            # radio button, "value 30" of a slider.
            foreach e [entriesOf $name] {
                set val [value [dict get $e type] $toks $lt $j $e]
                if {$val ne ""} {return [list [expr {$j - $i + [lindex $val 0]}] $name [lindex $val 1]]}
            }
        }
    }
    return ""
}
proc t2u::opts::genericPost {toks lt i} {
    set idx [index]
    set w [lindex $lt $i]
    # A value before the words of its option: "a 2 pixel border". The
    # values of the post forms are numbers and words of an alignment.
    if {[dict exists $idx "#post"] && ([string is digit -strict $w] || [dict exists [postWords] $w])} {
        foreach c [dict get $idx "#post"] {
            lassign $c p name
            set e [entryOf $name]
            set val [value [dict get $e type] $toks $lt $i $e]
            if {$val eq ""} continue
            # The value with its unit, or the unit as a word of the phrase.
            foreach j [lsort -unique [list [expr {$i + [lindex $val 0]}] [expr {$i + 1}]]] {
                if {[lrange $lt $j [expr {$j + [llength $p] - 1}]] eq $p} {
                    return [list [expr {$j - $i + [llength $p]}] $name [lindex $val 1]]
                }
            }
        }
    }
    return ""
}

# The entry of an option in the table, from the first command that has
# it with an English.
namespace eval t2u::opts {variable entries {}}
# Each entry of an option with an English, one for each type.
namespace eval t2u::opts {variable typed {}}
proc t2u::opts::entriesOf {name} {
    variable typed
    if {[dict exists $typed $name]} {return [dict get $typed $name]}
    set out {}
    set seen {}
    dict for {cmd opts} $::t2u::options {
        if {![dict exists $opts $name]} continue
        set t [dict get $opts $name type]
        if {$t in {"" boolean slot} || $t in $seen} continue
        lappend seen $t
        lappend out [dict get $opts $name]
    }
    dict set typed $name $out
    return $out
}
proc t2u::opts::entryOf {name} {
    variable entries
    if {[dict exists $entries $name]} {return [dict get $entries $name]}
    # A value type before a boolean: "wrap" is a mode of a text and a
    # boolean of a spinbox.
    set r {type ""}
    dict for {cmd opts} $::t2u::options {
        if {![dict exists $opts $name]} continue
        set t [dict get $opts $name type]
        if {$t ne "" && ([dict get $r type] in {"" boolean})} {set r [dict get $opts $name]}
    }
    dict set entries $name $r
    return $r
}

# Whether the option at the token idx of the request is of the second
# widget, from the labels of the search (split: {tokens labels}): 1 from
# the first word of the second widget on. Between the two widgets, it is
# of the second only when only words such as "a" and "one" come between
# ("and one greyed out bright teal button"), and else of the first ("a
# button Go, 10 wide. To its left ..."). With no labels, -1.
proc t2u::opts::second {idx} {
    variable split
    if {$split eq "-1" || $split eq ""} {return 0}
    lassign $split toks labels
    set first2 [lsearch -regexp $labels {^[KTCSB]2$}]
    if {$first2 < 0} {return 0}
    if {$idx >= $first2} {return 1}
    set last1 [lindex [lsearch -all -regexp $labels {^[KTCSB]1$}] end]
    if {$last1 ne "" && $idx <= $last1 + 1} {return 0}
    foreach t [lrange $toks $idx $first2-1] {
        if {[string tolower $t] ni {a an the one another some bright}} {return 0}
    }
    return 1
}

# The options of the raw widgets w1 and w2 of a parse: each pending
# option goes to the widget of its place that takes it, or to the other
# widget when only that one takes it. A kind that needs an option
# changes: lines make an entry a text box. Gives {w1 w2}.
proc t2u::opts::attach {w1 w2} {
    variable pending; variable split; variable takes
    if {![llength $pending]} {return [list $w1 $w2]}
    foreach o $pending {
        lassign $o key val idx
        set first [expr {$w2 eq "" || [second $idx] == 0 ? "w1" : "w2"}]
        set order [expr {$first eq "w1" ? {w1 w2} : {w2 w1}}]
        foreach v $order {
            set w [set $v]
            if {$w eq ""} continue
            set k [dict get $w kind]
            if {$key eq "lines" && $k eq "entry"} {dict set w kind text; set k text}
            if {$key eq "lines"} {set key height}
            if {$key in {step increment resolution}} {set key [expr {$k eq "scale" ? "resolution" : "increment"}]}
            # The top of a range: -maximum of a progress bar, -to of a
            # slider and a spinbox.
            if {$key eq "to" && $k eq "progressbar"} {set key maximum}
            if {$key eq "maximum" && $k in {scale spinbox}} {set key to}
            if {![takes $k $key $val]} continue
            # The background is the color slot.
            if {$key eq "background"} {
                dict set w color $val
                set $v $w
                break
            }
            dict set w opts [dict merge [t2u::dget $w opts {}] [list $key $val]]
            set $v $w
            break
        }
    }
    list $w1 $w2
}

# The canonical value of the options of a widget: the defaults go.
proc t2u::opts::clean {w} {
    set o [t2u::dget $w opts {}]
    set out {}
    foreach k $::t2u::opts::keys {
        if {![dict exists $o $k]} continue
        set v [dict get $o $k]
        if {[list $k $v] in {{look ttk} {checked 0} {orient horizontal} {state normal}}} continue
        lappend out $k $v
    }
    foreach k [lsort [dict keys $o]] {
        if {$k in $::t2u::opts::keys} continue
        lappend out $k [dict get $o $k]
    }
    dict set w opts $out
    return $w
}

# The parse of a request with its options: {program confidence unknown
# alternatives}. PARSE is a command prefix that gets a request.
proc t2u::opts::parse {parse text} {
    variable pending; variable split; variable found
    lassign [strip [t2u::tokens $text]] toks pending found
    set split -1
    if {![llength $toks]} {set toks [list a]}
    try {
        set r [{*}$parse [t2u::joinText $toks]]
    } finally {
        set pending {}
        set split -1
    }
    return $r
}
