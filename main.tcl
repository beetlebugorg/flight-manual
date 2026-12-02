# SPDX-License-Identifier: MIT
#
# The start of the program flight-manual. It has no logic: lib/cli.tcl
# reads the command line, lib/build.tcl makes the site, and this script
# reads and writes the files that the result names.

set here [file dirname [info script]]
foreach f {cli url sitefile template highlight search build} {
    source [file join $here lib $f.tcl]
}

# The file access of lib/build.tcl (see the comment at its top). A path
# is relative to the folder of the site file, and a path "fm:REST" is
# the file REST of Flight Manual.
namespace eval fm::host {
    variable base .
    variable here
}
set fm::host::here $here

proc fm::host::path {p} {
    variable base
    variable here
    if {[string match fm:* $p]} { return [file join $here [string range $p 3 end]] }
    return [file join $base $p]
}

proc fm::host::read {p} {
    set f [open [path $p] r]
    fconfigure $f -encoding utf-8
    set text [::read $f]
    close $f
    return $text
}

proc fm::host::kind {p} {
    set full [path $p]
    if {[file isfile $full]} { return file }
    if {[file isdirectory $full]} { return dir }
    return ""
}

proc fm::host::files {dir} {
    set out {}
    set full [path $dir]
    if {![file isdirectory $full]} { return {} }
    foreach name [lsort [glob -nocomplain -tails -directory $full *]] {
        if {[file isdirectory [file join $full $name]]} {
            lappend out {*}[files $dir/$name]
        } else {
            lappend out $dir/$name
        }
    }
    return $out
}

# Copies a file as bytes. A copy with `file copy` from the files of the
# program (//zipfs:/app) fails in ztcl 1.0.0-beta.7 (ztcl issue 1235),
# so this reads the bytes and writes them.
proc fm::host::copy {from to} {
    set f [open $from rb]
    set data [::read $f]
    close $f
    set f [open $to wb]
    puts -nonewline $f $data
    close $f
}

proc fm::host::io {op args} {
    tailcall $op {*}$args
}

proc fm::host::build {site out} {
    variable base
    set base [file dirname $site]
    set f [open $site r]
    fconfigure $f -encoding utf-8
    set text [::read $f]
    close $f
    set r [fm::build::site $text fm::host::io [file tail $site]]
    foreach {name html} [dict get $r write] {
        set dest [file join $out $name]
        file mkdir [file dirname $dest]
        set f [open $dest w]
        fconfigure $f -encoding utf-8 -translation lf
        puts -nonewline $f $html
        close $f
    }
    foreach {src name} [dict get $r copy] {
        set dest [file join $out $name]
        file mkdir [file dirname $dest]
        copy [path $src] $dest
    }
    return "built [llength [dict get $r pages]] pages into $out"
}

set r [fm::cli::parse $argv]
switch -- [dict get $r do] {
    help - version {
        puts [dict get $r text]
    }
    build {
        set site [dict get $r site]
        if {![file isfile $site]} {
            puts stderr "flight-manual: no site file $site"
            exit 2
        }
        if {[catch {fm::host::build $site [dict get $r out]} msg opts]} {
            if {[lindex [dict get $opts -errorcode] 0] ne "FM"} {
                return -options $opts $msg
            }
            foreach line [split $msg \n] { puts stderr "flight-manual: $line" }
            exit 1
        }
        puts $msg
    }
    error {
        puts stderr "flight-manual: [dict get $r text]"
        exit 2
    }
}
