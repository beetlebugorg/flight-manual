# SPDX-License-Identifier: MIT
#
# The quality test of the ranking by meaning: it runs the queries of a
# file with the search engine of the panel (web/find.tcl), first with no
# model and then with the model of web/meaning.tcl, and compares them.
#
#   ztcl --allow file,channels,clock --tclsh tools/meaning-quality.tcl INDEX TEXT MEANING QUERIES ?-weight W? ?-rrf K? ?-v?
#
# INDEX is the search.json of the site, TEXT its search.txt or "-", and
# MEANING its meaning.json. QUERIES has the form of the files of
# tests/quality/: the query, a tab, and the pages that are right,
# separated by "|". The tool prints each query whose first result
# changes, the counts of top 1 and top 3 for each run, and the time of
# the slowest key with the model. It exits with the code 1 when the
# model has fewer right first results than no model.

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

lassign $argv index txt model queries
set opts [dict create -weight "" -rrf "" -v 0]
set rest [lrange $argv 4 end]
while {[llength $rest]} {
    set rest [lassign $rest k]
    if {$k eq "-v"} { dict set opts -v 1; continue }
    set rest [lassign $rest v]
    dict set opts $k $v
}
if {$queries eq ""} {
    puts stderr "usage: meaning-quality.tcl INDEX TEXT MEANING QUERIES ?-weight W? ?-rrf K? ?-v?"
    exit 2
}
fm::find::load [slurp $index]
if {$txt ne "-"} { fm::find::text [slurp $txt] }
set t0 [clock milliseconds]
fm::meaning::load [slurp $model]
set loadms [expr {[clock milliseconds] - $t0}]
if {[dict get $opts -rrf] ne ""} { fm::find::tune [list merge.k [dict get $opts -rrf]] }
set w [expr {[dict get $opts -weight] ne "" ? [dict get $opts -weight] : $fm::meaning::weight}]

# The place of the first right page in the first three results, or -1.
proc place {got ok} {
    set i 0
    foreach p [lrange $got 0 2] {
        if {$p in $ok} { return $i }
        incr i
    }
    return -1
}

set list {}
foreach line [split [slurp $queries] \n] {
    if {[string trim $line] eq "" || [string index $line 0] eq "#"} { continue }
    lappend list [split $line \t]
}
set res {}
set slow 0
foreach run {off on} {
    # With no model, the engine has no hook of the model.
    if {$run eq "on"} {
        fm::meaning::weight $w
        fm::meaning::hook
    } else {
        dict set fm::find::hooks rank [lsearch -all -inline -not -exact [dict get $fm::find::hooks rank] fm::meaning::rank]
    }
    set t1 0
    set t3 0
    foreach item $list {
        lassign $item q want
        set t0 [clock microseconds]
        for {set i 1} {$i <= [string length $q]} {incr i} {
            set got [lmap r [fm::find::flat [string range $q 0 [expr {$i - 1}]]] { dict get $r page }]
        }
        set us [expr {([clock microseconds] - $t0) / [string length $q]}]
        if {$run eq "on" && $us > $slow} { set slow $us }
        set at [place $got [split $want |]]
        if {$at == 0} { incr t1 }
        if {$at >= 0} { incr t3 }
        dict set res $q $run [list $at [lrange $got 0 2]]
    }
    dict set res {} $run [list $t1 $t3]
}
foreach item $list {
    lassign $item q want
    lassign [dict get $res $q off] a0 g0
    lassign [dict get $res $q on] a1 g1
    if {$a0 != $a1 || [dict get $opts -v]} {
        puts [format "%-34s %2s -> %2s  want %s, got %s" $q $a0 $a1 $want [join $g1 ", "]]
    }
}
set n [llength $list]
foreach run {off on} {
    lassign [dict get $res {} $run] t1 t3
    puts [format "%-3s top 1: %d/%d (%d%%), top 3: %d/%d (%d%%)" $run $t1 $n [expr {100 * $t1 / $n}] $t3 $n [expr {100 * $t3 / $n}]]
}
puts "weight $w, load [expr {$loadms}] ms, slowest key with the model: [expr {$slow / 1000.0}] ms"
if {[lindex [dict get $res {} on] 0] < [lindex [dict get $res {} off] 0]} { exit 1 }
