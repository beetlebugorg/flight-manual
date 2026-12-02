# SPDX-License-Identifier: MIT
#
# Compares two built sites page for page, and checks the links of the
# second one (lib/compare.tcl):
#
#   ztcl --allow file,channels --tclsh tools/compare-sites.tcl OLD NEW ?-show N?
#
# It prints the pages of only one site, and for each page of both sites
# the differences of its headings and of its links. Then it prints each
# relative link of NEW to a missing file or a missing anchor. A redirect
# page (http-equiv="refresh") is a page, and its links are checked. -show
# gives the most lines of each kind (default 20). The exit code is 1 when
# NEW has a dead link.

set here [file dirname [info script]]
foreach f {url compare} { source [file join $here .. lib $f.tcl] }

lassign $argv old new
set show 20
if {[lindex $argv 2] eq "-show"} { set show [lindex $argv 3] }
if {$old eq "" || $new eq ""} {
    puts stderr "usage: tools/compare-sites.tcl OLD NEW ?-show N?"
    exit 2
}

proc pages {dir} {
    set out {}
    foreach f [glob -nocomplain -directory $dir *] {
        set name [file tail $f]
        if {[file isdirectory $f]} {
            foreach p [pages $f] { lappend out $name/$p }
        } elseif {[string match *.html $name]} {
            lappend out $name
        }
    }
    return $out
}

proc slurp {path} {
    set f [open $path r]
    fconfigure $f -encoding utf-8
    set t [read $f]
    close $f
    return $t
}

proc report {title lines} {
    global show
    puts "$title: [llength $lines]"
    foreach l [lrange $lines 0 [expr {$show - 1}]] { puts "  $l" }
    if {[llength $lines] > $show} { puts "  ... [expr {[llength $lines] - $show}] more" }
}

set a [lsort [pages $old]]
set b [lsort [pages $new]]
set onlyOld {}
set onlyNew {}
set both {}
foreach p $a { if {$p in $b} { lappend both $p } else { lappend onlyOld $p } }
foreach p $b { if {$p ni $a} { lappend onlyNew $p } }
puts "pages: [llength $a] in $old, [llength $b] in $new, [llength $both] in both"
report "pages only in $old" $onlyOld
report "pages only in $new" $onlyNew

set hdiff {}
set ldiff {}
set hpages 0
set lpages 0
foreach p $both {
    set x [slurp [file join $old $p]]
    set y [slurp [file join $new $p]]
    set d [fm::compare::diff [fm::compare::headings $x] [fm::compare::headings $y]]
    if {[llength $d]} {
        incr hpages
        foreach l $d { lappend hdiff "$p: $l" }
    }
    set d [fm::compare::diff [fm::compare::links $x] [fm::compare::links $y]]
    if {[llength $d]} {
        incr lpages
        foreach l $d { lappend ldiff "$p: $l" }
    }
}
puts "pages with other headings: $hpages"
report "heading differences (- $old, + $new)" $hdiff
puts "pages with other links: $lpages"
report "link differences (- $old, + $new)" $ldiff

# The dead links of NEW.
set ids [dict create]
set dead {}
foreach p $b {
    set text [slurp [file join $new $p]]
    foreach url [fm::compare::targets $text] {
        lassign [fm::compare::resolve $p $url] target frag
        if {$target eq "" || ![file isfile [file join $new $target]]} {
            lappend dead "$p: $url: no file"
            continue
        }
        if {$frag eq "" || ![string match *.html $target]} { continue }
        if {![dict exists $ids $target]} {
            set t [slurp [file join $new $target]]
            dict set ids $target [lmap {- id} [regexp -all -inline {\sid="([^"]*)"} $t] { set id }]
        }
        if {$frag ni [dict get $ids $target]} { lappend dead "$p: $url: no anchor" }
    }
}
report "dead links in $new" $dead
exit [expr {[llength $dead] ? 1 : 0}]
