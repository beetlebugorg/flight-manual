# SPDX-License-Identifier: MIT
#
# The templates of a style, with no access to the host. A template is
# HTML with slots such as {{content}}. A slot has no logic: `fill` puts
# the value of each slot in its place in one pass over the template, so
# a value that has the text "{{" stays as it is. A slot with no value is
# an error. `check` gives the faults of the rules of the page template:
# a <main> with the slot {{content}} in it, a <nav> with a name, and a
# link to the main part as the first link of the page.

namespace eval fm::template {}

proc fm::template::fill {template slots where} {
    set out ""
    set at 0
    foreach {all name} [regexp -all -indices -inline {\{\{([a-z][a-z-]*)\}\}} $template] {
        lassign $all s e
        set key [string range $template {*}$name]
        if {![dict exists $slots $key]} {
            return -code error -errorcode {FM TEMPLATE} "$where: unknown slot \{\{$key\}\}: the slots are [join [lsort [dict keys $slots]] {, }]"
        }
        append out [string range $template $at [expr {$s - 1}]] [dict get $slots $key]
        set at [expr {$e + 1}]
    }
    append out [string range $template $at end]
    return $out
}

proc fm::template::check {template where} {
    set errors {}
    set main [string first <main $template]
    set content [string first \{\{content\}\} $template]
    set close [string first </main> $template]
    if {$main < 0 || $content < $main || $close < $content} {
        lappend errors "$where: the slot {{content}} must be in a <main> element"
    } elseif {![regexp {<main[^>]*\sid="([^"]+)"} $template -> id]} {
        lappend errors "$where: the <main> element needs an id for the skip link"
    }
    if {![regexp {<nav[^>]*\saria-label="[^"]+"} $template]} {
        lappend errors "$where: a <nav> element needs a name (aria-label)"
    }
    set href ""
    regexp {<a\s[^>]*?href="([^"]*)"} $template -> href
    if {[info exists id] && $href ne "#$id"} {
        lappend errors "$where: the first link must go to the main part: href=\"#$id\""
    }
    return $errors
}
