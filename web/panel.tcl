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
    # The procs of Enter of the kinds of results that do not open a page.
    variable enters {}
    # The parts of the pages for the pane (pane/N.txt): a dict of the
    # page number and its dict of an anchor and HTML.
    variable parts {}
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
    # 1 on the search page: the field of the page, and the list and the
    # pane in the page, always open.
    variable page 0
    # The answer card of the search page: its result, and the number of
    # the page whose part it waits for (-1 for none).
    variable card {}
    variable cardPage -1
    # The procs that run after each query of the search page (`onShow`).
    variable onShow {}
    # 1: the pane of a command on the search page has the box "Run it
    # here" (`runBox`). A site whose examples are Tcl turns it on.
    variable runHere 0
    # The box of the last pane, its run, and the output of `puts` of the
    # run.
    variable runGen 0
    variable runOut ""
}

# Adds PROC to the procs that run after each query of the search page,
# with the query and the shown results (the dicts of `find`, in the
# order of the list: result I is the option fm-oI). An extension of a
# site draws more parts of the page with it, such as a row of pictures
# in the strip (`strip`).
proc fm::panel::onShow {proc} {
    variable onShow
    if {$proc ni $onShow} { lappend onShow $proc }
}

# The strip of the search page: an empty row above the list for an
# extension (#fm-strip, hidden until the extension shows it), or "".
proc fm::panel::strip {} {
    variable el
    expr {[dict exists $el strip] ? [dict get $el strip] : ""}
}

# Selects the result I of the search page and draws its pane, as a key
# does: for a part of the page that an extension draws, such as a cell
# of the strip.
proc fm::panel::pick {i} {
    variable shown
    if {$i < 0 || $i >= [llength $shown]} { return }
    select $i
    pane
}

# Sets the proc that Enter calls on a selected result of KIND, in place
# of the link of the result: the proc gets the result and the query.
proc fm::panel::enter {kind name} {
    variable enters
    dict set enters $kind $name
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
    if {$first eq "page"} {
        searchPage $query
        dom on $body keydown {fm::panel::pageKey %key %mods} -prevent {/ Ctrl+k Meta+k}
        return
    }
    set field [dom query #site-q]
    if {$field ne ""} {
        setup
        dom on $body keydown {fm::panel::pageKey %key %mods} -prevent {/ Ctrl+k Meta+k}
        dom on $body focusin {fm::panel::away %target}
        dom on $body click {fm::panel::away %target}
        if {$first eq "focus"} { show [dom value $field] }
    }
}

# The text of the pages, for the snippets: the panel shows them again.
proc fm::panel::text {data} {
    variable query
    variable field
    fm::find::text $data
    if {$field ne "" && [isOpen]} { show $query }
}

# The data of an extension is ready, such as the model of the ranking by
# meaning: the panel shows the query again.
proc fm::panel::again {} {
    variable query
    variable field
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
    # A command that matches by the text of its page, not by its name,
    # shows the text of the match, not its usage line.
    set text [expr {[dict get $r group] eq [dict get $::fm::find::groupOf text]}]
    if {!$text && [dict get $r kind] in {command subcommand option}} {
        return [list "" "" [dict get $r line]]
    }
    fm::find::snippet $r $width
}

# Fills the option element I with the result R.
proc fm::panel::fill {i r} {
    variable mine
    variable query
    set o [el o$i a [list id fm-o$i class fm-option role option tabindex -1]]
    set head [el o${i}h span {class fm-head}]
    set t [el o${i}t span {class fm-title}]
    set ta [el o${i}ta span]
    set tm [el o${i}tm b]
    set tb [el o${i}tb span]
    set k [el o${i}k span {class fm-kind}]
    set l [el o${i}l span {class fm-line}]
    set pre [el o${i}a span]
    set m [el o${i}m mark]
    set post [el o${i}b span]
    foreach e [list $ta $tm $tb] { dom append $t $e }
    dom append $head $t
    dom append $head $k
    dom append $o $head
    dom append $o $l
    foreach e [list $pre $m $post] { dom append $l $e }
    foreach e [list $o $head $t $ta $tm $tb $k $l $pre $m $post] { dict set mine $e $i }
    dom attr $o href [href $r]
    dom attr $o aria-selected false
    set more [expr {[dict get $r kind] eq "more"}]
    dom class $o [expr {$more ? "add" : "remove"}] fm-more
    # The title, with the part that matches the query in bold.
    lassign [titleMatch [dict get $r title] $query] a b c
    dom text $ta $a
    dom text $tm $b
    dom text $tb $c
    dom text $k [expr {$more ? "" : [label [dict get $r group]]}]
    hide $k $more
    set usage [expr {[dict get $r kind] in {command subcommand option} && [dict get $r group] ne [dict get $::fm::find::groupOf text]}]
    dom class $l [expr {$usage ? "add" : "remove"}] fm-usage
    lassign [expr {$more ? {"" "" ""} : [lineOf $r]}] a b c
    dom text $pre $a
    dom text $m $b
    dom text $post $c
    hide $m [expr {$b eq ""}]
    hide $l [expr {"$a$b$c" eq ""}]
    return $o
}

# The title TITLE in three parts: before the match of the query Q, the
# match, and after it. The match is the whole query, else its last word.
proc fm::panel::titleMatch {title q} {
    set lt [string tolower $title]
    set q [string trim [string tolower $q]]
    foreach w [list $q [lindex [split $q] end]] {
        if {$w eq ""} { continue }
        set i [string first $w $lt]
        if {$i >= 0} {
            set j [expr {$i + [string length $w] - 1}]
            return [list [string range $title 0 $i-1] [string range $title $i $j] [string range $title $j+1 end]]
        }
    }
    return [list $title "" ""]
}

# Shows the results of the query Q in the panel.
proc fm::panel::show {q} {
    variable el
    variable shown
    variable starts
    variable limit
    variable root
    variable query $q
    set shown {}
    # The query of the shown results, for a test of the time of a key.
    dom attr [dict get $el list] data-q $q
    set starts {}
    select -1
    variable page
    variable narrow
    variable onShow
    set list [dict get $el list]
    set gi 0
    set oi 0
    set empty [expr {[string trim $q] eq ""}]
    set results [expr {$empty ? {} : [fm::find::find $q $limit]}]
    set counts [fm::find::counts $results]
    set groups [fm::find::groups $results [expr {!$page}]]
    set did ""
    if {$page && !$empty} {
        set did [fm::find::correct $q $results]
        didYouMean $did
        answer $q
        dom attr [dict get $el panel] data-fm-url ?q=[urlencode [string trim $q]]
    } elseif {$page} {
        didYouMean ""
        answer ""
        dom attr [dict get $el panel] data-fm-url ./
    }
    # No result: the titles near the words of the query.
    if {!$empty && ![llength $groups] && $did eq ""} {
        set near [fm::find::suggest $q]
        if {[llength $near]} { set groups [list "Did you mean" $near] }
    }
    foreach {name rs} $groups {
        set g [el g$gi div [list role group aria-labelledby fm-g$gi class fm-group]]
        set label [el gl$gi div [list id fm-g$gi role presentation class fm-group-label]]
        set total [expr {[dict exists $counts $name] ? [dict get $counts $name] : [llength $rs]}]
        dom text $label "$name · $total"
        dom append $g $label
        lappend starts $oi
        # A group with more results than it shows ends with a row that
        # opens the search page.
        if {!$page && $total > [llength $rs]} {
            lappend rs [dict create kind more group $name page search/?q=[urlencode [string trim $q]] anchor "" \
                title "[expr {$total - [llength $rs]}] more in $name" line "" data "" score 0 entry -1 terms {}]
        }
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
    set none [dict get $el none]
    set t [string trim $q]
    if {$page} {
        dom text $none [expr {$oi ? "No page has each word of “$t”." : "No page has the words “$t”."}]
    } else {
        dom text $none [expr {$oi ? "No page has each word of “$t”." : "No results for “$t”. Enter opens the search page."}]
    }
    hide $none [expr {$empty || ([llength $groups] && [lindex $groups 0] ne "Did you mean")}]
    hide [dict get $el pane] [expr {$oi == 0}]
    # With no result, the panel has the height of its text.
    dom class [dict get $el panel] [expr {$oi == 0 ? "add" : "remove"}] fm-empty
    if {$page} {
        foreach p $onShow {
            if {[catch {$p $q $shown} msg]} { puts stderr "onShow $p: $msg" }
        }
        set n [llength [lsearch -all -not -exact [lmap r $shown { dict get $r group }] "Did you mean"]]
        dom text [dict get $el status] [expr {$empty ? "" : $n == 0 ? "No results for “$t”" : $n == 1 ? "1 result for “$t”" : "$n results for “$t”"}]
        # On a narrow screen the first result is not open: the list stays
        # short, and a tap opens a result.
        if {$oi && !$narrow} { select 0 }
        return
    }
    dom text [dict get $el status] [expr {$empty ? "" : $oi == 0 ? "No results" : $oi == 1 ? "1 result" : "$oi results"}]
    expand [expr {!$empty}]
    if {$oi} { select 0 }
}

# A query that reads as a question: it starts with how, what, why, can,
# or does, or it ends with "?".
proc fm::panel::isQuestion {q} {
    set q [string trim [string tolower $q]]
    expr {[regexp {^(how|what|why|can|does)\M} $q] || [string index $q end] eq "?"}
}

# The best section of the question Q by meaning, for the answer card: a
# dict with the result (the form of `find`), the score, the why, and the
# count of the words, or an empty dict. Of the 5 best hits by meaning,
# the card takes the first whose page has the most of the words of the
# question (the words of the index, with their stems, and no words such
# as "how" or "the"; a common word of the index counts on each page). A
# hit with less than two thirds of the words is
# no answer.
proc fm::panel::bestAnswer {q} {
    if {![isQuestion $q] || ![llength [info commands ::fm::meaning::hits]] || ![dict size $::fm::meaning::ids]} { return {} }
    set skip {does have has are was you your get use using make there this that why when where which}
    set words {}
    foreach w [fm::find::words $q] {
        if {[string length $w] < 3 || $w in $::fm::find::stop || $w in $skip || $w in $words} { continue }
        lappend words $w
    }
    if {![llength $words]} { return {} }
    set best {}
    set most 0
    foreach h [fm::meaning::hits $q 5] {
        lassign [lindex $::fm::find::entries [dict get $h entry]] kind path anchor title line data
        if {![dict exists $::fm::find::pageOf $path]} { continue }
        set n [dict get $::fm::find::pageOf $path]
        set have 0
        foreach w $words {
            foreach f [lsort -unique [list $w [fm::find::stem $w]]] {
                # A common word of the index has no list of pages: it
                # is on most of them.
                if {[dict exists $::fm::find::common $f] || [dict exists [fm::find::postings $f] $n]} { incr have; break }
            }
        }
        if {$have <= $most || 3 * $have < 2 * [llength $words]} { continue }
        set most $have
        set r [dict create kind $kind group Sections page $path anchor $anchor title $title line $line data $data \
            score 0 entry [dict get $h entry] terms {}]
        set best [dict create result $r score [dict get $h raw] why [dict get $h why] words "$have of [llength $words]"]
        if {$have == [llength $words]} { break }
    }
    return $best
}

# Draws the answer card of the search page for the query Q, or hides it.
# With no argument, it draws the last card again: the part of its page
# came. The card has a fixed height, so the text that comes later does
# not move the list.
proc fm::panel::answer {{q -}} {
    variable el
    variable card
    variable cardPage
    variable root
    if {![dict exists $el answer]} { return }
    set box [dict get $el answer]
    if {$q ne "-"} {
        set card [expr {[string trim $q] eq "" ? {} : [bestAnswer $q]}]
    }
    if {[dict exists $el answerBody]} {
        dom remove [dict get $el answerBody]
        dict unset el answerBody
    }
    set cardPage -1
    hide $box [expr {![dict size $card]}]
    if {![dict size $card]} { return }
    set r [dict get $card result]
    set body [el answerBody div {class fm-answer-body}]
    dom append $box $body
    set head [dom create div]
    dom class $head add fm-answer-head
    set k [dom create span]
    dom class $k add fm-answer-kicker
    dom text $k Answer
    set t [dom create a]
    dom attr $t href [href $r]
    set title [dict get $r title]
    set pi [dict get $::fm::find::pageOf [dict get $r page]]
    set ptitle [lindex $::fm::find::pages $pi 1]
    dom text $t [expr {[dict get $r anchor] ne "" && $ptitle ne $title ? "$ptitle › $title" : $title}]
    dom append $head $k
    dom append $head $t
    dom append $body $head
    set part [dom create div]
    dom class $part add fm-answer-part
    dom append $body $part
    if {![partPreview $part $r $box]} {
        set cardPage $pi
        set p [dom create p]
        dom text $p [dict get $r line]
        dom append $part $p
    }
    set why [dom create p]
    dom class $why add fm-answer-why
    set reasons [lmap w [dict get $card why] { if {[string match typo:* $w]} { set w } else continue }]
    lappend reasons "meaning [format %.2f [dict get $card score]]" "words [dict get $card words]"
    set terms [lmap w [dict get $card why] { if {[string match typo:* $w]} continue; set w }]
    if {[llength $terms]} { lappend reasons "by: [join [lrange $terms 0 3] {, }]" }
    dom text $why "Why: [join $reasons { · }]"
    dom append $body $why
}

# The line "Did you mean" of the search page, with a link to the search
# of the query DID, or no line with "".
proc fm::panel::didYouMean {did} {
    variable el
    variable root
    if {![dict exists $el did]} { return }
    set p [dict get $el did]
    hide $p [expr {$did eq ""}]
    if {$did eq ""} { return }
    set a [el dida a]
    set e [el dide span]
    dom text $e "Did you mean "
    dom attr $a href ${root}search/?q=[urlencode $did]
    dom text $a $did
    dom append $p $e
    dom append $p $a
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
    variable page
    if {$page} { return 1 }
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
    if {$scroll} {
        # The first result of a group shows the label of the group too.
        variable starts
        set g [lsearch -exact $starts $i]
        dom scroll [expr {$g >= 0 ? [dict get $el gl$g] : $o}]
        if {$g >= 0} { dom scroll $o }
    }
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
    variable page
    variable runHere
    if {$page && $runHere && $kind in {command subcommand} && [dict get $r data] ne ""} { runBox $body $r }
    if {$kind eq "more"} {
        set p [dom create p]
        dom text $p "Enter opens the search page with each result of $query."
        dom append $body $p
        return
    }
    set proc [expr {[dict exists $previews $kind] ? [dict get $previews $kind] :
        $kind in {command subcommand option} ? "fm::panel::commandPreview" : "fm::panel::pagePreview"}]
    # The part of the page as the page shows it, when the site has the
    # parts and no preview of its own for the kind.
    if {![dict exists $previews $kind] && [partPreview $body $r]} { return }
    if {[catch {$proc $body $r $query} msg]} {
        puts stderr "preview $kind: $msg"
    }
}

# The box "Run it here" of the pane of the search page, in BODY: the
# example of the command of the result R in a field that the reader can
# change, the button Run, and the output. The example runs by itself
# after a pause of 600 ms, so a reader who types does not start a run
# at each key; Run and Ctrl+Enter run it at once. The field and the
# output have a fixed height, so a run does not move the pane.
proc fm::panel::runBox {body r} {
    variable runGen
    # The data of a command is its examples, with "\n---\n" between
    # them, each the code and " => " with its result.
    set ex [lindex [split [string map [list "\n---\n" \x1f] [dict get $r data]] \x1f] 0]
    set at [string last " => " $ex]
    if {$at < 0} {
        lassign [list $ex ""] code want
    } else {
        set code [string range $ex 0 $at-1]
        set want [string range $ex $at+4 end]
    }
    set box [dom create div]
    dom class $box add fm-run
    set bar [dom create div]
    dom class $bar add fm-run-bar
    set label [dom create span]
    dom text $label "Run it here"
    set b [dom create button]
    dom attr $b type button
    dom text $b Run
    dom append $bar $label
    dom append $bar $b
    set ta [dom create textarea]
    dom attr $ta spellcheck false
    dom attr $ta aria-label "The example of [dict get $r title], to change and run"
    dom attr $ta rows [expr {min(8, max(2, [llength [split $code \n]]))}]
    dom value $ta $code
    set out [dom create pre]
    dom class $out add fm-run-out
    dom attr $out aria-live polite
    dom text $out [expr {$want eq "" ? "" : "Gives: $want"}]
    foreach e [list $bar $ta $out] { dom append $box $e }
    dom append $body $box
    set g [incr runGen]
    dom on $b click [list fm::panel::runNow $g $ta $out]
    dom on $ta keydown [list fm::panel::runKey %key %mods $g $ta $out] -prevent {Ctrl+Enter Meta+Enter}
    after 600 [list fm::panel::runNow $g $ta $out 1]
}

proc fm::panel::runKey {key mods g ta out} {
    if {$key eq "Enter" && $mods in {ctrl meta}} { runNow $g $ta $out }
}

# Runs the code of the field TA of the box G in a new safe interpreter,
# with a limit of 500,000 compute units (under the limit of 1,000,000 of a handler of an event of the page), and puts the output of puts
# and the result, or the error, in OUT. With AUTO 1, only when the box G
# is the box of the last pane.
proc fm::panel::runNow {g ta out {auto 0}} {
    variable runGen
    variable runOut
    if {$auto && $g != $runGen} { return }
    if {[catch {dom value $ta} code]} { return }
    set runOut ""
    set c [interp create -safe]
    interp alias $c puts {} fm::panel::runPuts
    interp limit $c commands -value 500000
    set bad [catch {interp eval $c $code} res]
    interp delete $c
    set text $runOut
    if {$bad} {
        append text "error: $res"
    } elseif {$res ne ""} {
        append text $res
    }
    if {$text eq ""} { set text "(no output)" }
    catch {
        dom text $out [string trimright $text \n]
        dom class $out [expr {$bad ? "add" : "remove"}] fm-run-error
    }
}

# The command puts of the run: the text goes to the output of the box.
proc fm::panel::runPuts {args} {
    variable runOut
    set nl 1
    if {[lindex $args 0] eq "-nonewline"} {
        set nl 0
        set args [lrange $args 1 end]
    }
    if {[llength $args] == 2} { set args [lrange $args 1 end] }
    if {[llength $args] != 1} { error {wrong # args: should be "puts ?-nonewline? ?channelId? string"} }
    append runOut [lindex $args 0] [expr {$nl ? "\n" : ""}]
    return
}

# Fills BOX with the part of the page of the result R, and gives 1; or
# gives 0 when the site has no parts, or asks the loader for the file of
# the page and gives 0. For a match in the text of a page, the part is
# the section of the match.
proc fm::panel::partPreview {box r {asker ""}} {
    variable parts
    variable root
    variable el
    if {!$::fm::find::panes || ![dict exists $::fm::find::pageOf [dict get $r page]]} { return 0 }
    set n [dict get $::fm::find::pageOf [dict get $r page]]
    if {![dict exists $parts $n]} {
        dom attr [expr {$asker eq "" ? [dict get $el pane] : $asker}] data-fm-load pane/$n.txt
        return 0
    }
    set d [dict get $parts $n]
    set anchor [dict get $r anchor]
    set link $r
    if {$anchor eq "" && [dict get $r kind] ni {command subcommand option}} {
        set sec [fm::find::section $r]
        if {[dict size $sec] && [dict exists $d [dict get $sec anchor]]} {
            set anchor [dict get $sec anchor]
            dict set link anchor $anchor
            set h [dom create a]
            dom class $h add fm-section
            dom attr $h href [href $link]
            dom text $h [dict get $sec heading]
            dom append $box $h
        }
    }
    if {![dict exists $d $anchor]} { set anchor "" }
    set html [dict get $d $anchor]
    if {$html eq ""} { return 0 }
    set part [dom create div]
    dom class $part add fm-part
    dom html $part [string map [list @ROOT@ $root] $html]
    dom append $box $part
    set go [dom create a]
    dom class $go add fm-go
    dom attr $go href [href $link]
    dom text $go "Open the page ↵"
    dom append $box $go
    return 1
}

# The loader gives the text of the file pane/N.txt of the page N.
proc fm::panel::parts {n data} {
    variable parts
    variable shown
    variable sel
    variable cardPage
    dict set parts $n $data
    if {$cardPage == $n} { answer }
    if {$sel >= 0 && $sel < [llength $shown]} {
        set p [dict get [lindex $shown $sel] page]
        if {[dict exists $::fm::find::pageOf $p] && [dict get $::fm::find::pageOf $p] == $n} { pane }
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
    describe $el $r
    set x [dict get $r data]
    if {$x ne ""} {
        regexp {^(.*?)(?: => (.*))?$} $x -> code out
        codeBlock $el $code 1 $out
    }
    related $el $r
}

# The description of the page of the result R, in EL: the meta
# description, when the result is a page and not a heading.
proc fm::panel::describe {el r} {
    if {[dict get $r anchor] ne "" || [dict get $r kind] eq "heading"} { return }
    set path [dict get $r page]
    if {![dict exists $::fm::find::pageOf $path]} { return }
    set d [lindex $fm::find::pages [dict get $::fm::find::pageOf $path] 2]
    if {$d eq "" || $d eq [dict get $r line]} { return }
    set p [dom create p]
    dom class $p add fm-desc
    dom text $p $d
    dom append $el $p
}

# The options and the subcommands of the command of the result R, as a
# list of two columns in EL: at most 8, then a count of the others.
proc fm::panel::related {el r} {
    variable relatedOf
    if {![info exists relatedOf]} {
        set relatedOf {}
        foreach e $fm::find::entries {
            lassign $e kind path anchor title line
            if {$kind eq "option"} {
                dict lappend relatedOf $path [list [lindex $title end] $line $path $anchor]
            } elseif {$kind eq "subcommand"} {
                set parent [regsub {[^/]+/$} $path ""]
                dict lappend relatedOf $parent [list [lindex $title end] $line $path ""]
            }
        }
    }
    if {[dict get $r anchor] ne "" || [dict get $r kind] eq "option"} { return }
    set path [dict get $r page]
    if {![dict exists $relatedOf $path]} { return }
    set items [dict get $relatedOf $path]
    set dl [dom create dl]
    dom class $dl add fm-related
    foreach it [lrange $items 0 7] {
        lassign $it name line page anchor
        set dt [dom create dt]
        set a [dom create a]
        dom attr $a href [href [dict create page $page anchor $anchor]]
        dom attr $a tabindex 0
        dom text $a $name
        dom append $dt $a
        set dd [dom create dd]
        dom text $dd $line
        dom append $dl $dt
        dom append $dl $dd
    }
    dom append $el $dl
    if {[llength $items] > 8} {
        set p [dom create p]
        dom class $p add fm-desc
        dom text $p "and [expr {[llength $items] - 8}] more on the page"
        dom append $el $p
    }
}

# The default preview of a page or a section: a snippet of its text with
# the match marked, and the first code block of the section.
proc fm::panel::pagePreview {el r query} {
    set code [dict get $r data]
    # A match in the text of a page: the heading of its section first,
    # and the code block of that section.
    set sec [expr {[dict get $r anchor] eq "" ? [fm::find::section $r] : {}}]
    if {[dict size $sec]} {
        set h [dom create a]
        dom class $h add fm-section
        dom attr $h href [href [dict create page [dict get $r page] anchor [dict get $sec anchor]]]
        dom attr $h tabindex 0
        dom text $h [dict get $sec heading]
        dom append $el $h
        if {[dict get $sec data] ne ""} { set code [dict get $sec data] }
    } else {
        describe $el $r
    }
    lassign [lineOf $r 180] a b c
    # A snippet of the text of the code block shows as the code block.
    set flat [regsub -all {\s+} [string trim $code] " "]
    if {$code ne "" && [string first [string range $flat 0 19] [regsub -all {\s+} "$a$b$c" " "]] >= 0} {
        codeBlock $el $code
        return
    }
    set p [dom create p]
    dom class $p add fm-snippet
    foreach {tag t} [list span $a mark $b span $c] {
        if {$t eq ""} { continue }
        set e [dom create $tag]
        dom text $e $t
        dom append $p $e
    }
    dom append $el $p
    if {$code ne ""} { codeBlock $el $code }
}

# The pointer is over the element E of the list: its result is selected.
proc fm::panel::hover {e} {
    variable mine
    variable page
    variable narrow
    # On the search page of a narrow screen, the pane folds below the
    # result: the pointer does not move it.
    if {$page && $narrow} { return }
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
    foreach ch [split $text ""] {
        if {[regexp {[A-Za-z0-9._~-]} $ch]} { append out $ch; continue }
        scan $ch %c cp
        # The bytes of UTF-8, with no command encoding: the build of ztcl
        # in a browser can lack it.
        if {$cp < 0x80} {
            set bytes [list $cp]
        } elseif {$cp < 0x800} {
            set bytes [list [expr {0xC0 | ($cp >> 6)}] [expr {0x80 | ($cp & 0x3F)}]]
        } elseif {$cp < 0x10000} {
            set bytes [list [expr {0xE0 | ($cp >> 12)}] [expr {0x80 | (($cp >> 6) & 0x3F)}] [expr {0x80 | ($cp & 0x3F)}]]
        } else {
            set bytes [list [expr {0xF0 | ($cp >> 18)}] [expr {0x80 | (($cp >> 12) & 0x3F)}] [expr {0x80 | (($cp >> 6) & 0x3F)}] [expr {0x80 | ($cp & 0x3F)}]]
        }
        foreach b $bytes { append out [format %%%02X $b] }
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
            variable page
            variable enters
            variable query
            if {$sel >= 0 && $open && [dict exists $enters [dict get [lindex $shown $sel] kind]]} {
                [dict get $enters [dict get [lindex $shown $sel] kind]] [lindex $shown $sel] $query
            } elseif {$sel >= 0 && $open} {
                dom go [href [lindex $shown $sel]]
            } elseif {$page} {
                if {$n} { select 0 }
            } else {
                dom go ${root}search/?q=[urlencode [string trim [dom value $field]]]
            }
        }
        Escape {
            variable page
            if {[dom value $field] ne ""} {
                dom value $field ""
                show ""
            } elseif {!$page} {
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
    variable page
    if {$page && ($key eq "/" || [string tolower $key] eq "k")} {
        dom focus $field
        return
    }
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
    variable page
    if {$page} { return }
    if {[dict exists $mine $e] || ($inside ne "" && $e eq $inside)} { return }
    # The search button of a narrow screen puts the focus in the field:
    # a click that leaves the focus there does not close it.
    if {[dom query "#site-q:focus"] ne ""} { return }
    set back $e
    expand 0
    dom class [dom query form.search] remove fm-open
}

# --- The search page ---

# The search page: the list of the results and the pane of the selected
# result are parts of the page (lib/build.tcl writes them, so the first
# paint has their place), and the field of the page is the combobox. The
# results are all of `find`, in their groups with no cap, and a query
# with a typo has the line "Did you mean". The loader puts the query in
# the URL from the attribute data-fm-url. A page of an older build has
# the list #search-results only: the parts go after it.
proc fm::panel::searchPage {query} {
    variable field
    variable el
    variable mine
    variable page 1
    variable limit 40
    variable keys
    set field [dom query #search-q]
    set box [dom query #fm-page]
    if {$box eq ""} {
        set old [dom query #search-results]
        set box [el panel div {id fm-page class fm-page}]
        dom append $box [el did p {id fm-did class "fm-did fm-hidden"}]
        dom append $box [el answer section {id fm-answer class "fm-answer fm-hidden" aria-label "Answer"}]
        dom append $box [el strip div {id fm-strip class "fm-strip fm-hidden"}]
        dom append $box [el none p {id fm-none class "fm-none fm-hidden"}]
        set cols [el cols div {class fm-cols}]
        dom append $cols [el list div {id fm-list role listbox aria-label "Search results"}]
        dom append $cols [el pane div {id fm-pane class fm-pane role region aria-label "Preview"}]
        dom append $box $cols
        dom append [dom query main] $box
        if {$old ne ""} { hide $old 1 }
    }
    foreach {k sel} {panel #fm-page did #fm-did answer #fm-answer strip #fm-strip none #fm-none list #fm-list pane #fm-pane status #search-status} {
        set e [dom query $sel]
        if {$e ne ""} { dict set el $k $e }
    }
    dict set mine $field 1
    dict set mine $box 1
    foreach {k v} {role combobox aria-expanded true aria-controls fm-list
            aria-autocomplete list autocomplete off spellcheck false} {
        dom attr $field $k $v
    }
    # Tab, Home, and End keep their action in the field of the page.
    dom on $field input {fm::panel::show %value}
    dom on $field keydown {fm::panel::fieldKey %key %mods} -prevent [concat $keys PageDown PageUp]
    dom on [dict get $el list] mouseover {fm::panel::hover %target}
    dom on [dict get $el pane] keydown {fm::panel::paneKey %key %mods} -prevent {ArrowLeft Escape}
    if {$query ne ""} { dom value $field $query }
    show [dom value $field]
}
