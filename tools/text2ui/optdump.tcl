# SPDX-License-Identifier: MIT
#
# The options of each widget command of ztk, with the default of each:
# run it in ztk ("ztk --headless tools/text2ui/optdump.tcl"). It writes
# optdump.txt, the source of the option table (text2ui.tcl options).

set out {}
foreach {k cmd} {button button label label ttk::button ttk::button ttk::label ttk::label entry entry ttk::entry ttk::entry text text spinbox spinbox ttk::spinbox ttk::spinbox checkbutton checkbutton ttk::checkbutton ttk::checkbutton radiobutton radiobutton ttk::radiobutton ttk::radiobutton ttk::combobox ttk::combobox listbox listbox scale scale ttk::scale ttk::scale ttk::progressbar ttk::progressbar labelframe labelframe ttk::labelframe ttk::labelframe frame frame ttk::frame ttk::frame ttk::separator ttk::separator} {
  set w .x[incr n]
  if {[catch {$cmd $w} e]} {lappend out "$k ERR $e"; continue}
  set l {}
  foreach o [$w configure] {if {[llength $o] == 5} {lappend l [list [lindex $o 0] [lindex $o 3]]}}
  lappend out [list $k $l]
}
set f [open [file join [file dirname [info script]] optdump.txt] w]; puts $f [join $out \n]; close $f
exit
