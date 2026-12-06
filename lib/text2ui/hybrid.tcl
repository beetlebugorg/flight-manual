# SPDX-License-Identifier: MIT
#
# The hybrid parser of text to UI, and the one call of a page.
#
# The hybrid runs the rules and the model on a request:
#
# - When the two canonical programs are equal, that program is the result.
# - When the two programs have a different count of widgets, the model
#   wins if its confidence is at least the bar, and the rules win if not.
# - When the counts are equal, the result has the layout and the order
#   of the rules. Each slot that the rules leave empty (no text, no
#   color, the normal size and weight) gets the value of the model at
#   the same place. A slot with two different values keeps the value of
#   the rules, but the model wins when its confidence is at least the
#   bar.
#
# The rules know the closed words and the forms of a relation well. The
# model reads texts with no cue and words in odd places better. The bar
# is 1.01, so the model never wins a conflict: on the 200 held-out
# requests a bar of 0.9 gave 170, 0.99 gave 174, and 1.01 gave 176. The
# model fills only the slots that the rules leave empty.
#
# t2u::make gives the JSON of a request in one call, with the search
# decoder when a page loaded a model (t2u::useModel), and with the rules
# when not.

namespace eval t2u {
    variable bar 1.01
    variable model ""
}

proc t2u::hybrid {m text} {
    variable bar
    set r [rules::parse $text]
    lassign [model::predict $m $text] p conf unknown
    if {[progString $r] eq [progString $p]} {return [list $r $conf $unknown]}
    lassign $r rl rws
    lassign $p pl pws
    if {[llength $rws] != [llength $pws]} {
        if {$conf >= $bar} {return [list $p $conf $unknown]}
        return [list $r [expr {1.0 - $conf}] $unknown]
    }
    set out {}
    foreach rw $rws pw $pws {
        foreach k {kind text color size weight} {
            set rv [dict get $rw $k]
            set pv [dict get $pw $k]
            if {$rv eq $pv} continue
            set empty [expr {$rv eq "" || ($k in {size weight} && $rv eq "normal")}]
            if {$empty || ($conf >= $bar && $pv ne "" && $pv ne "normal")} {dict set rw $k $pv}
        }
        lappend out $rw
    }
    list [list $rl $out] $conf $unknown
}

# A page gives the bytes of the model file once.
proc t2u::useModel {bytes} {
    variable model [model::load $bytes]
    return
}

# The JSON of a request: {program, code, confidence, unknown_words,
# describe, alternatives, supported, message}. The check of the scope
# (scope.tcl) runs first: a count of two makes two widgets, and a
# request that the program cannot express gives supported false, the
# message, and no program. With a model, the search decoder (search.tcl)
# gives the program, the confidence is the measured accuracy at its
# score (calib.tcl), and a second program that is close goes in
# alternatives, so a page shows both as chips. With no model, the rules
# give the program.
proc t2u::make {text} {
    variable model
    if {$model eq ""} {
        set parse {apply {{t} {list [t2u::rules::parse $t] 1.0 {} {}}}}
    } else {
        set parse [list t2u::search::parse $model]
    }
    lassign [scope::parse $parse $text] p conf unknown alts message
    if {$p eq ""} {
        return "\{\"program\":null,\"code\":\"\",\"confidence\":0.000,\"unknown_words\":\[\],\"describe\":\"\",\"alternatives\":\[\],\"supported\":false,\"message\":[jstr $message]\}"
    }
    if {$model ne ""} {set conf [calibrate $conf]}
    set aj {}
    foreach a $alts {
        lassign $a ap apr adesc
        lappend aj "{\"describe\":[jstr $adesc],\"probability\":[format %.3f $apr],\"code\":[jstr [code $ap]]}"
    }
    set j [json $p $conf $unknown]
    return "[string range $j 0 end-1],\"describe\":[jstr [search::describe $p]],\"alternatives\":\[[join $aj ,]\],\"supported\":true,\"message\":\"\"\}"
}
