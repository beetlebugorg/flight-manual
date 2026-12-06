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
# The view. The panel has two parts: the list of the results at the
# left, and the pane of the selected result at the right. On a narrow
# screen (`narrow 1` from the loader), the pane folds below the selected
# result. The list follows the combobox pattern of ARIA: the field has
# role="combobox", aria-expanded, and aria-activedescendant, each group
# has role="group", and a status line says the count of results. The
# elements of the list come from a pool, and the panel uses them again
# for each query, so the handles of dom do not grow. Each result is a
# link, so a click or a tap opens it with no script.
#
# The scrub. A move of the selection, with a key or the pointer, draws
# the pane of the selected result after a pause of 50 ms, so a fast move
# through the list draws only the last pane.
#
# The keys of the field, with the panel open:
#   Down, Up, Ctrl+N, Ctrl+P   the next or the previous result
#   Home, End                  the first or the last result
#   PageDown, PageUp           5 results down or up
#   Tab, Shift+Tab             the first result of the next or the
#                              previous group
#   Enter                      opens the selected result, or the search
#                              page with no result
#   Right (caret at the end)   the focus goes into the pane
#   Escape                     clears the field; with an empty field, it
#                              closes the panel, and the focus goes back
# In the pane, Tab moves through its parts, and Left or Escape goes back
# to the field. The loader gives the services that the sandbox does not
# have: Ctrl+Enter or Cmd+Enter opens the selected result in a new tab,
# and the button Copy, the key "c" in the pane, or Ctrl+C in the field
# with no selected text, copies the example of the pane.
#
# The previews. A preview proc of a kind fills the pane:
# `preview KIND PROC` sets it, and PROC gets the element of the pane, the
# result (a dict of fm::find::find), and the query. The defaults: a
# command shows its usage line and its example as a terminal, with its
# result; another kind shows a snippet of its page with the match marked,
# and the first code block of its section. A button with the attribute
# data-fm-copy copies its value.

namespace eval fm::panel {
    variable root ""
    variable el {}
    variable mine {}
    variable shown {}
    variable starts {}
    variable sel -1
    variable limit 12
    variable field ""
    variable query ""
    variable previews {}
    variable gen 0
    variable scrub 0
    variable narrow 0
    # The element of the panel that the last focus or click went to.
    variable inside ""
    # The element with the focus before the field.
    variable back ""
    # The time of the load in ms.
    variable loadms 0
    # The keys of the field: always, and with the panel open.
    variable keys {ArrowDown ArrowUp Enter Escape Ctrl+n Ctrl+p Ctrl+k Meta+k}
    variable openKeys {Home End PageDown PageUp Tab}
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

# A narrow screen: the pane folds below the selected result.
proc fm::panel::narrow {yes} {
    variable narrow $yes
    variable sel
    if {[isOpen] && $sel >= 0} { pane }
}

# Hides or shows the element E: the class fm-hidden.
proc fm::panel::hide {e yes} {
    dom class $e [expr {$yes ? "add" : "remove"}] fm-hidden
}

# Makes the panel below the field.
proc fm::panel::setup {} {
    variable field
    variable mine
    variable keys
    dict set mine $field 1
    foreach {k v} {role combobox aria-expanded false aria-controls fm-list
            aria-autocomplete list autocomplete off spellcheck false} {
        dom attr $field $k $v
    }
    set status [el status p {id fm-status class fm-status role status}]
    set panel [el panel div {id fm-panel class "fm-panel fm-hidden"}]
    set cols [el cols div {class fm-cols}]
    set list [el list div {id fm-list role listbox aria-label "Search results"}]
    set pane [el pane div {id fm-pane class fm-pane role region aria-label "Preview"}]
    set none [el none p {class fm-none}]
    dom text $none "No page has these words. Enter opens the search page."
    set hint [el keys p {class fm-keys aria-hidden true}]
    foreach {k t} {"↑↓" move Tab group → preview Enter open Ctrl+Enter "new tab" Esc clear} {
        set kb [dom create kbd]
        dom text $kb $k
        set sp [dom create span]
        dom text $sp " $t"
        dom append $hint $kb
        dom append $hint $sp
    }
    dom append $cols $list
    dom append $cols $pane
    dom append $panel $cols
    dom append $panel $none
    dom append $panel $hint
    set form [dom query form.search]
    dom append $form $status
    dom append $form $panel
    dom on $field input {fm::panel::show %value}
    dom on $field keydown {fm::panel::fieldKey %key %mods} -prevent $keys
    dom on $panel focusin {set fm::panel::inside %target}
    dom on $panel mousedown {set fm::panel::inside %target}
    dom on $list mouseover {fm::panel::hover %target}
    dom on $pane keydown {fm::panel::paneKey %key %mods} -prevent {ArrowLeft Escape}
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
proc fm::panel::lineOf {r {width 90}} {
    if {[dict get $r kind] in {command subcommand option}} {
        return [list "" "" [dict get $r line]]
    }
    fm::find::snippet $r $width
}

# Fills the option element I with the result R.
proc fm::panel::fill {i r} {
    variable mine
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
    foreach e [list $o $head $t $k $l $pre $m $post] { dict set mine $e $i }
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
    return $o
}

# Shows the results of the query Q in the panel.
proc fm::panel::show {q} {
    variable el
    variable shown
    variable starts
    variable limit
    variable query $q
    set shown {}
    set starts {}
    select -1
    set list [dict get $el list]
    set gi 0
    set oi 0
    foreach {name rs} [fm::find::groups [fm::find::find $q $limit]] {
        set g [el g$gi div [list role group aria-labelledby fm-g$gi class fm-group]]
        set label [el gl$gi div [list id fm-g$gi role presentation class fm-group-label]]
        dom text $label $name
        dom append $g $label
        lappend starts $oi
        foreach r $rs {
            set o [fill $oi $r]
            dom append $g $o
            hide $o 0
            # The place of the pane on a narrow screen.
            set f [el o${oi}f div {class fm-fold}]
            dom append $g $f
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
    hide [dict get $el pane] [expr {$oi == 0}]
    dom text [dict get $el status] [expr {$empty ? "" : $oi == 0 ? "No results" : $oi == 1 ? "1 result" : "$oi results"}]
    expand [expr {!$empty}]
    if {$oi} { select 0 }
}

# Hides the elements PREFIX$I and after of the pool.
proc fm::panel::unused {prefix i} {
    variable el
    while {[dict exists $el $prefix$i]} {
        hide [dict get $el $prefix$i] 1
        incr i
    }
}

# Opens or closes the panel. The keys of an open panel go to the panel.
proc fm::panel::expand {yes} {
    variable el
    variable field
    variable keys
    variable openKeys
    set was [isOpen]
    hide [dict get $el panel] [expr {!$yes}]
    dom attr $field aria-expanded [expr {$yes ? "true" : "false"}]
    if {$yes != $was} {
        dom on $field keydown {fm::panel::fieldKey %key %mods} \
            -prevent [expr {$yes ? [concat $keys $openKeys] : $keys}]
    }
    if {!$yes} { select -1 }
}

proc fm::panel::isOpen {} {
    variable el
    expr {[dict exists $el panel] && ![dom class [dict get $el panel] has fm-hidden]}
}

# Selects the result I, or none with -1. The pane follows after a pause.
proc fm::panel::select {i {scroll 1}} {
    variable el
    variable sel
    variable field
    variable scrub
    if {$i == $sel} { return }
    if {$sel >= 0 && [dict exists $el o$sel]} { dom attr [dict get $el o$sel] aria-selected false }
    set sel $i
    clear
    if {$i < 0} {
        dom attr $field aria-activedescendant ""
        return
    }
    set o [dict get $el o$i]
    dom attr $o aria-selected true
    dom attr $field aria-activedescendant fm-o$i
    if {$scroll} { dom scroll $o }
    after 50 [list fm::panel::pane [incr scrub]]
}

# Takes the content of the pane away.
proc fm::panel::clear {} {
    variable el
    if {[dict exists $el body]} {
        dom remove [dict get $el body]
        dict unset el body
    }
}

# Draws the pane of the selected result, when the selection of the scrub
# S is the last one.
proc fm::panel::pane {{s ""}} {
    variable scrub
    variable sel
    variable shown
    variable el
    variable query
    variable narrow
    variable previews
    if {($s ne "" && $s != $scrub) || $sel < 0 || $sel >= [llength $shown]} { return }
    clear
    set r [lindex $shown $sel]
    set body [el body div {class fm-pane-body}]
    dom append [expr {$narrow ? [dict get $el o${sel}f] : [dict get $el pane]}] $body
    set top [dom create div]
    dom class $top add fm-pane-head
    set t [dom create a]
    dom attr $t href [href $r]
    dom attr $t tabindex 0
    dom text $t [dict get $r title]
    set k [dom create span]
    dom class $k add fm-kind
    dom text $k [label [dict get $r group]]
    dom append $top $t
    dom append $top $k
    dom append $body $top
    set kind [dict get $r kind]
    set proc [expr {[dict exists $previews $kind] ? [dict get $previews $kind] :
        $kind in {command subcommand option} ? "fm::panel::commandPreview" : "fm::panel::pagePreview"}]
    if {[catch {$proc $body $r $query} msg]} {
        puts stderr "preview $kind: $msg"
    }
}

# A button that copies TEXT, with the loader.
proc fm::panel::copyButton {text} {
    set b [dom create button]
    dom attr $b type button
    dom attr $b data-fm-copy $text
    dom class $b add fm-copy
    dom text $b Copy
    return $b
}

# A code block of TEXT in the element EL, with a button Copy. As a
# terminal with TERM 1: the code after "% ", then OUT.
proc fm::panel::codeBlock {el text {term 0} {out ""}} {
    set box [dom create div]
    dom class $box add fm-code
    if {$term} { dom class $box add fm-term }
    set pre [dom create pre]
    dom attr $pre tabindex 0
    if {$term} {
        set p [dom create span]
        dom class $p add fm-prompt
        dom text $p "% "
        dom append $pre $p
    }
    set c [dom create code]
    dom text $c $text
    dom append $pre $c
    if {$out ne ""} {
        set o [dom create span]
        dom class $o add fm-out
        dom text $o \n$out
        dom append $pre $o
    }
    dom append $box $pre
    dom append $box [copyButton $text]
    dom append $el $box
}

# The default preview of a command: the usage line, and the example of
# the data of the entry ("CODE => RESULT") as a terminal.
proc fm::panel::commandPreview {el r query} {
    set u [dom create p]
    dom class $u add fm-usage
    dom text $u [dict get $r line]
    dom append $el $u
    set x [dict get $r data]
    if {$x ne ""} {
        regexp {^(.*?)(?: => (.*))?$} $x -> code out
        codeBlock $el $code 1 $out
    }
}

# The default preview of a page or a section: a snippet of its text with
# the match marked, and the first code block of the section.
proc fm::panel::pagePreview {el r query} {
    set p [dom create p]
    dom class $p add fm-snippet
    lassign [lineOf $r 260] a b c
    foreach {tag t} [list span $a mark $b span $c] {
        if {$t eq ""} { continue }
        set e [dom create $tag]
        dom text $e $t
        dom append $p $e
    }
    dom append $el $p
    if {[dict get $r data] ne ""} { codeBlock $el [dict get $r data] }
}

# The pointer is over the element E of the list: its result is selected.
proc fm::panel::hover {e} {
    variable mine
    if {[dict exists $mine $e] && [string is integer -strict [dict get $mine $e]]} {
        select [dict get $mine $e] 0
    }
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

# The group of the result I: its place in the list of the first results
# of the groups.
proc fm::panel::groupOf {i} {
    variable starts
    set g 0
    foreach s $starts { if {$s <= $i} { set g [lsearch -exact $starts $s] } }
    return $g
}

# A key in the field.
proc fm::panel::fieldKey {key mods} {
    variable shown
    variable sel
    variable field
    variable root
    variable starts
    set n [llength $shown]
    set k [expr {$mods eq "ctrl" ? "Ctrl+[string tolower $key]" : $mods eq "shift" ? "Shift+$key" : $key}]
    set open [isOpen]
    switch -- $k {
        ArrowDown - Ctrl+n {
            if {!$open} { show [dom value $field] }
            if {$n} { select [expr {($sel + 1) % $n}] }
        }
        ArrowUp - Ctrl+p {
            if {$n} { select [expr {$sel <= 0 ? $n - 1 : $sel - 1}] }
        }
        Home { if {$open && $n} { select 0 } }
        End { if {$open && $n} { select [expr {$n - 1}] } }
        PageDown { if {$open && $n} { select [expr {min($n - 1, $sel + 5)}] } }
        PageUp { if {$open && $n} { select [expr {max(0, $sel - 5)}] } }
        Tab - Shift+Tab {
            if {$open && [llength $starts]} {
                set g [expr {([groupOf $sel] + ($k eq "Tab" ? 1 : -1)) % [llength $starts]}]
                select [lindex $starts $g]
            }
        }
        Enter {
            if {$sel >= 0 && $open} {
                dom go [href [lindex $shown $sel]]
            } else {
                dom go ${root}search/?q=[urlencode [string trim [dom value $field]]]
            }
        }
        Escape {
            if {[dom value $field] ne ""} {
                dom value $field ""
                show ""
            } else {
                closePanel
            }
        }
    }
}

# Closes the panel and the field of a narrow screen, and gives the focus
# back to the element that had it before the field.
proc fm::panel::closePanel {} {
    variable back
    expand 0
    dom class [dom query form.search] remove fm-open
    set to [expr {$back ne "" ? $back : [dom query body]}]
    if {$to eq [dom query body]} { dom attr $to tabindex -1 }
    catch { dom focus $to }
}

# The focus goes from the field into the pane: the loader calls it for
# Right with the caret at the end of the field.
proc fm::panel::intoPane {} {
    variable el
    variable narrow
    variable sel
    if {![isOpen] || $sel < 0} { return 0 }
    pane
    if {![dict exists $el body]} { return 0 }
    set first [dom query [dict get $el body] {a, button, pre[tabindex], canvas[tabindex], [tabindex="0"]}]
    if {$first eq ""} { return 0 }
    dom focus $first
    return 1
}

# A key in the pane: Left and Escape give the focus back to the field.
proc fm::panel::paneKey {key mods} {
    variable field
    if {$key in {ArrowLeft Escape} && $mods eq ""} { dom focus $field }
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
# panel, the panel closes. The element is the one to give the focus back
# to.
proc fm::panel::away {e} {
    variable mine
    variable inside
    variable back
    if {[dict exists $mine $e] || ($inside ne "" && $e eq $inside)} { return }
    set back $e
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
