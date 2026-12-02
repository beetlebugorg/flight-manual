# SPDX-License-Identifier: MIT
#
# The start of the program flight-manual. It has no logic: lib/cli.tcl
# reads the command line, and this script prints what the result says.

source [file join [file dirname [info script]] lib cli.tcl]

set r [fm::cli::parse $argv]
switch -- [dict get $r do] {
    help - version {
        puts [dict get $r text]
    }
    error {
        puts stderr "flight-manual: [dict get $r text]"
        exit 2
    }
}
