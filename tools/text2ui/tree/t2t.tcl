# SPDX-License-Identifier: MIT
#
# The command line of text to UI for complex windows
# (docs/dev/text-to-ui-complex.md).
#
#   t2t.tcl show ?-n N? ?-seed S?        prints N samples of the stream
#   t2t.tcl check ?-n N? ?-seed S?       checks N samples of the stream:
#       the tokens of each request, the build of its labels, the plan of
#       the generator, and the round trip of the code
#   t2t.tcl ztk-check ?-n N? ?-seed S? -ztk PATH
#       runs the code of N trees of the stream in ztk --headless, and
#       fails when one gives an error
#   t2t.tcl sets                         writes the dev and test sets
#   t2t.tcl stats ?-n N?                 counts the shapes of N samples
#   t2t.tcl coverage ?-n N?              counts the widget options of N
#       samples, and fails when an option of the table never appears
#
# Run it with: ztcl --allow file,channels,clock,exec --tclsh tools/text2ui/tree/t2t.tcl ...

set here [file dirname [file normalize [info script]]]
set top [file dirname [file dirname [file dirname $here]]]
foreach f {lex tree emit read options gen} {source [file join $top lib text2ui tree $f.tcl]}

proc opt {name default} {
    global argv
    set i [lsearch -exact $argv $name]
    if {$i < 0} {return $default}
    lindex $argv [expr {$i + 1}]
}

# The checks of one request. Gives "" or the reason of a failure.
proc checkRequest {r} {
    if {[t2t::tokens [dict get $r text]] ne [dict get $r toks]} {return tokens}
    if {[catch {t2t::build [t2t::mentions [dict get $r toks] [dict get $r tags] [dict get $r parents]]} got]} {
        return "labels: $got"
    }
    if {$got ne [dict get $r gold]} {return gold}
    if {[string tolower $got] ne [string tolower [dict get $r plan]]} {return plan}
    if {[catch {t2t::parse [t2t::emit $got]} back]} {return "parse: $back"}
    if {$back ne $got} {return "round trip"}
    return ""
}

proc cmd_show {} {
    set seed [opt -seed 7]
    for {set i 0} {$i < [opt -n 5]} {incr i} {
        set s [t2t::gen::sample $seed $i 2]
        puts "# $i [expr {[dict get $s held] ? "held out" : "train"}]: [dict get $s tree]"
        foreach r [dict get $s reqs] {
            puts "  [dict get $r text]"
            if {[dict get $r gold] ne [dict get $s tree]} {puts "    => [dict get $r gold]"}
        }
    }
}

proc cmd_check {} {
    set seed [opt -seed 7]
    set n [opt -n 1000]
    set fails {}
    set count 0
    for {set i 0} {$i < $n} {incr i} {
        foreach r [dict get [t2t::gen::sample $seed $i 2] reqs] {
            incr count
            set why [checkRequest $r]
            if {$why eq ""} continue
            dict incr fails [lindex $why 0]
            if {[dict get $fails [lindex $why 0]] <= 3} {
                puts "$why: [dict get $r text]"
            }
        }
    }
    puts "check: $count requests of $n samples, failures: [expr {[dict size $fails] ? $fails : 0}]"
    exit [expr {[dict size $fails] > 0}]
}

proc cmd_ztk-check {} {
    set seed [opt -seed 11]
    set n [opt -n 1000]
    set ztk [opt -ztk ztk]
    set codes {}
    for {set i 0} {$i < $n} {incr i} {
        lappend codes [t2t::emit [dict get [t2t::gen::sample $seed $i 1] tree]]
    }
    set dir [file join $::top build t2t-check]
    file mkdir $dir
    set f [file join $dir ztk-check.tcl]
    set fh [open $f w]
    puts $fh [list set codes $codes]
    puts $fh {
set i 0
set errs 0
foreach code $codes {
    foreach w [winfo children .] {destroy $w}
    . configure -menu {}
    foreach v [info globals v*] {unset ::$v}
    if {[catch {uplevel #0 $code; update idletasks} e]} {
        puts "error in window $i: $e"
        incr errs
    }
    incr i
}
puts "ztk-check: $i windows, $errs errors"
exit [expr {$errs > 0}]
}
    close $fh
    set rc [catch {exec $ztk --headless $f 2>@1} out]
    puts [string trim $out]
    file delete -force $dir
    exit [expr {$rc ? 1 : 0}]
}

proc cmd_sets {} {
    set dir [file join $::here data]
    file mkdir $dir
    foreach {name seed} {dev 1001 test 2002} {
        set set [t2t::gen::heldSet $seed 2000]
        set fh [open [file join $dir $name.tcl] w]
        puts $fh "# The $name set of text to UI for complex windows: 2,000 requests of held-out"
        puts $fh "# shapes, made by \"t2t.tcl sets\" from the seed $seed. Each line is {request gold}."
        foreach pair $set {puts $fh [list $pair]}
        close $fh
        puts "$name: [llength $set] requests"
    }
}

proc cmd_stats {} {
    set seed [opt -seed 7]
    set n [opt -n 10000]
    set shapes {}
    set held 0
    set nodes 0
    for {set i 0} {$i < $n} {incr i} {
        set s [t2t::gen::sample $seed $i 1]
        dict incr shapes [dict get $s shape]
        incr held [dict get $s held]
        incr nodes [t2t::size [dict get $s tree]]
    }
    puts "stats: $n samples, [dict size $shapes] distinct shapes, $held held out, [format %.1f [expr {double($nodes)/$n}]] nodes for each tree"
}

# The widget options of a tree: a list of {command option}.
proc treeOptions {tree {pk ""}} {
    lassign [t2t::parts $tree] kind opts kids
    set out {}
    set cmd [t2t::opt::cmdOf $kind]
    foreach o [dict keys [t2t::dget $opts -o {}]] {lappend out [list $cmd $o]}
    foreach c $kids {lappend out {*}[treeOptions $c $kind]}
    return $out
}

# The coverage of the options of the table by the stream (train) and by
# the held-out samples: the count of each option of each command. Fails
# when an option of the table never appears in the train stream.
proc cmd_coverage {} {
    set seed [opt -seed 7]
    set n [opt -n 20000]
    set seen {}
    for {set i 0} {$i < $n} {incr i} {
        set s [t2t::gen::sample $seed $i 1]
        set part [expr {[dict get $s held] ? "held" : "train"}]
        foreach r [dict get $s reqs] {
            foreach co [treeOptions [dict get $r gold]] {dict incr seen "$part [join $co]"}
        }
    }
    set missing {}
    set total 0; set got 0; set gotHeld 0
    dict for {cmd opts} [t2t::optionTable] {
        set c 0; set ch 0
        foreach o [dict keys $opts] {
            incr total
            if {[dict exists $seen "train $cmd $o"]} {incr c; incr got} else {lappend missing "$cmd $o"}
            if {[dict exists $seen "held $cmd $o"]} {incr ch; incr gotHeld}
        }
        puts [format "%-18s %3d/%-3d train  %3d/%-3d held out" $cmd $c [dict size $opts] $ch [dict size $opts]]
    }
    puts "coverage: $got/$total options in the train stream, $gotHeld/$total in the held-out samples, of $n samples"
    puts "by a key of the tree: [dict keys $::t2t::opt::byKey]"
    puts "excluded: $::t2t::opt::excluded"
    if {[llength $missing]} {
        puts "never in the train stream: [join $missing {, }]"
        exit 1
    }
}

set cmd [lindex $argv 0]
if {[info commands cmd_$cmd] eq ""} {
    puts stderr "usage: t2t.tcl show|check|ztk-check|sets|stats|coverage ?options?"
    exit 2
}
cmd_$cmd
