# SPDX-License-Identifier: MIT
#
# The lamplighter of "Make a widget" (web/text2ui/make.tcl). The widget
# shows at once, in full light. The lamplighter has a strip of his own
# under the widgets: a canvas that the packer puts first, at the bottom
# of the window, so the widgets never go under him. The strip is 40
# pixels high or more: it grows up to the bottom of the widgets. There he hangs
# about: small steps and a look to each side, at a slow random pace from
# a fixed seed. After each change of the widget (a new request, a chip,
# an edit of the code), he waits a moment, walks under the widget, and
# touches it with his lamp: a small glow at the edge of the widget.
# Then he walks back to his spot. web/text2ui/live.js runs this script
# in the ztk window of each new widget, after the code of the widget,
# and then calls:
#
#   t2u_lamp::show CALM
#
# With CALM 1 (prefers-reduced-motion) he stands still at his spot, and
# there is no walk and no touch. t2u_lamp::touches counts the touches.
#
# The lamplighter is the hero of the game Lamplighter, drawn as on the
# 404 page of the site (kit/lamp404/lamp404.tcl of beetlebugorg.github.io).
# The MIT license of Flight Manual covers this code. It gives no right to
# the lamplighter: the character (its name, its look, and its story) is
# Copyright (C) 2026 Jeremy Collins, all rights reserved. See
# https://beetlebug.org/ztk/mascot/ for the rules of its use.

namespace eval t2u_lamp {
    # The colors of the game.
    variable ink {cloak #4a86a8 face #f2d2ac hat #1a1426 pole #c8b088 flame #ff9a3c gold #ffd27a}
    variable k 1.2
    # The height of his strip, the place of the ground in it, his spot,
    # the box of the widgets in the coords of the strip, and where he is.
    variable strip 40
    variable st {}
    variable touches 0
    variable seed 7
    # The count of the calls of show: an old idle loop stops.
    variable gen 0
}

# The box of the widgets of the window: x0 y0 x1 y1.
proc t2u_lamp::box {} {
    set x0 1e9; set y0 1e9; set x1 0; set y1 0
    foreach w [winfo children .] {
        if {$w eq ".t2u_lamp" || ![winfo ismapped $w]} continue
        set x [winfo x $w]; set y [winfo y $w]
        set x0 [expr {min($x0, $x)}]; set y0 [expr {min($y0, $y)}]
        set x1 [expr {max($x1, $x + [winfo width $w])}]
        set y1 [expr {max($y1, $y + [winfo height $w])}]
    }
    if {$x1 == 0} { return {0 0 0 0} }
    list $x0 $y0 $x1 $y1
}

# A random number in 0..1 from a fixed seed (xorshift), so the walk of
# the idle time is the same at each load.
proc t2u_lamp::rand {} {
    variable seed
    set x $seed
    set x [expr {($x ^ ($x << 13)) & 0xffffffff}]
    set x [expr {$x ^ ($x >> 17)}]
    set x [expr {($x ^ ($x << 5)) & 0xffffffff}]
    set seed $x
    expr {$x / 4294967296.0}
}

proc t2u_lamp::show {calm} {
    variable st
    variable k
    variable strip
    catch {destroy .t2u_lamp}
    ztk::style add {#t2u_lamp { background: transparent; }}
    canvas .t2u_lamp -highlightthickness 0 -bd 0 -height $strip
    # First in the order of the packer: the strip gets the bottom of the
    # window, and the widgets get the space above it.
    set first [lindex [pack slaves .] 0]
    if {$first ne "" && $first ne ".t2u_lamp"} {
        pack .t2u_lamp -side bottom -fill x -before $first
    } else {
        pack .t2u_lamp -side bottom -fill x
    }
    update idletasks
    # The strip grows up to the widgets, so his lamp reaches their edge.
    lassign [box] x0 y0 x1 y1
    set h [expr {max($strip, [winfo height .] - ($y1 - $y0) - 10)}]
    .t2u_lamp configure -height $h
    update idletasks
    lassign [box] x0 y0 x1 y1
    set home [expr {12 * $k}]
    set st [dict create W [winfo width .t2u_lamp] ground [expr {$h - 3}] \
        mid [expr {$x0 < $x1 ? ($x0 + $x1) / 2.0 : $home}] home $home x $home busy 0]
    makeHero
    pose $home down 0
    if {$calm} return
    after 700 t2u_lamp::touch
    variable gen
    after 2500 [list t2u_lamp::idle [incr gen]]
}

# The touch: he walks under the widget, raises the lamp to its edge, the
# glow comes and goes, and he walks back to his spot.
proc t2u_lamp::touch {} {
    variable st
    variable k
    if {![winfo exists .t2u_lamp]} return
    dict set st busy 1
    set mid [dict get $st mid]
    set x [expr {max(14, $mid - 8 * $k)}]
    set ms [expr {int(abs($x - [dict get $st x]) * 9) + 200}]
    move $x down 0 $ms [list t2u_lamp::move $x up 0 180 t2u_lamp::glow]
}

proc t2u_lamp::glow {} {
    variable st
    variable touches
    if {![winfo exists .t2u_lamp]} return
    incr touches
    ztk::animate {.t2u_lamp glow} -fill #ffd27ad0 -duration 160 -easing ease-out
    after 180 {
        if {[winfo exists .t2u_lamp]} {
            ztk::animate {.t2u_lamp glow} -fill #ffd27a00 -duration 420 -easing ease-in
            after 440 t2u_lamp::back
        }
    }
}

proc t2u_lamp::back {} {
    variable st
    set x [dict get $st x]
    move $x down 0 180 [list t2u_lamp::move [dict get $st home] down 0 \
        [expr {int(abs($x - [dict get $st home]) * 9) + 200}] {dict set ::t2u_lamp::st busy 0}]
}

# The idle time: a small step, or a look to one side, every 1.5 to 4 s.
proc t2u_lamp::idle {g} {
    variable st
    variable k
    variable gen
    if {![winfo exists .t2u_lamp] || $g != $gen} return
    if {![dict get $st busy]} {
        set r [rand]
        set home [dict get $st home]
        if {$r < 0.5} {
            set x [expr {max(8 * $k, min($home + 14 * $k, [dict get $st x] + ([rand] < 0.5 ? -1 : 1) * (2 + 4 * [rand]) * $k))}]
            move $x down 0 [expr {int(300 + 300 * [rand])}] {}
        } else {
            set look [expr {$r < 0.75 ? -1 : 1}]
            move [dict get $st x] down $look 260 [list after 900 [list t2u_lamp::move [dict get $st x] down 0 260 {}]]
        }
    }
    after [expr {int(1500 + 2500 * [rand])}] [list t2u_lamp::idle $g]
}

proc t2u_lamp::makeHero {} {
    variable ink
    variable st
    variable k
    set c .t2u_lamp
    # The glow of the lamp at the edge of the widget, over his strip.
    set gx [dict get $st mid]
    $c create oval [expr {$gx - 34}] -14 [expr {$gx + 34}] 14 -width 0 -fill [dict get $ink gold]00 -tags glow
    $c create rectangle 0 0 1 1 -width 0 -fill [dict get $ink cloak] -tags {hero hcloak}
    $c create rectangle 0 0 1 1 -width 0 -fill [dict get $ink face] -tags {hero hface}
    $c create rectangle 0 0 1 1 -width 0 -fill [dict get $ink hat] -tags {hero hhat}
    $c create line 0 0 1 1 -fill [dict get $ink pole] -width 3 -tags {hero hpole}
    $c create oval 0 0 1 1 -width 0 -fill [dict get $ink flame] -tags {hero hflame}
    $c create oval 0 0 1 1 -width 0 -fill [dict get $ink gold] -tags {hero hcore}
}

# The coords of each part of the hero at X, as in the proc draw of the
# game: a cloak, a face, a hat, and a pole with a flame. With POLE up,
# the lamp is at the top edge of the strip, under the middle of the
# widget. LOOK -1 or 1 tips the pole to one side: he looks around.
proc t2u_lamp::coords {x pole look} {
    variable st
    variable k
    set y [dict get $st ground]
    set w [expr {6.5 * $k}]; set hh [expr {19 * $k}]
    if {$pole eq "up"} {
        set px [dict get $st mid]; set py [expr {3 * $k}]
    } else {
        set px [expr {$x + (7 + 5 * $look) * $k}]; set py [expr {$y - $hh - 4 * $k}]
    }
    set fl [expr {2.6 * $k}]
    dict create \
        hcloak [list [expr {$x - $w}] [expr {$y - $hh * 0.72}] [expr {$x + $w}] $y] \
        hface [list [expr {$x - $w * 0.7}] [expr {$y - $hh}] [expr {$x + $w * 0.7}] [expr {$y - $hh * 0.68}]] \
        hhat [list [expr {$x - $w - $k}] [expr {$y - $hh - 2 * $k}] [expr {$x + $w + $k}] [expr {$y - $hh}]] \
        hpole [list [expr {$x + 3 * $k}] [expr {$y - 4 * $k}] $px $py] \
        hflame [list [expr {$px - $fl - $k}] [expr {$py - $fl - 3 * $k}] [expr {$px + $fl + $k}] [expr {$py + $fl}]] \
        hcore [list [expr {$px - 1.2 * $k}] [expr {$py - 2 * $k}] [expr {$px + 1.2 * $k}] [expr {$py + $k}]]
}

proc t2u_lamp::pose {x pole look} {
    variable st
    dict set st x $x
    dict for {tag xy} [coords $x $pole $look] { .t2u_lamp coords $tag {*}$xy }
}

# Moves the hero to X with the pole POLE and the look LOOK in MS, on the
# clock of ztk::animate, then runs THEN.
proc t2u_lamp::move {x pole look ms then} {
    variable st
    if {![winfo exists .t2u_lamp]} return
    dict set st x $x
    dict for {tag xy} [coords $x $pole $look] {
        ztk::animate [list .t2u_lamp $tag] -coords $xy -duration $ms -easing ease-in-out
    }
    if {$then ne ""} {after [expr {$ms + 20}] $then}
}
