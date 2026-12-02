# SPDX-License-Identifier: MIT
#
# The code that the tests share: the files of lib/, and a fake of the
# file access of a build (see the top of lib/build.tcl). The files of a
# fake site are a dict of paths and their text.

foreach f {cli url sitefile template highlight search build} {
    source [file join [file dirname [info script]] .. lib $f.tcl]
}

namespace eval fake {
    variable fs {}
    # The built-in style modern of the fake: a page template with the
    # rules of the design, and a style sheet.
    variable modern {
        fm:styles/modern/page.html {<a class="skip" href="#content">Skip</a>
<nav aria-label="Pages">{{nav}}</nav>
<main id="content">{{content}}</main>}
        fm:styles/modern/site.css {body {}}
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
    switch -- $op {
        read { return [dict get $fs $p] }
        kind {
            if {[dict exists $fs $p]} { return file }
            foreach k [dict keys $fs] { if {[string match $p/* $k]} { return dir } }
            return ""
        }
        files {
            return [lsort [lmap k [dict keys $fs] { if {[string match $p/* $k]} { set k } else continue }]]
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
