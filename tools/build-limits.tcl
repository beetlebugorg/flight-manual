# SPDX-License-Identifier: MIT
#
# Checks the memory and the time of a build with the search. It writes a
# site of many pages and builds it two times: with search 0, and with
# search 1 and panel 1. Then it builds the docs site of this repository.
# Each build is a child ztcl with the memory limit --mem, so a build
# that needs more memory fails. A build that takes more seconds than
# -secs fails too. The build with the search must take at most -ratio
# times the time of the build with no search: the time of a runner
# changes, and the ratio changes less.
#
# The pages of the made site are like the pages of a command reference:
# headings, paragraphs, a table, a list, and a section with three code
# blocks. Each 20th page starts with a long program. A long code block
# once made the search 10 times slower (ztcl#1859), and a runner that
# did not collect the heap kept each page in memory (ztk#1462).
#
#   ztcl --allow file,channels,exec,clock --tclsh tools/build-limits.tcl \
#       ?-ztcl PATH? ?-pages N? ?-mem MB? ?-secs S? ?-ratio R? ?-docs 0|1? \
#       ?-dir DIR? ?-keep?
#
# The defaults: the ztcl of the PATH, 600 pages, 1500 MB, 300 s for each
# build, a ratio of 4, the docs site too, and the folder build/limits. The script
# removes the folder at the start, and at the end with no -keep. The
# exit code is 1 when a build fails or passes a limit.

set root [file normalize [file join [file dirname [info script]] ..]]
set opts [dict create -ztcl ztcl -pages 600 -mem 1500 -secs 300 -ratio 4 -docs 1 -dir [file join $root build limits] -keep 0]
set usage "usage: build-limits.tcl ?-ztcl PATH? ?-pages N? ?-mem MB? ?-secs S? ?-ratio R? ?-docs 0|1? ?-dir DIR? ?-keep?"
for {set i 0} {$i < [llength $argv]} {incr i} {
    set a [lindex $argv $i]
    switch -- $a {
        -keep { dict set opts -keep 1 }
        -ztcl - -pages - -mem - -secs - -ratio - -docs - -dir {
            if {$i + 1 >= [llength $argv]} {
                puts stderr "build-limits: $a needs a value"
                exit 2
            }
            dict set opts $a [lindex $argv [incr i]]
        }
        default {
            puts stderr $usage
            exit 2
        }
    }
}
foreach k {-pages -mem -secs} {
    if {![string is integer -strict [dict get $opts $k]] || [dict get $opts $k] < 1} {
        puts stderr "build-limits: $k is a count above 0"
        exit 2
    }
}
if {![string is double -strict [dict get $opts -ratio]] || [dict get $opts -ratio] <= 1} {
    puts stderr "build-limits: -ratio is a number above 1"
    exit 2
}
set dir [file normalize [dict get $opts -dir]]

proc put {file text} {
    file mkdir [file dirname $file]
    set f [open $file w]
    fconfigure $f -encoding utf-8 -translation lf
    puts -nonewline $f $text
    close $f
}

# The words of the made pages. A fixed generator gives the same site on
# each run.
set words {window widget frame button label entry text canvas scroll bar
    menu option value command event bind focus grab place pack grid row
    column size width height color font image line arc oval point style
    theme state active normal disabled select insert delete index mark tag
    cursor border relief padding anchor justify wrap scale spin check radio
    list tree view header cell item child parent root path name path file}
set seed 1
proc rand {n} {
    set ::seed [expr {($::seed * 1103515245 + 12345) % 2147483648}]
    expr {($::seed >> 8) % $n}
}
proc sentence {n} {
    set out {}
    for {set i 0} {$i < $n} {incr i} { lappend out [lindex $::words [rand [llength $::words]]] }
    return "[string totitle [join $out " "]]."
}
proc para {} {
    set out {}
    for {set i 0} {$i < 4} {incr i} { lappend out [sentence [expr {8 + [rand 10]}]] }
    join $out " "
}

# The made site: N pages in groups of 50, and two site files:
# site0.fm with search 0, and site.fm with search 1 and panel 1.
proc makesite {site n} {
    set list {}
    for {set p 0} {$p < $n} {incr p} {
        if {$p % 50 == 0} { lappend list "    group {Part [expr {$p / 50 + 1}]}" }
        set name cmd$p
        lappend list "    docs/$name.md"
        set md "# $name\n\n[para]\n\n"
        # Each 20th page starts with a long program, as a page of a game.
        if {$p % 20 == 0} {
            append md "```tcl\n"
            for {set r 0} {$r < 1200} {incr r} { append md "set v$r \[expr {[rand 1000] * \$v[expr {$r / 2}]}\] ;# [sentence 5]\n" }
            append md "```\n\n"
        }
        append md "## Synopsis\n\n```tcl\n$name pathName ?option value ...?\n```\n\n"
        for {set s 1} {$s <= 6} {incr s} {
            append md "## [string totitle [lindex $::words [rand [llength $::words]]]] $s\n\n[para]\n\n"
            if {$s == 2} {
                append md "| Option | Value | Text |\n|---|---|---|\n"
                for {set r 0} {$r < 12} {incr r} { append md "| `-opt$r` | [rand 100] | [sentence 6] |\n" }
                append md \n
            }
            if {$s == 3} {
                for {set r 0} {$r < 8} {incr r} { append md "- [sentence 7]\n" }
                append md \n
            }
            if {$s == 4} {
                # Three code blocks in one section.
                for {set c 0} {$c < 3} {incr c} {
                    append md "```tcl\n"
                    for {set r 0} {$r < 30} {incr r} { append md "$name .w$r -[lindex $::words [rand [llength $::words]]] [rand 1000] ;# [sentence 5]\n" }
                    append md "```\n\n[sentence 9]\n\n"
                }
            }
        }
        put [file join $site docs $name.md] $md
    }
    set head "format  1\ntitle   Limits\nurl     https://example.com/limits/\ndescription {A made site for the limits of the build.}\n"
    set tail "pages {\n[join $list \n]\n}\n"
    put [file join $site site0.fm] "${head}search  0\n$tail"
    put [file join $site site.fm] "${head}search  1\npanel   1\nmeaning 0\n$tail"
}

# Builds the site file SITE into OUT with the limits. Gives the time in
# seconds and "" or the reason of the fault.
proc build {label site out} {
    global opts root
    set mem [expr {[dict get $opts -mem] * 1024 * 1024}]
    set t0 [clock milliseconds]
    set rc [catch {exec [dict get $opts -ztcl] --mem $mem --allow interp,file,channels,package,clock \
        --tclsh [file join $root main.tcl] build -strict -site $site $out 2>@1} msg]
    set secs [expr {([clock milliseconds] - $t0) / 1000.0}]
    puts [format "%s: %.1f s" $label $secs]
    if {$rc} {
        # The last line of the output before the line of exec.
        set lines [lsearch -all -inline -not -exact [split [string trim $msg] \n] "child process exited abnormally"]
        return [list $secs "the build failed: [lindex $lines end]"]
    }
    if {$secs > [dict get $opts -secs]} {
        return [list $secs "the build took more than [dict get $opts -secs] s"]
    }
    return [list $secs ""]
}

file delete -force $dir
set site [file join $dir site]
set n [dict get $opts -pages]
makesite $site $n
puts "memory limit [dict get $opts -mem] MB, time limit [dict get $opts -secs] s, ratio [dict get $opts -ratio]"
set faults {}
lassign [build "the made site of $n pages, search 0" [file join $site site0.fm] [file join $dir out0]] t0 r
if {$r ne ""} { lappend faults "the made site with search 0: $r" }
lassign [build "the made site of $n pages, search 1" [file join $site site.fm] [file join $dir out]] t1 r
if {$r ne ""} { lappend faults "the made site with search 1: $r" }
if {![file isfile [file join $dir out search.json]]} { lappend faults "the made site with search 1: no search.json" }
if {$t0 > 0} {
    set ratio [expr {$t1 / $t0}]
    puts [format "ratio: %.1f" $ratio]
    if {$ratio > [dict get $opts -ratio]} {
        lappend faults [format "the build with the search took %.1f times the time of the build with no search" $ratio]
    }
}
if {[dict get $opts -docs]} {
    lassign [build "the docs site" [file join $root site.fm] [file join $dir docs]] t r
    if {$r ne ""} { lappend faults "the docs site: $r" }
}
if {![dict get $opts -keep]} { file delete -force $dir }
foreach f $faults { puts stderr "build-limits: $f" }
exit [expr {[llength $faults] > 0}]
