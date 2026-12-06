# SPDX-License-Identifier: MIT
#
# The quality test of the search: it runs the queries of a file with the
# search engine of the panel (web/find.tcl) on the index of a built site,
# and checks the first result of each.
#
#   ztcl --allow file,channels,clock --tclsh tools/search-quality.tcl INDEX TEXT QUERIES ?-ext FILE? ?-min1 N? ?-min3 N? ?-v?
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
set opts [dict create -min1 0 -min3 0 -v 0]
set exts {}
set rest [lrange $argv 3 end]
while {[llength $rest]} {
    set rest [lassign $rest k]
    switch -- $k {
        -v { dict set opts -v 1 }
        -ext { set rest [lassign $rest f]; lappend exts $f }
        default { set rest [lassign $rest v]; dict set opts $k $v }
    }
}
if {$queries eq ""} {
    puts stderr "usage: search-quality.tcl INDEX TEXT QUERIES ?-ext FILE? ?-min1 N? ?-min3 N? ?-v?"
    exit 2
}
foreach f $exts { namespace eval :: [slurp $f] }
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
if {$p1 < [dict get $opts -min1] || $p3 < [dict get $opts -min3]} { exit 1 }
