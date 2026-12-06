# SPDX-License-Identifier: MIT
#
# The check of the lamplighter of "Make a widget" (web/text2ui/lamp.tcl),
# in ztk: "ztk --headless tests/lamp-check.tcl". For each widget code, as
# live.js runs it in a window of 260 by 170: his strip never overlaps
# the box of the widgets, and he touches the widget one time. It prints
# one line for each code and "lamp-check ok" or "lamp-check FAILED".
set dir [file dirname [file normalize [info script]]]
set codes {
    {ttk::button .w1 -text Go
pack .w1 -side top -padx 8 -pady 4}
    {ttk::label .w1 -text Name
ttk::entry .w2 -width 30
pack .w1 .w2 -side left -padx 8 -pady 4}
    {text .w1 -width 30 -height 12
pack .w1 -side top -padx 8 -pady 4}
}
set ::fails 0
proc check {i} {
    global codes dir
    foreach w [winfo children .] {destroy $w}
    if {$i >= [llength $codes]} {
        puts [expr {$::fails ? "lamp-check FAILED" : "lamp-check ok"}]
        exit $::fails
    }
    wm geometry . 260x170
    uplevel #0 [lindex $codes $i]
    set t2u_lamp::touches 0
    t2u_lamp::show 0
    after 4000 [list report $i]
}
proc report {i} {
    update idletasks
    lassign [t2u_lamp::box] x0 y0 x1 y1
    set sy [winfo y .t2u_lamp]
    set over [expr {$y1 > $sy}]
    set ok [expr {!$over && $t2u_lamp::touches == 1}]
    if {!$ok} {incr ::fails}
    puts "code $i: widgets y $y0..$y1, strip from y $sy, touches $t2u_lamp::touches: [expr {$ok ? "ok" : "FAILED"}]"
    check [expr {$i + 1}]
}
source [file join $dir .. web text2ui lamp.tcl]
check 0
