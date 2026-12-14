# SPDX-License-Identifier: MIT
#
# The reader of a command reference in the format of ztcl
# (docs/dev/reference-format.md of ztcl), with no access to the host.
# Each file of the format is a Tcl script of declarations:
#
#   command lsort {
#       synopsis {lsort ?-option ...? list}
#       summary {Sorts the elements of a list.}
#       option -decreasing { summary {Sorts from the largest element.} }
#       subcommand {dict get} { synopsis {...} summary {...} }
#   }
#
# `records` reads the text as data and runs none of it: a script is
# commands, one on each line (a command can go on more lines in braces),
# and each command is a list of words. A word in brackets stays as its
# text. The declarations that the search needs are command, synopsis,
# summary, option, and subcommand. Each other declaration, such as
# `example` or `look`, is skipped.
#
# A record is a dict: name, synopsis, summary, page (PREFIX, then the
# slug of the name, then "/"), options (a list of dicts: name, summary,
# anchor), and subcommands (a list of dicts: name, synopsis, summary,
# page, and options, as the options of a command). The anchor of an
# option is its name. A file names a subcommand
# without its command; its record has the full name, such as "dict get",
# and its page is the page of the command, then the slug of the short
# name, then "/". These are the pages and the anchors of tools/refdoc.tcl
# of ztcl and ztk.

namespace eval fm::reference {}

# The commands of a script: a list of lists of words. WHERE names the
# text in the messages.
proc fm::reference::commands {text where} {
    set out {}
    set buf ""
    foreach line [split $text \n] {
        if {$buf eq ""} {
            set trim [string trim $line]
            if {$trim eq "" || [string index $trim 0] eq "#"} { continue }
            set buf $line
        } else {
            append buf \n $line
        }
        if {[info complete $buf\n]} {
            if {[catch {llength $buf}]} {
                return -code error -errorcode {FM REFERENCE} "$where: a command is not a list of words: [string range [string trim $buf] 0 60]"
            }
            lappend out $buf
            set buf ""
        }
    }
    if {$buf ne ""} {
        return -code error -errorcode {FM REFERENCE} "$where: a brace or a quote has no end"
    }
    return $out
}

# The declarations of BODY: a dict with synopsis and summary, and the
# lists options and subcommands.
proc fm::reference::body {body where} {
    set out [dict create synopsis {} summary {} options {} subcommands {}]
    foreach c [commands $body $where] {
        set args [lrange $c 1 end]
        switch -- [lindex $c 0] {
            synopsis - summary {
                if {[llength $args]} { dict set out [lindex $c 0] [lindex $args 0] }
            }
            option - subcommand {
                set d [body [lindex $args 1] $where]
                dict set d name [lindex $args 0]
                dict lappend out [expr {[lindex $c 0] eq "option" ? "options" : "subcommands"}] $d
            }
        }
    }
    return $out
}

# The slug of a name for a page folder, as refdoc.tcl makes it: each run
# of characters other than letters, digits, "_", and "-" is one "-".
proc fm::reference::slug {name} {
    set s [string trim [regsub -all {[^A-Za-z0-9_-]+} [string trim $name :] -] -]
    expr {$s eq "" ? "op" : $s}
}

# One line: the text with each run of white space as one space.
proc fm::reference::line {text} {
    string trim [regsub -all {\s+} $text " "]
}

# The records of the text of one file. WHERE is its name in the messages,
# and PREFIX the folder of the pages, such as reference/.
proc fm::reference::records {text where prefix} {
    set raw {}
    foreach c [commands $text $where] {
        if {[lindex $c 0] eq "command" && [llength $c] >= 3} {
            set d [body [lindex $c 2] $where]
            dict set d name [lindex $c 1]
            lappend raw $d
        }
    }
    set out {}
    foreach r $raw {
        set name [dict get $r name]
        set page $prefix[slug $name]/
        set opts {}
        foreach o [dict get $r options] {
            lappend opts [dict create name [dict get $o name] summary [line [dict get $o summary]] anchor [dict get $o name]]
        }
        set subs {}
        foreach s [dict get $r subcommands] {
            # A file names a subcommand without its command, such as get of dict.
            set sub [dict get $s name]
            set sopts {}
            foreach o [dict get $s options] {
                lappend sopts [dict create name [dict get $o name] summary [line [dict get $o summary]] anchor [dict get $o name]]
            }
            lappend subs [dict create name "$name $sub" synopsis [line [dict get $s synopsis]] summary [line [dict get $s summary]] page $page[slug $sub]/ options $sopts]
        }
        lappend out [dict create name $name synopsis [line [dict get $r synopsis]] summary [line [dict get $r summary]] \
            page $page options $opts subcommands $subs]
    }
    return $out
}
