# SPDX-License-Identifier: MIT
#
# The quality test of the search: it runs the queries of a file with the
# search engine of the panel (web/find.tcl) on the index of a built site,
# and checks the first result of each.
#
#   ztcl --allow file,channels,clock --tclsh tools/search-quality.tcl INDEX TEXT QUERIES ?-ext FILE? ?-min1 N? ?-min3 N? ?-v? ?-prefixes?
#
# INDEX is the search.json of the site, and TEXT its search.txt, or "-"
# for none. -ext FILE runs the extensions of the site first, such as its
# assets/search-ext.tcl, so a hook of the query or of the ranking counts.
# QUERIES has a line for each query: the query, a tab, and the
# page of the first result that a reader expects. A "|" separates pages
# that are all right, and a line that starts with "#" is a comment. The
# tool prints each query whose first result is wrong, the count of the
# queries with the right page first (top 1) and in the first three
# results (top 3), and the time of the slowest query. With -min1 or
# -min3, it exits with the code 1 when the part in percent is lower.
#
# With -prefixes, it also checks the queries of one and two letters and
# the prefixes of names: each letter and each pair of letters that start
# a title give results, and each prefix of 3 letters or more of the name
# of each command gives the command in its first 10 results. A fault of
# a prefix exits with the code 1.

set web [file join [file dirname [file dirname [file normalize [info script]]]] web]
source [file join $web find.tcl]
source [file join $web panel.tcl]

proc slurp {path} {
    set f [open $path r]
    fconfigure $f -encoding utf-8
    set t [read $f]
    close $f
    return $t
}

lassign $argv index txt queries
set opts [dict create -min1 0 -min3 0 -v 0 -prefixes 0]
set exts {}
set rest [lrange $argv 3 end]
while {[llength $rest]} {
    set rest [lassign $rest k]
    switch -- $k {
        -v { dict set opts -v 1 }
        -prefixes { dict set opts -prefixes 1 }
        -ext { set rest [lassign $rest f]; lappend exts $f }
        default { set rest [lassign $rest v]; dict set opts $k $v }
    }
}
if {$queries eq ""} {
    puts stderr "usage: search-quality.tcl INDEX TEXT QUERIES ?-ext FILE? ?-min1 N? ?-min3 N? ?-v? ?-prefixes?"
    exit 2
}
# An extension of a site can call a command of the panel host at its
# load, such as `image` of ztk for the pictures of its pane. This tool has
# no such host. While the extensions load, an unknown command does
# nothing and gives "". The hooks of the query and of the ranking run
# after the load, with the normal `unknown`.
if {[llength [info commands ::unknown]]} { rename ::unknown ::fm_quality_unknown }
proc ::unknown {args} { return "" }
foreach f $exts { namespace eval :: [slurp $f] }
rename ::unknown {}
if {[llength [info commands ::fm_quality_unknown]]} { rename ::fm_quality_unknown ::unknown }
fm::find::load [slurp $index]
if {$txt ne "-"} { fm::find::text [slurp $txt] }
set n 0
set t1 0
set t3 0
set slow 0
foreach line [split [slurp $queries] \n] {
    if {[string trim $line] eq "" || [string index $line 0] eq "#"} { continue }
    lassign [split $line \t] q want
    set ok [split $want |]
    set t0 [clock microseconds]
    # The query as the reader types it: a key at a time.
    for {set i 1} {$i <= [string length $q]} {incr i} {
        set got [lmap r [fm::find::flat [string range $q 0 [expr {$i - 1}]]] { dict get $r page }]
    }
    set us [expr {([clock microseconds] - $t0) / [string length $q]}]
    if {$us > $slow} { set slow $us }
    incr n
    set at -1
    foreach p [lrange $got 0 2] {
        if {$p in $ok} { set at [lsearch -exact [lrange $got 0 2] $p]; break }
    }
    if {$at == 0} { incr t1 }
    if {$at >= 0} { incr t3 }
    if {$at != 0 || [dict get $opts -v]} {
        puts [format "%-4s %-20s want %s, got %s" [expr {$at == 0 ? "ok" : $at > 0 ? "top3" : "MISS"}] $q $want [join [lrange $got 0 2] ", "]]
    }
}
set p1 [expr {$n ? 100 * $t1 / $n : 0}]
set p3 [expr {$n ? 100 * $t3 / $n : 0}]
puts "top 1: $t1/$n ($p1%), top 3: $t3/$n ($p3%), slowest key: [expr {$slow / 1000.0}] ms"
set bad 0
if {[dict get $opts -prefixes]} {
    set starts {}
    set names {}
    foreach en $fm::find::entries {
        lassign $en kind path anchor title line data lower
        dict set starts [string range $lower 0 0] 1
        if {[string length $lower] > 1} { dict set starts [string range $lower 0 1] 1 }
        if {$kind eq "command" && $anchor eq ""} { dict set names $lower $path }
    }
    set checked 0
    foreach p [lsort [dict keys $starts]] {
        if {![regexp {^[a-z0-9]{1,2}$} $p]} { continue }
        incr checked
        if {![llength [fm::find::flat $p]]} {
            puts "EMPTY $p: no result, and a title starts with it"
            incr bad
        }
    }
    set all [dict keys $names]
    dict for {name path} $names {
        for {set i 3} {$i <= [string length $name]} {incr i} {
            set p [string range $name 0 [expr {$i - 1}]]
            # A prefix of more than 10 names cannot have each one in its
            # first 10 results.
            if {[llength [lsearch -all -glob $all [string map {* \\* ? \\? [ \\[ ] \\] \\ \\\\} $p]*]] > 10} { continue }
            incr checked
            # The ranking itself: the panel shows at most 6 commands, and
            # the row "N more" opens the others.
            set got [lmap r [lrange [fm::find::find $p] 0 9] { dict get $r page }]
            if {$path ni $got} {
                puts "PREFIX $p: $name is not in the first 10 results"
                incr bad
            }
        }
    }
    puts "prefixes: $checked queries, $bad faults"
}
if {$bad || $p1 < [dict get $opts -min1] || $p3 < [dict get $opts -min3]} { exit 1 }
