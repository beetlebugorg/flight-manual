# SPDX-License-Identifier: MIT
#
# The code that the tests share: the files of lib/, and a fake of the
# file access of a build (see the top of lib/build.tcl). The files of a
# fake site are a dict of paths and their text.

foreach f {cli url sitefile template highlight reference search meaning plugin contrast checks pdf build serve} {
    source [file join [file dirname [info script]] .. lib $f.tcl]
}

namespace eval fake {
    variable fs {}
    variable count 0
    # The built-in style modern of the fake: a page template with the
    # rules of the design, and a style sheet.
    variable modern {
        fm:styles/modern/page.html {<a class="skip" href="#content">Skip</a>
<nav aria-label="Pages">{{nav}}</nav>
<main id="content">{{content}}</main>}
        fm:styles/modern/site.css {body {}}
        fm:web/anchor.css {a.anchor {}}
    }
}

# Sets the files of the fake site.
proc fake::site {files} {
    variable fs
    variable modern
    set fs [dict merge $modern $files]
}

proc fake::io {op args} {
    variable fs
    set p [lindex $args 0]
    if {[string match site:* $p]} { set p [string range $p 5 end] }
    switch -- $op {
        read - bytes { return [dict get $fs $p] }
        kind {
            if {[dict exists $fs $p]} { return file }
            foreach k [dict keys $fs] { if {[string match $p/* $k]} { return dir } }
            return ""
        }
        files {
            set pre [expr {[string match site:* [lindex $args 0]] ? "site:" : ""}]
            return [lsort [lmap k [dict keys $fs] { if {[string match $p/* $k]} { string cat $pre $k } else continue }]]
        }
        plugin {
            # A plugin runs in a namespace of its own, with the aliases
            # fm::read and fm::files of the capability file, and
            # fm::searchparts.
            lassign $args name text allow
            set ns ::fake::plugin[incr ::fake::count]
            namespace eval ${ns}::fm {}
            proc ${ns}::fm::searchparts {root} { fm::build::searchparts $root }
            if {"file" in $allow} {
                proc ${ns}::fm::read {p} { fake::io read $p }
                proc ${ns}::fm::files {p} { fake::io files $p }
            }
            namespace eval $ns $text
            return [list namespace eval $ns]
        }
    }
}

# Builds the fake site with the site file TEXT, and gives the result or
# the error text.
proc fake::build {text} {
    if {[catch {fm::build::site $text fake::io} r]} { return "error: $r" }
    return $r
}

# The text of the output file NAME of a build result R.
proc fake::out {r name} {
    dict get [dict get $r write] $name
}
