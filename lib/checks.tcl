# SPDX-License-Identifier: MIT
#
# The checks of a page at build time, with no access to the host. Each
# check gives a list of messages. The build gives them as warnings, or as
# errors with -strict.
#
# - headings: a heading must be at most one level below the heading
#   before it, and the first heading must be h1.
# - alts: a picture of the Markdown needs an alternative text. A picture
#   that is only decoration has an empty text and an empty title, as
#   ![](pic.png ""). The HTML is the same for ![](pic.png), so the check
#   reads the events of ztcl::markdown and the source of each picture.
# - titles: a code block of the language fm, or with a line of the site
#   file (a key and its value), needs a title, as ```tcl title="site.fm".
# - imgs: a picture of the HTML of a plugin needs an alt attribute.
# - contrast: each pair of colors of a style sheet (lib/contrast.tcl).
# - pdf: the structure of a PDF of the build (lib/pdf.tcl): the header,
#   the cross-reference table, the trailer, and the page tree, as
#   tools/pdf-check.py of ztcl checks them.

package require ztcl::markdown

namespace eval fm::checks {}

# LEVELS is a list of the level and the text of each heading, in order,
# and LINES the line of each heading in the source, or empty. Gives a
# list of the line ("" with no LINES) and the message of each fault.
proc fm::checks::headings {levels {lines {}}} {
    set out {}
    set prev 0
    set i 0
    foreach h $levels {
        lassign $h level text
        if {$level > $prev + 1} {
            set was [expr {$prev ? "h$prev" : "the start of the page"}]
            lappend out [list [lindex $lines $i] "the heading h$level \"$text\" skips a level after $was"]
        }
        set prev $level
        incr i
    }
    return $out
}

# The line of the character OFFSET of TEXT, from 1.
proc fm::checks::line {text offset} {
    expr {[regexp -all \n [string range $text 0 [expr {$offset - 1}]]] + 1}
}

# The line of each heading of the Markdown MD, in order.
proc fm::checks::headingLines {md} {
    set out {}
    foreach ev [ztcl::markdown events $md] {
        if {[lindex $ev 0] eq "enter" && [lindex $ev 1] eq "heading"} { lappend out [line $md [lindex $ev 2]] }
    }
    return $out
}

# The line and the message of each fenced code block of the Markdown MD
# that is a part of a site file and has no title. A block is a part of a
# site file when its language is fm, or when a line has a key of the site
# file and two spaces or more before its value.
proc fm::checks::titles {md} {
    set out {}
    set keys [dict keys $::fm::sitefile::defaults]
    set open 0
    set n 0
    foreach l [split $md \n] {
        incr n
        if {!$open} {
            if {[regexp {^\s*(```+|~~~+)(.*)$} $l -> f info]} {
                set open 1
                set fence $f
                set start $n
                # A block of Markdown shows a page, with blocks of its own.
                set titled [expr {[regexp {\mtitle=} $info] || [lindex [split [string trim $info] " \t"] 0] in {markdown md}}]
                set site [string equal -nocase [lindex [split [string trim $info] " \t"] 0] fm]
            }
            continue
        }
        if {[string match "$fence*" [string trimleft $l]]} {
            set open 0
            if {$site && !$titled} {
                lappend out [list $start "a code block of a site file has no title: add title=\"site.fm\" to its fence"]
            }
            continue
        }
        if {!$titled && !$site && [regexp {^(\w+)\s{2,}\S} $l -> key] && $key in $keys} {
            set site 1
        }
    }
    return $out
}

# The line and the URL of each picture of the Markdown MD with no
# alternative text that is not marked as decoration.
proc fm::checks::alts {md} {
    set out {}
    set img ""
    set text ""
    foreach ev [ztcl::markdown events $md] {
        lassign $ev kind a b c
        if {$kind eq "enter" && $a eq "image"} {
            set img [list $b $c [lindex $ev 4]]
            set text ""
        } elseif {$img ne "" && $kind eq "text"} {
            append text x
        } elseif {$img ne "" && $kind eq "exit" && $a eq "image"} {
            lassign $img s e attrs
            set src [string range $md $s [expr {$e - 1}]]
            if {$text eq "" && ![regexp {\s(""|''|\(\))\)$} $src]} {
                lappend out [list [line $md $s] [dict get $attrs url]]
            }
            set img ""
        }
    }
    return $out
}

# The src of each <img> of HTML with no alt attribute.
proc fm::checks::imgs {html} {
    set out {}
    foreach tag [regexp -all -inline {<img\s[^>]*>} $html] {
        if {[regexp {\salt=} $tag]} { continue }
        set src ""
        regexp {\ssrc="([^"]*)"} $tag -> src
        lappend out $src
    }
    return $out
}

# The levels and the texts of the headings of HTML.
proc fm::checks::levels {html} {
    set out {}
    foreach {- level inner} [regexp -all -inline {<h([1-6])[^>]*?>(.*?)</h[1-6]>} $html] {
        lappend out [list $level [string trim [regsub -all {<[^>]*>} $inner ""]]]
    }
    return $out
}

proc fm::checks::contrast {css where} {
    set out {}
    foreach row [fm::contrast::check $css] {
        lassign $row theme fg bg r min state
        if {$state eq "low"} {
            lappend out "$where: $theme theme: --$fg on --$bg is $r to 1: must be $min to 1 or more"
        }
    }
    lappend out {*}[fm::contrast::labelfaults $css $where]
    return $out
}

# The faults of the structure of the PDF BYTES (ISO 32000-2): the header
# %PDF-1.x and the line %%EOF; startxref at a cross-reference table; each
# entry of an object in use at the line "N 0 obj" of that object; /Size
# of the trailer, the count of the entries; a /Root and an /Info; and
# /Count of the page tree, the count of its pages. Gives a list of
# messages, empty for a good file.
#
# The time and the memory stay near the size of the file (#230): each
# regexp runs on a bounded part of BYTES (the head, the tail, an entry,
# the trailer), and the count of the pages is a loop of `string first`.
# A regexp or a `string range ... end` on all of BYTES made a copy of the
# file for each object.
proc fm::checks::pdf {bytes} {
    set out {}
    if {![string match {%PDF-1.[0-7]*} [string range $bytes 0 15]]} { return [list "no header %PDF-1.x"] }
    set end [string range $bytes end-1023 end]
    if {![regexp {%%EOF\s*$} $end]} { lappend out "no line %%EOF at the end" }
    if {![regexp {startxref\s+(\d+)\s+%%EOF\s*$} $end -> at]} {
        return [lappend out "no startxref before %%EOF"]
    }
    if {[string range $bytes $at [expr {$at + 3}]] ne "xref"} {
        return [lappend out "startxref $at is not at the cross-reference table"]
    }
    if {![regexp -indices {^xref\s+(\d+)\s+(\d+)\s*?\n} [string range $bytes $at [expr {$at + 64}]] head f c]} {
        return [lappend out "the cross-reference table has no section"]
    }
    set first [string range $bytes [expr {$at + [lindex $f 0]}] [expr {$at + [lindex $f 1]}]]
    set count [string range $bytes [expr {$at + [lindex $c 0]}] [expr {$at + [lindex $c 1]}]]
    set pos [expr {$at + [lindex $head 1] + 1}]
    for {set i 0} {$i < $count} {incr i} {
        set e [string range $bytes $pos [expr {$pos + 19}]]
        incr pos 20
        if {![regexp {^(\d{10}) (\d{5}) ([nf])} $e -> off gen kind]} {
            lappend out "the entry [expr {$first + $i}] of the cross-reference table is not well formed"
            break
        }
        if {$kind ne "n"} { continue }
        set off [scan $off %d]
        set n [expr {$first + $i}]
        set want "$n 0 obj"
        if {[string range $bytes $off [expr {$off + [string length $want] - 1}]] ne $want} {
            lappend out "the object $n is not at its offset $off"
        }
    }
    set t [string first trailer $bytes $pos]
    set x [expr {$t < 0 ? -1 : [string first startxref $bytes $t]}]
    if {$x < 0 || ![regexp {^trailer\s*<<(.*?)>>\s*$} [string range $bytes $t [expr {$x - 1}]] -> trailer]} {
        return [lappend out "no trailer"]
    }
    if {![regexp {/Size (\d+)} $trailer -> size] || $size != $first + $count} {
        lappend out "/Size of the trailer is not the count of entries ([expr {$first + $count}])"
    }
    foreach key {Root Info} {
        if {![regexp "/$key \\d+ 0 R" $trailer]} { lappend out "the trailer has no /$key" }
    }
    set pages 0
    set tree ""
    set i 0
    while {[set i [string first "/Type /Page" $bytes $i]] >= 0} {
        incr i 11
        if {[string index $bytes $i] ne "s"} {
            if {$i < [string length $bytes]} { incr pages }
        } elseif {$tree eq ""} {
            regexp {^s /Count (\d+)} [string range $bytes $i [expr {$i + 31}]] -> tree
        }
    }
    if {$tree eq ""} {
        lappend out "no page tree"
    } elseif {$tree != $pages} {
        lappend out "/Count of the page tree is $tree, and the file has $pages pages"
    }
    return $out
}
