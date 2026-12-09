# SPDX-License-Identifier: MIT
#
# Compares a repository with the shared file set of templates/repo/
# (issue 63). It prints one line for each problem, and exits 1 when it
# finds one:
#
# - Each file of the template is in the repository. settings.md is not:
#   it gives the settings of the repository on GitHub.
# - The text of each shared part, between the lines "shared: start" and
#   "shared: end", is the text of the template. {NAME}, {REPO}, and
#   {LICENSE} of the template match any text, and the same text in each
#   file: the first match gives the value.
# - CHANGELOG.md starts with "# Changelog" and "## Unreleased", and each
#   other heading of level 2 has the form "## vX.Y.Z (YYYY-MM-DD)".
# - With -github OWNER/REPO, the settings of the repository are the
#   settings of settings.md. It runs `gh repo view`, which reads the
#   token of GH_TOKEN or of `gh auth login`.
#
#   ztcl --allow file,channels,exec,env --tclsh tools/repo-check.tcl ROOT ?-template DIR? ?-github OWNER/REPO?
#
# The procs of the compare are in lib/repocheck.tcl.

package require ztcl::json
source [file join [file dirname [info script]] .. lib repocheck.tcl]

# The files under DIR as a dict of each path, relative to DIR, and its
# text. ONLY is a list of relative paths to read: with no list, each
# file under DIR.
proc fm::repocheck::load {dir {only ""}} {
    set out {}
    if {$only ne ""} {
        foreach p $only {
            set full [file join $dir $p]
            if {[file isfile $full]} { dict set out $p [slurp $full] }
        }
        return $out
    }
    set todo [list ""]
    while {[llength $todo]} {
        set todo [lassign $todo rel]
        set d [file join $dir $rel]
        foreach f [lsort [concat [glob -nocomplain -directory $d -types f *] [glob -nocomplain -directory $d -types {f hidden} *]]] {
            dict set out [string trimleft [file join $rel [file tail $f]] /] [slurp $f]
        }
        foreach f [lsort [concat [glob -nocomplain -directory $d -types d *] [glob -nocomplain -directory $d -types {d hidden} *]]] {
            if {[file tail $f] in {. ..}} { continue }
            lappend todo [string trimleft [file join $rel [file tail $f]] /]
        }
    }
    return $out
}

proc fm::repocheck::slurp {path} {
    set f [open $path r]
    fconfigure $f -encoding utf-8
    set text [read $f]
    close $f
    return $text
}

proc fm::repocheck::main {argv} {
    set use "usage: repo-check.tcl ROOT ?-template DIR? ?-github OWNER/REPO?"
    if {[lindex $argv 0] in {-h --help}} {
        puts $use
        exit 0
    }
    set root [lindex $argv 0]
    set opts [dict create -template [file join [file dirname [info script]] .. templates repo] -github ""]
    foreach {k v} [lrange $argv 1 end] {
        if {![dict exists $opts $k]} {
            puts stderr "repo-check.tcl: unknown flag $k"
            puts stderr $use
            exit 2
        }
        if {$v eq ""} {
            puts stderr "repo-check.tcl: $k needs a value"
            exit 2
        }
        dict set opts $k $v
    }
    if {$root eq "" || [string match -* $root] || ![file isdirectory $root]} {
        puts stderr $use
        exit 2
    }
    set template [load [dict get $opts -template]]
    set problems [check $template [load $root [dict keys $template]]]
    if {[dict get $opts -github] ne ""} {
        set want [wanted [dict get $template settings.md]]
        if {[catch {exec gh repo view [dict get $opts -github] --json [join [dict keys $want] ,]} json]} {
            lappend problems "settings: gh repo view failed: [lindex [split $json \n] 0]"
        } else {
            lappend problems {*}[settings $want [ztcl::json::parse $json]]
        }
    }
    foreach p $problems { puts $p }
    if {[llength $problems]} { exit 1 }
    puts "$root has the shared files of the template"
}

fm::repocheck::main $argv
