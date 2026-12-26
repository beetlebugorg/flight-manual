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

# The typos of the word W: two letters in the other order, a letter less,
# or a letter twice, at places in the middle of the word.
proc typos {w} {
    set L [string length $w]
    set out {}
    set i [expr {$L / 2}]
    lappend out "[string range $w 0 $i-1][string index $w $i+1][string index $w $i][string range $w $i+2 end]"
    set i [expr {$L / 3}]
    lappend out "[string range $w 0 $i-1][string range $w $i+1 end]"
    lappend out "[string range $w 0 $i][string index $w $i][string range $w $i+1 end]"
    lsearch -all -inline -not -exact [lsort -unique $out] $w
}

# The base form of the verb of a description, in lower case.
proc base {v} {
    set v [string tolower $v]
    if {[regexp {^(.*[^aeiou])ies$} $v -> s]} { return ${s}y }
    if {[regexp {^(.*(?:ss|sh|ch|x|z))es$} $v -> s]} { return $s }
    if {[regexp {^(.*[^s])s$} $v -> s]} { return $s }
    return $v
}

# The titles, and the queries of each class.
set titles {}
set names {}
foreach e $fm::find::entries {
    lassign $e kind path anchor title
    set t [string tolower [string trim $title]]
    dict lappend titles $t $path$anchor
    if {$kind in {command subcommand option guide}} { dict set names $t 1 }
}
set names [dict keys $names]
set queries {}
set seen {}
foreach e $fm::find::entries {
    lassign $e kind path anchor title line
    if {$kind ni {command subcommand option guide}} { continue }
    set t [string tolower [string trim $title]]
    if {$t eq "" || [llength [lsort -unique [dict get $titles $t]]] != 1 || [dict exists $seen $t]} { continue }
    dict set seen $t 1
    lappend queries name $t $path
    if {$kind eq "guide"} { continue }
    set first [lindex $t 0]
    set more [lrange $t 1 end]
    # The typos change the last part of a name with "::".
    set head ""
    set last $first
    if {[set at [string last :: $first]] >= 0} {
        set head [string range $first 0 $at+1]
        set last [string range $first $at+2 end]
    }
    if {[string length $last] >= 5 && [regexp {^[a-z_]+$} $last]} {
        foreach ty [typos $last] {
            set q [join [concat [list $head$ty] $more] " "]
            if {[dict exists $titles $q]} { continue }
            set near 0
            set L [string length $q]
            foreach other $names {
                if {$other ne $t && abs([string length $other] - $L) <= 1 && [fm::find::distance $q $other 1] <= 1} { set near 1; break }
            }
            if {!$near} { lappend queries typo $q $path }
        }
    }
    if {[string length $t] >= 6 && $kind ne "option"} {
        set p [string range $t 0 end-1]
        set n 0
        foreach other $names { if {[string first $p $other] == 0} { incr n } }
        if {$n == 1} { lappend queries prefix $p $path }
    }
    # The description: the line of an option, else the line of the guide
    # entry of the page.
    set desc ""
    if {$kind eq "option"} {
        set desc $line
    } else {
        foreach g $fm::find::entries {
            if {[lindex $g 0] eq "guide" && [lindex $g 1] eq $path && [lindex $g 2] eq ""} { set desc [lindex $g 4]; break }
        }
    }
    regsub {[.!?].*$} $desc "" desc
    # A description that starts with a verb in the third person:
    # "Sorts", "Returns", "Gives". "The ..." or "Whether ..." is no
    # question. Its words are counted as text, as a description with
    # braces is no list.
    if {[regexp {^([A-Z][a-z]+[^s]s)\s+(.+)$} $desc -> verb obj] && $verb ni {This Its Has Was} && [regexp -all {\S+} $obj] >= 2} {
        lappend queries question "how do I [base $verb] $obj" $path
    }
}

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
