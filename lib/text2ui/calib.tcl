# SPDX-License-Identifier: MIT
#
# The calibration of the confidence of text to UI: the shown percent is
# the measured accuracy at that score. "text2ui.tcl calib" runs the
# search on requests that no test reads (the dev set and fuzz requests
# with their own seed), puts each result in a bin of its confidence, and
# writes the accuracy of each bin, made monotonic, into this file.
# t2u::calibrate maps a confidence to the accuracy of its bin.

namespace eval t2u {
    # {lowest confidence of the bin, accuracy}, from the lowest bin.
    variable calib {{0.0 0.381} {0.5 0.467} {0.7 0.500} {0.95 0.725} {0.99 0.854} {0.999 0.928}}
}

proc t2u::calibrate {conf} {
    variable calib
    if {![llength $calib]} {return $conf}
    set acc [lindex $calib 0 1]
    foreach b $calib {
        lassign $b lo a
        if {$conf >= $lo} {set acc $a}
    }
    return $acc
}
