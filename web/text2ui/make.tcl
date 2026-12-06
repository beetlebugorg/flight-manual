# SPDX-License-Identifier: MIT
#
# "Make a widget" in the panel of the search field. It runs in the
# interpreter of the panel (web/panel.js) after the files of
# lib/text2ui/ (lex, rules, model, search, prior, hybrid).
#
# A query that asks for a widget ("make a blue button that says Go")
# gets a first result of the kind "make", from a hook of the ranking.
# Its pane has the description of the program, a chip for a second
# program that is close, the ztk code in a text area, the live widget,
# and the JSON. A change of the code, or a click of a chip, puts the
# code in the attribute data-t2u-code of the live box, and
# web/text2ui/live.js draws it with the WebAssembly build of ztk.
#
# Enter on the request lights the widget: the box waits in the dark, and
# the lamplighter (lamp.tcl) walks in and lights it.
#
# A page box (the fence make-widget of plugin.tcl) has its own field,
# and shows the same pane under it.
#
# t2u::make gives the JSON in one call. With ztcl::tensor and the model
# file, the search decoder gives the program; with no model, the rules.

namespace eval t2u::web {
    variable last {}
    variable lights 0
    variable verbs {make create add build draw show give put render place i i'd we can could please new}
}

# The model file, as base64 text from the loader (the key data of the
# extension). With no ztcl::tensor in the build, the rules stay.
proc t2u::web::model {text} {
    if {[string trim $text] eq "" || [catch {package require ztcl::tensor}]} return
    t2u::useModel [binary decode base64 $text]
    # The boxes of the page showed the rules before the model came.
    foreach box [dom queryAll .t2u-page] {
        pageShow [dom query $box .t2u-out] [dom value [dom query $box .t2u-q]]
    }
}

# True when the query asks for a widget: a kind word, and a verb of
# making first, or a color, size, weight, text cue, or quote mark. "how
# to pack a button" is a question for the docs.
proc t2u::web::isRequest {q} {
    variable verbs
    set toks [t2u::tokens $q]
    set first [string tolower [lindex $toks 0]]
    if {$first in {how what why where when which who does is are}} {return 0}
    set kind 0
    set slot 0
    foreach t $toks {
        set c [t2u::lexClass $t]
        if {$c eq "kind" && [t2u::kindOf $t] ne ""} {set kind 1}
        if {$c in {color size weight cue} || $t eq "\""} {set slot 1}
    }
    expr {$kind && ($slot || $first in $verbs)}
}

proc t2u::web::rank {q results} {
    variable last
    if {![isRequest $q]} {return $results}
    set json [t2u::make $q]
    set last [dict create query $q json $json]
    set desc [lindex [regexp -inline {"describe":"((?:[^"\\]|\\.)*)"} $json] 1]
    if {[string match {*"supported":false*} $json]} {set desc "not supported yet"}
    set r [dict create kind make group "Make a widget" page "" anchor "" \
        title "Make: $desc" line "" data $q score 1e9 entry -1 terms {}]
    linsert $results 0 $r
}

# The value of a key of the JSON of t2u::make.
proc t2u::web::field {json key} {
    set re [string map [list KEY $key] {"KEY":"((?:[^"\\]|\\.)*)"}]
    if {![regexp $re $json -> v]} {return ""}
    unescape $v
}

proc t2u::web::unescape {s} {
    string map {\\n \n \\t \t \\" \" \\\\ \\} $s
}

proc t2u::web::preview {el r query} {
    set json [t2u::make $query]
    set code [field $json code]
    # A request that the program cannot express: the message, and no
    # widget, so the pane does not show a wrong widget.
    if {[string match {*"supported":false*} $json]} {
        set p [dom create p]
        dom class $p add t2u-desc
        dom attr $p role status
        dom text $p [field $json message]
        dom append $el $p
        return
    }
    set p [dom create p]
    dom class $p add t2u-desc
    regexp {"confidence":([0-9.]+)} $json -> conf
    set alt [string match {*"alternatives":\[\{*} $json]
    dom text $p "[expr {round($conf * 100)}]% sure[expr {$alt ? ". Two readings are close: pick one." : "."}]"
    dom append $el $p
    set grid [dom create div]
    dom class $grid add t2u-make
    set ta [dom create textarea]
    dom class $ta add t2u-code
    dom attr $ta aria-label "The ztk code; a change runs it again"
    dom attr $ta spellcheck false
    dom attr $ta wrap off
    dom attr $ta rows 6
    dom value $ta $code
    set live [dom create div]
    dom class $live add t2u-live
    dom attr $live role img
    dom attr $live aria-label "The widget, drawn by ztk"
    dom attr $live data-t2u-code $code
    # The widget waits in the dark for Enter or a click (lamp.tcl), until
    # the first light of the page; after that, each widget is lit.
    variable litOnce
    dom attr $live data-t2u-lamp [expr {$litOnce ? "lit" : "dark"}]
    dom on $live click [list t2u::web::lightDark $live]
    dom on $ta input [list t2u::web::edit $live %value]
    # The chips: the program and a second program that is close.
    set alts [regexp -all -inline {\{"describe":"((?:[^"\\]|\\.)*)","probability":([0-9.]+),"code":"((?:[^"\\]|\\.)*)"\}} $json]
    if {[llength $alts]} {
        set row [dom create div]
        dom class $row add t2u-chips
        dom attr $row role group
        dom attr $row aria-label "Two readings of the request"
        set chips [list [list [field $json describe] $code]]
        foreach {- d pr c} $alts {
            lappend chips [list [unescape $d] [unescape $c]]
        }
        set bs {}
        foreach chip $chips {
            set b [dom create button]
            dom attr $b type button
            dom attr $b aria-pressed [expr {![llength $bs] ? "true" : "false"}]
            dom text $b [lindex $chip 0]
            dom append $row $b
            lappend bs $b
        }
        foreach b $bs chip $chips {
            dom on $b click [list t2u::web::pick $bs $b $ta $live [lindex $chip 1]]
        }
        dom append $el $row
    }
    dom append $grid $ta
    dom append $grid $live
    dom append $el $grid
    if {!$litOnce} {
        set h [dom create p]
        dom class $h add t2u-hint
        dom text $h "Press Enter to light it, or click the widget."
        dom append $el $h
    }
    set d [dom create details]
    set s [dom create summary]
    dom text $s "The JSON of the request"
    dom append $d $s
    fm::panel::codeBlock $d $json
    dom append $el $d
}

# A change of the code draws the widget again at once. After the
# scene of the lamplighter, the widget stays lit.
proc t2u::web::edit {live code} {
    if {[string match go* [dom attr $live data-t2u-lamp]]} {dom attr $live data-t2u-lamp lit}
    dom attr $live data-t2u-code $code
}

proc t2u::web::pick {bs b ta live code} {
    foreach x $bs {dom attr $x aria-pressed [expr {$x eq $b ? "true" : "false"}]}
    dom value $ta $code
    edit $live $code
}

# Enter on a request: the lamplighter lights the widget, one time for
# each Enter. The counter makes each Enter a new value of the attribute.
proc t2u::web::light {live} {
    variable lights
    variable litOnce
    if {$live eq ""} return
    dom attr $live data-t2u-lamp go:[incr lights]
    set litOnce 1
    foreach h [dom queryAll [dom query body] .t2u-hint] {dom remove $h}
}

# A click on the widget in the dark lights it. A click on a lit widget
# goes to the widget.
proc t2u::web::lightDark {live} {
    if {[dom attr $live data-t2u-lamp] eq "dark"} {light $live}
}

namespace eval t2u::web {variable litOnce 0}

# Enter on the result "Make" of the panel (fm::panel::enter).
proc t2u::web::enterMake {r query} {
    light [dom query [dom query #fm-panel] .t2u-live]
}

# Enter lights the widget, and Escape ends the scene at once.
proc t2u::web::pageKey {box key} {
    set live [dom query $box .t2u-live]
    if {$key eq "Enter"} {light $live} elseif {$key eq "Escape" && $live ne "" &&
        [string match go* [dom attr $live data-t2u-lamp]]} {dom attr $live data-t2u-lamp lit}
}

# The box of a page (the fence make-widget of plugin.tcl): a field, and
# the pane of the request under it.
proc t2u::web::page {box} {
    set f [dom query $box .t2u-q]
    set out [dom query $box .t2u-out]
    if {$f eq "" || $out eq ""} return
    dom on $f input [list t2u::web::pageShow $out %value]
    dom on $f keydown [list t2u::web::pageKey $box %key]
    # A link can give the request: ?make=TEXT.
    if {[regexp {[?&]make=([^&#]*)} [dom location] -> q]} {
        dom value $f [urldecode $q]
    }
    pageShow $out [dom value $f]
}

# The text of a part of a URL: "+" and %XX, with the bytes as UTF-8. The
# sandbox has no encoding command, so the loop reads the UTF-8 itself.
proc t2u::web::urldecode {s} {
    set bytes {}
    foreach tok [regexp -all -inline {%[0-9A-Fa-f]{2}|\+|[^%+]|%} $s] {
        if {$tok eq "+"} {lappend bytes 32} elseif {[string length $tok] == 3} {
            lappend bytes [scan [string range $tok 1 end] %x]
        } else {
            set c [scan $tok %c]
            if {$c < 128} {lappend bytes $c} else {lappend bytes [list char $tok]}
        }
    }
    set out ""
    for {set i 0} {$i < [llength $bytes]} {incr i} {
        set b [lindex $bytes $i]
        if {[llength $b] == 2} {append out [lindex $b 1]; continue}
        set n [expr {$b >= 0xF0 ? 3 : $b >= 0xE0 ? 2 : $b >= 0xC0 ? 1 : 0}]
        set cp [expr {$n == 0 ? $b : $b & (0x3F >> $n)}]
        for {set k 0} {$k < $n} {incr k} {
            incr i
            set cp [expr {($cp << 6) | ([lindex $bytes $i] & 0x3F)}]
        }
        append out [format %c $cp]
    }
    return $out
}

proc t2u::web::pageShow {out q} {
    foreach c [dom queryAll $out ":scope > *"] {dom remove $c}
    if {[string trim $q] eq ""} return
    preview $out {} $q
}

# A test sources this file with no page.
if {[llength [info commands dom]]} {
    foreach box [dom queryAll .t2u-page] {t2u::web::page $box}
    fm::find::hook rank t2u::web::rank
    fm::panel::preview make t2u::web::preview
    if {[llength [info commands fm::panel::enter]]} {fm::panel::enter make t2u::web::enterMake}
}
