# SPDX-License-Identifier: MIT
#
# The fit of the weights of the ranking (the table `w` of web/find.tcl,
# and the weight of the ranking by meaning) on the queries of the sites.
#
#   ztcl --allow file,channels,exec,clock --tclsh tools/search-tune.tcl DATA ?option ...?
#
# DATA is a folder with SITE.json, SITE.txt, and, when the site has
# them, SITE-meaning.json and SITE-ext.tcl: the files that CI gets from
# the live site. The options:
#
#   -ztcl PATH       the ztcl program of the workers, ztcl by default
#   -sites LIST      the sites, "ztcl ztk" by default
#   -workers N       the count of processes for each site, 3 by default
#   -cap N           the most queries of a class of a site that the fit
#                    reads, 200 by default: a part of the tune set at
#                    even places
#   -fit N           the count of rounds of the coordinate search, 0 by
#                    default: no fit, only the measure
#   -set K=V         a weight of the table before the measure or the fit;
#                    model.weight is the weight of the ranking by meaning
#   -test            also the fresh sets, after the fit
#
# The queries. The classes of tools/made-queries.tcl (name, typo,
# prefix, and question), the queries of tests/quality/SITE.txt (hand),
# and the questions of SITE-meaning.txt and SITE-meaning-dev.txt
# (handq). A query goes to the tune set or the dev set by a hash of its
# first right page: 7 in 10 pages tune, and 3 in 10 dev, so the two sets
# have no page in common. The fit reads the set fit: at most -cap
# queries of each class of the tune set. The fresh sets (SITE-meaning-fresh.txt, class
# fresh) are a test only: no step of the fit reads them, and -test
# reports them once at the end.
#
# The measure of a set: for each site and class, the count of queries,
# the part with the right page first (top 1), and the mean reciprocal
# rank (MRR) of the first right page in the results of the panel
# (`fm::find::flat`).
#
# The fit. Coordinate search: for each weight in turn, each value of
# its list of steps, and the value with the best objective stays. The
# objective is the mean MRR of the classes of the fit set. A step must
# not lower the top 1 of a class of the fit set. At the end the tool
# prints the table of the fit and the measure of the dev set, before and
# after. A fit is good only when the dev set improves and no class of the
# dev set drops.
#
# Each site runs in processes of this file with the option -worker: a
# process loads the site, keeps a part of the queries, and gives the
# rank of each query for each table of weights. The model gives the same
# pages for the same query and the same weights of the forms, so a
# process keeps them.

set here [file dirname [file dirname [file normalize [info script]]]]

proc slurp {path} {
    set f [open $path r]
    fconfigure $f -encoding utf-8
    set t [read $f]
    close $f
    return $t
}

# The forms of a word of the query: the weights of `expand`.
set forms {exact synonym stem prefix part typo1 typo2 abbrev start1 start2}

if {[lindex $argv 0] eq "-worker"} {
    lassign $argv - data site
    source [file join $here web find.tcl]
    source [file join $here web meaning.tcl]
    # An extension of a site uses the procs of the panel.
    source [file join $here web panel.tcl]
    source [file join $here tools made-queries.tcl]
    if {[file exists $data/$site-ext.tcl]} { namespace eval :: [slurp $data/$site-ext.tcl] }
    fm::find::load [slurp $data/$site.json]
    if {[file exists $data/$site.txt]} { fm::find::text [slurp $data/$site.txt] }
    set model [file exists $data/$site-meaning.json]
    if {$model} {
        fm::meaning::load [slurp $data/$site-meaning.json]
        # The pages by meaning for a query and the weights of the forms.
        rename fm::meaning::hits fm::meaning::hits0
        proc fm::meaning::hits {query k} {
            global memo formkey
            set key $formkey|$k|$query
            if {[dict exists $memo $key]} {
                lassign [dict get $memo $key] h f
                set ::fm::meaning::fixes $f
                return $h
            }
            set h [fm::meaning::hits0 $query $k]
            dict set memo $key [list $h $::fm::meaning::fixes]
            return $h
        }
    }
    set memo {}
    set base $fm::find::w
    set mw [expr {$model ? $fm::meaning::weight : 0}]
    set qs {}
    fconfigure stdout -buffering line -encoding utf-8
    fconfigure stdin -encoding utf-8
    while {[gets stdin line] >= 0} {
        set args [lassign $line cmd]
        switch -- $cmd {
            made { puts [list $model $mw [made]] }
            queries { set qs [lindex $args 0]; puts ok }
            run {
                lassign $args table weight
                fm::find::tune [dict merge $base $table]
                set formkey [lmap k $forms { dict get $fm::find::w $k }]
                if {$model} { fm::meaning::weight $weight }
                set out {}
                foreach {id q ok} $qs {
                    # The cache of the merge keeps a query only, not
                    # the weights.
                    if {$model} { set ::fm::meaning::cache {} }
                    set at -1
                    set i 0
                    foreach r [fm::find::flat $q] {
                        if {[dict get $r page] in $ok} { set at $i; break }
                        incr i
                    }
                    lappend out $id $at
                }
                puts $out
            }
        }
    }
    exit 0
}

lassign $argv data
set opts [dict create -ztcl ztcl -sites {ztcl ztk} -workers 3 -cap 200 -fit 0 -test 0]
set set {}
set rest [lrange $argv 1 end]
while {[llength $rest]} {
    set rest [lassign $rest k]
    switch -- $k {
        -test { dict set opts -test 1 }
        -set { set rest [lassign $rest kv]; dict set set {*}[split $kv =] }
        default { set rest [lassign $rest v]; dict set opts $k $v }
    }
}
if {$data eq "" || ![file isdirectory $data]} {
    puts stderr "usage: search-tune.tcl DATA ?-ztcl PATH? ?-sites LIST? ?-workers N? ?-cap N? ?-fit N? ?-set K=V ...? ?-test?"
    exit 2
}
source [file join $here web find.tcl]
set default $fm::find::w

# A hash of a page from 0 to 9 (FNV-1a).
proc bucket {s} {
    set h 2166136261
    foreach c [split $s {}] {
        set h [expr {(($h ^ [scan $c %c]) * 16777619) & 0xffffffff}]
    }
    expr {$h % 10}
}

# The queries of a file of tests/quality/: a list of the query and the
# right pages.
proc hand {path} {
    set out {}
    if {![file exists $path]} { return {} }
    foreach line [split [slurp $path] \n] {
        if {[string trim $line] eq "" || [string index $line 0] eq "#"} { continue }
        lassign [split $line \t] q want
        lappend out $q [split $want |]
    }
    return $out
}

# The workers, and the queries of each set: a dict of the set (tune,
# dev, all, fresh) and a list of the site, the class, the query, and the
# right pages. A query has the number of its place in the list `items`.
set workers {}
set items {}
set model {}
foreach site [dict get $opts -sites] {
    for {set i 0} {$i < [dict get $opts -workers]} {incr i} {
        set ch [open |[list [dict get $opts -ztcl] --allow file,channels --tclsh [info script] -worker $data $site] r+]
        fconfigure $ch -buffering line -encoding utf-8
        dict lappend workers $site $ch
    }
    set ch [lindex [dict get $workers $site] 0]
    puts $ch made
    lassign [gets $ch] hasModel mw made
    dict set model $site [list $hasModel $mw]
    set n 0
    foreach {class q page} $made {
        lappend items [list $site $class $q [list $page]]
    }
    foreach {q ok} [hand $here/tests/quality/$site.txt] { lappend items [list $site hand $q $ok] }
    foreach f [list $site-meaning.txt $site-meaning-dev.txt] {
        foreach {q ok} [hand $here/tests/quality/$f] { lappend items [list $site handq $q $ok] }
    }
    foreach {q ok} [hand $here/tests/quality/$site-meaning-fresh.txt] { lappend items [list $site fresh $q $ok] }
}

# The sets: tune, dev, fresh, and fit, the part of tune that the fit
# reads.
set sets {tune {} dev {} fresh {} fit {}}
set id 0
set byclass {}
foreach it $items {
    lassign $it site class q ok
    if {$class eq "fresh"} {
        dict lappend sets fresh $id
    } elseif {[bucket [lindex $ok 0]] < 7} {
        dict lappend sets tune $id
        dict lappend byclass "$site $class" $id
    } else {
        dict lappend sets dev $id
    }
    incr id
}
dict for {k ids} $byclass {
    set step [expr {max(1, ([llength $ids] + [dict get $opts -cap] - 1) / [dict get $opts -cap])}]
    set i 0
    foreach x $ids {
        if {$i % $step == 0} { dict lappend sets fit $x }
        incr i
    }
}

# Gives each worker of a site its part of the queries of the sets
# SETS.
proc assign {setlist} {
    global workers items sets
    set by {}
    foreach s $setlist { foreach id [dict get $sets $s] { dict lappend by [lindex $items $id 0] $id } }
    dict for {site chs} $workers {
        set parts [lrepeat [llength $chs] {}]
        set i 0
        foreach id [expr {[dict exists $by $site] ? [dict get $by $site] : {}}] {
            set k [expr {$i % [llength $chs]}]
            lset parts $k [concat [lindex $parts $k] [list $id [lindex $items $id 2] [lindex $items $id 3]]]
            incr i
        }
        foreach ch $chs p $parts { puts $ch [list queries $p] }
        foreach ch $chs { gets $ch }
    }
}

# The ranks of the queries of the workers with the weights TABLE: a
# dict of the number of a query and its rank, from 0, or -1.
proc ranks {table} {
    global workers model
    set t [dict remove $table model.weight]
    dict for {site chs} $workers {
        set mw [lindex [dict get $model $site] 1]
        if {[dict exists $table model.weight]} { set mw [dict get $table model.weight] }
        foreach ch $chs { puts $ch [list run $t $mw] }
    }
    set out {}
    dict for {site chs} $workers {
        foreach ch $chs { set out [dict merge $out [gets $ch]] }
    }
    return $out
}

# The measure of the ranks R on the set S: a dict of "site class" and a
# list of the count, the count of top 1, and the sum of the reciprocal
# ranks.
proc measure {r s} {
    global items sets
    set m {}
    foreach id [dict get $sets $s] {
        if {![dict exists $r $id]} { continue }
        lassign [lindex $items $id] site class
        set at [dict get $r $id]
        set c [expr {[dict exists $m "$site $class"] ? [dict get $m "$site $class"] : {0 0 0.0}}]
        lassign $c n t1 rr
        incr n
        if {$at == 0} { incr t1 }
        if {$at >= 0} { set rr [expr {$rr + 1.0 / ($at + 1)}] }
        dict set m "$site $class" [list $n $t1 $rr]
    }
    return [lsort -index 0 -stride 2 $m]
}

# The objective: the mean MRR of the classes of M.
proc objective {m} {
    set s 0.0
    dict for {k c} $m { lassign $c n t1 rr; set s [expr {$s + $rr / $n}] }
    expr {$s / max(1, [dict size $m])}
}

# 1 when no class of NEW has a lower top 1 than OLD.
proc keeps {old new} {
    dict for {k c} $old {
        if {[lindex [dict get $new $k] 1] < [lindex $c 1]} { return 0 }
    }
    return 1
}

# The table of the measures A (before) and B (after).
proc report {title a b} {
    puts "\n$title"
    puts [format "%-6s %-9s %5s  %-15s %-15s" site class count "top 1 %" "MRR"]
    dict for {k c} $a {
        lassign $c n t1 rr
        lassign [dict get $b $k] - u1 urr
        puts [format "%-6s %-9s %5d  %5.1f → %5.1f  %.3f → %.3f" {*}$k $n \
            [expr {100.0 * $t1 / $n}] [expr {100.0 * $u1 / $n}] [expr {$rr / $n}] [expr {$urr / $n}]]
    }
}

# The steps of each weight: the values to try from the value V.
proc steps {k v} {
    global forms
    if {$k eq "exact"} { return {} }
    if {$k in $forms} {
        return [lmap d {-0.1 -0.05 0.05 0.1} { expr {round(100 * ($v + $d)) / 100.0} }]
    }
    switch -- $k {
        k1 { return {0.5 0.8 1.0 1.5 2.0} }
        b { return {0.3 0.5 0.6 0.9 1.0} }
        merge.k { return {2 5 20 40 60} }
        merge.words { return {2 4} }
        merge.few { return {0.3 0.7 0.9} }
        merge.extra { return {6 20} }
        model.weight { return {0.5 0.6 0.7 0.8 1.0} }
    }
    lmap f {0 0.5 1.5 2} { expr {round($v * $f)} }
}

# 1 when the forms of the table T keep their order: each typo form
# under part, and prefix at no value of another form.
proc valid {t} {
    global forms
    foreach k {typo1 typo2 abbrev start1 start2} {
        set v [dict get $t $k]
        if {$v <= 0 || $v >= [dict get $t part]} { return 0 }
    }
    foreach k $forms {
        if {$k ne "prefix" && [dict get $t $k] == [dict get $t prefix]} { return 0 }
        if {[dict get $t $k] <= 0 || [dict get $t $k] > 1.0} { return 0 }
    }
    if {[dict get $t len.div] <= 0} { return 0 }
    return 1
}

set start [dict merge $default $set]
if {[lsearch -index 0 [dict values $model] 1] >= 0} {
    set mw [lindex [lsearch -inline -index 0 [dict values $model] 1] 1]
    if {![dict exists $start model.weight]} { dict set start model.weight $mw }
}
set best $start
assign {tune dev}
set t0 [clock seconds]
set r0 [ranks $default]
puts "a measure: [expr {[clock seconds] - $t0}] s, [dict size $r0] queries"
set tune0 [measure $r0 tune]
set dev0 [measure $r0 dev]
# The fit reads the tune set only.
if {[dict get $opts -fit] > 0} { assign {fit} }
set r [expr {![dict size $set] ? $r0 : [ranks $start]}]
set tunebest [measure $r fit]
set fit0 [measure $r0 fit]
set obj [objective $tunebest]
puts [format "objective on fit %.4f, with the default %.4f" $obj [objective $fit0]]

for {set round 1} {$round <= [dict get $opts -fit]} {incr round} {
    set moved 0
    foreach k [dict keys $best] {
        set v [dict get $best $k]
        foreach nv [steps $k $v] {
            if {$nv == $v} { continue }
            set t [dict replace $best $k $nv]
            if {![valid $t]} { continue }
            set m [measure [ranks $t] fit]
            set o [objective $m]
            if {$o > $obj + 1e-4 && [keeps $fit0 $m]} {
                puts [format "round %d: %s %s → %s, objective %.4f → %.4f" $round $k $v $nv $obj $o]
                set obj $o
                set best $t
                set tunebest $m
                set v $nv
                set moved 1
            }
        }
    }
    if {!$moved} { break }
}

if {[dict get $opts -fit] > 0} { assign {tune dev} }
set r1 [expr {$best eq $start && ![dict size $set] ? $r0 : [ranks $best]}]
report "tune set" $tune0 [measure $r1 tune]
report "dev set" $dev0 [measure $r1 dev]
set dev1 [measure $r1 dev]
puts [format "\nobjective on dev %.4f → %.4f, no class drops: %s" [objective $dev0] [objective $dev1] [expr {[keeps $dev0 $dev1] ? "yes" : "no"}]]
puts "\nthe weights that changed:"
dict for {k v} $best {
    set old [expr {[dict exists $default $k] ? [dict get $default $k] : [dict get $start $k]}]
    if {$v != $old} { puts "  $k $old → $v" }
}
if {[dict get $opts -test]} {
    assign {fresh}
    report "fresh set (test only)" [measure [ranks $default] fresh] [measure [ranks $best] fresh]
}
foreach {site chs} $workers { foreach ch $chs { close $ch } }
