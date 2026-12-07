# SPDX-License-Identifier: MIT
#
# The search decoder of text to UI. The program space is small, so the
# decoder does not take the best tag of each token. It searches the
# assignments of the tokens to the slots of one or two widgets, and it
# keeps only an assignment that explains every token:
#
# - Each token gets exactly one label: F (a filler word), K (a word of a
#   kind), T (a word of a text), C (a color), S (a size), B (bold), or R
#   (a word of a place). A label of a slot goes to the current widget.
# - The lists of lex.tcl allow a label: K only on a word of a kind phrase,
#   C only on a color, S only on a size, B only on a weight word, all with
#   one edit allowed. T and F are allowed on each word.
# - Each widget has at most one run of K words, one run of T words, one C,
#   one S, and one B. The slots of the first widget come before the slots
#   of the second. The words of a place are one run, and they need a
#   second widget.
# - The words between two quote marks are one text, and the quote marks
#   are fillers.
# - Each widget has a kind or a text, and its kind words name a kind.
#
# The score of an assignment is the sum of the log probabilities of its
# labels from the tagger (model.tcl), divided by a temperature, plus the
# log probability of the start of the second widget from the start head
# at its first token, and of no start at the other tokens. A beam of
# assignments goes from the first token to the last. At the end, the
# assignments that give the same program join, and the best two programs
# with their probabilities are the result. When the second program is
# close, a page shows both.
#
# The relation is the relation tag with the largest sum of probabilities
# over the R words. The tagger learned the two forms: "a label above a
# button" (the button is below) and "a button with a label above it".

namespace eval t2u::search {
    variable beam 12
    variable temp 2.0
    variable floor 1e-6
    variable kindToks {}
    variable norel -4.6
    # A label of a token more than this below the best label of the token
    # is not tried: most tokens keep one or two labels.
    variable prune 6
    # A text that stops before plain words at the end of the request ("a
    # checkbox with Enable sound") gets this penalty: the words after a
    # text are part of it, unless they close the request ("please").
    variable textEnd -8.0
    variable closers {please now ok okay thanks pls asap if possible}
    # The filler words of the train requests (prior.tcl), and the
    # function words of English, which a text can have but which also
    # end it.
    variable fillers {}
    variable function {
        the a an it its it's that this these those on of to at by is are be
        was so just then there here also and or but as from into onto up
        down out off which who what where when how my your our their his
        her them they we you i me us all any some each every no not very
        too yes into upon than like
    }
    # The table of prior.tcl: token kind -> {label logp ...}.
    variable prior {}
    # The tokens and the labels of the last parse, for the chips.
    variable last {}
}

proc t2u::search::prior {t i qi} {
    variable prior
    if {$qi == 2} {set key mark} else {set key [tokenKey $t $i [expr {$qi == 1}]]}
    if {[dict exists $prior $key]} {return [dict get $prior $key]}
    return {F -1.95 K -1.95 T -1.95 C -1.95 S -1.95 B -1.95 R -1.95}
}

# The kind of a token for the table of the search: the class of the
# word, its case (first, cap, low), and q when it is inside quotes.
proc t2u::search::tokenKey {w i inq} {
    if {$w eq "\""} {return mark}
    set c [t2u::lexClass $w]
    if {$c eq "none" && [regexp {^[^[:alnum:]]+$} $w]} {set c punct}
    set case [expr {$i == 0 ? "first" : ([string is upper [string index $w 0]] && [string is alpha [string index $w 0]] ? "cap" : "low")}]
    return $c/$case/[expr {$inq ? "q" : ""}]
}

proc t2u::search::content {w} {
    set l [string tolower $w]
    if {[t2u::colorOf $l] ne "" || [t2u::sizeOf $l] ne "" || [t2u::weightOf $l] ne ""} {return 1}
    expr {$l in {button btn pushbutton checkbox checkbutton radiobutton radio slider scale entry textbox
        textarea spinbox spinner stepper combobox dropdown listbox progressbar
        labelframe frame panel separator divider fieldset}}
}

proc t2u::search::kindToken {w} {
    variable kindToks
    if {$kindToks eq ""} {
        foreach {k ws} $::t2u::kindWords {
            foreach p $ws {foreach x [split $p " "] {dict set kindToks $x 1}}
        }
    }
    set l [string tolower $w]
    if {[dict exists $kindToks $l]} {return 1}
    expr {[t2u::lexClass $l] eq "kind"}
}

# The kind of a run of kind words: a phrase of two words of the list,
# or the first word that names a kind.
proc t2u::search::kindOfRun {ks} {
    for {set j 0} {$j < [llength $ks]} {incr j} {
        set two [string tolower [join [lrange $ks $j $j+1]]]
        if {[llength [lrange $ks $j $j+1]] == 2} {
            foreach {kind kws} $::t2u::kindWords {if {$two in $kws} {return $kind}}
            set k [t2u::lookup $::t2u::kindWords $two]
            if {$k ne "" && ([t2u::kindOf [lindex $ks $j+1]] eq "" || [t2u::kindOf [lindex $ks $j]] eq "")} {return $k}
        }
        set k [t2u::kindOf [lindex $ks $j]]
        if {$k ne ""} {return $k}
    }
    return ""
}

# The search. P: the tag probabilities of each token (in the order of
# t2u::tags), Sp: the start probabilities {no yes} of each token.
# Gives a list of {score program labels} for each program, best first.
proc t2u::search::run {toks P Sp} {
    variable beam; variable temp; variable floor; variable norel; variable prune
    variable textEnd; variable closers; variable fillers; variable function
    set tags $::t2u::tags
    set ix [lmap k {O K T C S B} {lsearch -exact $tags $k}]
    set rx [lmap r {RB RA RL RR} {lsearch -exact $tags $r}]
    set n [llength $toks]
    # The quotes: q is 1 inside quotes, and the marks are fillers.
    set q {}
    set inq 0
    foreach t $toks {
        if {$t eq "\""} {set inq [expr {!$inq}]; lappend q 2} else {lappend q $inq}
    }
    # plain i: 1 when the tokens from i to the end are plain words, with
    # no word of the lists, no quote mark, and no word that closes.
    set plain [lrepeat [expr {$n + 1}] 1]
    for {set j [expr {$n - 1}]} {$j >= 0} {incr j -1} {
        set t [lindex $toks $j]
        set ok [expr {[lindex $plain $j+1] && $t ne "\"" && [string tolower $t] ni $closers &&
            ([t2u::lexClass $t] eq "none" || [regexp {^[[:punct:]]+$} $t] && $j < $n - 1)}]
        lset plain $j $ok
    }
    # gap i: a plain word that is not a filler. closing i: a closing word
    # with only marks after it.
    set gap {}
    set closing {}
    for {set j 0} {$j < $n} {incr j} {
        set t [string tolower [lindex $toks $j]]
        lappend gap [expr {[lindex $q $j] == 0 && [string is alnum -strict $t] && $t ni $fillers &&
            $t ni $function && $t ni $closers && [t2u::lexClass $t] eq "none"}]
        set rest [lrange $toks $j+1 end]
        lappend closing [expr {[lindex $q $j] == 0 && $t in $closers && [regexp {^[[:punct:] ]*$} [join $rest ""]]}]
    }
    # The allowed labels and their scores for each token.
    set opts {}
    set i 0
    foreach t $toks probs $P qi $q {
        set lp [lmap p $probs {expr {log(max($p, $floor)) / $temp}}]
        # The table of the token kind, with the same weight.
        set pr [prior $t $i $qi]
        incr i
        set lp [lmap k {F K T C S B} j $ix {
            expr {[lindex $lp $j] + [dict get $pr $k]}
        }]
        lappend lp {*}[lmap j $rx {lindex $probs $j}]
        set o {}
        if {$qi == 2} {
            lappend o F 0.0
        } elseif {$qi == 1} {
            lappend o T 0.0
        } else {
            # Explain all: a color, size, or weight word, or a kind word
            # with one meaning, is a slot or a text, never a filler.
            if {![content $t]} {lappend o F [lindex $lp 0]}
            lappend o T [lindex $lp 2]
            if {[kindToken $t]} {lappend o K [lindex $lp 1]}
            if {[t2u::colorOf $t] ne ""} {lappend o C [lindex $lp 3]}
            if {[t2u::sizeOf $t] ne ""} {lappend o S [lindex $lp 4]}
            if {[t2u::weightOf $t] ne ""} {lappend o B [lindex $lp 5]}
            set rp 0.0
            foreach x [lrange $lp 6 9] {set rp [expr {$rp + $x}]}
            lappend o R [expr {log(max($rp, $floor)) / $temp + [dict get $pr R]}]
            set top [::tcl::mathfunc::max {*}[dict values $o]]
            set o [dict filter $o script {l v} {expr {$v >= $top - $prune}}]
        }
        lappend opts $o
    }
    # A hypothesis: {score w used1 used2 last labels}. used is the string
    # of the slots of a widget that are done or open; last is the label
    # of the token before, with its widget (T1, K2, R, F).
    set hyps [list [list 0.0 1 "" "" "" {} 0]]
    for {set i 0} {$i < $n} {incr i} {
        lassign [lindex $Sp $i] pno pyes
        set lyes [expr {log(max($pyes, $floor)) / $temp}]
        set lno [expr {log(max($pno, $floor)) / $temp}]
        set next {}
        foreach h $hyps {
            lassign $h sc w u1 u2 last labels rdone
            # The widget of this token: stay, or start the second widget.
            set ways [list [list $w $sc $last]]
            if {$w == 1 && $u1 ne "" && $i > 0} {
                lset ways 0 1 [expr {$sc + $lno}]
                # A quote mark inside a text does not start a widget.
                if {[lindex $q $i] != 1} {lappend ways [list 2 [expr {$sc + $lyes}] ""]}
            }
            foreach way $ways {
                lassign $way ww s0 lst
                set u [expr {$ww == 1 ? $u1 : $u2}]
                foreach {lab ls} [lindex $opts $i] {
                    # A kind word right after the text of a widget with no
                    # kind names that widget: "a red Stop button" is a
                    # button, so the second widget does not start there.
                    if {$ww == 2 && $lst eq "" && $lab eq "K" && $last eq "T1" &&
                        [string first K $u1] < 0} continue
                    set rd $rdone
                    if {$lab eq "F"} {
                        set nu $u
                        set nl F
                    } elseif {$lab eq "R"} {
                        # One run of words of a place.
                        if {$rd == 2 || ($rd == 1 && $lst ne "R")} continue
                        set rd 1
                        set nu $u
                        set nl R
                    } else {
                        # A run of K or T goes on; a new slot needs a free slot.
                        if {[string first $lab $u] >= 0 && $lst ne "$lab$ww"} continue
                        set nu [expr {[string first $lab $u] >= 0 ? $u : "$u$lab"}]
                        set nl $lab$ww
                    }
                    if {$rd == 1 && $nl ne "R"} {set rd 2}
                    set ns [expr {$s0 + $ls}]
                    # A text stops before a filler word, a mark, or a word
                    # of the lists, and not before a plain word.
                    if {$lab eq "F" && $lst eq "T$ww" && ([lindex $plain $i] || [lindex $gap $i])} {set ns [expr {$ns + $textEnd}]}
                    # A closing word at the end is not a text: "Count now".
                    if {$lab eq "T" && [lindex $closing $i]} {set ns [expr {$ns + $textEnd}]}
                    if {$ww == 1} {
                        lappend next [list $ns 1 $nu $u2 $nl [linsert $labels end $nl] $rd]
                    } else {
                        lappend next [list $ns 2 $u1 $nu $nl [linsert $labels end $nl] $rd]
                    }
                }
            }
        }
        set hyps [lrange [lsort -real -decreasing -index 0 $next] 0 [expr {$beam - 1}]]
    }
    # The programs of the complete hypotheses.
    set best [dict create]
    foreach h $hyps {
        lassign $h sc w u1 u2 last labels rd
        if {$rd > 0 && $w != 2} continue
        # Two widgets with no word of a place are rare in the grammar.
        if {$w == 2 && $rd == 0} {set sc [expr {$sc + $norel}]}
        set prog [program $toks $labels $P]
        if {$prog eq ""} continue
        set key [t2u::progString $prog]
        if {![dict exists $best $key] || [lindex [dict get $best $key] 0] < $sc} {
            dict set best $key [list $sc $prog $labels]
        }
    }
    lsort -real -decreasing -index 0 [dict values $best]
}

# The program of the labels, or "" when a widget has no kind and no text,
# or kind words that name no kind.
proc t2u::search::program {toks labels P} {
    # A text does not end with a word of a relation that the relation
    # goes on with: "Confirm by its side", "Username2 up above".
    set n [llength $toks]
    for {set i [expr {$n - 2}]} {$i >= 0} {incr i -1} {
        set l [lindex $labels $i]
        if {![string match T? $l] || [lindex $labels $i+1] eq $l} continue
        if {$i == 0 || [lindex $labels $i-1] ne $l} continue
        set w [string tolower [lindex $toks $i]]
        set nx [string tolower [lindex $toks $i+1]]
        if {$w in {by up before after over under below above beside next} &&
            ([lindex $labels $i+1] eq "R" || $nx in {its it that the})} {
            lset labels $i R
        }
    }
    set slots [dict create]
    set relp [dict create RB 0.0 RA 0.0 RL 0.0 RR 0.0]
    foreach t $toks l $labels probs $P {
        if {$l eq "F"} continue
        if {$l eq "R"} {
            dict set slots R 1
            foreach r {RB RA RL RR} {
                dict set relp $r [expr {[dict get $relp $r] + [lindex $probs [lsearch -exact $::t2u::tags $r]]}]
            }
            continue
        }
        dict lappend slots $l $t
    }
    set ws {}
    foreach n {1 2} {
        set has 0
        foreach s {K T C S B} {if {[dict exists $slots $s$n]} {set has 1}}
        if {!$has} {lappend ws ""; continue}
        if {![dict exists $slots K$n] && ![dict exists $slots T$n]} {return ""}
        set w [t2u::widget]
        if {[dict exists $slots K$n]} {
            set k [kindOfRun [dict get $slots K$n]]
            if {$k eq ""} {return ""}
            dict set w kind $k
        }
        if {[dict exists $slots T$n]} {dict set w text [t2u::joinText [dict get $slots T$n]]}
        if {[dict exists $slots C$n]} {dict set w color [t2u::colorOf [lindex [dict get $slots C$n] 0]]}
        if {[dict exists $slots S$n]} {dict set w size [t2u::sizeOf [lindex [dict get $slots S$n] 0]]}
        if {[dict exists $slots B$n]} {dict set w weight bold}
        lappend ws $w
    }
    lassign $ws w1 w2
    if {$w1 eq ""} {return ""}
    # "a radio button Card and one named Cash": a second widget with no
    # kind word, after "one" or "another", has the kind of the first.
    if {$w2 ne "" && ![dict exists $slots K2]} {
        set end1 -1
        set i 0
        foreach l $labels {if {[string index $l end] eq "1"} {set end1 $i}; incr i}
        set i 0
        foreach t $toks l $labels {
            if {$i > $end1 && $l eq "F" && [string tolower $t] in {one another}} {
                dict set w2 kind [dict get $w1 kind]
            }
            incr i
        }
    }
    # "a check box with the label Toggle": with no relation, "with the
    # label" names the text of the first widget, not a second widget.
    if {$w2 ne "" && ![dict exists $slots R] && [dict get $w1 text] eq "" &&
        [dict exists $slots K2] && [dict exists $slots T2] && [dict get $w2 kind] eq "label"} {
        set k2 [lsearch -exact $labels K2]
        if {$k2 >= 2 && [string tolower [lindex $toks $k2-2]] in {with having} &&
            [string tolower [lindex $toks $k2-1]] eq "the"} {
            dict set w1 text [dict get $w2 text]
            # The look words of the request go to the one widget.
            foreach {k none} {color "" size normal weight normal} {
                if {[dict get $w1 $k] eq $none} {dict set w1 $k [dict get $w2 $k]}
            }
            set w2 ""
        }
    }
    set rel none
    if {$w2 ne ""} {
        set rel below
        set bp 0.0
        foreach r {RB RA RL RR} name {below above left right} {
            if {[dict get $relp $r] > $bp} {set bp [dict get $relp $r]; set rel $name}
        }
        set lr [relOfWords $toks $labels]
        if {$lr ne ""} {set rel $lr}
    }
    set ::t2u::opts::split [list $toks $labels]
    t2u::canon $w1 $w2 $rel
}

# The place of the second widget from the words of the relation and their
# place in the request, or "" when the words name no place. A relation
# after the second widget, or with a word that points back ("below it",
# "under that"), says where the second widget goes: "a button and a label
# below it". A relation right before the second widget, with no such word,
# says where the first one goes: "a button over a label" puts the label
# below. "next to" and "beside" put the second widget to the right.
proc t2u::search::relOfWords {toks labels} {
    set rs -1; set re -1; set w1s -1; set w2s -1
    set i 0
    foreach l $labels {
        if {$l eq "R"} {if {$rs < 0} {set rs $i}; set re $i}
        if {[string index $l end] eq "1" && $w1s < 0} {set w1s $i}
        if {[string index $l end] eq "2" && $w2s < 0} {set w2s $i}
        incr i
    }
    if {$rs < 0 || $w2s < 0 || $rs < $w1s} {return ""}
    set v ""; set h ""; set back 0
    foreach t [lrange $toks $rs $re] l [lrange $labels $rs $re] {
        set w [string tolower $t]
        if {$w in {it that its this first one them}} {set back 1}
        if {$l ne "R"} continue
        set d [relWord $w]
        if {$d in {below above}} {if {$v eq ""} {set v $d}} elseif {$d ne "" && $h eq ""} {set h $d}
    }
    set d [expr {$v ne "" ? $v : $h}]
    if {$d eq ""} {return ""}
    if {$re > $w2s || $back} {
        return [expr {$d eq "side" ? "right" : $d}]
    }
    # Before the second widget: only filler words, with no mark, between.
    foreach t [lrange $toks $re+1 $w2s-1] {
        if {[regexp {^[[:punct:]]+$} $t]} {return [expr {$d eq "side" ? "right" : $d}]}
    }
    dict get {below above above below left right right left side right} $d
}

# The place that a word of a relation names: below, above, left, right,
# side (next to), or "". It allows typos, as the lexicon does.
proc t2u::search::relWord {w} {
    variable relWords
    if {[dict exists $relWords $w]} {return [dict get $relWords $w]}
    if {[string length $w] < 4} {return ""}
    dict for {k d} $relWords {
        if {[string length $k] >= 5 && [t2u::edits $w $k] <= ([string length $k] >= 7 ? 2 : 1)} {return $d}
    }
    return ""
}

namespace eval t2u::search {
    variable relWords {
        below below under below beneath below underneath below bottom below
        down below above above over above top above atop above up above
        left left before left right right after right
        next side beside side alongside side by side
    }
}

# The English of a program, for a chip and for the round trip: "a blue
# button 'Action', and below it a label 'foobar'".
proc t2u::search::describe {prog} {
    lassign $prog layout ws
    set parts {}
    foreach w $ws {
        set kind [dict get $w kind]
        set text [dict get $w text]
        set o [dict get [t2u::opts::clean $w] opts]
        set a {}
        if {[t2u::dget $o look ""] eq "classic"} {lappend a classic}
        if {[t2u::dget $o state ""] eq "disabled"} {lappend a disabled}
        if {[t2u::dget $o checked 0]} {lappend a checked}
        if {[t2u::dget $o orient ""] eq "vertical"} {lappend a vertical}
        if {[dict get $w size] ne "normal"} {lappend a [dict get $w size]}
        if {[dict get $w weight] eq "bold"} {lappend a bold}
        if {[dict get $w color] ne ""} {lappend a [dict get $w color]}
        if {[t2u::dget $o show ""] ne ""} {lappend a password}
        lappend a [dict get $::t2u::search::kindNames $kind]
        set s [join $a]
        if {$text ne ""} {append s " '$text'"}
        set post {}
        if {[dict exists $o width]} {lappend post "width [dict get $o width]"}
        if {[dict exists $o height]} {lappend post "[dict get $o height] lines tall"}
        if {[dict exists $o from] && [dict exists $o to]} {
            lappend post "from [dict get $o from] to [dict get $o to]"
        } else {
            if {[dict exists $o from]} {lappend post "min [dict get $o from]"}
            if {[dict exists $o to]} {lappend post "max [dict get $o to]"}
        }
        if {[dict exists $o step]} {lappend post "step [dict get $o step]"}
        if {[dict exists $o value]} {lappend post "set to [dict get $o value]"}
        if {[dict exists $o padding]} {lappend post "padding [dict get $o padding]"}
        if {[dict exists $o mode]} {lappend post indeterminate}
        if {[dict exists $o values]} {
            set v [lmap x [dict get $o values] {expr {[llength $x] > 1 ? "'$x'" : $x}}]
            set last [lindex $v end]
            set v [expr {[llength $v] > 1 ? "[join [lrange $v 0 end-1] {, }] and $last" : $last}]
            lappend post "with options $v"
        }
        # The other options, with the first phrase of the option table.
        foreach {k v} $o {
            if {$k in {look state checked orient show width height from to step value padding mode values}} continue
            set e [t2u::opts::entryOf $k]
            if {[dict get $e type] eq "boolean"} {
                lappend post [expr {$v ? [lindex [dict get $e phrases] 0] : "with [lindex [dict get $e off] 0]"}]
            } else {
                lappend post "with [lindex [dict get $e phrases] 0] [join $v]"
            }
        }
        if {[dict exists $o state] && [dict get $o state] ne "disabled"} {lappend post "in state [dict get $o state]"}
        if {[llength $post]} {append s ", [join $post {, }]"}
        lappend parts $s
    }
    if {[llength $parts] == 1} {return [lindex $parts 0]}
    set rel [dict get {col {and below it} row {and to its right} in {and inside it}} $layout]
    return "[lindex $parts 0], $rel [lindex $parts 1]"
}

namespace eval t2u::search {
    variable kindNames {
        button button label label entry {text field} checkbutton checkbox
        radiobutton {radio button} scale slider text {text area}
        spinbox spinbox combobox dropdown listbox listbox
        progressbar {progress bar} labelframe {group box} frame frame
        separator separator
    }
}

# The parse of a request: {program confidence unknown alternatives}.
# alternatives has the second program when its probability is at least
# a quarter of the best: {program probability description}.
proc t2u::search::parse {m text} {
    set toks [t2u::tokens $text]
    if {![llength $toks]} {return [list [t2u::canon [t2u::widget] "" none] 0.0 {} {}]}
    lassign [t2u::model::run $m $toks] P Sp feats
    set res [run $toks $P $Sp]
    if {![llength $res]} {
        return [list [t2u::rules::parse $text] 0.0 {} {}]
    }
    # The probabilities of the programs: a softmax of their scores.
    set top [lindex $res 0 0]
    set z 0.0
    foreach r $res {set z [expr {$z + exp([lindex $r 0] - $top)}]}
    set conf [expr {1.0 / $z}]
    set alts {}
    if {[llength $res] > 1} {
        set p2 [expr {exp([lindex $res 1 0] - $top) / $z}]
        if {$p2 >= $conf / 4.0} {
            set alts [list [list [lindex $res 1 1] $p2 [describe [lindex $res 1 1]]]]
        }
    }
    set unknown {}
    set labels [lindex $res 0 2]
    variable last [list $toks $labels]
    foreach t $toks f $feats l $labels {
        if {$l eq "F" && [dict exists $m seen] && ![dict exists [dict get $m seen] [lindex $f 0]] &&
            [string is alpha -strict $t]} {lappend unknown $t}
    }
    list [lindex $res 0 1] $conf $unknown $alts
}
