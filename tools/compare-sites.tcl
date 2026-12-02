# SPDX-License-Identifier: MIT
#
# Compares two built sites page for page, and checks the links of the
# second one (lib/compare.tcl):
#
#   ztcl --allow file,channels --tclsh tools/compare-sites.tcl OLD NEW ?-show N? ?-url URL?
#
# It prints the pages of only one site, and for each page of both sites
# the differences of its headings and of its links. Then it prints each
# relative link of NEW to a missing file or a missing anchor. A redirect
# page (http-equiv="refresh") is a page, and its links are checked. -show
# gives the most lines of each kind (default 20).
#
# The link differences of three kinds are explained, and the tool counts
# them apart from the rest (fm::compare::explain): a full URL of the
# site (with -url) or index.html that NEW writes as a relative link, a
# bare URL of the text that NEW makes a link (the autolinks of GFM), and
# the skip link of NEW. The exit code is 1 when NEW has a dead link or a link
# difference that is not explained.

set here [file dirname [info script]]
foreach f {url compare} { source [file join $here .. lib $f.tcl] }

lassign $argv old new
set show 20
set url ""
foreach {opt value} [lrange $argv 2 end] {
    switch -- $opt {
        -show { set show $value }
        -url { set url $value }
        default { set old "" }
    }
}
if {$old eq "" || $new eq ""} {
    puts stderr "usage: tools/compare-sites.tcl OLD NEW ?-show N? ?-url URL?"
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
set lrel {}
set lauto {}
set lskip {}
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
        set e [fm::compare::explain $p $d $url $x]
        foreach l [dict get $e relative] { lappend lrel "$p: $l" }
        foreach l [dict get $e autolink] { lappend lauto "$p: $l" }
        foreach l [dict get $e skip] { lappend lskip "$p: $l" }
        if {[llength [dict get $e other]]} { incr lpages }
        foreach l [dict get $e other] { lappend ldiff "$p: $l" }
    }
}
puts "pages with other headings: $hpages"
report "heading differences (- $old, + $new)" $hdiff
report "explained: a link to the same file in another form, such as a full URL of the site or index.html (pairs of - and +)" $lrel
report "explained: a bare URL of the text as a link (GFM autolinks)" $lauto
report "explained: the skip link to the main part" $lskip
puts "pages with other links: $lpages"
report "link differences not explained (- $old, + $new)" $ldiff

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
exit [expr {[llength $dead] || [llength $ldiff] ? 1 : 0}]
