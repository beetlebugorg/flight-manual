# SPDX-License-Identifier: MIT
#
# The tree of a window for text to UI (docs/dev/text-to-ui-complex.md),
# and the build of a tree from the mentions of a request.
#
# A node is a list: KIND ?-KEY VALUE ...? ?CHILD ...?. The keys are -t
# (the text), -place (start, end, or fill on the axis of the parent),
# -align (left, center, or right, of a bar of buttons), and -orient (h
# or v, of a split). t2t::canon gives the canonical node: the keys in
# that order, no key with its default value, the nodes with -place end
# after the others, and no col or row with one child. Two trees are
# equal when their canonical strings are equal.
#
# A mention is a dict: id, kind ("" for the kind that its parent
# implies), texts, count, place (a list of place words: left right top
# bottom fill center), parent (an id, root, or {ref TEXT}), and child (1
# for a text that names a new child of its parent, such as a tab name).
# t2t::build turns a list of mentions into a tree, or gives an error.

namespace eval t2t {
    variable keyOrder {-t -place -align -orient -o}
    variable defaults {-place start -align left -orient h}
    # The kinds whose children are a column, a row, or have their own
    # layout.
    variable colKinds {window col group tab}
    variable rowKinds {row toolbar buttons}
    # A field takes the label of a row of a form for its text.
    variable fieldKinds {entry password combobox spinbox scale progressbar}
    # A boxed leaf with a text goes in a group with that title.
    variable boxedKinds {listbox text canvas}
    # The kind of a child that a text names, by the kind of the parent.
    variable impliedKind {tabs tab menubar menu menu item toolbar button
        buttons button form entry window label col label row label
        group label tab label split label}
    # The kinds that have a title from a text.
    variable titled {window group tab menu}
}

# The kind, the keys, and the children of a node.
proc t2t::parts {node} {
    set kind [lindex $node 0]
    set opts {}
    set i 1
    while {$i < [llength $node] && [string index [lindex $node $i] 0] eq "-"
           && [llength [lindex $node $i]] == 1} {
        dict set opts [lindex $node $i] [lindex $node [expr {$i+1}]]
        incr i 2
    }
    list $kind $opts [lrange $node $i end]
}

# A node from its parts, with the keys in order and no default value.
proc t2t::make {kind opts kids} {
    variable keyOrder; variable defaults
    set n [list $kind]
    foreach k $keyOrder {
        if {![dict exists $opts $k]} continue
        set v [dict get $opts $k]
        if {$v eq "" || ([dict exists $defaults $k] && [dict get $defaults $k] eq $v)} continue
        # The widget options, in the order of their names.
        if {$k eq "-o"} {set v [lsort -stride 2 -index 0 $v]}
        lappend n $k $v
    }
    concat $n $kids
}

proc t2t::kindOfNode {node} {lindex $node 0}
proc t2t::opt {node key {default ""}} {
    lassign [parts $node] k o
    if {[dict exists $o $key]} {return [dict get $o $key]}
    return $default
}

# The canonical node.
proc t2t::canon {node} {
    lassign [parts $node] kind opts kids
    set kids [lmap c $kids {canon $c}]
    # A col or a row with one child is that child, with the place of the
    # col or the row.
    set out {}
    foreach c $kids {
        lassign [parts $c] ck co cc
        if {$ck in {col row} && [llength $cc] == 1} {
            set inner [lindex $cc 0]
            lassign [parts $inner] ik io ic
            if {[dict exists $co -place]} {dict set io -place [dict get $co -place]} else {dict unset io -place}
            set c [make $ik $io $ic]
            lassign [parts $c] ck co cc
        }
        # A labeled scale, spinbox, or progress bar outside a form is a
        # form of one row.
        if {$ck in {scale spinbox progressbar} && $kind ne "form" && [dict exists $co -t]} {
            set wo $co
            dict unset wo -place
            set fo {}
            if {[dict exists $co -place]} {dict set fo -place [dict get $co -place]}
            set c [make form $fo [list [make $ck $wo $cc]]]
            lassign [parts $c] ck co cc
        }
        # A col with no place in a column is its children.
        if {$ck eq "col" && $kind in {window col group tab} && ![dict exists $co -place]} {
            lappend out {*}$cc
            continue
        }
        lappend out $c
    }
    # The menu bar is the first child of the window.
    if {$kind eq "window"} {
        set mb {}; set rest {}
        foreach c $out {if {[lindex $c 0] eq "menubar"} {lappend mb $c} else {lappend rest $c}}
        set out [concat $mb $rest]
    }
    # The nodes at the end go after the others.
    if {$kind ni {tabs menubar menu form split}} {
        set a {}; set b {}
        foreach c $out {
            if {[opt $c -place] eq "end"} {lappend b $c} else {lappend a $c}
        }
        set out [concat $a $b]
    }
    make $kind $opts $out
}

# The canonical string of a tree.
proc t2t::str {tree} {canon $tree}

# The shape of a tree: the canonical string with no text.
proc t2t::shape {tree} {
    lassign [parts [canon $tree]] kind opts kids
    dict unset opts -t
    make $kind $opts [lmap c $kids {shape $c}]
}

# FNV-1a of a string, in 31 bits.
proc t2t::hash {s} {
    set h 2166136261
    foreach c [split $s ""] {
        scan $c %c n
        set h [expr {(($h ^ ($n & 0xff)) * 16777619) & 0xffffffff}]
        if {$n > 255} {set h [expr {(($h ^ ($n >> 8)) * 16777619) & 0xffffffff}]}
    }
    expr {$h & 0x7fffffff}
}

# The count of nodes of a tree.
proc t2t::size {tree} {
    set n 1
    foreach c [lindex [parts $tree] 2] {incr n [size $c]}
    return $n
}

# ---------------------------------------------------------------------
# The build

# A text as a title: the first letter upper.
proc t2t::title {s} {
    return "[string toupper [string index $s 0]][string range $s 1 end]"
}

# The tree of a list of mentions.
proc t2t::build {mentions} {
    variable impliedKind; variable titled
    # The nodes: id -> {kind t place mention kids}. Node 0 is the window.
    set N [dict create 0 [dict create kind window mkind window t "" place {} mention "" kids {}]]
    set next 1
    set byId {}
    foreach m $mentions {dict set byId [dict get $m id] $m}
    # The mentions with an explicit kind, then the texts that name a
    # child, in the order of the request, so the kind of a parent is
    # known first. A reference waits for the node that it names.
    set todo $mentions
    set nodesOf {}
    set rootTitle ""
    for {set pass 0} {[llength $todo] && $pass < 6} {incr pass} {
        set later {}
        foreach m $todo {
            set pid [dict get $m parent]
            set pnode [resolveParent $N $nodesOf $pid]
            if {$pnode eq "wait"} {lappend later $m; continue}
            if {$pnode eq ""} {error "no node for the parent of [dict get $m id]"}
            set kind [dict get $m kind]
            if {$kind eq ""} {
                set pk [dict get $N $pnode kind]
                if {![dict exists $impliedKind $pk]} {error "no child kind for $pk"}
                set kind [dict get $impliedKind $pk]
                # A text under a leaf of the same mention kind: no.
            }
            set texts [lmap t [dict get $m texts] {string trim $t}]
            set count [dict get $m count]
            if {$count eq ""} {set count 1}
            set ids {}
            switch -- $kind {
                window {
                    if {$pnode != 0} {error "a window inside a node"}
                    if {[llength $texts]} {set rootTitle [title [lindex $texts 0]]}
                    dict set nodesOf [dict get $m id] [list 0]
                    if {[llength [dict get $m place]]} {error "a place for the window"}
                    continue
                }
                form - col - row - split - tabs - menubar - toolbar - buttons {
                    set t ""
                    if {[llength $texts]} {
                        if {$kind ni {form tabs menubar toolbar buttons}} {error "a text for $kind"}
                        set t [title [lindex $texts 0]]
                    }
                    set k [expr {$kind eq "form" ? "col" : $kind}]
                    set n [expr {max($count, 1)}]
                    if {$kind ne "form"} {set t ""}
                    if {$kind eq "form" && $t ne "" && $pnode == 0 && $rootTitle eq ""} {
                        set rootTitle $t
                        set t ""
                    } elseif {$kind eq "form" && $t ne ""} {
                        set k group
                    }
                    for {set i 0} {$i < $n} {incr i} {
                        dict set N $next [dict create kind $k mkind $kind t $t place [dict get $m place] mention [dict get $m id] kids {} o [mentionOptions $m $k]]
                        lappend ids $next; incr next
                    }
                    # The texts of tabs, a menu bar, a toolbar, or a bar
                    # name its children: "tabs General and Advanced".
                    if {[dict exists $impliedKind $kind] && $kind in {tabs menubar toolbar buttons}} {
                        set ck [dict get $impliedKind $kind]
                        foreach tx $texts {
                            dict set N $next [dict create kind $ck mkind $ck t [title $tx] place {} mention [dict get $m id]:t kids {}]
                            dict with N [lindex $ids 0] {lappend kids $next}
                            incr next
                        }
                    }
                }
                default {
                    set n [expr {max($count, [llength $texts], 1)}]
                    for {set i 0} {$i < $n} {incr i} {
                        set t [lindex $texts $i]
                        set t [title $t]
                        set k $kind
                        if {$k eq "entry" && [regexp -nocase {\m(password|passphrase|pin)\M} $t]} {set k password}
                        if {$k eq "password" && $t eq ""} {set t Password}
                        if {$kind in {separator} && $t ne ""} {error "a text for a separator"}
                        dict set N $next [dict create kind $k mkind $kind t $t place [dict get $m place] mention [dict get $m id] kids {} o [mentionOptions $m $k]]
                        lappend ids $next; incr next
                    }
                }
            }
            dict set nodesOf [dict get $m id] $ids
            foreach id $ids {
                set pk [dict get $N $pnode kind]
                set k [dict get $N $id kind]
                # A tab goes in tabs, a menu in the menu bar.
                if {$k eq "tab" && $pk ne "tabs"} {
                    set pnode [wrapIn N next $pnode tabs [dict get $m id]]
                } elseif {$k eq "menu" && $pk ne "menubar"} {
                    if {$pnode != 0} {error "a menu inside $pk"}
                    set pnode [wrapIn N next 0 menubar menubar]
                } elseif {$k eq "item" && $pk ne "menu"} {
                    error "a menu item in $pk"
                } elseif {$pk in {menubar} && $k ne "menu"} {
                    error "$k in a menu bar"
                } elseif {$pk eq "tabs" && $k ne "tab"} {
                    error "$k in tabs"
                } elseif {$pk eq "menu" && $k ni {item separator}} {
                    error "$k in a menu"
                } elseif {[isContainer $pk] == 0} {
                    error "$k inside the leaf $pk"
                } elseif {$pk eq "buttons" && $k ne "button"} {
                    error "$k in a bar of buttons"
                }
                dict with N $pnode {lappend kids $id}
            }
        }
        set todo $later
    }
    if {[llength $todo]} {error "a reference names no node"}
    dict set N 0 t $rootTitle
    canon [layout $N 0]
}

# The widget options of a mention for a node of kind k: the dict opts of
# the plan, and the read of the option words (optToks) of a request.
proc t2t::mentionOptions {m k} {
    set o [t2t::dget $m opts {}]
    foreach toks [t2t::dget $m optToks {}] {
        lassign [t2t::opt::read $k $toks] name v
        dict set o $name $v
    }
    return $o
}

# The node of the parent of a mention: 0 for the window, "wait" when the
# parent has no node yet, "" for none.
proc t2t::resolveParent {N nodesOf pid} {
    if {$pid eq "root" || $pid eq ""} {return 0}
    if {[lindex $pid 0] eq "ref"} {
        set want [string tolower [lindex $pid 1]]
        dict for {id n} $N {
            if {[string tolower [dict get $n t]] eq $want && [isContainer [dict get $n kind]]} {return $id}
        }
        # A reference by a kind: "the toolbar" is the last node of that
        # kind, or of a mention of that kind.
        set k [kindOf [regsub {^(the|that|this) } $want ""]]
        if {$k ne ""} {
            set found ""
            dict for {id n} $N {
                if {[dict get $n kind] eq $k || [dict get $n mkind] eq $k} {set found $id}
            }
            if {$k eq "window"} {return 0}
            if {$found ne ""} {return $found}
        }
        return wait
    }
    if {![dict exists $nodesOf $pid]} {return wait}
    lindex [dict get $nodesOf $pid] 0
}

# The node of kind KIND in node pnode for a key: a new node the first
# time, the same node after.
proc t2t::wrapIn {Nv nextv pnode kind key} {
    upvar $Nv N $nextv next
    foreach c [dict get $N $pnode kids] {
        if {[dict get $N $c kind] eq $kind && [dict get $N $c mention] eq "wrap:$key"} {return $c}
    }
    set id $next; incr next
    dict set N $id [dict create kind $kind mkind $kind t "" place {} mention "wrap:$key" kids {}]
    dict with N $pnode {lappend kids $id}
    return $id
}

# The node list of node id, with the layout of its children.
proc t2t::layout {N id} {
    variable colKinds; variable rowKinds; variable fieldKinds; variable boxedKinds
    set n [dict get $N $id]
    set kind [dict get $n kind]
    # The children, with a bar for the buttons of one mention.
    set kids {}
    set inRow [expr {$kind in $rowKinds}]
    set byMention {}
    foreach c [dict get $n kids] {
        set cn [dict get $N $c]
        if {!$inRow && $kind ni {menubar menu tabs split} && ![isContainer [dict get $cn kind]]} {
            dict lappend byMention [dict get $cn mention] $c
        }
    }
    set done {}
    foreach c [dict get $n kids] {
        if {$c in $done} continue
        set cn [dict get $N $c]
        set mid [dict get $cn mention]
        set place [dict get $cn place]
        set group {}
        if {[dict exists $byMention $mid]} {set group [dict get $byMention $mid]}
        set side [expr {("left" in $place || "right" in $place) && "top" ni $place && "bottom" ni $place}]
        if {[llength $group] > 1 && $side} {
            # The nodes of one mention on a side: a column at that side.
            lappend done {*}$group
            set col [lmap b $group {layout $N $b}]
            lappend kids [list $place [make col {} $col]]
            continue
        }
        if {[dict get $cn kind] eq "button" && [llength $group] > 1} {
            lappend done {*}$group
            set bar {}
            foreach b $group {
                lappend bar [layout $N $b]
            }
            lappend kids [list [barPlace $place] [make buttons [barAlign $place] $bar]]
            continue
        }
        if {[dict get $cn kind] eq "buttons"} {set place [barPlace $place]}
        lappend kids [list $place [layout $N $c]]
    }
    # The texts of fields and boxed leaves.
    set out {}
    foreach pair $kids {
        lassign $pair place node
        lassign [parts $node] ck co cc
        set t [expr {[dict exists $co -t] ? [dict get $co -t] : ""}]
        if {$ck in $boxedKinds && $t ne ""} {
            dict unset co -t
            set node [make group [dict create -t $t] [list [make $ck $co {}]]]
        } elseif {$inRow && $ck in {scale spinbox progressbar} && $t ne ""} {
            set node [make form {} [list $node]]
        }
        lappend out [list $place $node]
    }
    set kids $out
    set opts [dict create -t [dict get $n t] -o [t2t::dget $n o {}]]
    switch -- $kind {
        window - col - group - tab {
            # The menu bar is outside the layout of the window.
            set mb {}
            set rest {}
            foreach pair $kids {
                if {[lindex $pair 1 0] eq "menubar"} {lappend mb [lindex $pair 1]} else {lappend rest $pair}
            }
            set body [concat $mb [layoutCol $rest]]
        }
        row - toolbar - buttons {
            set body [layoutRow $kids]
        }
        split {
            set first {}; set mid {}; set last {}
            foreach pair $kids {
                lassign $pair place node
                if {"top" in $place || "bottom" in $place} {dict set opts -orient v}
                if {"left" in $place || "top" in $place} {
                    lappend first $node
                } elseif {"right" in $place || "bottom" in $place} {
                    lappend last $node
                } else {
                    lappend mid $node
                }
            }
            set body [concat $first $mid $last]
        }
        default {
            set body [lmap pair $kids {lindex $pair 1}]
        }
    }
    if {$kind eq "buttons"} {set opts [dict merge $opts [barAlign [dict get $n place]]]}
    make $kind $opts $body
}

proc t2t::barPlace {place} {
    if {"bottom" in $place} {return bottom}
    if {"top" in $place} {return top}
    return {}
}
proc t2t::barAlign {place} {
    foreach a {right center left} {if {$a in $place} {return [list -align $a]}}
    return {-align left}
}

# The children of a column: the nodes at the top, the middle, and the
# nodes at the bottom. A node on the left or on the right makes a row
# with a column of the other middle nodes.
proc t2t::layoutCol {kids} {
    variable fieldKinds
    set T {}; set B {}; set L {}; set R {}; set M {}
    foreach pair $kids {
        lassign $pair place node
        set k [lindex $node 0]
        if {"top" in $place || $k eq "toolbar" && "bottom" ni $place} {
            lappend T [setPlace $node start]
        } elseif {"bottom" in $place} {
            lappend B [setPlace $node end]
        } elseif {"left" in $place} {
            lappend L [setPlace $node start]
        } elseif {"right" in $place} {
            lappend R [setPlace $node end]
        } elseif {"fill" in $place} {
            lappend M [setPlace $node fill]
        } else {
            lappend M [setPlace $node start]
        }
    }
    set M [formRuns $M]
    if {[llength $L] || [llength $R]} {
        set mid {}
        if {[llength $M] == 1} {
            set mid [list [setPlace [lindex $M 0] fill]]
        } elseif {[llength $M]} {
            set mid [list [make col {-place fill} $M]]
        }
        set row [make row {} [concat $L $mid $R]]
        if {[llength $M]} {set row [setPlace $row fill]}
        set M [list $row]
    }
    concat $T $M $B
}

# The fields with a text that follow each other go in one form.
proc t2t::formRuns {nodes} {
    variable fieldKinds
    set out {}
    set run {}
    foreach node $nodes {
        lassign [parts $node] k o
        if {$k in $fieldKinds && [dict exists $o -t] && ![dict exists $o -place]} {
            lappend run $node
            continue
        }
        if {[llength $run]} {lappend out [make form {} $run]; set run {}}
        lappend out $node
    }
    if {[llength $run]} {lappend out [make form {} $run]}
    return $out
}

# The children of a row: left, the middle, and right.
proc t2t::layoutRow {kids} {
    set A {}; set R {}
    foreach pair $kids {
        lassign $pair place node
        if {"right" in $place} {
            lappend R [setPlace $node end]
        } elseif {"fill" in $place} {
            lappend A [setPlace $node fill]
        } else {
            lappend A [setPlace $node start]
        }
    }
    concat $A $R
}

proc t2t::setPlace {node place} {
    lassign [parts $node] k o c
    dict set o -place $place
    make $k $o $c
}
