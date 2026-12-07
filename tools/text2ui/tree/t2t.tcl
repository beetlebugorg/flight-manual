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
#   t2t.tcl train -out FILE ?-examples N? ?-batch B? ?-seed S? ?-lr LR?
#       ?-d D? ?-h H? ?-a A? ?-V V? ?-at LIST? ?-from FILE? ?-workers W?
#       ?-device cpu|gpu|auto?
#       trains the model from the stream, and at each count of examples
#       of LIST prints the dev scores, the app scores, and the count of
#       distinct shapes, and writes FILE
#   t2t.tcl apps -model FILE ?-ztk PATH? ?-v 1?
#       scores the model on the eval apps (tests/text2tree-apps.tcl), and
#       runs the code of each answer in ztk --headless
#
# Run it with: ztcl --allow file,channels,clock,exec,thread,event,gpu --tclsh tools/text2ui/tree/t2t.tcl ...

set here [file dirname [file normalize [info script]]]
set top [file dirname [file dirname [file dirname $here]]]
source [file join $top lib text2ui options.tcl]
foreach f {lex tree emit read options gen score model decode} {source [file join $top lib text2ui tree $f.tcl]}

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

# ---------------------------------------------------------------------
# The model

proc loadApps {} {
    if {[info exists ::t2t::apps]} return
    foreach f {hand apps} {source [file join $::top tests text2tree-$f.tcl]}
}

# The cases of the eval apps: a list of {app part prompt gold}.
proc appCases {} {
    loadApps
    set out {}
    foreach {name prompt spec panels} $::t2t::apps {
        lappend out [list $name whole $prompt [t2t::hand::gold $spec]]
        foreach {pn pp ps} $panels {lappend out [list $name $pn $pp [t2t::hand::gold $ps]]}
    }
    return $out
}

# The answer tree of a request, or "".
proc answer {m text} {
    if {[catch {t2t::decode::run $m $text} r]} {return ""}
    dict get $r tree
}

# The scores of each app: a dict app -> {n full structure options}, and
# the code of each answer in codesv.
proc appScores {m {codesv ""} {verbose 0}} {
    if {$codesv ne ""} {upvar $codesv codes}
    set codes {}
    set out {}
    foreach c [appCases] {
        lassign $c app part prompt gold
        set got [answer $m $prompt]
        set s [t2t::score::one $got $gold]
        if {$got ne ""} {lappend codes [t2t::emit $got]}
        if {![dict exists $out $app]} {dict set out $app {n 0 full 0 structure 0.0 options 0.0}}
        dict with out $app {
            incr n
            incr full [dict get $s full]
            set structure [expr {$structure + [dict get $s structure]}]
            set options [expr {$options + [dict get $s options]}]
        }
        if {$verbose} {
            puts [format "  %-16s %-18s full %d structure %.2f options %.2f" $app $part \
                [dict get $s full] [dict get $s structure] [dict get $s options]]
            if {$verbose > 1} {puts "    gold: $gold\n    got:  $got"}
        }
    }
    return $out
}

proc appLine {scores} {
    set parts {}
    dict for {app s} $scores {
        dict with s {
            lappend parts [format "%s %d/%d %.2f/%.2f" $app $full $n \
                [expr {$structure / $n}] [expr {$options / $n}]]
        }
    }
    join $parts ", "
}

# The dev scores of a list of {request gold}: exact, structure, options.
proc devScores {m set} {
    set ex 0; set st 0.0; set op 0.0
    foreach pair $set {
        lassign $pair text gold
        set s [t2t::score::one [answer $m $text] $gold]
        if {$gold eq [answer $m $text]} {incr ex}
        set st [expr {$st + [dict get $s structure]}]
        set op [expr {$op + [dict get $s options]}]
    }
    set n [llength $set]
    format "exact %.3f structure %.3f options %.3f" [expr {double($ex)/$n}] [expr {$st/$n}] [expr {$op/$n}]
}

# The train requests of the samples FROM to FROM+N-1 of the stream:
# {shapes reqs}, each request with its feature ids.
proc streamChunk {seed from n V} {
    set shapes {}
    set reqs {}
    for {set i $from} {$i < $from + $n} {incr i} {
        set s [t2t::gen::train $seed $i]
        if {$s eq ""} continue
        lappend shapes [t2t::hash [dict get $s shape]]
        foreach r [dict get $s reqs] {
            set toks [dict get $r toks]
            lappend reqs [dict create toks $toks tags [dict get $r tags] \
                parents [dict get $r parents] feats [t2t::model::features $toks $V]]
        }
    }
    list $shapes $reqs
}

# The stream in chunks of samples. With W workers, W threads make the
# chunks and the main thread takes them in the order of their index, so
# a run gives the same batches with each count of workers.
namespace eval stream {
    variable workers {}
    variable next 0
    variable chunk 64
    variable pending {}
}
proc stream::start {seed first V w} {
    variable workers; variable next $first; variable chunk
    for {set k 0} {$k < $w} {incr k} {
        set tid [thread::create]
        thread::send $tid [list set ::top $::top]
        thread::send $tid {
            source [file join $::top lib text2ui options.tcl]
            foreach f {lex tree emit read options gen model} {source [file join $::top lib text2ui tree $f.tcl]}
        }
        thread::send $tid [list proc streamChunk {seed from n V} [info body ::streamChunk]]
        lappend workers $tid
    }
    foreach tid $workers {ask $tid $seed $V}
}
proc stream::ask {tid seed V} {
    variable next; variable chunk; variable pending
    set from $next
    incr next $chunk
    lappend pending [list $from $tid]
    thread::send -async $tid [list streamChunk $seed $from $chunk $V] ::stream::res($from)
}
# The next chunk: {shapes reqs}.
proc stream::take {seed V} {
    variable pending; variable workers
    if {![llength $workers]} {
        variable next; variable chunk
        set r [::streamChunk $seed $next $chunk $V]
        incr next $chunk
        return $r
    }
    lassign [lindex $pending 0] from tid
    set pending [lrange $pending 1 end]
    if {![info exists ::stream::res($from)]} {vwait ::stream::res($from)}
    set r $::stream::res($from)
    unset ::stream::res($from)
    ask $tid $seed $V
    return $r
}

proc saveModel {m out} {
    if {$out eq ""} return
    set fh [open $out wb]; puts -nonewline $fh [t2t::model::save $m]; close $fh
}

proc cmd_train {} {
    namespace path ::ztcl::tensor
    set seed [opt -seed 7]
    set total [opt -examples 10000]
    set bs [opt -batch 8]
    set out [opt -out ""]
    set at [opt -at {10000 100000 1000000}]
    set lr [opt -lr 0.003]
    set ndev [opt -dev 300]
    if {[opt -from ""] ne ""} {
        set fh [open [opt -from ""] rb]; set m [t2t::model::load [read $fh]]; close $fh
    } else {
        set m [t2t::model::create [opt -V 8192] [opt -d 48] [opt -h 96] [opt -a 64] $seed]
    }
    set m [t2t::model::place $m [opt -device cpu]]
    set V [dict get $m V]
    puts "model: [t2t::model::paramCount $m] parameters on [t2t::model::device $m]"
    set dev [t2t::gen::heldSet 1001 $ndev]
    set w [opt -workers 0]
    if {$w > 0} {package require Thread}
    stream::start $seed [opt -start 0] $V $w
    set opt [optimizer adamw -lr $lr -clip 1.0 -decay 0.0001]
    set shapes {}
    set seen 0
    set buf {}
    set lsum {0.0 0.0}; set lcount 0
    set t0 [clock milliseconds]
    set marks [lsort -integer $at]
    while {$seen < $total} {
        lassign [stream::take $seed $V] sh reqs
        foreach h $sh {dict set shapes $h 1}
        foreach r $reqs {
            lappend buf $r
            if {[llength $buf] < $bs} continue
            lassign [t2t::model::step $m $opt $buf] m opt lv
            incr seen [llength $buf]
            set buf {}
            set lsum [list [expr {[lindex $lsum 0] + [lindex $lv 0]}] [expr {[lindex $lsum 1] + [lindex $lv 1]}]]
            incr lcount
            if {$lcount == 200} {
                puts [format "examples %d  loss tags %.4f parents %.4f  %.0f examples/s" $seen \
                    [expr {[lindex $lsum 0]/$lcount}] [expr {[lindex $lsum 1]/$lcount}] \
                    [expr {$seen * 1000.0 / max(1, [clock milliseconds] - $t0)}]]
                flush stdout
                set lsum {0.0 0.0}; set lcount 0
            }
            while {[llength $marks] && $seen >= [lindex $marks 0]} {
                set marks [lrange $marks 1 end]
                puts "curve: examples $seen shapes [dict size $shapes] index $::stream::next dev [devScores $m $dev]"
                puts "apps: [appLine [appScores $m]]"
                flush stdout
                saveModel $m $out
            }
        }
    }
    saveModel $m $out
}

proc cmd_apps {} {
    set fh [open [opt -model ""] rb]; set m [t2t::model::load [read $fh]]; close $fh
    set scores [appScores $m codes [opt -v 1]]
    puts "apps: [appLine $scores]"
    puts "model: [file size [opt -model ""]] bytes"
    set ztk [opt -ztk ""]
    if {$ztk eq ""} return
    set dir [file join $::top build t2t-apps]
    file mkdir $dir
    set f [file join $dir apps.tcl]
    set fh [open $f w]
    puts $fh [list set codes $codes]
    puts $fh {
set i 0
set errs 0
foreach code $codes {
    foreach w [winfo children .] {destroy $w}
    . configure -menu {}
    if {[catch {uplevel #0 $code; update idletasks} e]} {
        puts "error in answer $i: $e"
        incr errs
    }
    incr i
}
puts "headless: $i answers, $errs errors"
exit [expr {$errs > 0}]
}
    close $fh
    set rc [catch {exec $ztk --headless $f 2>@1} out]
    puts [string trim $out]
    file delete -force $dir
    exit [expr {$rc ? 1 : 0}]
}

set cmd [lindex $argv 0]
if {[info commands cmd_$cmd] eq ""} {
    puts stderr "usage: t2t.tcl show|check|ztk-check|sets|stats|coverage|train|apps ?options?"
    exit 2
}
if {[catch {cmd_$cmd} e]} {puts stderr $::errorInfo; exit 1}
