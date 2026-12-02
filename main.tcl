# SPDX-License-Identifier: MIT
#
# The start of the program flight-manual. It has no logic: lib/cli.tcl
# reads the command line, lib/build.tcl makes the site, and this script
# reads and writes the files that the result names.

set here [file dirname [info script]]
foreach f {cli url sitefile template highlight search plugin contrast checks build} {
    source [file join $here lib $f.tcl]
}

# The file access of lib/build.tcl (see the comment at its top). A path
# is relative to the source folder (base), a path "site:REST" to the
# folder of the site file, and a path "fm:REST" is the file REST of
# Flight Manual.
namespace eval fm::host {
    variable base .
    variable sitedir .
    variable here
}
set fm::host::here $here

proc fm::host::path {p} {
    variable base
    variable here
    variable sitedir
    if {[string match fm:* $p]} { return [file join $here [string range $p 3 end]] }
    if {[string match site:* $p]} { return [file join $sitedir [string range $p 5 end]] }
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

# A path of a plugin: a path in the source folder with no "..", and no
# "fm:" or "site:" at its start.
proc fm::host::plugpath {p} {
    set n [fm::url::norm $p]
    if {[string match ..* $n] || [string match /* $p] || [regexp {^[a-z]+:} $p]} {
        return -code error "a plugin reads only the files of the source folder: $p"
    }
    return $n
}

# A plugin: a safe child interpreter. With the capability file of the
# key allow, it has fm::read, fm::files, and fm::kind, for the files of
# the source folder.
proc fm::host::plugin {name text allow} {
    set c [interp create -safe]
    $c eval {namespace eval fm {}}
    if {"file" in $allow} {
        interp alias $c fm::read {} fm::host::plugread
        interp alias $c fm::files {} fm::host::plugfiles
        interp alias $c fm::kind {} fm::host::plugkind
    }
    if {[catch {$c eval $text} msg]} {
        return -code error -errorcode {FM PLUGIN} "[string range $name 5 end]: $msg"
    }
    return [list interp eval $c]
}
proc fm::host::plugread {p} { read [plugpath $p] }
proc fm::host::plugfiles {p} { files [plugpath $p] }
proc fm::host::plugkind {p} { kind [plugpath $p] }

proc fm::host::io {op args} {
    tailcall $op {*}$args
}

proc fm::host::build {site out root strict} {
    variable base
    variable sitedir
    set sitedir [file dirname $site]
    set base [expr {$root eq "" ? $sitedir : $root}]
    set f [open $site r]
    fconfigure $f -encoding utf-8
    set text [::read $f]
    close $f
    set r [fm::build::site $text fm::host::io [file tail $site] $strict]
    foreach w [dict get $r warnings] { puts stderr "flight-manual: warning: $w" }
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
    set n [llength [dict get $r warnings]]
    set w [expr {$n == 1 ? "1 warning" : "$n warnings"}]
    return "built [llength [dict get $r pages]] pages into $out[expr {$n ? ", with $w" : ""}]"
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
        if {[catch {fm::host::build $site [dict get $r out] [dict get $r root] [dict get $r strict]} msg opts]} {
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
