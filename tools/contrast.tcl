# SPDX-License-Identifier: MIT
#
# Checks the contrast of the colors of each style sheet of the command
# line (lib/contrast.tcl), and prints each pair that is below its least
# ratio. The exit code is 1 when one pair is low.
#
#   ztcl --allow file,channels --tclsh tools/contrast.tcl styles/modern/site.css

source [file join [file dirname [info script]] .. lib contrast.tcl]

set low 0
set count 0
foreach path $argv {
    set f [open $path r]
    set css [read $f]
    close $f
    foreach m [fm::contrast::labelfaults $css $path] {
        puts $m
        set low 1
    }
    foreach row [fm::contrast::check $css] {
        lassign $row theme fg bg r min state
        incr count
        if {$state eq "low"} {
            puts "$path: $theme: --$fg on --$bg is $r to 1: must be $min to 1 or more"
            set low 1
        }
    }
}
puts "checked $count pairs of colors"
exit $low
