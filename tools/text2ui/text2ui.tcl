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
source [file join $root lib text2ui options.tcl]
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
source [file join $dir kindcases.tcl]
foreach f {wideset.tcl freshwide.tcl} {
    if {[file exists [file join $dir $f]]} {source [file join $dir $f]}
}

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
        lappend out [list [gen::text [lmap t [lindex $e 5] {lindex $t 0}]] [t2u::progString [lindex $e 3]] gen]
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
        # The gradients of the tape against the central difference of the
        # loss, for some elements of each weight and of one row of the
        # embedding.
        namespace path ::ztcl::tensor
        set m [t2u::model::init 64 6 8 3]
        lassign [trainData 3 64 5] data
        set bt [t2u::model::batch $m $data]
        proc lossOf {m bt} {
            set t [tape]
            set l [item [$t value [lindex [t2u::model::loss $t $m $bt] 0]]]
            $t destroy
            return $l
        }
        set t [tape]
        lassign [t2u::model::loss $t $m $bt] l Eu p
        $t backward $l
        foreach k {W1 b1 Ug W2 b2 Wo bo Wb bb} {
            set gl [flat [$t grad [dict get $p $k]]]
            set fl [flat [dict get $m p $k]]
            set sh [shape [dict get $m p $k]]
            set worst 0
            foreach i {0 3 7 11} {
                if {$i >= [llength $fl]} continue
                set e 1e-2
                set mp $m; set mm $m
                set a $fl; lset a $i [expr {[lindex $fl $i] + $e}]
                dict set mp p $k [of $a -shape $sh]
                set a $fl; lset a $i [expr {[lindex $fl $i] - $e}]
                dict set mm p $k [of $a -shape $sh]
                set num [expr {([lossOf $mp $bt] - [lossOf $mm $bt]) / (2*$e)}]
                set worst [expr {max($worst, abs($num - [lindex $gl $i]))}]
            }
            puts [format "%-3s max |num - grad| = %.2e" $k $worst]
        }
        # The embedding: the row of the second feature of the batch.
        set id [lindex [dict get $bt uniq] 1]
        set gE [flat [rows [$t grad $Eu] 1 1]]
        set E [dict get $m emb]
        set row [flat [rows $E $id $id]]
        set worst 0
        foreach i {0 2 5} {
            set mp $m; set mm $m
            set a $row; lset a $i [expr {[lindex $row $i] + 1e-2}]
            dict set mp emb [scatter $E [list $id] [of $a -shape [list 1 [llength $row]]]]
            set a $row; lset a $i [expr {[lindex $row $i] - 1e-2}]
            dict set mm emb [scatter $E [list $id] [of $a -shape [list 1 [llength $row]]]]
            set num [expr {([lossOf $mp $bt] - [lossOf $mm $bt]) / 2e-2}]
            set worst [expr {max($worst, abs($num - [lindex $gE $i]))}]
        }
        puts [format "emb max |num - grad| = %.2e" $worst]
        $t destroy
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
        set st [t2u::model::trainer $m $lr]
        set t0 [clock milliseconds]
        for {set ep 0} {$ep < $epochs} {incr ep} {
            # The order of each epoch: a fixed permutation by the seed.
            set perm [ztcl::tensor::flat [ztcl::tensor::perm [llength $data] [expr {100 + $ep}]]]
            set tot 0; set nb 0
            set rate [expr {$lr * (1.0 - 0.8 * $ep / max(1, $epochs - 1))}]
            for {set i 0} {$i < [llength $perm]} {incr i $bs} {
                set exs [lmap j [lrange $perm $i [expr {$i + $bs - 1}]] {lindex $data $j}]
                dict set st opt opts -lr $rate
                lassign [t2u::model::trainStep $m $st [t2u::model::batch $m $exs]] m st l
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
            kcases {set set {}; foreach {t g s} $::kindcases {lappend set [list $t $g $s]}}
            wide {set set {}; foreach {t g s} $::wideset {lappend set [list $t $g $s]}}
            freshwide {set set {}; foreach {t g s} $::freshwide {lappend set [list $t $g $s]}}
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
        if {$f ne "0" && ($which ni {fresh fresh2 freshwide} || $f eq $which)} {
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
    wideset {
        # The frozen held-out requests of the new kinds and options of a
        # group: test-mode requests with a kind of the group, or with an
        # option (options). Prints the Tcl of tools/text2ui/wideset.tcl.
        # -groups makes only some groups: a new group goes in with the old
        # groups as they were.
        set groups {options {button label} inputs {entry text spinbox}
            choices {checkbutton radiobutton combobox listbox} ranges {scale progressbar}
            containers {labelframe frame separator}}
        set gen::seed [opt -seed 4242]
        set out {}
        set only [opt -groups [dict keys $groups]]
        foreach {g kinds} $groups {
            if {$g ni $only} continue
            set c 0
            while {$c < [opt -n 50]} {
                lassign [gen::example test] words tags rel prog starts full
                set hit 0
                foreach w [lindex $prog 1] {
                    if {[dict get $w kind] in $kinds && ($g ne "options" || [dict get [t2u::opts::clean $w] opts] ne "")} {set hit 1}
                }
                if {!$hit} continue
                append out "    [list [gen::text [lmap t $full {lindex $t 0}]]]\n    [list [t2u::progString $prog]] $g\n"
                incr c
            }
        }
        puts "# SPDX-License-Identifier: MIT\n#\n# The held-out requests of the new kinds and options of text to UI,\n# by group: made by \"text2ui.tcl wideset\" from the held-out pieces and\n# texts, and frozen. No train run reads them.\n\nset wideset \{\n$out\}"
    }
    options {
        # The option table lib/text2ui/options.tcl: the options of each
        # widget command of ztk (optdump.txt) with the English of each
        # option (optspec.tcl).
        source [file join $dir optspec.tcl]
        set f [open [file join $dir optdump.txt]]
        set out "# SPDX-License-Identifier: MIT\n#\n# The option table of text to UI, made by \"text2ui.tcl options\" from\n# tools/text2ui/optdump.txt (the options of each widget command of ztk,\n# with their defaults) and tools/text2ui/optspec.tcl (the English of each\n# option). A dict: command -> option -> {type T default D values {...}\n# phrases {...} post {...} adj {...} off {...} slot S chip C}. An option\n# with no English has the type \"\". The path of complex windows reads it\n# too.\n\nnamespace eval t2u \{\}\nset t2u::options \{\n"
        foreach line [split [string trim [read $f]] \n] {
            lassign $line cmd opts
            append out "    $cmd \{\n"
            foreach o $opts {
                lassign $o name def
                set name [string range $name 1 end]
                set e [dict create type "" default $def]
                if {[dict exists $optspec $name]} {set e [dict merge $e [dict get $optspec $name]]}
                # An entry of one command: "spinbox/wrap" for spinbox and
                # ttk::spinbox.
                set base [namespace tail $cmd]
                if {[dict exists $optspec $base/$name]} {set e [dict merge {type "" default ""} [dict get $optspec $base/$name]]}
                dict set e default $def
                append out "        $name [list $e]\n"
            }
            append out "    \}\n"
        }
        close $f
        append out "\}\n"
        set f [open [file join $root lib text2ui options.tcl] w]
        puts -nonewline $f $out
        close $f
    }
    coverage {
        # The options of each kind of the program (the ttk and the classic
        # command): each needs an English in the option table, a train
        # phrase of the generator that the strip reads back, a frozen case
        # (kindcases.tcl), and a chip. Prints covered/total for each kind,
        # and each gap; exits 1 when a kind of -kinds has a gap.
        set kinds [opt -kinds {button label}]
        set bad 0
        foreach kind $kinds {
            set names {}
            foreach c [dict get $t2u::kindCmds $kind] {
                foreach n [dict keys [dict get $t2u::options $c]] {if {$n ni $names} {lappend names $n}}
            }
            set ok 0
            set gaps {}
            foreach n [lsort $names] {
                set e [gen::opts::entryFor $kind $n]
                set miss {}
                if {[dict get $e type] eq ""} {lappend miss english}
                if {[t2u::dget $e chip ""] eq ""} {lappend miss chip}
                set slot [t2u::dget $e slot ""]
                set key [expr {$n eq "background" ? "color" : $n}]
                set inCase 0
                foreach {t g grp} $::kindcases {
                    if {[string match "*$kind *$key=*" $g] || ($slot eq "text" && [string match "*$kind text=*" $g])} {set inCase 1}
                }
                if {!$inCase} {lappend miss case}
                # The train phrase: 20 tries of the generator, read back.
                if {$slot ne "text" && [dict get $e type] ne ""} {
                    set back 0
                    for {set k 0} {$k < 20 && !$back} {incr k} {
                        set gen::mode train
                        set gen::noBackground 0
                        set r [gen::tableOption $n $e]
                        if {$r eq ""} continue
                        lassign $r where toks key0 val
                        set words [list a $kind {*}[lmap x $toks {lindex $x 0}]]
                        if {$where eq "pre"} {set words [list a {*}[lmap x $toks {lindex $x 0}] $kind]}
                        foreach o [lindex [t2u::opts::strip $words] 1] {
                            if {[lrange $o 0 1] eq [list $key0 $val]} {set back 1}
                        }
                    }
                    if {!$back} {lappend miss train}
                }
                if {[llength $miss]} {lappend gaps "$n ([join $miss {, }])"} else {incr ok}
            }
            puts "$kind: $ok/[llength $names] options covered"
            foreach g $gaps {puts "  gap: $g"}
            if {[llength $gaps]} {set bad 1}
        }
        exit $bad
    }
    heldout {
        # The held-out requests, one on each line: the text, a tab, the gold.
        foreach e [heldOut] {puts "[lindex $e 0]\t[lindex $e 1]"}
    }
    default {puts stderr "usage: text2ui.tcl train|eval|query|prior|export|heldout|gradcheck ..."; exit 2}
}
