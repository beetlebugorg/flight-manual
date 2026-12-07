# SPDX-License-Identifier: MIT
#
# The scores of an answer tree against a gold tree, for the eval of text
# to UI for complex windows (docs/dev/text-to-ui-complex.md).
#
# A node of a tree is the path of kinds from the root, its kind, and its
# text. The structure score is the F1 of these nodes of the answer and
# of the gold, as a multiset. The option score is the F1 of the widget
# options: each option is its node and the name and the value of the
# option. A full structure match is the same tree with no options.

namespace eval t2t::score {}

# The nodes of a tree: a list of "PATH|KIND|TEXT", and with opts 1 a
# list of "PATH|KIND|TEXT|OPTION=VALUE" for each widget option.
proc t2t::score::nodes {tree {opts 0} {path ""}} {
    lassign [t2t::parts $tree] kind o kids
    set me "$path|$kind|[t2t::dget $o -t {}]"
    set out {}
    if {$opts} {
        foreach {k v} [t2t::dget $o -o {}] {lappend out "$me|$k=$v"}
    } else {
        lappend out $me
    }
    foreach c $kids {lappend out {*}[nodes $c $opts "$path/$kind"]}
    return $out
}

# The tree with no widget options.
proc t2t::score::strip {tree} {
    lassign [t2t::parts $tree] kind o kids
    dict unset o -o
    t2t::make $kind $o [lmap c $kids {strip $c}]
}

# The F1 of two multisets. Two empty sets give 1.
proc t2t::score::f1 {got gold} {
    if {![llength $got] && ![llength $gold]} {return 1.0}
    set count {}
    foreach x $gold {dict incr count $x}
    set hit 0
    foreach x $got {
        if {[dict exists $count $x] && [dict get $count $x] > 0} {
            incr hit
            dict incr count $x -1
        }
    }
    if {!$hit} {return 0.0}
    set p [expr {double($hit) / [llength $got]}]
    set r [expr {double($hit) / [llength $gold]}]
    expr {2 * $p * $r / ($p + $r)}
}

# The scores of one answer: a dict of full (0 or 1), structure, and
# options. An empty answer scores 0, and options 1 when the gold has no
# option.
proc t2t::score::one {got gold} {
    set gopt [nodes $gold 1]
    if {$got eq ""} {
        return [dict create full 0 structure 0.0 options 0.0]
    }
    dict create full [expr {[t2t::canon [strip $got]] eq [t2t::canon [strip $gold]]}] \
        structure [f1 [nodes $got] [nodes $gold]] options [f1 [nodes $got 1] $gopt]
}
