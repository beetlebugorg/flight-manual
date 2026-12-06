# SPDX-License-Identifier: MIT
#
# The test of the search on all of the site: it makes the queries from
# the index of a built site, each with its right page, runs them with the
# engine alone and with the model, and prints the counts of each class.
#
#   ztcl --allow file,channels,clock --tclsh tools/meaning-all.tcl INDEX TEXT MEANING ?-weight W? ?-out FILE? ?-min CLASS=PERCENT ...?
#
# INDEX is the search.json of the site, TEXT its search.txt or "-", and
# MEANING its meaning.json or "-" (no model). The classes:
#
#   name      the title of each command, subcommand, option, and guide
#             page, when no other entry has the same title
#   typo      typos of each name of 5 letters or more (of the last part
#             of a name with "::"): two letters in the other order, a
#             letter less, or a letter twice, when the typo is no other
#             title and has no other title at one edit
#   prefix    each name of 6 letters or more less its last letter, when
#             no other title starts with it
#   question  "how do I" and the description of each command,
#             subcommand, and option that starts with a verb, with the
#             verb in the base form ("Sorts a list." gives "how do I sort
#             a list")
#
# A query of a name, a typo, or a prefix is right when its page is the
# first result. A question is right when the page is the first result.
# The tool prints the count of right first results and of right results
# in the first 3 for each class, with no model and with the model.
#
# -out FILE writes each query where the engine and the model do not give
# the same first page, a line for each: the class, the query, the right
# page, the first page with no model, and the first page with the model.
# Each one is a place where a better description or a synonym can help.
#
# -min CLASS=PERCENT, once for each class, gives the exit code 1 when the
# part of right first results with the model is below PERCENT.

set here [file dirname [file dirname [file normalize [info script]]]]
source [file join $here web find.tcl]
source [file join $here web meaning.tcl]

proc slurp {path} {
    set f [open $path r]
    fconfigure $f -encoding utf-8
    set t [read $f]
    close $f
    return $t
}

lassign $argv index txt model
set opts [dict create -weight "" -out "" -min {}]
set rest [lrange $argv 3 end]
while {[llength $rest]} {
    set rest [lassign $rest k v]
    if {$k eq "-min"} { dict lappend opts -min {*}[split $v =]; continue }
    dict set opts $k $v
}
if {$model eq ""} {
    puts stderr "usage: meaning-all.tcl INDEX TEXT MEANING ?-weight W? ?-out FILE? ?-min CLASS=PERCENT ...?"
    exit 2
}
fm::find::load [slurp $index]
if {$txt ne "-"} { fm::find::text [slurp $txt] }
if {$model ne "-"} {
    fm::meaning::load [slurp $model]
    if {[dict get $opts -weight] ne ""} { fm::meaning::weight [dict get $opts -weight] }
}

source [file join $here tools made-queries.tcl]
set queries [made]

set res {}
set slow 0
foreach run {off on} {
    if {$run eq "off"} {
        dict set fm::find::hooks rank [lsearch -all -inline -not -exact [dict get $fm::find::hooks rank] fm::meaning::rank]
    } elseif {$model ne "-"} {
        fm::meaning::hook
    }
    foreach {class q want} $queries {
        set t0 [clock microseconds]
        set got [lmap r [fm::find::flat $q] { dict get $r page }]
        set us [expr {[clock microseconds] - $t0}]
        if {$run eq "on" && $us > $slow} { set slow $us }
        set at [lsearch -exact [lrange $got 0 2] $want]
        dict set res $class $q $run [list $at [lindex $got 0]]
    }
}
set fail 0
set out {}
puts [format "%-9s %6s  %-17s %-17s" class count "no model 1 / 3" "model 1 / 3"]
foreach class {name typo prefix question} {
    if {![dict exists $res $class]} { continue }
    set n 0
    array set c {off1 0 off3 0 on1 0 on3 0}
    dict for {q r} [dict get $res $class] {
        incr n
        foreach run {off on} {
            set at [lindex [dict get $r $run] 0]
            if {$at == 0} { incr c(${run}1) }
            if {$at >= 0} { incr c(${run}3) }
        }
        set a [lindex [dict get $r off] 1]
        set b [lindex [dict get $r on] 1]
        if {$a ne $b} {
            foreach {cl qq w} $queries { if {$qq eq $q && $cl eq $class} { set want $w; break } }
            lappend out [join [list $class $q $want $a $b] \t]
        }
    }
    set pct [expr {100.0 * $c(on1) / $n}]
    puts [format "%-9s %6d  %5.1f%% / %5.1f%%  %5.1f%% / %5.1f%%" $class $n \
        [expr {100.0 * $c(off1) / $n}] [expr {100.0 * $c(off3) / $n}] $pct [expr {100.0 * $c(on3) / $n}]]
    foreach {cl min} [dict get $opts -min] {
        if {$cl eq $class && $pct < $min} {
            puts "the class $class has $pct% right first results with the model, under $min%"
            set fail 1
        }
    }
}
puts "slowest query with the model: [expr {$slow / 1000.0}] ms"
if {[dict get $opts -out] ne ""} {
    set f [open [dict get $opts -out] w]
    fconfigure $f -encoding utf-8
    puts -nonewline $f [join $out \n]
    close $f
}
exit $fail
