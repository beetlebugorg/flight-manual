# SPDX-License-Identifier: MIT
#
# The panel of the search field, in Tcl. It runs in the WebAssembly build
# of ztcl with the capabilities "dom" and "event" only, after the search
# engine web/find.tcl. The loader web/panel.js runs both files, the
# extensions of the site, and then `fm::panel::start` with the text of
# search.json, the URL of the top of the site, the cause of the start
# ("focus" for the search field, "page" for the search page), the query
# of the search page, and the time of the load in ms. Later it gives the
# text of search.txt to `fm::panel::text`, for the snippets.
#
# The view. The panel is a listbox below the field, with the combobox
# pattern of ARIA: the field has role="combobox", aria-expanded, and
# aria-activedescendant, each group has role="group", and a status line
# says the count of results. The elements of the panel come from a pool,
# and the panel uses them again for each query, so the handles of dom do
# not grow. Each result is a link, so a click or a tap opens it with no
# script. The first result is selected. The keys of the field: Down and
# Up (also Ctrl+N and Ctrl+P) move, Enter opens the selected result or
# the search page, and Escape closes the panel. The keys of a page: "/",
# Ctrl+K, and Cmd+K put the focus in the field.
#
# The previews. A result shows its title, its group, and a line. A site
# can add a preview for a kind of result with `preview KIND PROC`: PROC
# gets an empty element below the line, the result (a dict of
# fm::find::find), and the query, and fills the element with dom. The
# default line is the usage line of a command, and the snippet of the
# text of the page for the other kinds, with the match marked. The text
# shows at once, and the previews draw after it, at the next turn of the
# event loop, for the shown results only.

namespace eval fm::panel {
    variable root ""
    variable el {}
    variable mine {}
    variable shown {}
    variable sel -1
    variable limit 12
    variable field ""
    variable query ""
    variable previews {}
    variable gen 0
    # The time of the load in ms.
    variable loadms 0
}

# Sets the preview proc of the results of KIND.
proc fm::panel::preview {kind name} {
    variable previews
    dict set previews $kind $name
}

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

proc fm::panel::start {json url first {query ""} {ms 0}} {
    variable root $url
    variable field
    variable loadms $ms
    fm::find::load $json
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

# The text of the pages, for the snippets: the panel shows them again.
proc fm::panel::text {data} {
    variable query
    variable field
    fm::find::text $data
    if {$field ne "" && [isOpen]} { show $query }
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

# The label of the group of a result, in the singular.
proc fm::panel::label {group} {
    switch -- $group {
        Commands { return Command }
        Text { return Page }
        default { return [regsub {s$} $group ""] }
    }
}

# The line of a result: a list of the text before the match, the match,
# and the text after it. The usage line of a command, else the snippet
# of the text of the page, else the line of the entry.
proc fm::panel::lineOf {r} {
    if {[dict get $r kind] in {command subcommand option}} {
        return [list "" "" [dict get $r line]]
    }
    fm::find::snippet $r
}

# Fills the option element I with the result R.
proc fm::panel::fill {i r} {
    variable el
    set o [el o$i a [list id fm-o$i class fm-option role option tabindex -1]]
    set head [el o${i}h span {class fm-head}]
    set t [el o${i}t span {class fm-title}]
    set k [el o${i}k span {class fm-kind}]
    set l [el o${i}l span {class fm-line}]
    set pre [el o${i}a span]
    set m [el o${i}m mark]
    set post [el o${i}b span]
    dom append $head $t
    dom append $head $k
    dom append $o $head
    dom append $o $l
    foreach e [list $pre $m $post] { dom append $l $e }
    dom attr $o href [href $r]
    dom attr $o aria-selected false
    dom text $t [dict get $r title]
    dom text $k [label [dict get $r group]]
    dom class $l [expr {[dict get $r kind] in {command subcommand} ? "add" : "remove"}] fm-usage
    lassign [lineOf $r] a b c
    dom text $pre $a
    dom text $m $b
    dom text $post $c
    hide $m [expr {$b eq ""}]
    # The preview of the last query goes away.
    if {[dict exists $el o${i}p]} {
        dom remove [dict get $el o${i}p]
        dict unset el o${i}p
    }
    return $o
}

# Shows the results of the query Q in the panel.
proc fm::panel::show {q} {
    variable el
    variable shown
    variable limit
    variable query $q
    variable gen
    set shown {}
    select -1
    set list [dict get $el list]
    set gi 0
    set oi 0
    foreach {name rs} [fm::find::groups [fm::find::find $q $limit]] {
        set g [el g$gi div [list role group aria-labelledby fm-g$gi class fm-group]]
        set label [el gl$gi div [list id fm-g$gi role presentation class fm-group-label]]
        dom text $label $name
        dom append $g $label
        foreach r $rs {
            set o [fill $oi $r]
            dom append $g $o
            hide $o 0
            lappend shown $r
            incr oi
        }
        dom append $list $g
        hide $g 0
        incr gi
    }
    unused g $gi
    unused o $oi
    set empty [expr {[string trim $q] eq ""}]
    hide [dict get $el none] [expr {$empty || $oi > 0}]
    dom text [dict get $el status] [expr {$empty ? "" : $oi == 0 ? "No results" : $oi == 1 ? "1 result" : "$oi results"}]
    expand [expr {!$empty}]
    if {$oi} { select 0 }
    after 0 [list fm::panel::previews [incr gen]]
}

# Draws the previews of the site for the shown results of the query GEN.
proc fm::panel::previews {g} {
    variable gen
    variable shown
    variable previews
    variable el
    variable query
    if {$g != $gen} { return }
    set i 0
    foreach r $shown {
        set kind [dict get $r kind]
        if {[dict exists $previews $kind] && ![dict exists $el o${i}p]} {
            set p [el o${i}p div {class fm-preview}]
            dom append [dict get $el o$i] $p
            if {[catch {[dict get $previews $kind] $p $r $query} msg]} {
                puts stderr "preview $kind: $msg"
            }
        }
        incr i
    }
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
    expr {[dict exists $el panel] && ![dom class [dict get $el panel] has fm-hidden]}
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

# The link of a result.
proc fm::panel::href {r} {
    variable root
    set a [dict get $r anchor]
    return $root[dict get $r page][expr {$a eq "" ? "" : "#$a"}]
}

# A text in a URL, with each byte of its UTF-8 form outside the safe set
# as %XX.
proc fm::panel::urlencode {text} {
    set out ""
    foreach b [split [encoding convertto utf-8 $text] ""] {
        if {[regexp {[A-Za-z0-9._~-]} $b]} { append out $b; continue }
        scan $b %c cp
        append out [format %%%02X $cp]
    }
    return $out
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
        Escape {
            if {[isOpen]} {
                expand 0
            } else {
                dom class [dom query form.search] remove fm-open
            }
        }
    }
}

# A key of the page outside a text field.
proc fm::panel::pageKey {key mods} {
    variable field
    if {$key eq "/" || [string tolower $key] eq "k"} {
        dom class [dom query form.search] add fm-open
        dom focus $field
    }
}

# The focus or a click went to the element E: outside the field and the
# panel, the panel closes.
proc fm::panel::away {e} {
    variable mine
    if {[dict exists $mine $e]} { return }
    expand 0
    dom class [dom query form.search] remove fm-open
}

# --- The search page ---

# Shows each result of QUERY on the search page, in its groups.
proc fm::panel::searchPage {query} {
    set input [dom query #search-q]
    if {$query ne ""} { dom value $input $query }
    dom on $input input {fm::panel::fillPage %value}
    dom class [dom query #search-results] add fm-grouped
    fillPage [dom value $input]
}

proc fm::panel::fillPage {query} {
    set list [dom query #search-results]
    set groups [fm::find::groups [fm::find::find $query 100]]
    set gi 0
    set ri 0
    foreach {name rs} $groups {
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
            dom attr $a href [href $r]
            dom text $a [dict get $r title]
            lassign [lineOf $r] x y z
            dom text $p $x$y$z
            hide $p [expr {"$x$y$z" eq ""}]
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
    dom text [dom query #search-status] [expr {[string trim $query] eq "" ? "" : $ri == 0 ? "No page has these words." : $ri == 1 ? "1 result" : "$ri results"}]
}
