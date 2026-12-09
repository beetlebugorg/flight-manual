# SPDX-License-Identifier: MIT
#
# The check of the copy of the beetlebug site kit (issue 64), with no
# access to the host but the fetch of `get`. tools/kit-check.tcl runs
# it on style/kit/. The copy can change the kit in local blocks: the
# lines from "local: start" to "local: end", in a comment. A local block
# matches any lines of the kit at its place, so the lines outside the
# blocks must be the lines of the kit, in order.

package require ztcl::crypto

namespace eval fm::kitcheck {
    variable files {bb.css bb.js}
}

# The lines of TEXT, with no carriage return.
proc fm::kitcheck::lines {text} {
    split [string map {\r ""} [string trimright $text \n]] \n
}

# The parts of the copy COPY: a list of the runs of lines outside the
# local blocks, in order. A local block is the empty run between them.
proc fm::kitcheck::runs {copy} {
    set out {}
    set run {}
    set in 0
    foreach line [lines $copy] {
        if {[string match "*local: start*" $line]} {
            lappend out $run
            set run {}
            set in 1
        } elseif {[string match "*local: end*" $line]} {
            set in 0
        } elseif {!$in} {
            lappend run $line
        }
    }
    lappend out $run
    return $out
}

# The index in the list HAY of the first place at or after FROM where
# the list NEEDLE starts, or -1.
proc fm::kitcheck::find {hay needle from} {
    set n [llength $needle]
    for {set i $from} {$i + $n <= [llength $hay]} {incr i} {
        if {[lrange $hay $i [expr {$i + $n - 1}]] eq $needle} { return $i }
    }
    return -1
}

# Whether the copy COPY is the kit KIT, with each local block of the
# copy as any lines of the kit: 0 or 1, and the number of the first line
# of the kit that does not match, or 0.
proc fm::kitcheck::same {copy kit} {
    set k [lines $kit]
    set runs [runs $copy]
    set first [lindex $runs 0]
    set at [llength $first]
    if {[lrange $k 0 [expr {$at - 1}]] ne $first} {
        return [list 0 [miss $first $k 0]]
    }
    set rest [lrange $runs 1 end]
    foreach run $rest i [lsearch -all $rest *] {
        if {$i == [llength $rest] - 1} {
            # The last run ends the kit.
            set from [expr {[llength $k] - [llength $run]}]
            if {$from < $at || [lrange $k $from end] ne $run} {
                return [list 0 [miss $run $k [expr {max($at, $from)}]]]
            }
            set at [llength $k]
        } else {
            set j [find $k $run $at]
            if {$j < 0} { return [list 0 [expr {$at + 1}]] }
            set at [expr {$j + [llength $run]}]
        }
    }
    if {![llength $rest] && $at != [llength $k]} { return [list 0 [expr {$at + 1}]] }
    return {1 0}
}

# The number of the first line of the kit K from FROM that is not the
# line of RUN at the same place.
proc fm::kitcheck::miss {run k from} {
    set n $from
    foreach line $run {
        if {[lindex $k $n] ne $line} { break }
        incr n
    }
    return [expr {$n + 1}]
}

# The version of a file: the version of a line "version X" in its first
# 5 lines, or "sha256 " and the first 12 digits of its SHA-256.
proc fm::kitcheck::version {text} {
    foreach line [lrange [lines $text] 0 4] {
        if {[regexp -nocase {\mversion:?\s+v?([0-9][0-9A-Za-z.+-]*)} $line -> v]} { return $v }
    }
    return "sha256 [sha $text]"
}

# The first 12 hex digits of the SHA-256 of TEXT.
proc fm::kitcheck::sha {text} {
    string range [binary encode hex [ztcl::crypto hash sha256 [encoding convertto utf-8 $text]]] 0 11
}

# The line of the problem of the file NAME, or "" when the copy is the
# kit. COPY is the text of the copy at PATH, KIT the text of the kit at
# URL.
proc fm::kitcheck::compare {path copy url kit} {
    lassign [same $copy $kit] ok line
    if {$ok} { return "" }
    set v [version $copy]
    if {[string match "sha256 *" $v]} {
        # The SHA-256 of the copy with no local block.
        set v "sha256 [sha [join [concat {*}[runs $copy]] \n]]"
    }
    return "$path: the copy ($v) differs from $url ([version $kit]) at line $line of the kit"
}

# The body of the https URL, with a GET of HTTP/1.0. An error of the
# network, or a status other than 200, is an error.
proc fm::kitcheck::get {url} {
    if {![regexp {^https://([^/]+)(/.*)$} $url -> host path]} { error "not an https URL: $url" }
    package require ztcl::tls
    set ch [ztcl::tls socket $host 443]
    fconfigure $ch -translation binary
    puts -nonewline $ch "GET $path HTTP/1.0\r\nHost: $host\r\nUser-Agent: flight-manual-kit-check\r\nConnection: close\r\n\r\n"
    flush $ch
    set r [read $ch]
    close $ch
    set i [string first \r\n\r\n $r]
    if {$i < 0} { error "no HTTP answer from $host" }
    set status [lindex [split [string range $r 0 $i] \r] 0]
    if {[lindex $status 1] ne "200"} { error "$url: $status" }
    encoding convertfrom utf-8 [string range $r [expr {$i + 4}] end]
}

proc fm::kitcheck::slurp {path} {
    set f [open $path r]
    fconfigure $f -encoding utf-8
    set text [read $f]
    close $f
    return $text
}
