# SPDX-License-Identifier: MIT
#
# The search index of a site, with no access to the host. `index` reads
# the HTML of each page and gives the text of search.json:
#
#   v       2, the format of the index
#   pages   a list of [page path, title, description, group] for each
#           page, and a fifth item, the usage line, for a command
#   groups  the names of the groups of the results, in their order: the
#           groups of the site file first, then the other groups in the
#           order of the menu
#   heads   a list of [page number, anchor, text] for each heading of
#           level 2 and 3
#   words   a map of each word to the pages that have it: the page
#           numbers in order, each as the step from the number before it
#           in base 36, joined with ","
#   kinds   the kinds of the entries, in the order of the results
#   entries a list of [kind number, page path, anchor, title, line] for
#           each entry: a command, an option, a subcommand, a guide
#           page, or a heading. The anchor is "" for the top of a page.
#   common  the words that more than half of the pages have, when the
#           site has 20 pages or more. They are not in `words`, and a
#           query does not use them.
#
# A word is a run of letters, digits, and "_", in lower case, of 2 to 32
# characters. The page script web/search.js reads the index and finds
# the pages that have each word of a query, and the panel of the search
# field (web/panel.tcl) does the same in Tcl, with the groups.
#
# The group of a page is its key `kind`, or else the group of the menu
# before its "/". A page in no group of the menu is in the group "Pages".
# A page with the key `usage` is a command: its title is the name of the
# command, and the usage line shows in a result.
#
# The kinds of the entries are command, option, subcommand, guide (a
# page that is not a command), heading (each heading of level 2 and 3),
# and text (a page found by the words of its text, in `words`). The key
# `kinds` of the site file gives their order, and a name in it that is
# not one of these adds a kind. The page key `entry` gives the kind of
# the entry of a page. The records of a command reference
# (lib/reference.tcl) add an entry for each command, option, and
# subcommand, with the anchor of each option. A record whose page is a
# page of the site gives that page the kind command and its synopsis.

namespace eval fm::search {
    variable kinds {command option subcommand guide heading text}
}

# The kinds in their order: the names of ORDER first, then the other
# kinds of the default order.
proc fm::search::kinds {order} {
    variable kinds
    set out {}
    foreach k [concat $order $kinds] {
        if {$k ni $out} { lappend out $k }
    }
    return $out
}

# An entry of the index.
proc fm::search::entry {kinds kind page anchor title line} {
    set k [lsearch -exact $kinds $kind]
    return "\[$k,[str $page],[str $anchor],[str [text $title]],[str [string trim [regsub -all {\s+} [text $line] " "]]]\]"
}

# A JSON string.
proc fm::search::str {text} {
    set text [string map {\\ \\\\ \" \\\" \n \\n \r \\r \t \\t} $text]
    regsub -all {[\x00-\x1f]} $text {} text
    return "\"$text\""
}

# The plain text of HTML: no tags, and the entities of ztcl::markdown as
# their characters.
proc fm::search::text {html} {
    regsub -all {<[^>]*>} $html " " text
    return [string map {&lt; < &gt; > &quot; \" &#39; ' &amp; &} $text]
}

# The words of a text, each one time.
proc fm::search::words {text} {
    set out [dict create]
    foreach w [regexp -all -inline {\w{2,32}} [string tolower $text]] {
        dict set out $w 1
    }
    return [dict keys $out]
}

proc fm::search::b36 {n} {
    set digits 0123456789abcdefghijklmnopqrstuvwxyz
    if {$n == 0} { return 0 }
    set out ""
    while {$n > 0} {
        set out [string index $digits [expr {$n % 36}]]$out
        set n [expr {$n / 36}]
    }
    return $out
}

# The group of the page P in the results.
proc fm::search::group {p} {
    if {[dict exists $p kind] && [dict get $p kind] ne ""} { return [dict get $p kind] }
    if {[dict exists $p group]} {
        set g [lindex [split [dict get $p group] /] 0]
        if {$g ne ""} { return $g }
    }
    return Pages
}

# PAGES is a list of dicts with the keys page, title, description, and
# body (the HTML of the page), and the optional keys group, kind, usage,
# and entry. ORDER is the list of the first groups. REFS is a list of the
# records of lib/reference.tcl, and KORDER the order of the kinds.
proc fm::search::index {pages {order {}} {refs {}} {korder {}}} {
    set kinds [kinds $korder]
    set byref [dict create]
    foreach r $refs { dict set byref [dict get $r page] $r }
    set entries {}
    set groups [dict create]
    foreach g $order { dict set groups $g 1 }
    foreach p $pages { dict set groups [group $p] 1 }
    set gnames [dict keys $groups]
    set plist {}
    set heads {}
    set post [dict create]
    set i 0
    foreach p $pages {
        set body [dict get $p body]
        set g [lsearch -exact $gnames [group $p]]
        set usage [expr {[dict exists $p usage] && [dict get $p usage] ne "" ? ",[str [dict get $p usage]]" : ""}]
        lappend plist "\[[str [dict get $p page]],[str [text [dict get $p title]]],[str [text [dict get $p description]]],$g$usage\]"
        set path [dict get $p page]
        if {[dict exists $p entry] && [dict get $p entry] ne ""} {
            set kind [dict get $p entry]
            if {$kind ni $kinds} { lappend kinds $kind }
        } elseif {$usage ne "" || [dict exists $byref $path]} {
            set kind command
        } else {
            set kind guide
        }
        set line [expr {$usage ne "" ? [dict get $p usage] : [dict get $p description]}]
        if {[dict exists $byref $path]} {
            set r [dict get $byref $path]
            set line [expr {[dict get $r synopsis] ne "" ? [dict get $r synopsis] : [dict get $r summary]}]
        }
        lappend entries [entry $kinds $kind $path "" [dict get $p title] $line]
        foreach {- id inner} [regexp -all -inline {<h[23] id="([^"]*?)">(.*?)</h[23]>} $body] {
            set htext [string trim [regsub -all {\s+} [text $inner] " "]]
            lappend heads "\[$i,[str [text $id]],[str $htext]\]"
            lappend entries [entry $kinds heading $path [text $id] $htext [dict get $p title]]
        }
        foreach w [words "[dict get $p title] [text $body]"] {
            dict lappend post $w $i
        }
        incr i
    }
    set common {}
    set out {}
    foreach w [lsort [dict keys $post]] {
        set list [dict get $post $w]
        if {$i >= 20 && [llength $list] * 2 > $i} {
            lappend common [str $w]
            continue
        }
        set last 0
        set steps {}
        foreach n $list {
            lappend steps [b36 [expr {$n - $last}]]
            set last $n
        }
        lappend out "[str $w]:[str [join $steps ,]]"
    }
    # The records of the reference: a command with no page of the site,
    # and each option and subcommand.
    set have [lmap p $pages { dict get $p page }]
    foreach r $refs {
        set rp [dict get $r page]
        if {$rp ni $have} {
            lappend entries [entry $kinds command $rp "" [dict get $r name] [expr {[dict get $r synopsis] ne "" ? [dict get $r synopsis] : [dict get $r summary]}]]
        }
        foreach o [dict get $r options] {
            lappend entries [entry $kinds option $rp [dict get $o anchor] "[dict get $r name] [dict get $o name]" [dict get $o summary]]
        }
        foreach s [dict get $r subcommands] {
            lappend entries [entry $kinds subcommand [dict get $s page] "" [dict get $s name] [expr {[dict get $s synopsis] ne "" ? [dict get $s synopsis] : [dict get $s summary]}]]
        }
    }
    set gl [lmap g $gnames { str $g }]
    set kl [lmap k $kinds { str $k }]
    return "{\"v\":2,\n\"kinds\":\[[join $kl ,]\],\n\"entries\":\[[join $entries ,\n]\],\n\"groups\":\[[join $gl ,]\],\n\"pages\":\[[join $plist ,\n]\],\n\"heads\":\[[join $heads ,\n]\],\n\"common\":\[[join $common ,]\],\n\"words\":{[join $out ,\n]}}\n"
}
