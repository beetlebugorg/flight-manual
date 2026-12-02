# SPDX-License-Identifier: MIT
#
# The panel of the search field, in Tcl. It runs in the WebAssembly build
# of ztcl (ztcl-host.wasm) with the capabilities "dom" and "event" only.
# The loader web/panel.js runs this file and then `fm::panel::start` with
# the text of search.json, the URL of the top of the site, and the cause
# of the start: "focus" (the search field), or "page" and the query (the
# search page).
#
# The search. The format of search.json is at the top of lib/search.tcl.
# `find` gives the pages that have each word of a query. The last word
# also matches each word that starts with it. The score of a page counts:
#
# - 1000 when the query is the name of a command (a page with a usage
#   line), and 100 when it is the title of another page;
# - 4 for each word of the query in the title;
# - 2 for each word of the query in its best heading.
#
# A page with the same score stays in the order of the menu. `groups`
# puts the best results in the groups of the index, in the order of the
# index, but the group of an exact name goes first. So an exact command
# name is always the first result.
#
# The view. The panel is a listbox below the field, with the combobox
# pattern of ARIA: the field has role="combobox", aria-expanded, and
# aria-activedescendant, each group has role="group", and a status line
# says the count of results. The elements of the panel come from a pool
# and the panel uses them again for each query, so the handles of dom do
# not grow. Each result is a link, so a click or a tap opens it with no
# script. The keys of the field: Down and Up (also Ctrl+N and Ctrl+P)
# move through the results, Enter opens the selected result or the search
# page, and Escape closes the panel. The keys of a page: "/", Ctrl+K, and
# Cmd+K put the focus in the field.

package require ztcl::json

namespace eval fm::panel {
    # The index: the pages, the group names, the words and their pages,
    # the sorted words, the common words, the headings and the title
    # words of each page.
    variable pages {}
    variable groups {}
    variable words {}
    variable keys {}
    variable common {}
    variable heads {}
    variable titles {}
    # The view: the URL of the top of the site, the elements by name,
    # the handles of the panel, the results that show, and the selected
    # result (-1 for none).
    variable root ""
    variable el {}
    variable mine {}
    variable shown {}
    variable sel -1
    variable limit 10
}

# The words of a text: runs of letters, digits, and "_", in lower case,
# of 2 to 32 characters, as in lib/search.tcl.
proc fm::panel::words {text} {
    regexp -all -inline {\w{2,32}} [string tolower $text]
}

# Reads the text of search.json.
proc fm::panel::load {json} {
    variable pages
    variable groups
    variable words
    variable keys
    variable common
    variable heads
    variable titles
    set d [ztcl::json parse $json]
    set groups [expr {[dict exists $d groups] ? [dict get $d groups] : {}}]
    set pages {}
    set titles {}
    set heads {}
    foreach p [dict get $d pages] {
        lassign $p path title desc g usage
        if {$g eq ""} { set g 0 }
        lappend pages [list $path $title $desc $g $usage]
        lappend titles [words $title]
        lappend heads {}
    }
    foreach h [dict get $d heads] {
        lassign $h n id text
        lset heads $n [linsert [lindex $heads $n] end [list $id $text [words $text]]]
    }
    set words [dict get $d words]
    set keys [lsort [dict keys $words]]
    set common [dict create]
    foreach w [dict get $d common] { dict set common $w 1 }
    return [llength $pages]
}

# The page numbers of a list of steps in base 36.
proc fm::panel::decode {steps} {
    set n 0
    set out {}
    foreach s [split $steps ,] {
        set v 0
        foreach c [split $s ""] {
            set v [expr {$v * 36 + [string first $c 0123456789abcdefghijklmnopqrstuvwxyz]}]
        }
        lappend out [incr n $v]
    }
    return $out
}

# The pages of the word W, or of each word that starts with W: a dict of
# page numbers.
proc fm::panel::pagesOf {w prefix} {
    variable words
    variable keys
    set out [dict create]
    if {!$prefix} {
        if {[dict exists $words $w]} {
            foreach n [decode [dict get $words $w]] { dict set out $n 1 }
        }
        return $out
    }
    set i [lsearch -sorted -bisect $keys $w]
    if {$i < 0 || [lindex $keys $i] ne $w} { incr i }
    for {} {$i < [llength $keys]} {incr i} {
        set k [lindex $keys $i]
        if {[string first $w $k] != 0} { break }
        foreach n [decode [dict get $words $k]] { dict set out $n 1 }
    }
    return $out
}

proc fm::panel::has {list w prefix} {
    if {$prefix} {
        foreach x $list { if {[string first $w $x] == 0} { return 1 } }
        return 0
    }
    expr {$w in $list}
}

# The pages with the word W in the title or in a heading.
proc fm::panel::namedBy {w prefix} {
    variable titles
    variable heads
    set out [dict create]
    set n 0
    foreach tw $titles {
        if {[has $tw $w $prefix]} {
            dict set out $n 1
        } else {
            foreach h [lindex $heads $n] {
                if {[has [lindex $h 2] $w $prefix]} { dict set out $n 1; break }
            }
        }
        incr n
    }
    return $out
}

# The results of QUERY, best first: a list of dicts with the keys n (the
# page number), score, anchor, and heading. At most LIMIT of them.
proc fm::panel::find {query {limit 10}} {
    variable common
    variable titles
    variable heads
    variable pages
    set qs [words $query]
    if {![llength $qs]} { return {} }
    set open [expr {![regexp {\s$} $query]}]
    set all {}
    set last [expr {[llength $qs] - 1}]
    set i 0
    foreach w $qs {
        lappend all [list $w [expr {$open && $i == $last}]]
        incr i
    }
    set terms {}
    foreach t $all {
        if {![dict exists $common [lindex $t 0]]} { lappend terms $t }
    }
    # A query of common words only: the pages with each word in the
    # title or in a heading.
    set named [expr {![llength $terms]}]
    if {$named} { set terms $all }
    set found ""
    foreach t $terms {
        set set [expr {$named ? [namedBy {*}$t] : [pagesOf {*}$t]}]
        if {$found eq ""} {
            set found $set
        } else {
            set both [dict create]
            foreach n [dict keys $found] {
                if {[dict exists $set $n]} { dict set both $n 1 }
            }
            set found $both
        }
        if {![dict size $found]} { return {} }
    }
    set exact [join $qs " "]
    set rows {}
    foreach n [dict keys $found] {
        set tw [lindex $titles $n]
        set score 0
        foreach t $terms {
            if {[has $tw {*}$t]} { incr score 4 }
        }
        if {[join $tw " "] eq $exact} {
            incr score [expr {[lindex $pages $n 4] ne "" ? 1000 : 100}]
        }
        set best {}
        set bestCount 0
        foreach h [lindex $heads $n] {
            set count 0
            foreach t $terms {
                if {[has [lindex $h 2] {*}$t]} { incr count }
            }
            if {$count > $bestCount} {
                set best $h
                set bestCount $count
            }
        }
        incr score [expr {2 * $bestCount}]
        lappend rows [list $score $n [lindex $best 0] [lindex $best 1]]
    }
    set rows [lsort -integer -decreasing -index 0 [lsort -integer -index 1 $rows]]
    set out {}
    foreach r [lrange $rows 0 [expr {$limit - 1}]] {
        lassign $r score n anchor heading
        lappend out [dict create n $n score $score anchor $anchor heading $heading]
    }
    return $out
}

# The results of `find` in their groups: a list of a group name and its
# results, for each group with a result. The groups are in the order of
# the index, and the group of the first result goes first when its
# score is of an exact name.
proc fm::panel::groups {results} {
    variable pages
    variable groups
    set by [dict create]
    foreach r $results {
        dict lappend by [lindex $pages [dict get $r n] 3] $r
    }
    set order [lsort -integer [dict keys $by]]
    if {[llength $results] && [dict get [lindex $results 0] score] >= 100} {
        set g [lindex $pages [dict get [lindex $results 0] n] 3]
        set order [linsert [lsearch -all -inline -not -exact $order $g] 0 $g]
    }
    set out {}
    foreach g $order {
        set name [lindex $groups $g]
        if {$name eq ""} { set name Pages }
        lappend out $name [dict get $by $g]
    }
    return $out
}

# The line of a result: the usage of a command, the heading, or the
# description. Gives a list of the text before the match, the match, and
# the text after it, with the first word of QUERY in the line marked.
proc fm::panel::line {r query} {
    variable pages
    lassign [lindex $pages [dict get $r n]] path title desc - usage
    set text [expr {$usage ne "" ? $usage : [dict get $r heading] ne "" ? [dict get $r heading] : $desc}]
    set qs [words $query]
    set open [expr {![regexp {\s$} $query]}]
    set at -1
    set i 0
    foreach w $qs {
        set re [expr {$open && $i == [llength $qs] - 1 ? "\\m$w\\w*" : "\\m$w\\M"}]
        if {[regexp -nocase -indices -- $re $text m] && ($at < 0 || [lindex $m 0] < $at)} {
            lassign $m at end
        }
        incr i
    }
    if {$at < 0} { return [list $text "" ""] }
    set pre [string range $text 0 [expr {$at - 1}]]
    # A long text before the match: keep its end, so the match shows.
    if {[string length $pre] > 48} { set pre "…[string range $pre end-40 end]" }
    list $pre [string range $text $at $end] [string range $text [expr {$end + 1}] end]
}

# The link of a result.
proc fm::panel::href {r} {
    variable root
    variable pages
    set a [dict get $r anchor]
    return $root[lindex $pages [dict get $r n] 0][expr {$a eq "" ? "" : "#$a"}]
}

# A text in a URL, with each byte of its UTF-8 form outside the safe set
# as %XX.
proc fm::panel::urlencode {text} {
    set out ""
    foreach c [split $text ""] {
        if {[regexp {[A-Za-z0-9._~-]} $c]} { append out $c; continue }
        scan $c %c cp
        if {$cp < 0x80} {
            set bytes [list $cp]
        } elseif {$cp < 0x800} {
            set bytes [list [expr {0xc0 | ($cp >> 6)}] [expr {0x80 | ($cp & 0x3f)}]]
        } elseif {$cp < 0x10000} {
            set bytes [list [expr {0xe0 | ($cp >> 12)}] [expr {0x80 | (($cp >> 6) & 0x3f)}] [expr {0x80 | ($cp & 0x3f)}]]
        } else {
            set bytes [list [expr {0xf0 | ($cp >> 18)}] [expr {0x80 | (($cp >> 12) & 0x3f)}] \
                [expr {0x80 | (($cp >> 6) & 0x3f)}] [expr {0x80 | ($cp & 0x3f)}]]
        }
        foreach b $bytes { append out [format %%%02X $b] }
    }
    return $out
}

# --- The view ---

# The element of the pool with the name NAME: a new element TAG with the
# attributes ATTRS the first time.
proc fm::panel::el {name tag {attrs {}}} {
    variable el
    variable mine
    if {[dict exists $el $name]} { return [dict get $el $name] }
    set e [dom create $tag]
    foreach {k v} $attrs { dom attr $e $k $v }
    dict set el $name $e
    dict set mine $e 1
    return $e
}

proc fm::panel::start {json url first {query ""}} {
    variable root $url
    variable field
    load $json
    set body [dom query body]
    set field [dom query #site-q]
    if {$field ne ""} {
        setup
        dom on $body keydown {fm::panel::pageKey %key %mods} -prevent {/ Ctrl+k Meta+k}
        dom on $body focusin {fm::panel::away %target}
        dom on $body click {fm::panel::away %target}
        if {$first eq "focus"} { show [dom value $field] }
    }
    if {$first eq "page"} { searchPage $query }
}

# Hides or shows the element E: the class fm-hidden.
proc fm::panel::hide {e yes} {
    dom class $e [expr {$yes ? "add" : "remove"}] fm-hidden
}

# Makes the panel below the field.
proc fm::panel::setup {} {
    variable field
    variable mine
    dict set mine $field 1
    foreach {k v} {role combobox aria-expanded false aria-controls fm-list
            aria-autocomplete list autocomplete off spellcheck false} {
        dom attr $field $k $v
    }
    set status [el status p {id fm-status class fm-status role status}]
    set panel [el panel div {id fm-panel class "fm-panel fm-hidden"}]
    set list [el list div {id fm-list role listbox aria-label "Search results"}]
    set none [el none p {class fm-none}]
    dom text $none "No page has these words. Enter opens the search page."
    set keys [el keys p {class fm-keys aria-hidden true}]
    dom text $keys "↑ ↓ to move · Enter to open · Esc to close"
    dom append $panel $list
    dom append $panel $none
    dom append $panel $keys
    set form [dom query form.search]
    dom append $form $status
    dom append $form $panel
    dom on $field input {fm::panel::show %value}
    dom on $field keydown {fm::panel::fieldKey %key %mods} \
        -prevent {ArrowDown ArrowUp Enter Escape Ctrl+n Ctrl+p Ctrl+k Meta+k}
}

# Fills the option element O with the result R of QUERY.
proc fm::panel::fill {i r query} {
    variable pages
    set o [el o$i a [list id fm-o$i class fm-option role option tabindex -1]]
    set t [el o${i}t span {class fm-title}]
    set l [el o${i}l span {class fm-line}]
    set pre [el o${i}a span]
    set m [el o${i}m mark]
    set post [el o${i}b span]
    foreach e [list $t $l] { dom append $o $e }
    foreach e [list $pre $m $post] { dom append $l $e }
    lassign [lindex $pages [dict get $r n]] path title desc - usage
    dom attr $o href [href $r]
    dom attr $o aria-selected false
    dom text $t $title
    dom class $l [expr {$usage ne "" ? "add" : "remove"}] fm-usage
    lassign [line $r $query] a b c
    dom text $pre $a
    dom text $m $b
    dom text $post $c
    hide $m [expr {$b eq ""}]
    return $o
}

# Shows the results of QUERY in the panel.
proc fm::panel::show {query} {
    variable el
    variable shown
    variable limit
    variable field
    variable used
    set results [find $query $limit]
    set shown {}
    select -1
    set list [dict get $el list]
    set gi 0
    set oi 0
    foreach {name rs} [groups $results] {
        set g [el g$gi div [list role group aria-labelledby fm-g$gi]]
        set label [el gl$gi div [list id fm-g$gi role presentation class fm-group-label]]
        dom text $label $name
        dom append $g $label
        foreach r $rs {
            set o [fill $oi $r $query]
            dom append $g $o
            hide $o 0
            lappend shown $r
            incr oi
        }
        dom append $list $g
        hide $g 0
        incr gi
    }
    # The groups and the results of the pool that this query does not use.
    unused g $gi
    unused o $oi
    set empty [expr {[string trim $query] eq ""}]
    hide [dict get $el none] [expr {$empty || $oi > 0}]
    dom text [dict get $el status] [expr {$empty ? "" : $oi == 0 ? "No results" : $oi == 1 ? "1 result" : "$oi results"}]
    expand [expr {!$empty}]
}

# Hides the elements PREFIX$I and after of the pool.
proc fm::panel::unused {prefix i} {
    variable el
    while {[dict exists $el $prefix$i]} {
        hide [dict get $el $prefix$i] 1
        incr i
    }
}

# Opens or closes the panel.
proc fm::panel::expand {yes} {
    variable el
    variable field
    hide [dict get $el panel] [expr {!$yes}]
    dom attr $field aria-expanded [expr {$yes ? "true" : "false"}]
    if {!$yes} { select -1 }
}

proc fm::panel::isOpen {} {
    variable el
    expr {![dom class [dict get $el panel] has fm-hidden]}
}

# Selects the result I, or none with -1.
proc fm::panel::select {i} {
    variable el
    variable sel
    variable field
    if {$sel >= 0 && [dict exists $el o$sel]} { dom attr [dict get $el o$sel] aria-selected false }
    set sel $i
    if {$i < 0} {
        dom attr $field aria-activedescendant ""
        return
    }
    set o [dict get $el o$i]
    dom attr $o aria-selected true
    dom attr $field aria-activedescendant fm-o$i
    dom scroll $o
}

# A key in the field.
proc fm::panel::fieldKey {key mods} {
    variable shown
    variable sel
    variable field
    variable root
    set n [llength $shown]
    set k [expr {$mods eq "ctrl" ? "Ctrl+[string tolower $key]" : $key}]
    switch -- $k {
        ArrowDown - Ctrl+n {
            if {![isOpen]} { show [dom value $field] }
            if {$n} { select [expr {($sel + 1) % $n}] }
        }
        ArrowUp - Ctrl+p {
            if {$n} { select [expr {$sel <= 0 ? $n - 1 : $sel - 1}] }
        }
        Enter {
            if {$sel >= 0 && [isOpen]} {
                dom go [href [lindex $shown $sel]]
            } else {
                dom go ${root}search/?q=[urlencode [string trim [dom value $field]]]
            }
        }
        Escape { expand 0 }
    }
}

# A key of the page outside a text field.
proc fm::panel::pageKey {key mods} {
    variable field
    if {$key eq "/" || [string tolower $key] eq "k"} {
        dom focus $field
    }
}

# The focus or a click went to the element E: outside the field and the
# panel, the panel closes.
proc fm::panel::away {e} {
    variable mine
    if {[dict exists $mine $e]} { return }
    expand 0
}

# --- The search page ---

# Shows each result of QUERY on the search page, in its groups.
proc fm::panel::searchPage {query} {
    variable root
    set input [dom query #search-q]
    if {$query ne ""} { dom value $input $query }
    dom on $input input {fm::panel::fillPage %value}
    dom class [dom query #search-results] add fm-grouped
    fillPage [dom value $input]
}

proc fm::panel::fillPage {query} {
    variable pages
    variable el
    set list [dom query #search-results]
    set results [find $query 100]
    set gi 0
    set ri 0
    foreach {name rs} [groups $results] {
        set g [el pg$gi li {class fm-results-group}]
        set h [el pgh$gi h2]
        set ol [el pgl$gi ol]
        dom text $h $name
        dom append $g $h
        dom append $g $ol
        foreach r $rs {
            set li [el pr$ri li]
            set a [el pra$ri a]
            set p [el prp$ri p]
            dom append $li $a
            dom append $li $p
            lassign [lindex $pages [dict get $r n]] path title desc - usage
            dom attr $a href [href $r]
            set head [dict get $r heading]
            dom text $a [expr {$head ne "" && $head ne $title ? "$title: $head" : $title}]
            dom text $p [expr {$usage ne "" ? $usage : $desc}]
            hide $p [expr {$usage eq "" && $desc eq ""}]
            dom append $ol $li
            hide $li 0
            incr ri
        }
        dom append $list $g
        hide $g 0
        incr gi
    }
    unused pg $gi
    unused pr $ri
    set n [llength $results]
    dom text [dom query #search-status] [expr {[words $query] eq "" ? "" : $n == 0 ? "No page has these words." : $n == 1 ? "1 page" : "$n pages"}]
}
