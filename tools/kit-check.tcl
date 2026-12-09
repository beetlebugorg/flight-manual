# SPDX-License-Identifier: MIT
#
# Checks that the copy of the beetlebug site kit in style/kit/ is the
# kit of https://beetlebug.org/kit/ (issue 64). For each file of the
# copy, it reads the file of the kit, and prints one line when they
# differ: the line names the two versions. A file of the kit with a
# version line at the top, such as "version 1.2.0", gives its version.
# Until the kit has one, the version is the start of the SHA-256 of the
# file.
#
# The copy can change the kit in local blocks: the lines from
# "local: start" to "local: end", in a comment. A local block matches
# any lines of the kit at its place, so the lines outside the blocks
# must be the lines of the kit, in order.
#
# The exit code is 1 when a file differs. An error of the network is a
# warning on the standard error, with the exit code 0.
#
#   ztcl --net any --allow file,channels,socket,package --tclsh tools/kit-check.tcl ?-dir DIR? ?-url URL?
#
# DIR is style/kit, and URL https://beetlebug.org/kit/. The procs are in
# lib/kitcheck.tcl.

source [file join [file dirname [info script]] .. lib kitcheck.tcl]

proc fm::kitcheck::main {argv} {
    variable files
    set use "usage: kit-check.tcl ?-dir DIR? ?-url URL?"
    if {[lindex $argv 0] in {-h --help}} {
        puts $use
        exit 0
    }
    set root [file dirname [file dirname [file normalize [info script]]]]
    set opts [dict create -dir [file join $root style kit] -url https://beetlebug.org/kit/]
    if {[llength $argv] % 2} {
        puts stderr $use
        exit 2
    }
    foreach {k v} $argv {
        if {![dict exists $opts $k]} {
            puts stderr "kit-check.tcl: unknown flag $k"
            puts stderr $use
            exit 2
        }
        dict set opts $k $v
    }
    set bad 0
    foreach name $files {
        set path [file join [dict get $opts -dir] $name]
        # The path from the top of the repository, when it is in it.
        set show $path
        if {[string first $root/ [file normalize $path]] == 0} {
            set show [string range [file normalize $path] [string length $root/] end]
        }
        set url [string trimright [dict get $opts -url] /]/$name
        if {[catch {get $url} kit]} {
            puts stderr "kit-check.tcl: warning: $kit"
            continue
        }
        set line [compare $show [slurp $path] $url $kit]
        if {$line ne ""} {
            puts $line
            set bad 1
        } else {
            puts "$show: the copy is the kit ([version $kit])"
        }
    }
    exit $bad
}

fm::kitcheck::main $argv
