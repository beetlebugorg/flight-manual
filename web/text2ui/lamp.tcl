# SPDX-License-Identifier: MIT
#
# The lamplighter of "Make a widget" (web/text2ui/make.tcl). After Enter
# on a request, the widget waits in the dark. The lamplighter walks in,
# raises his pole to the widget, and lights it: the night fades, with
# the warm glow of the lamp. Then he walks off. web/text2ui/live.js runs
# this script in the ztk window of the widget, after the code of the
# widget, and then calls:
#
#   t2u_lamp::show MODE CALM
#
# MODE is dark (the widget unlit, before Enter, with the lamplighter at
# the left edge), go (the scene, about
# 1.4 s), or lit (no scene). With CALM 1 (prefers-reduced-motion) there
# is no walk: he stands beside the widget, and the night fades in 0.25 s.
# A click or a key ends the scene at once. The scene draws on a canvas
# with a clear background over the whole window, so the window keeps its
# size, and the canvas goes away at the end, so the widget gets the
# pointer again.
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
    variable night #0b0a1a
    variable k 1.8
    # The box of the widgets, the ground, and the place where he stands.
    variable st {}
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

proc t2u_lamp::show {mode calm} {
    variable night
    variable st
    variable k
    catch {destroy .t2u_lamp}
    if {$mode eq "lit"} return
    update idletasks
    ztk::style add {#t2u_lamp { background: transparent; }}
    canvas .t2u_lamp -highlightthickness 0 -bd 0
    place .t2u_lamp -x 0 -y 0 -relwidth 1 -relheight 1
    raise .t2u_lamp
    update idletasks
    set W [winfo width .]; set H [winfo height .]
    set c .t2u_lamp
    $c create rectangle -2 -2 [expr {$W + 2}] [expr {$H + 2}] -width 0 -fill ${night}d0 -tags night
    lassign [box] x0 y0 x1 y1
    set ground [expr {min($H - 6, $y1 + 30 * $k)}]
    set stand [expr {max(12 * $k, $x0 - 12 * $k)}]
    set st [dict create W $W x0 $x0 y0 $y0 x1 $x1 y1 $y1 ground $ground]
    makeHero
    # In the dark, the canvas stays, and the lamplighter waits at the left
    # edge with his pole down: Enter or a click on the box lights it.
    if {$mode eq "dark"} {
        pose [expr {9 * $k}] down
        return
    }
    bind $c <Button-1> t2u_lamp::finish
    bind all <Key> t2u_lamp::finish
    focus $c
    # The phases run on the clock of ztk::animate, so the scene takes the
    # same time at each frame rate.
    if {$calm} {
        # No walk: he stands beside the widget with the pole up, and the
        # night fades in 0.25 s.
        ztk::animate reduce 0
        pose $stand up
        after 150 {t2u_lamp::lightUp 250 1}
    } else {
        pose [expr {-14 * $k}] down
        move $stand down 450 {t2u_lamp::move [dict get $t2u_lamp::st stand] up 200 {t2u_lamp::lightUp 350 0}}
        dict set st stand $stand
    }
}

# The night fades and the glow of the lamp comes and goes. Then he walks
# off at the right, or stands for a moment when CALM.
proc t2u_lamp::lightUp {ms calm} {
    variable st
    variable k
    if {![winfo exists .t2u_lamp]} return
    ztk::animate {.t2u_lamp night} -fill #0b0a1a00 -duration $ms -easing ease-out
    ztk::animate {.t2u_lamp glow} -fill #ffd27a90 -duration [expr {$ms / 2}] -easing ease-out \
        -command [list ztk::animate {.t2u_lamp glow} -fill #ffd27a00 -duration 500 -easing ease-in]
    if {$calm} {
        after [expr {$ms + 900}] t2u_lamp::finish
    } else {
        after $ms [list t2u_lamp::move [expr {[dict get $st W] + 16 * $k}] down 400 t2u_lamp::finish]
    }
}

proc t2u_lamp::makeHero {} {
    variable ink
    set c .t2u_lamp
    $c create oval 0 0 1 1 -width 0 -fill [dict get $ink gold]00 -tags glow
    $c create rectangle 0 0 1 1 -width 0 -fill [dict get $ink cloak] -tags {hero hcloak}
    $c create rectangle 0 0 1 1 -width 0 -fill [dict get $ink face] -tags {hero hface}
    $c create rectangle 0 0 1 1 -width 0 -fill [dict get $ink hat] -tags {hero hhat}
    $c create line 0 0 1 1 -fill [dict get $ink pole] -width 4 -tags {hero hpole}
    $c create oval 0 0 1 1 -width 0 -fill [dict get $ink flame] -tags {hero hflame}
    $c create oval 0 0 1 1 -width 0 -fill [dict get $ink gold] -tags {hero hcore}
    # The glow of the lamp around the widget.
    variable st
    dict with st {}
    set gx [expr {($x0 + $x1) / 2.0}]; set gy [expr {($y0 + $y1) / 2.0}]
    set rx [expr {($x1 - $x0) / 2.0 + 24}]; set ry [expr {($y1 - $y0) / 2.0 + 18}]
    $c coords glow [expr {$gx - $rx}] [expr {$gy - $ry}] [expr {$gx + $rx}] [expr {$gy + $ry}]
}

# The coords of each part of the hero at X, as in the proc draw of the
# game: a cloak, a face, a hat, and a pole with a flame. With POLE up,
# the pole points at the corner of the widget.
proc t2u_lamp::coords {x pole} {
    variable st
    variable k
    dict with st {}
    set y $ground
    set w [expr {6.5 * $k}]; set hh [expr {19 * $k}]
    if {$pole eq "up"} {
        set px [expr {$x0 + 2 * $k}]; set py [expr {$y0 + 2 * $k}]
    } else {
        set px [expr {$x + 7 * $k}]; set py [expr {$y - $hh - 6 * $k}]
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

proc t2u_lamp::pose {x pole} {
    dict for {tag xy} [coords $x $pole] { .t2u_lamp coords $tag {*}$xy }
}

# Moves the hero to X with the pole POLE in MS, then runs THEN.
proc t2u_lamp::move {x pole ms then} {
    if {![winfo exists .t2u_lamp]} return
    set first 1
    dict for {tag xy} [coords $x $pole] {
        if {$first} {
            ztk::animate [list .t2u_lamp $tag] -coords $xy -duration $ms -easing linear -command $then
            set first 0
        } else {
            ztk::animate [list .t2u_lamp $tag] -coords $xy -duration $ms -easing linear
        }
    }
}

# The end of the scene: the widget is lit, and the canvas goes.
proc t2u_lamp::finish {} {
    catch {bind all <Key> {}}
    catch {destroy .t2u_lamp}
}
