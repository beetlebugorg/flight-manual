# SPDX-License-Identifier: MIT
#
# The command line of text to UI.
#
#   text2ui.tcl train -size S|M|L -n N -epochs E -out FILE
#   text2ui.tcl eval ?-model FILE? ?-parser rules|model|hybrid|search? ?-set held|fresh|dev|fuzz? ?-n N -seed S?
#   text2ui.tcl query ?-model FILE? ?-rules? TEXT
#   text2ui.tcl gradcheck
#   text2ui.tcl heldout             (the 200 requests and their gold)
#   text2ui.tcl export MODEL OUT    (the base64 of a model, for a site)
#
# train generates N train requests, trains, and writes the int8 model.
# eval runs the 200 held-out requests: 148 generated with held-out
# pieces and texts, and the 52 hand-written requests. query prints the
# JSON and the ztk Tcl code of one request.

set dir [file dirname [file normalize [info script]]]
set root [file dirname [file dirname $dir]]
source [file join $root lib text2ui lex.tcl]
source [file join $root lib text2ui rules.tcl]
source [file join $root lib text2ui model.tcl]
source [file join $root lib text2ui hybrid.tcl]
source [file join $root lib text2ui search.tcl]
source [file join $root lib text2ui scope.tcl]
source [file join $root lib text2ui calib.tcl]
source [file join $root lib text2ui prior.tcl]
source [file join $dir gen.tcl]
source [file join $dir handset.tcl]
source [file join $dir freshset.tcl]
source [file join $dir caseset.tcl]
source [file join $dir freshset2.tcl]
source [file join $dir genset.tcl]

set sizes {S {1024 16 32} M {4096 32 64} L {16384 48 128}}

proc opt {name default} {
    global argv
    set i [lsearch -exact $argv $name]
    if {$i < 0} {return $default}
    lindex $argv $i+1
}

# -lex FILE: another lex.tcl, for a model of an older feature set.
if {[set lexFile [opt -lex ""]] ne ""} {source $lexFile}

# The data of the train run: {features tags rel} for each request.
proc trainData {n V seed} {
    set gen::seed $seed
    set out {}
    set seen [dict create]
    for {set i 0} {$i < $n} {incr i} {
        lassign [gen::example train] words tags rel prog starts
        # The model tags the slot; the start of the second widget gives
        # its number.
        set tags [lmap t $tags {expr {[string match R? $t] ? $t : [string index $t 0]}}]
        set toks [t2u::tokens [gen::text $words]]
        if {$toks ne $words} {error "tokens differ: $words"}
        set f [t2u::features $words $V]
        foreach x $f {dict set seen [lindex $x 0] 1}
        # Word dropout: 25% of the tokens lose the word feature, so the
        # model reads the context and the parts of a word too.
        set unk [expr {[t2u::hash w:<unk>] % ($V - 1) + 1}]
        set f [lmap x $f {expr {[gen::chance 0.25] ? [lreplace $x 0 0 $unk] : $x}}]
        lappend out [list $f $tags $starts]
    }
    list $out $seen
}

# The 200 held-out requests: {text gold source}: the 148 frozen
# generated requests of genset.tcl and the 52 of handset.tcl.
proc heldOut {} {
    set out {}
    foreach {t g} $::genset {lappend out [list $t $g gen]}
    foreach {t g} $::handset {lappend out [list $t $g hand]}
    return $out
}

# Requests for a check of a change of the decoding: new train-mode
# requests, so the held-out requests stay out of each choice.
proc devSet {} {
    set gen::seed 99
    set out {}
    for {set i 0} {$i < 300} {incr i} {
        set e [gen::example train]
        lappend out [list [gen::text [lindex $e 0]] [t2u::progString [lindex $e 3]] gen]
    }
    return $out
}

proc readModel {file} {
    set f [open $file rb]
    set data [read $f]
    close $f
    t2u::model::load $data
}

switch -- [lindex $argv 0] {
    gradcheck {
        namespace path ::ztcl::tensor
        set m [t2u::model::init 64 6 8 3]
        lassign [trainData 3 64 5] data
        set bt [t2u::model::batch $m $data]
        # The loss as a function of the model.
        proc loss {m bt} {
            set f [t2u::model::forward $m $bt]
            set L [dict get $bt L]
            set lsm [logsoftmax [dict get $f Z]]
            set lt [expr {-[item [sum [mul [reshape [pick $lsm [dict get $bt ys]] [list $L 1]] [dict get $bt mask]]]] / [dict get $bt nreal]}]
            set lr [expr {-[item [sum [mul [reshape [pick [logsoftmax [dict get $f Y]] [dict get $bt ss]] [list $L 1]] [dict get $bt mask]]]] / [dict get $bt nreal]}]
            expr {$lt + $lr}
        }
        # A step with lr 0 is no change; the gradient is in m after one
        # step of Adam: m = 0.1 g.
        lassign [t2u::model::trainStep $m $bt 0.0] m2
        foreach k {W1 b1 Ug W2 b2 Wo bo Wb bb} {
            set g [div [dict get $m2 m $k] 0.1]
            set fl [flat [dict get $m p $k]]
            set gl [flat $g]
            set worst 0
            foreach i {0 3 7 11} {
                if {$i >= [llength $fl]} continue
                set e 1e-2
                set mp $m; set mm $m
                set sh [shape [dict get $m p $k]]
                set a $fl; lset a $i [expr {[lindex $fl $i] + $e}]
                dict set mp p $k [of $a -shape $sh]
                set a $fl; lset a $i [expr {[lindex $fl $i] - $e}]
                dict set mm p $k [of $a -shape $sh]
                set num [expr {([loss $mp $bt] - [loss $mm $bt]) / (2*$e)}]
                set worst [expr {max($worst, abs($num - [lindex $gl $i]))}]
            }
            puts [format "%-3s max |num - grad| = %.2e" $k $worst]
        }
        # The embedding: one row of the batch.
        set id [lindex [dict get $bt uniq] 1]
        set gE [div [lindex [dict get $m2 embM] $id] 0.1]
        set row [flat [lindex [dict get $m emb] $id]]
        set worst 0
        foreach i {0 2 5} {
            set mp $m; set mm $m
            set a $row; lset a $i [expr {[lindex $row $i] + 1e-2}]
            set em [dict get $m emb]; lset em $id [of $a]; dict set mp emb $em
            set a $row; lset a $i [expr {[lindex $row $i] - 1e-2}]
            set em [dict get $m emb]; lset em $id [of $a]; dict set mm emb $em
            set num [expr {([loss $mp $bt] - [loss $mm $bt]) / 2e-2}]
            set worst [expr {max($worst, abs($num - [lindex [flat $gE] $i]))}]
        }
        puts [format "emb max |num - grad| = %.2e" $worst]
    }
    train {
        lassign [dict get $sizes [opt -size S]] V d h
        set n [opt -n 6000]
        set epochs [opt -epochs 6]
        set bs [opt -batch 8]
        set lr [opt -lr 0.003]
        set t0 [clock milliseconds]
        lassign [trainData $n $V 11] data seen
        set tgen [expr {[clock milliseconds] - $t0}]
        set m [t2u::model::init $V $d $h 17]
        dict set m seen $seen
        set t0 [clock milliseconds]
        for {set ep 0} {$ep < $epochs} {incr ep} {
            # The order of each epoch: a fixed permutation by the seed.
            set perm [ztcl::tensor::flat [ztcl::tensor::perm [llength $data] [expr {100 + $ep}]]]
            set tot 0; set nb 0
            set rate [expr {$lr * (1.0 - 0.8 * $ep / max(1, $epochs - 1))}]
            for {set i 0} {$i < [llength $perm]} {incr i $bs} {
                set exs [lmap j [lrange $perm $i [expr {$i + $bs - 1}]] {lindex $data $j}]
                lassign [t2u::model::trainStep $m [t2u::model::batch $m $exs] $rate] m l
                set tot [expr {$tot + $l}]; incr nb
            }
            puts stderr [format "epoch %d loss %.4f  %.1f s" $ep [expr {$tot / $nb}] [expr {([clock milliseconds] - $t0) / 1000.0}]]
        }
        set ttrain [expr {[clock milliseconds] - $t0}]
        set out [opt -out model.bin]
        set f [open $out wb]
        puts -nonewline $f [t2u::model::save $m]
        close $f
        set np [expr {$V * $d}]
        dict for {k v} [dict get $m p] {incr np [ztcl::tensor::size $v]}
        # The accuracy of the f32 model, before the int8 file.
        set ok 0
        foreach e [heldOut] {
            lassign $e text gold
            if {[t2u::progString [lindex [t2u::model::predict $m $text] 0]] eq $gold} {incr ok}
        }
        puts "f32 model: $ok/200 held out"
        puts "size [opt -size S]: V=$V d=$d h=$h params=$np file=[file size $out] bytes; data ${tgen} ms; train ${ttrain} ms"
    }
    eval {
        # -parser rules|model|hybrid|search, -set held|fresh|dev|fuzz. The failures
        # of the fresh set print only with -fails fresh: each look at them
        # makes the set less fresh.
        set mf [opt -model ""]
        if {$mf ne ""} {set m [readModel $mf]}
        set t2u::bar [opt -bar $t2u::bar]
        set t2u::search::temp [opt -temp $t2u::search::temp]
        set t2u::search::beam [opt -beam $t2u::search::beam]
        set t2u::search::norel [opt -norel $t2u::search::norel]
        set parser [opt -parser [expr {$mf eq "" ? "rules" : "model"}]]
        set which [opt -set held]
        switch -- $which {
            held {set set [heldOut]}
            dev {set set [devSet]}
            fuzz {
                set gen::seed [opt -seed 777]
                set set {}
                for {set i 0} {$i < [opt -n 500]} {incr i} {lappend set [list {*}[gen::fuzz] fuzz]}
            }
            fresh {set set {}; foreach {t g} $::freshset {lappend set [list $t $g fresh]}}
            fresh2 {set set {}; foreach {t g} $::freshset2 {lappend set [list $t $g fresh2]}}
            cases {set set {}; foreach {t g} $::caseset {lappend set [list $t $g cases]}}
        }
        set ok [dict create]
        set cnt [dict create]
        set fails {}
        set t0 [clock microseconds]
        foreach e $set {
            lassign $e text gold src
            switch -- $parser {
                rules {set p [t2u::rules::parse $text]}
                model {set p [lindex [t2u::model::predict $m $text] 0]}
                hybrid {set p [lindex [t2u::hybrid $m $text] 0]}
                search {set p [lindex [t2u::scope::parse [list t2u::search::parse $m] $text] 0]}
            }
            set got [expr {$p eq "" ? "unsupported" : [t2u::progString $p]}]
            dict incr cnt $src
            if {![dict exists $ok $src]} {dict set ok $src 0}
            if {$got eq $gold} {dict incr ok $src} else {lappend fails [list $src $text $got $gold]}
        }
        set n [llength $set]
        set us [expr {([clock microseconds] - $t0) / double($n)}]
        set tot 0
        set parts {}
        dict for {src c} $cnt {
            incr tot [dict get $ok $src]
            lappend parts "$src [dict get $ok $src]/$c"
        }
        puts [format "%-6s %-5s: %d/%d (%.1f%%)  %s  %.2f ms per request" \
            $parser $which $tot $n [expr {100.0 * $tot / $n}] [join $parts "  "] [expr {$us / 1000.0}]]
        set f [opt -fails 0]
        if {$f ne "0" && ($which ni {fresh fresh2} || $f eq $which)} {
            foreach f $fails {lassign $f s t g w; puts "  \[$s\] $t\n      got  $g\n      want $w"}
        }
    }
    query {
        set text [lindex $argv end]
        set mf [opt -model ""]
        if {$mf ne "" && [lsearch -exact $argv -rules] < 0} {
            set m [readModel $mf]
            lassign [t2u::model::predict $m $text] p conf unknown
        } else {
            set p [t2u::rules::parse $text]
            set conf 1.0; set unknown {}
        }
        puts [t2u::json $p $conf $unknown]
        puts ""
        puts [t2u::code $p]
        if {[set shot [opt -tcl ""]] ne ""} {
            set f [open $shot w]
            puts $f "wm title . {text to UI}\n. configure -padx 16 -pady 16\n[t2u::code $p]"
            close $f
        }
    }
    prior {
        # The table of the search: the log probability of each label for
        # each kind of token, counted on N train requests with add-one
        # smoothing. It goes to lib/text2ui/prior.tcl.
        set gen::seed 23
        set counts [dict create]
        set seen [dict create]
        set asF [dict create]
        for {set i 0} {$i < [opt -n 20000]} {incr i} {
            lassign [gen::example train] words tags
            set inq 0
            set j 0
            foreach w $words t $tags {
                set key [t2u::search::tokenKey $w $j $inq]
                if {$w eq "\""} {set inq [expr {!$inq}]}
                set l [string index $t 0]
                if {$l eq "O"} {set l F}
                dict incr counts $key,$l
                set lw [string tolower $w]
                dict incr seen $lw
                if {$l eq "F"} {dict incr asF $lw}
                incr j
            }
        }
        set keys [lsort -unique [lmap k [dict keys $counts] {lindex [split $k ,] 0}]]
        set out "# SPDX-License-Identifier: MIT\n#\n# The table of the search decoder, made by \"text2ui.tcl prior\": for each\n# kind of token (the class of the word, its case, inside quotes), the\n# log probability of each label in the train data, with add-one\n# smoothing.\n\nset t2u::search::prior \{\n"
        foreach k $keys {
            set tot 0
            foreach l {F K T C S B R} {incr tot [expr {[dict exists $counts $k,$l] ? [dict get $counts $k,$l] : 0}] }
            set row {}
            foreach l {F K T C S B R} {
                set c [expr {[dict exists $counts $k,$l] ? [dict get $counts $k,$l] : 0}]
                lappend row $l [format %.3f [expr {log(($c + 1.0) / ($tot + 7.0))}]]
            }
            append out "    [list $k] [list $row]\n"
        }
        append out "\}\n"
        # The filler words: plain words that the train requests have 20
        # times or more, 90% of the times as a filler ("with", "it",
        # "written"). A text that stops before another plain word is short.
        set fill {}
        dict for {w c} $seen {
            if {$c >= 20 && [dict exists $asF $w] && [dict get $asF $w] >= 0.9 * $c && [t2u::lexClass $w] eq "none"} {lappend fill $w}
        }
        append out "\n# The filler words of the train requests.\nset t2u::search::fillers [list [lsort $fill]]\n"
        set f [open [file join $root lib text2ui prior.tcl] w]
        puts -nonewline $f $out
        close $f
        puts "[llength $keys] kinds of token"
    }
    calib {
        # The calibration table of lib/text2ui/calib.tcl, on the dev set
        # and N fuzz requests of the seed 555: no test reads them.
        set m [readModel [opt -model ""]]
        set set [devSet]
        set gen::seed 555
        for {set i 0} {$i < [opt -n 600]} {incr i} {lappend set [list {*}[gen::fuzz] fuzz]}
        set bins {0.0 0.5 0.7 0.85 0.95 0.99 0.999}
        set ok [lrepeat [llength $bins] 0]
        set cnt [lrepeat [llength $bins] 0]
        foreach e $set {
            lassign $e text gold
            lassign [t2u::scope::parse [list t2u::search::parse $m] $text] p conf
            set got [expr {$p eq "" ? "unsupported" : [t2u::progString $p]}]
            set b 0
            foreach lo $bins {if {$conf >= $lo} {set j $b}; incr b}
            lset cnt $j [expr {[lindex $cnt $j] + 1}]
            if {$got eq $gold} {lset ok $j [expr {[lindex $ok $j] + 1}]}
        }
        # The accuracy of each bin, then pooled until it does not fall
        # from a bin to the next (pool adjacent violators).
        set blocks {}
        foreach lo $bins o $ok c $cnt {
            if {$c == 0} continue
            lappend blocks [list $lo $o $c]
            while {[llength $blocks] > 1} {
                lassign [lindex $blocks end-1] l1 o1 c1
                lassign [lindex $blocks end] l2 o2 c2
                if {double($o1) / $c1 <= double($o2) / $c2} break
                set blocks [lreplace $blocks end-1 end [list $l1 [expr {$o1 + $o2}] [expr {$c1 + $c2}]]]
            }
        }
        set table {}
        foreach b $blocks {
            lassign $b lo o c
            lappend table [list $lo [format %.3f [expr {double($o) / $c}]]]
            puts [format "from %.3f: %d/%d" $lo $o $c]
        }
        set f [open [file join $root lib text2ui calib.tcl] r]; set src [read $f]; close $f
        regsub {variable calib \{[^\n]*\}} $src "variable calib [list $table]" src
        set f [open [file join $root lib text2ui calib.tcl] w]; puts -nonewline $f $src; close $f
    }
    export {
        # The base64 of a model file, for a site of the plugin
        # web/text2ui/plugin.tcl: text2ui-model.b64 next to its site file.
        lassign [lrange $argv 1 end] in out
        set f [open $in rb]; set b [read $f]; close $f
        set f [open $out w]; puts -nonewline $f [binary encode base64 $b]; close $f
        puts "[string length $b] bytes -> $out"
    }
    heldout {
        # The held-out requests, one on each line: the text, a tab, the gold.
        foreach e [heldOut] {puts "[lindex $e 0]\t[lindex $e 1]"}
    }
    default {puts stderr "usage: text2ui.tcl train|eval|query|prior|export|heldout|gradcheck ..."; exit 2}
}
