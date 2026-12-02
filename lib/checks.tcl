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
# - imgs: a picture of the HTML of a plugin needs an alt attribute.
# - contrast: each pair of colors of a style sheet (lib/contrast.tcl).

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
    return $out
}
