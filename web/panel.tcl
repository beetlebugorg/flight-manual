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
# The other sites. With data-also (the key search_also of the site
# file), the first query sets data-fm-also-go, the loader fetches
# search.json of each other site, and it gives each index to
# `fm::panel::site`. Each site
# has its own engine, a copy of fm::find (`fm::find::site`), and a group
# "In NAME" after the groups of this site. A fetch that fails drops that
# site with no error (`fm::panel::siteGone`). When a query first shows
# results of a site, the panel puts its name in data-fm-also-text, and
# the loader gives the text of search.txt of that site to
# `fm::panel::siteText`, for its snippets.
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
# and the button Copy, or Ctrl+C in the field with no selected text,
# copies the example of the pane. No key of a single letter has a
# binding: a letter always goes to the field that has the focus.
#
# The previews. A preview proc of a kind fills the pane:
# `preview KIND PROC` sets it, and PROC gets the element of the pane, the
# result (a dict of fm::find::find), and the query. The defaults: a
# command shows its usage line and its example as a terminal, with its
# result; another kind shows a snippet of its page with the match marked,
# and the first code block of its section. A button with the attribute
# data-fm-copy copies its value.
#
# Live windows. With the module of ztk (`<meta name="fm-ztk">`), the
# loader sets `live` to 1. Then `liveBox` makes an element that the
# loader fills with a canvas and a live window of the code, in a new
# instance of ztk with its own limits, and "Run it here" runs its
# example in such a window. The loader gives the output to `liveDone`,
# and calls `liveRedraw` when the fonts of ztk come and when the color
# scheme changes. An extension draws more with `ztk::snapshot` in this
# interpreter, and with `onLive`.

namespace eval fm::panel {
    variable root ""
    variable el {}
    variable mine {}
    variable shown {}
    variable starts {}
    variable sel -1
    # 1 while the selected result is only marked, not active for a screen
    # reader: the field has no aria-activedescendant (see select).
    variable quiet 0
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
    # The filters of the field, as pills before its text: each a word of
    # a filter of the query, such as "command:" or "in:Reference"
    # (fm::find::parse). The ghost: the text that completes the text of
    # the field, after the caret. tabbed: 1 when the loader used the key
    # Tab for the ghost or a filter.
    variable pills {}
    variable ghost ""
    variable tabbed 0
    # The rows with a handler of a click.
    variable clicks {}
    # The state of each field that is not the field of now: its pills
    # and its box (`use`). The rows of the list of each field of a page
    # that filters a list (`localList`).
    variable fstate {}
    variable rowsOf {}
    # In a panel with live windows: the element of the window of the
    # last box, and a proc that gets a result and gives 1 when its
    # example draws a window (the window shows), or "" for each result.
    variable runArea ""
    variable runWindow ""
    # A proc that gets the code of a run in a live window and gives the
    # code to run, such as the code and a pack of each widget that the
    # code did not show, or "" for the code as it is.
    variable runWrap ""
    # A proc that gets a result and the name of a programming language,
    # and gives the data of the result in that language, or "" when it
    # has none. With "", the panel uses the langs of the entry.
    variable langData ""
    # 1: the panel runs in ztk.wasm, and the loader draws live windows.
    # The loader sets it before it runs this file and the extensions.
    variable live
    if {![info exists live]} { set live 0 }
    # The live windows by number: the proc that gets the output.
    variable lives {}
    variable liveGen 0
    # The procs that run when the loader calls liveRedraw.
    variable onLive {}
    # The other sites of the search (the key search_also): their names
    # and URLs from data-also, the element of the attribute, 1 after the
    # first query set data-fm-also-go on it, and the URL of each site
    # whose index is loaded.
    variable also {}
    variable alsoEl ""
    variable alsoAsked 0
    variable sites {}
    # The names of the sites whose text the panel asked for, in
    # data-fm-also-text, and a key for each site whose text is loaded.
    variable textAsked {}
    variable siteTexts {}
    # The most results of another site in its group of the panel.
    variable siteCap 5
}

# A live window of CODE in a new element of size W by H CSS pixels, with
# a window of the same size in logical pixels. The loader gives the
# output to DONE, a command that gets ok (1 or 0), the result or the
# error, and the output of puts. Gives the element, or "" when the panel
# has no live windows. The element has a fixed size, so the window does
# not move the page.
proc fm::panel::liveBox {code w h {done ""}} {
    variable live
    variable lives
    variable liveGen
    if {!$live} { return "" }
    set n [incr liveGen]
    set box [dom create div]
    dom class $box add fm-live
    dom style $box width ${w}px
    dom style $box height ${h}px
    dom attr $box data-fm-live-id $n
    dom attr $box data-fm-live-size "$w $h"
    dom attr $box data-fm-live $code
    dict set lives $n $done
    return $box
}

# The loader ran the code of the live window N.
proc fm::panel::liveDone {n ok res out} {
    variable lives
    if {![dict exists $lives $n]} { return }
    set done [dict get $lives $n]
    dict unset lives $n
    if {$done ne ""} { {*}$done $ok $res $out }
}

# Adds PROC to the procs that run when the fonts of ztk come or the
# color scheme changes, such as a strip of `ztk::snapshot` pictures.
proc fm::panel::onLive {proc} {
    variable onLive
    if {$proc ni $onLive} { lappend onLive $proc }
}

proc fm::panel::liveRedraw {} {
    variable onLive
    foreach p $onLive {
        if {[catch {$p} msg]} { puts stderr "liveRedraw $p: $msg" }
    }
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
    # The other sites of the search: data-also of the search page, else
    # of the form of the field.
    foreach sel {#fm-page #search-results form.fm-search} {
        set e [dom query $sel]
        if {$e ne "" && [dom attr $e data-also] ne ""} {
            variable alsoEl $e
            variable also [split [string trim [regsub -all {\s+} [dom attr $e data-also] " "]] " "]
            break
        }
    }
    if {$first eq "page"} {
        searchPage $query
        dom on $body keydown {fm::panel::pageKey %key %mods %target} -prevent {/ Ctrl+k Meta+k}
        return
    }
    set field [dom query #site-q]
    # The fields of a page that filter a list of the page (`addLocal`).
    set locals [dom queryAll {input[data-fm-filter]}]
    if {$field eq "" && [llength $locals]} { set field [lindex $locals 0] }
    if {$field ne ""} {
        setup
        dom on $body keydown {fm::panel::pageKey %key %mods %target} -prevent {/ Ctrl+k Meta+k}
        dom on $body focusin {fm::panel::away %target}
        dom on $body click {fm::panel::away %target}
        foreach l $locals { addLocal $l }
        set f [dom query {input[data-fm-filter]:focus}]
        if {$f ne ""} { use $f }
        if {$first eq "focus"} { show [dom value $field] }
    }
}

# The text of the pages, for the snippets: the panel shows them again.
proc fm::panel::text {data} {
    variable query
    variable field
    fm::find::text $data
    if {$field ne "" && [isOpen]} { show [dom value $field] }
}

# The data of an extension is ready, such as the model of the ranking by
# meaning: the panel shows the query again.
proc fm::panel::again {} {
    variable query
    variable field
    if {$field ne "" && [isOpen]} { show [dom value $field] }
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
    # The count of results shows in fm-status. A screen reader hears the
    # line of fm-said in its place: the count, the first result, and the
    # keys, in words that a voice reads well ("slash", not "/").
    set status [el status p {id fm-status class fm-status aria-hidden true}]
    set said [el said p {id fm-said class visually-hidden role status}]
    # The keys of the search, read with the field.
    set help [el help span {id fm-help class visually-hidden}]
    dom text $help "Type to search. Down arrow moves through the results, and Enter opens one. From any page, press slash, or Command K, to come back to this field."
    dom attr $field aria-describedby fm-help
    dom attr $field aria-keyshortcuts "/ Control+K Meta+K"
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
    set form [formOf $field]
    dom append $form $status
    dom append $form $said
    dom append $form $help
    dom append $form $panel
    dom on $field input {fm::panel::typed %value}
    dom on $field keydown {fm::panel::fieldKey %key %mods} -prevent $keys
    dom on $field focusin [list fm::panel::use $field]
    dom on $panel focusin {set ::fm::panel::inside %target}
    dom on $panel mousedown {set ::fm::panel::inside %target}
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

# The group of the result R in its own site: the group of a result of
# another site is "In NAME", and the key `of` has its group there.
proc fm::panel::groupIn {r} {
    expr {[dict exists $r of] ? [dict get $r of] : [dict get $r group]}
}

# The label of the kind of the result R.
proc fm::panel::kindLabel {r} {
    label [groupIn $r]
}

# The line of a result: a list of the text before the match, the match,
# and the text after it. The usage line of a command, else the snippet
# of the text of the page, else the line of the entry.
proc fm::panel::lineOf {r {width 90}} {
    # A result of another site: the snippet of the engine of that site,
    # when its text is loaded, else the line of its entry.
    if {[dict exists $r site]} {
        variable siteTexts
        set name [dict get $r site]
        set text [expr {[dict get $r of] eq [dict get [set ::fm::find::site::${name}::groupOf] text]}]
        if {![dict exists $siteTexts $name] || (!$text && [dict get $r kind] in {command subcommand option})} {
            return [list "" "" [dict get $r line]]
        }
        return [::fm::find::site::${name}::snippet $r $width]
    }
    # A command that matches by the text of its page, not by its name,
    # shows the text of the match, not its usage line.
    set text [expr {[groupIn $r] eq [dict get $::fm::find::groupOf text]}]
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
    dom attr $o href [expr {[dict get $r kind] eq "filter" ? "#fm-filter" : [href $r]}]
    dom attr $o aria-selected false
    # A click on a filter row makes its pill.
    variable clicks
    if {![dict exists $clicks $i]} {
        dom on $o click [list fm::panel::rowClick $i]
        dict set clicks $i 1
    }
    set more [expr {[dict get $r kind] eq "more"}]
    dom class $o [expr {$more ? "add" : "remove"}] fm-more
    # The title, with the part that matches the query in bold.
    lassign [titleMatch [dict get $r title] $query] a b c
    dom text $ta $a
    dom text $tm $b
    dom text $tb $c
    dom text $k [expr {$more ? "" : [kindLabel $r]}]
    hide $k $more
    set usage [expr {[dict get $r kind] in {command subcommand option} && [groupIn $r] ne [dict get $::fm::find::groupOf text]}]
    dom class $l [expr {$usage ? "add" : "remove"}] fm-usage
    lassign [expr {$more ? {"" "" ""} : [lineOf $r]}] a b c
    dom text $pre $a
    dom text $m $b
    dom text $post $c
    hide $m [expr {$b eq ""}]
    hide $l [expr {"$a$b$c" eq ""}]
    dom attr $o aria-label [spokenName $r $more [string trim $a$b$c] $usage]
    return $o
}


# The name of the row of the result R for a screen reader, as a sentence:
# "canvas pdf command. Save the canvas as PDF. Use it as: pathname pdf,
# optional dash file with file". The spans of the row have no space
# between them, so the row needs this name. MORE is a row "more"; LINE
# is the text of the line of the row, and USAGE is 1 when it is a usage
# line.
proc fm::panel::spokenName {r more line usage} {
    set name [dict get $r title]
    if {$more} { return $name }
    set kind [kindLabel $r]
    if {$kind ne ""} { append name " [string tolower $kind]" }
    if {!$usage} {
        if {$line ne ""} { append name ". $line" }
        return $name
    }
    set path [dict get $r page]
    if {[dict get $r anchor] eq "" && [dict exists $::fm::find::pageOf $path]} {
        set d [string trim [lindex $::fm::find::pages [dict get $::fm::find::pageOf $path] 2]]
        if {$d ne "" && $d ne $line} { append name ". [string trimright $d .]" }
    }
    if {$line ne ""} { append name ". Use it as: [spokenUsage $line [dict get $r title]]" }
    return $name
}

# The usage line U as words for a screen reader. CMD is the name of the
# command, for the summaries of its options. The words that a call needs
# come first, in their order: "?ARG?" is "optional arg", "..." is "and
# more", and a place holder in capitals is in lower case, so that it is
# a word and not letters. Then each option, as "option -file, write the
# PDF to the file": the summary of the option in the reference, or the
# words of its value when it has no summary.
proc fm::panel::spokenUsage {u {cmd ""}} {
    set parts {}
    set opts {}
    set run {}
    set group {}
    set in 0
    foreach w [split [string map {? " ? "} $u]] {
        if {$w eq ""} { continue }
        if {$w ne "?"} {
            if {$in} { lappend group $w } else { lappend run [spokenWord $w] }
            continue
        }
        if {$in} {
            spokenGroup $group $cmd parts opts
            set group {}
        } elseif {[llength $run]} {
            lappend parts [join $run " "]
            set run {}
        }
        set in [expr {!$in}]
    }
    if {[llength $group]} { spokenGroup $group $cmd parts opts }
    if {[llength $run]} { lappend parts [join $run " "] }
    set out [join $parts ", "]
    foreach o $opts { append out ". $o" }
    return $out
}

# One optional group WS, such as {-file FILE} or {ARG ...}: an option
# goes to the list OPTSVAR, any other group to the list PARTSVAR.
proc fm::panel::spokenGroup {ws cmd partsVar optsVar} {
    upvar 1 $partsVar parts $optsVar opts
    set first [lindex $ws 0]
    if {[string match -?* $first]} {
        set say [optionSummary $cmd $first]
        if {$say eq "" && [llength $ws] > 1} {
            set say "with [join [lmap w [lrange $ws 1 end] { spokenWord $w }] { }]"
        }
        lappend opts [expr {$say eq "" ? "option $first" : "option $first, $say"}]
        return
    }
    lappend parts "optional [join [lmap w $ws { spokenWord $w }] { }]"
}

# The summary of the option OPT of the command CMD in the reference, with
# a small first letter and no last period, or "" when it has none.
proc fm::panel::optionSummary {cmd opt} {
    variable optionSay
    if {![info exists optionSay]} {
        set optionSay {}
        if {[info exists ::fm::find::entries]} {
            foreach e $::fm::find::entries {
                lassign $e kind path anchor title line
                if {$kind eq "option" && $line ne ""} { dict set optionSay $title $line }
            }
        }
    }
    set key "$cmd $opt"
    if {$cmd eq "" || ![dict exists $optionSay $key]} { return "" }
    set s [string trimright [string trim [dict get $optionSay $key]] .]
    # A first word in capitals, such as PDF, stays as it is.
    if {![string is upper -strict [lindex [split $s] 0]]} {
        set s "[string tolower [string index $s 0]][string range $s 1 end]"
    }
    return $s
}

# One word of a usage line: "..." is "and more", and a place holder in
# capitals is in lower case. An option keeps its name, such as -file.
proc fm::panel::spokenWord {w} {
    if {$w eq "..."} { return "and more" }
    if {[string is upper -strict [string map {_ "" - ""} $w]]} {
        return [string map {_ " "} [string tolower $w]]
    }
    return $w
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
    variable field
    variable shown
    variable starts
    variable limit
    variable root
    # The query is the filters of the pills and the text of the field.
    set q [query $q]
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
    # A field of a page with no text: its list shows each row, and the
    # panel stays closed.
    if {[dom attr $field data-fm-filter] ne "" && [string trim [dom value $field]] eq ""} { set empty 1 }
    set results [expr {$empty ? {} : [fm::find::find $q $limit]}]
    # The groups of the other sites, after the groups of this site. After
    # the first query, the loader fetches their indexes (`alsoStart`).
    if {!$empty} { alsoStart }
    set sgroups [expr {$empty ? {} : [alsoGroups $q [expr {!$page}]]}]
    set counts [fm::find::counts $results]
    set groups [fm::find::groups $results [expr {!$page}]]
    # The filters whose name starts with the word of the field, such as
    # command for "com": the first rows.
    set frows [filterRows]
    if {[llength $frows]} { set groups [linsert $groups 0 Filters $frows] }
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
    if {!$empty && ![llength $groups] && ![llength $sgroups] && $did eq "" && ![dict get [fm::find::parse $q] on]} {
        set near [fm::find::suggest $q]
        if {[llength $near]} { set groups [list "Did you mean" $near] }
    }
    set siteOf {}
    foreach sg $sgroups {
        lassign $sg name rs total site url
        lappend groups $name $rs
        dict set counts $name $total
        dict set siteOf $name [list $site $url]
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
        # A group of another site ends with a row that opens the search
        # page of that site.
        if {!$page && [dict exists $siteOf $name]} {
            lassign [dict get $siteOf $name] site url
            set more [expr {$total - [llength $rs]}]
            lappend rs [dict create kind more group $name page "" anchor "" site $site url ${url}search/?q=[urlencode [string trim $q]] \
                title [expr {$more ? "$more more in $site" : "Search $site"}] line "" data "" score 0 entry -1 terms {}]
        } elseif {!$page && $total > [llength $rs]} {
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
    ghost
    localList $q
    if {$page} {
        foreach p $onShow {
            # The results of this site: an extension reads their pages.
            if {[catch {$p $q [lmap r $shown { if {[dict exists $r site]} continue; set r }]} msg]} { puts stderr "onShow $p: $msg" }
        }
        set n [llength [lsearch -all -not -regexp [lmap r $shown { dict get $r group }] {^(Did you mean|Filters)$}]]
        dom text [dict get $el status] [expr {$empty ? "" : $n == 0 ? "No results for “$t”" : $n == 1 ? "1 result for “$t”" : "$n results for “$t”"}][expr {$empty ? "" : [searched]}]
        # On a narrow screen the first result is not open: the list stays
        # short, and a tap opens a result.
        say $empty $t
        if {$oi && !$narrow} { select 0 1 0 }
        return
    }
    dom text [dict get $el status] [expr {$empty ? "" : $oi == 0 ? "No results" : $oi == 1 ? "1 result" : "$oi results"}][expr {$empty ? "" : [searched]}]
    say $empty $t
    expand [expr {!$empty}]
    if {$oi} { select 0 1 0 }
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
# With ACTIVE 0 the result is only marked: the field gets no
# aria-activedescendant, so a screen reader stays in the field while the
# user types. The results of a new query come that way; a key of the
# list (Down, Up, Home, End) makes the selected result active.
proc fm::panel::select {i {scroll 1} {active 1}} {
    variable el
    variable sel
    variable field
    variable scrub
    variable quiet
    if {$i == $sel && $quiet == !$active} { return }
    if {$sel >= 0 && [dict exists $el o$sel]} { dom attr [dict get $el o$sel] aria-selected false }
    set sel $i
    set quiet [expr {!$active}]
    clear
    if {$i < 0} {
        dom attr $field aria-activedescendant ""
        return
    }
    set o [dict get $el o$i]
    dom attr $o aria-selected true
    dom attr $field aria-activedescendant [expr {$active ? "fm-o$i" : ""}]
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
    dom text $k [kindLabel $r]
    dom append $top $t
    dom append $top $k
    dom append $body $top
    set kind [dict get $r kind]
    variable page
    variable runHere
    set other [dict exists $r site]
    if {$page && $runHere && !$other && $kind in {command subcommand} && [dict get $r data] ne ""} { runBox $body $r }
    if {$kind eq "more"} {
        set p [dom create p]
        dom text $p [expr {$other ? "Enter opens the search page of [dict get $r site] with each result of $query."
            : "Enter opens the search page with each result of $query."}]
        dom append $body $p
        return
    }
    if {$other} {
        sitePreview $body $r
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
    # them, each the code and " => " with its result. In another
    # language than the one of the data, the box shows the code of that
    # language and its result, and runs nothing.
    lassign [dataOf $r] data other note
    if {$other ne ""} { return [langBox $body $r $data $other] }
    set ex [lindex [split [string map [list "\n---\n" \x1f] $data] \x1f] 0]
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
    variable live
    variable runArea
    variable runWindow
    set parts [list $bar $ta $out]
    if {$note ne ""} {
        set n [dom create p]
        dom class $n add fm-lang-note
        dom text $n $note
        set parts [linsert $parts 1 $n]
    }
    if {$live} {
        # The live window of the run, between the field and the output.
        set runArea [dom create div]
        dom class $runArea add fm-run-live
        if {$runWindow ne "" && ![{*}$runWindow $r]} { dom class $runArea add fm-live-text }
        set parts [list $bar $ta $runArea $out]
    }
    foreach e $parts { dom append $box $e }
    dom append $body $box
    set g [incr runGen]
    dom on $b click [list fm::panel::runNow $g $ta $out]
    dom on $ta keydown [list fm::panel::runKey %key %mods $g $ta $out] -prevent {Ctrl+Enter Meta+Enter}
    after 600 [list fm::panel::runNow $g $ta $out 1]
}

# The box of the pane of the search page for the result R in the
# programming language LANG, in BODY: the code of the first example of
# DATA in that language, and its result. The panel runs only the
# language of the data, so the box has no button Run.
proc fm::panel::langBox {body r data lang} {
    set ex [lindex [split [string map [list "\n---\n" \x1f] $data] \x1f] 0]
    regexp {^(.*?)(?: => (.*))?$} $ex -> code want
    set box [dom create div]
    dom class $box add fm-run
    dom class $box add fm-run-lang
    set bar [dom create div]
    dom class $bar add fm-run-bar
    set label [dom create span]
    dom text $label "$lang: the example of [dict get $r title]"
    dom append $bar $label
    dom append $box $bar
    codeBlock $box $code 0 [expr {$want eq "" ? "" : "Gives: $want"}]
    dom append $body $box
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
    variable live
    if {$live} { return [runLive $g $code $out] }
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
    runShow $out $bad $text
}

# Puts TEXT, the output of a run, in OUT. BAD is 1 for an error.
proc fm::panel::runShow {out bad text} {
    if {$text eq ""} { set text "(no output)" }
    catch {
        dom text $out [string trimright $text \n]
        dom class $out [expr {$bad ? "add" : "remove"}] fm-run-error
    }
}

# Runs CODE of the box G in a new live window, in place of the window of
# the last run. The window has a limit of compute units and of memory
# (panel.js). The output comes to `runDone`.
proc fm::panel::runLive {g code out} {
    variable runArea
    variable runWrap
    if {$runWrap ne ""} { set code [{*}$runWrap $code] }
    if {$runArea eq ""} { return }
    catch {
        foreach old [dom queryAll $runArea .fm-live] { dom remove $old }
        dom append $runArea [liveBox $code 320 160 [list fm::panel::runDone $g $out]]
    }
}

proc fm::panel::runDone {g out ok res text} {
    variable runGen
    if {$g != $runGen} { return }
    if {!$ok} {
        append text "error: $res"
    } elseif {$res ne ""} {
        append text $res
    }
    runShow $out [expr {!$ok}] $text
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
    # The example of a command in the language of the page: the part of
    # its page has no code. The box "Run it here" of the search page has
    # it already.
    variable page
    variable runHere
    if {!($page && $runHere) && [dict get $r kind] in {command subcommand} && [dict get $r anchor] eq ""} {
        lassign [dataOf $r] x other note
        if {$note ne ""} { langNote $box $note }
        set x [lindex [split [string map [list "\n---\n" \x1f] $x] \x1f] 0]
        if {$x ne "" && [regexp {^(.*?)(?: => (.*))?$} $x -> code out]} {
            codeBlock $box $code [expr {$other eq ""}] $out
        }
    }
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

# The programming language of the page: the attribute data-lang of
# <body>, which a menu of the site sets, such as the menu Language of
# ztcl. "" when the page has none.
proc fm::panel::lang {} {
    if {[catch {dom attr [dom query body] data-lang} l]} { return "" }
    return $l
}

# The data of the result R in the language of the page, as a list of the
# data, the language when it is not the one of the data of the index,
# and a note. The data of the entry is the default: in the language of
# the index (the key lang), or when the page names no language. A
# language that the entry has (its langs) gives its data. Another
# language gives the data of the entry, and a note that says that the
# entry has no code in that language. With `langData`, its proc gives
# the data in a language in place of the langs of the entry: the panel never shows the code of
# one language in the place of another with no word.
proc fm::panel::dataOf {r} {
    set data [dict get $r data]
    set l [lang]
    set own $::fm::find::lang
    if {$data eq "" || $l eq "" || $own eq "" || $l eq $own || [dict exists $r site] || [dict get $r entry] < 0} {
        return [list $data "" ""]
    }
    variable langData
    if {$langData ne ""} {
        set x [{*}$langData $r $l]
    } else {
        set langs [lindex $::fm::find::entries [dict get $r entry] 7]
        set x [expr {[dict exists $langs $l] ? [dict get $langs $l] : ""}]
    }
    if {$x ne ""} { return [list $x $l ""] }
    return [list $data "" "[dict get $r title] has no example in $l. This is the $own code."]
}

# A note of the language in EL.
proc fm::panel::langNote {el note} {
    set n [dom create p]
    dom class $n add fm-lang-note
    dom text $n $note
    dom append $el $n
}

# The default preview of a command: the usage line, and the example of
# the data of the entry ("CODE => RESULT") as a terminal.
proc fm::panel::commandPreview {el r query} {
    set u [dom create p]
    dom class $u add fm-usage
    dom text $u [dict get $r line]
    dom append $el $u
    describe $el $r
    lassign [dataOf $r] x other note
    if {$note ne ""} { langNote $el $note }
    if {$x ne ""} {
        regexp {^(.*?)(?: => (.*))?$} $x -> code out
        codeBlock $el $code [expr {$other eq ""}] $out
    }
    related $el $r
}

# The description of the page of the result R, in EL: the meta
# description, when the result is a page and not a heading.
proc fm::panel::describe {el r} {
    if {[dict get $r anchor] ne "" || [dict get $r kind] eq "heading"} { return }
    set path [dict get $r page]
    if {![dict exists $::fm::find::pageOf $path]} { return }
    set d [lindex $::fm::find::pages [dict get $::fm::find::pageOf $path] 2]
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
        foreach e $::fm::find::entries {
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
    # A result of another site has the URL of its page.
    if {[dict exists $r url]} { return [dict get $r url] }
    set a [dict get $r anchor]
    return $root[dict get $r page][expr {$a eq "" ? "" : "#$a"}]
}

# A text in a URL, with each byte of its UTF-8 form outside the safe set
# as %XX.
proc fm::panel::urlencode {text} {
    set out ""
    foreach ch [split $text ""] {
        if {[regexp {[A-Za-z0-9._~:-]} $ch]} { append out $ch; continue }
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
            variable tabbed
            if {$tabbed} {
                # The loader used the key for the ghost or a filter.
                set tabbed 0
            } elseif {$open && [llength $starts]} {
                set g [expr {([groupOf $sel] + ($k eq "Tab" ? 1 : -1)) % [llength $starts]}]
                select [lindex $starts $g]
            }
        }
        Enter {
            variable page
            variable enters
            variable query
            if {$sel >= 0 && $open && ![dict exists [lindex $shown $sel] site] && [dict exists $enters [dict get [lindex $shown $sel] kind]]} {
                [dict get $enters [dict get [lindex $shown $sel] kind]] [lindex $shown $sel] $query
            } elseif {$sel >= 0 && $open} {
                dom go [href [lindex $shown $sel]]
            } elseif {$page} {
                if {$n} { select 0 }
            } else {
                dom go ${root}search/?q=[urlencode [string trim [query [dom value $field]]]]
            }
        }
        Escape {
            variable page
            variable pills
            if {[dom value $field] eq "" && [llength $pills]} {
                set pills {}
                drawPills
                show ""
            } elseif {[dom value $field] ne ""} {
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
    variable field
    expand 0
    dom class [formOf $field] remove fm-open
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
    variable ghost
    if {$ghost ne "" && [accept]} {
        variable tabbed 0
        return 1
    }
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

# A key of the page: "/" outside a text field, or Ctrl+K (Cmd+K), puts
# the focus in the search field. No other key of the page has a binding,
# so a letter that the reader types in a field stays in the field.
proc fm::panel::pageKey {key mods target} {
    variable field
    variable page
    set ck [expr {[string tolower $key] eq "k" && $mods in {ctrl meta}}]
    set slash [expr {$key eq "/" && $mods eq "" && ![typing $target]}]
    if {!$ck && !$slash} { return }
    if {!$page} { dom class [formOf $field] add fm-open }
    dom focus $field
}

# 1 when the element E takes text: an input, a text area, a select, or
# an element with contenteditable.
proc fm::panel::typing {e} {
    if {$e eq ""} { return 0 }
    expr {$e in [dom queryAll [dom query body] "input, textarea, select, \[contenteditable\]"]}
}

# The focus or a click went to the element E: outside the field and the
# panel, the panel closes. The element is the one to give the focus back
# to.
proc fm::panel::away {e} {
    variable mine
    variable field
    variable inside
    variable back
    variable page
    if {$page} { return }
    if {[dict exists $mine $e] || ($inside ne "" && $e eq $inside)} { return }
    # The search button of a narrow screen puts the focus in the field:
    # a click that leaves the focus there does not close it.
    if {[dom query "#[dom attr $field id]:focus"] ne ""} { return }
    set back $e
    expand 0
    dom class [formOf $field] remove fm-open
}

# --- Filters ---
#
# A word KIND: in the field, such as "command:" (fm::find::parse),
# becomes a pill before the text of the field: a button with the name of
# the filter and "×". The text of the field searches inside the filters.
# A click on a pill, or Backspace at the start of the text, takes it
# away. The pills go before the field in the box .fm-field, which takes
# the place of the field in its form; the text of the field starts after
# them. The ghost, the completion of the text by the filters
# (fm::find::complete), shows after the text; Tab or Right puts it in
# the field.

# The query of the text TEXT of the field with the pills: the words of
# the pills, then the text. A last pill of a kind and the text are one
# word, as in "command:lsort".
proc fm::panel::query {text} {
    variable pills
    if {![llength $pills]} { return $text }
    set last [lindex $pills end]
    set head [lrange $pills 0 end-1]
    if {[string match *: $last] && $text ne "" && ![string is space [string index $text 0]]} {
        return [join [concat $head [list $last$text]] " "]
    }
    return [join [concat $pills [list $text]] " "]
}

# The text of the field with no filter: a word of a filter becomes a
# pill. A word in: becomes a pill at the space after it, or with FINAL 1
# (the query of the URL). Gives the text that stays.
proc fm::panel::takeFilters {text {final 0}} {
    variable pills
    set out {}
    set words [regexp -all -inline {\S+|\s+} $text]
    set n [llength $words]
    set i 0
    foreach w $words {
        incr i
        if {![regexp {^([A-Za-z]+):([^:].*)?$} $w -> name rest]} { lappend out $w; continue }
        set k [fm::find::filterKind $name]
        if {$k eq ""} { lappend out $w; continue }
        if {$k eq "in"} {
            if {$rest eq "" || ($i == $n && !$final)} { lappend out $w; continue }
            set m [lsearch -inline -nocase -glob [fm::find::menuGroups] [string map {* \\* ? \\? [ \\[} $rest]*]
            set p in:[expr {$m ne "" ? $m : $rest}]
        } else {
            set p [string tolower $name]:
            if {$k ne "site"} {
                # The name of the kind, not its short form.
                set p $k:
            }
            if {$rest ne ""} { lappend out $rest }
        }
        if {$p ni $pills} { lappend pills $p }
    }
    set t [join $out ""]
    # A pill leaves no space at the start of the field.
    return [string trimleft $t]
}

# The input of the field with the text TEXT: its filters become pills,
# then the panel shows the results.
proc fm::panel::typed {text} {
    variable field
    variable pills
    # The value of the field now: keys after the event can have changed
    # it.
    set text [dom value $field]
    set before [llength $pills]
    set rest [takeFilters $text]
    if {[llength $pills] != $before} {
        dom value $field $rest
        drawPills
    }
    show $rest
}

# The pills in the box of the field: a button for each, with the label
# "Filter: NAME, remove".
proc fm::panel::drawPills {} {
    variable pills
    variable field
    variable mine
    set box [fieldBox]
    if {$box eq ""} { return }
    set pb [dict get $box pills]
    foreach b [dom queryAll $pb button] { dom remove $b }
    set chars 0
    set i 0
    foreach p $pills {
        set name [string trimright $p :]
        set b [dom create button]
        dom attr $b type button
        dom class $b add fm-pill
        dom attr $b aria-label "Filter: $name, remove"
        dom attr $b title "Remove the filter $name"
        set t [dom create span]
        dom text $t $name
        set x [dom create span]
        dom class $x add fm-pill-x
        dom attr $x aria-hidden true
        dom text $x ×
        dom append $b $t
        dom append $b $x
        dom on $b click [list fm::panel::unpill $i]
        dom append $pb $b
        dict set mine $b 1
        dict set mine $t 1
        dict set mine $x 1
        incr chars [string length $name]
        incr i
    }
    # The text starts after the pills: the width of a pill is the width
    # of its letters (a monospace font of 12 px, or 14 px on the search
    # page) and its padding, its ×, and the gap.
    variable page
    lassign [expr {$page ? {8.5 34} : {7.3 30}}] cw pw
    set w [expr {[llength $pills] ? round($chars * $cw + [llength $pills] * $pw) : 0}]
    dom style [dict get $box box] --fm-pills ${w}px
    dom class [dict get $box box] [expr {[llength $pills] ? "add" : "remove"}] fm-has-pills
}

# Takes the pill I away (the last one with -1), puts the focus in the
# field, and shows the results. Gives 1 when it took one.
proc fm::panel::unpill {{i -1}} {
    variable pills
    variable field
    if {![llength $pills]} { return 0 }
    if {$i < 0} { set i [expr {[llength $pills] - 1}] }
    set pills [lreplace $pills $i $i]
    drawPills
    dom focus $field
    show [dom value $field]
    return 1
}

# The box of the field: a dict of the box, the pills, and the ghost,
# made the first time. The box takes the place of the field in its
# parent, and the field goes in it.
proc fm::panel::fieldBox {} {
    variable field
    variable fbox
    variable mine
    if {[info exists fbox]} { return $fbox }
    set id [dom attr $field id]
    set parent [dom query "form:has(#$id)"]
    if {$parent eq "" || $id eq ""} { return "" }
    set focused [expr {[dom query "#$id:focus"] ne ""}]
    set kids [dom queryAll $parent ":scope > *"]
    set box [dom create span]
    dom class $box add fm-field
    set pb [dom create span]
    dom class $pb add fm-pills
    set gh [dom create span]
    dom class $gh add fm-ghost
    dom attr $gh aria-hidden true
    set typed [dom create span]
    dom class $typed add fm-ghost-typed
    set more [dom create span]
    dom class $more add fm-ghost-more
    dom append $gh $typed
    dom append $gh $more
    dom append $parent $box
    set after 0
    foreach k $kids {
        if {[dom attr $k id] eq $id} {
            dom append $box $pb
            dom append $box $field
            dom append $box $gh
            set after 1
        } elseif {$after} {
            dom append $parent $k
        }
    }
    foreach e [list $box $pb $gh $typed $more] { dict set mine $e 1 }
    # A field that moves loses the focus: it gets it back, with the
    # caret at the end of its text.
    if {$focused} {
        dom focus $field
        dom value $field [dom value $field]
    }
    set fbox [dict create box $box pills $pb ghost $gh typed $typed more $more]
    return $fbox
}

# The rows of the filters whose name starts with the word of the field,
# such as command for "com": results of the kind filter.
proc fm::panel::filterRows {} {
    variable field
    set t [dom value $field]
    if {![regexp {^\s*([A-Za-z]{2,})$} $t -> w]} { return {} }
    set out {}
    foreach name [fm::find::filterNames] {
        if {$name eq "in" || [string first [string tolower $w] $name] != 0} { continue }
        lappend out [dict create kind filter group Filters page "" anchor "" title "Filter: $name" \
            line "Only the results of the kind $name: $name:TEXT" data $name: score 0 entry -1 terms {}]
    }
    return $out
}

# The ghost of the text of the field: the rest of the best completion of
# the query, when it starts with the text.
proc fm::panel::ghost {} {
    variable field
    variable ghost
    variable pills
    variable query
    variable fbox
    set ghost ""
    set t [dom value $field]
    if {$t ne "" && ![string is space [string index $t end]]} {
        foreach c [fm::find::complete $query 1] {
            if {[string length $c] > [string length $t] && [string equal -nocase -length [string length $t] $c $t]} {
                set ghost [string range $c [string length $t] end]
            }
        }
    }
    # The box of the field comes with the first ghost or pill.
    if {$ghost eq "" && ![info exists fbox]} { return }
    set box [fieldBox]
    if {$box eq ""} { return }
    dom text [dict get $box typed] $t
    dom text [dict get $box more] $ghost
}

# Puts the ghost in the field, or makes the pill of the selected filter
# row: the loader calls it for Tab, and Right calls it with the caret at
# the end. Gives 1 when it did.
proc fm::panel::accept {} {
    variable field
    variable ghost
    variable sel
    variable shown
    variable tabbed
    if {$sel >= 0 && $sel < [llength $shown] && [dict get [lindex $shown $sel] kind] eq "filter" && $ghost eq ""} {
        pillOf [lindex $shown $sel]
        set tabbed 1
        return 1
    }
    if {$ghost eq ""} { return 0 }
    set t [dom value $field]$ghost
    dom value $field $t
    set tabbed 1
    typed $t
    return 1
}

# The pill of the filter row R (Enter, Tab, or a click).
proc fm::panel::pillOf {r args} {
    variable field
    variable pills
    set p [dict get $r data]
    if {$p ni $pills} { lappend pills $p }
    dom value $field ""
    drawPills
    dom focus $field
    show ""
}

# A click on the row I.
proc fm::panel::rowClick {i} {
    variable shown
    if {$i < [llength $shown] && [dict get [lindex $shown $i] kind] eq "filter"} { pillOf [lindex $shown $i] }
}

# The pane of a filter row.
proc fm::panel::filterPreview {el r query} {
    set p [dom create p]
    dom text $p "Enter or Tab makes the filter [dict get $r data] a pill in the field: the search then finds only the results of that kind."
    dom append $el $p
}

# --- A field of a page ---
#
# A page can have more search fields, such as the field of the index of
# a reference: an input with data-fm-filter, the CSS selector of the
# rows of a list of the page, each with the names of its entry in
# data-name. The field is a field of the panel, with its own pills: the
# words of data-fm-pills, such as "command:", are its first pills. While
# the reader types, the rows of the list that are not results of the
# query hide (the class fm-off), so the list and the panel agree.
# data-fm-group is the selector of the parts of the list that hide with
# no row, and data-fm-none the element that shows with no row.

# The form of the field F.
proc fm::panel::formOf {f} {
    dom query "form:has(#[dom attr $f id])"
}

# Makes the input L a field of the panel.
proc fm::panel::addLocal {l} {
    variable mine
    variable keys
    variable fstate
    dict set mine $l 1
    foreach {k v} {role combobox aria-expanded false aria-controls fm-list
            aria-autocomplete list autocomplete off spellcheck false} {
        dom attr $l $k $v
    }
    dom on $l focusin [list fm::panel::use $l]
    dom on $l input [list fm::panel::localInput $l]
    dom on $l keydown {fm::panel::fieldKey %key %mods} -prevent $keys
    # The first pills.
    set words [dom attr $l data-fm-pills]
    if {[string trim $words] ne ""} {
        variable field
        set was $field
        use $l
        variable pills
        takeFilters "$words " 1
        drawPills
        use $was
    }
}

# The input of the field L.
proc fm::panel::localInput {l} {
    use $l
    typed [dom value $l]
}

# Makes F the field of the panel: the panel and its status go in the
# form of F, and the pills and the box of the field before it wait in
# fstate.
proc fm::panel::use {f} {
    variable field
    variable pills
    variable fbox
    variable fstate
    variable el
    if {$f eq $field || $f eq ""} { return }
    if {[dict exists $el panel]} { expand 0 }
    dict set fstate $field [dict create pills $pills fbox [expr {[info exists fbox] ? $fbox : ""}]]
    set field $f
    set pills {}
    unset -nocomplain fbox
    if {[dict exists $fstate $f]} {
        set pills [dict get $fstate $f pills]
        if {[dict get $fstate $f fbox] ne ""} { set fbox [dict get $fstate $f fbox] }
    }
    set form [formOf $f]
    foreach k {status panel} {
        if {[dict exists $el $k]} { dom append $form [dict get $el $k] }
    }
}

# Shows the rows of the list of the field that are results of the query
# Q, and hides the others. With no text after the pills, each row shows.
proc fm::panel::localList {q} {
    variable field
    variable rowsOf
    set sel [dom attr $field data-fm-filter]
    if {$sel eq ""} { return }
    if {![dict exists $rowsOf $field]} {
        set rows {}
        foreach li [dom queryAll $sel] {
            set n [string tolower [dom attr $li data-name]]
            lappend rows $li [lsort -unique [concat [list $n] [split $n " "]]]
        }
        set groups {}
        set gsel [dom attr $field data-fm-group]
        if {$gsel ne ""} {
            foreach g [dom queryAll $gsel] { lappend groups $g [dom queryAll $g $sel] }
        }
        set nsel [dom attr $field data-fm-none]
        dict set rowsOf $field [dict create rows $rows groups $groups \
            none [expr {$nsel ne "" ? [dom query $nsel] : ""}] off {}]
    }
    set st [dict get $rowsOf $field]
    set f [fm::find::parse $q]
    set all [expr {[string trim [dict get $f text]] eq ""}]
    set keep {}
    if {!$all} {
        foreach r [fm::find::find $q 1000] { dict set keep [string tolower [dict get $r title]] 1 }
    }
    set off [dict get $st off]
    set shown 0
    set on {}
    foreach {li names} [dict get $st rows] {
        set show $all
        if {!$show} {
            foreach n $names { if {[dict exists $keep $n]} { set show 1; break } }
        }
        if {$show} { incr shown; dict set on $li 1 }
        # Only a row that changes gets a change of its class.
        if {$show == [dict exists $off $li]} {
            dom class $li [expr {$show ? "remove" : "add"}] fm-off
            if {$show} { dict unset off $li } else { dict set off $li 1 }
        }
    }
    foreach {g rs} [dict get $st groups] {
        set any 0
        foreach li $rs { if {[dict exists $on $li]} { set any 1; break } }
        dom class $g [expr {$any ? "remove" : "add"}] fm-off
    }
    if {[dict get $st none] ne ""} { dom style [dict get $st none] display [expr {$shown ? "none" : "block"}] }
    dict set st off $off
    dict set rowsOf $field $st
}

# --- The other sites of the search ---

# Sets the attribute data-fm-also-go of the element of data-also, one
# time. Then the loader fetches the index search.json of each other site
# of the search, and gives each index to `site`, or the name of a site
# whose fetch failed to `siteGone`.
proc fm::panel::alsoStart {} {
    variable alsoEl
    variable alsoAsked
    if {$alsoAsked || $alsoEl eq ""} { return }
    set alsoAsked 1
    dom attr $alsoEl data-fm-also-go 1
}

# The loader gives the index JSON of the site NAME at URL: the engine
# fm::find::site::NAME loads it, and the panel shows the query again. An
# index that does not load drops the site, with no error.
proc fm::panel::site {name url json} {
    variable sites
    if {[catch {[fm::find::site $name]::load $json}]} {
        catch {namespace delete ::fm::find::site::$name}
        return
    }
    dict set sites $name $url
    again
}

# The fetch of the index of the site NAME failed, such as on a local
# build or on another origin with no CORS: the search has no group of
# that site.
proc fm::panel::siteGone {name} {
    variable sites
    dict unset sites $name
}

# The groups of the other sites with a loaded index for the query Q, in
# the order of data-also: a list of {GROUP RESULTS TOTAL NAME URL} with
# a result. The group is "In NAME". Each result has the keys of `find`
# and site (the name), url (the absolute URL of its page), and of (its
# group in its own site). With CAPPED, a group has at most siteCap
# results. No score mixes with the scores of this site.
proc fm::panel::alsoGroups {q capped} {
    variable also
    variable sites
    variable siteCap
    variable limit
    set out {}
    foreach {name url} $also {
        if {![dict exists $sites $name]} { continue }
        set ns ::fm::find::site::$name
        if {[catch {${ns}::tidy [${ns}::find $q $limit]} rs]} { continue }
        set total [llength $rs]
        if {!$total} { continue }
        askText $name
        if {$capped} { set rs [lrange $rs 0 $siteCap-1] }
        set rs [lmap r $rs {
            set a [dict get $r anchor]
            dict set r url $url[dict get $r page][expr {$a eq "" ? "" : "#$a"}]
            dict set r of [dict get $r group]
            dict set r group "In $name"
            dict set r site $name
            set r
        }]
        lappend out [list "In $name" $rs $total $name $url]
    }
    return $out
}

# Asks the loader for the text of the pages of the site NAME, one time:
# the names of data-fm-also-text are the sites with a result.
proc fm::panel::askText {name} {
    variable textAsked
    variable alsoEl
    if {$name in $textAsked} { return }
    lappend textAsked $name
    if {$alsoEl ne ""} { dom attr $alsoEl data-fm-also-text [join $textAsked " "] }
}

# The loader gives the text of search.txt of the site NAME: its engine
# reads it, and the results of that site show snippets. A fetch that
# failed gives no call: the results keep the lines of their entries.
proc fm::panel::siteText {name data} {
    variable siteTexts
    if {![namespace exists ::fm::find::site::$name]} { return }
    ::fm::find::site::${name}::text $data
    dict set siteTexts $name 1
    again
}

# The end of the status line: the sites that the search searched, such
# as " in this site and ztk", or "" with no other site.
proc fm::panel::searched {} {
    variable also
    variable sites
    set names {}
    foreach {name url} $also {
        if {[dict exists $sites $name]} { lappend names $name }
    }
    if {![llength $names]} { return "" }
    set all [linsert $names 0 "this site"]
    if {[llength $all] == 2} { return " in [join $all " and "]" }
    return " in [join [lrange $all 0 end-1] ", "], and [lindex $all end]"
}

# The pane of the result R of another site, in EL: with the text of that
# site, the heading of the section of the match and a snippet with the
# match marked; else the line of its entry. Then a link to its page.
proc fm::panel::sitePreview {el r} {
    variable siteTexts
    variable sites
    set name [dict get $r site]
    if {[dict exists $siteTexts $name] && [dict get $r anchor] eq ""} {
        set sec [::fm::find::site::${name}::section $r]
        if {[dict size $sec]} {
            set h [dom create a]
            dom class $h add fm-section
            dom attr $h href [dict get $sites $name][dict get $r page]#[dict get $sec anchor]
            dom attr $h tabindex 0
            dom text $h [dict get $sec heading]
            dom append $el $h
        }
    }
    lassign [lineOf $r 180] a b c
    if {"$a$b$c" ne ""} {
        set p [dom create p]
        dom class $p add [expr {$b eq "" && [dict get $r kind] in {command subcommand option} ? "fm-usage" : "fm-snippet"}]
        foreach {tag t} [list span $a mark $b span $c] {
            if {$t eq ""} { continue }
            set e [dom create $tag]
            dom text $e $t
            dom append $p $e
        }
        dom append $el $p
    }
    set go [dom create a]
    dom class $go add fm-go
    dom attr $go href [href $r]
    dom text $go "Open the page on [dict get $r site] ↵"
    dom append $el $go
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
    variable pills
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
    set help [el help span {id fm-help class visually-hidden}]
    dom text $help "Type to search. Down arrow moves through the results, and Enter opens one."
    dom append $box $help
    dom attr $field aria-describedby fm-help
    # Tab, Home, and End keep their action in the field of the page.
    dom on $field input {fm::panel::typed %value}
    dom on $field keydown {fm::panel::fieldKey %key %mods} -prevent [concat $keys PageDown PageUp]
    dom on [dict get $el list] mouseover {fm::panel::hover %target}
    dom on [dict get $el pane] keydown {fm::panel::paneKey %key %mods} -prevent {ArrowLeft Escape}
    if {$query ne ""} {
        # The filters of the query of the URL are pills.
        dom value $field [takeFilters $query 1]
        if {[llength $pills]} { drawPills }
    }
    show [dom value $field]
}

fm::panel::preview filter fm::panel::filterPreview
fm::panel::enter filter fm::panel::pillOf

# The line that a screen reader hears for the results of the query T
# (fm-said, a polite live region): the count, the title of the first
# result, and the key that opens it. A suggestion of "Did you mean" is
# said when no page has the words. The words suit a voice: no symbols,
# and the title comes before the keys, so a user who knows the next step
# can stop the voice early.
proc fm::panel::say {empty t} {
    variable el
    variable shown
    # The search page has its own live region (#search-status).
    if {![dict exists $el said]} return
    if {$empty} { dom text [dict get $el said] ""; return }
    set real {}
    set mean {}
    foreach r $shown {
        set g [dict get $r group]
        if {$g eq "Did you mean"} { if {[dict exists $r title]} { lappend mean [dict get $r title] }; continue }
        if {$g eq "Filters"} continue
        if {[dict exists $r title]} { lappend real [dict get $r title] }
    }
    set n [llength $real]
    if {$n == 0} {
        set line "No results for $t."
        if {[llength $mean]} { append line " Did you mean [lindex $mean 0]?" }
        append line " Press Enter to search all the pages."
    } elseif {$n == 1} {
        set line "One result: [lindex $real 0]. Press Enter to open it."
    } else {
        set line "$n results. The first is [lindex $real 0]. Press Enter to open it, or Down arrow for the next one."
    }
    dom text [dict get $el said] $line
}
