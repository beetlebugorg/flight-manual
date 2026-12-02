# SPDX-License-Identifier: MIT
#
# The plugin of the Hangar Floor docs site. The hook pages adds the page
# tools.html, made from the header comment of each tool of the skill
# (skills/hangar-floor/assets/NAME.tcl), as tools/build-site.tcl of
# hangar-floor makes it, so that the page cannot differ from the code.
# The page goes after "Try it with no GitHub", the first page of the
# group Reference. The site file gives this plugin `allow file`.
package require ztcl::markdown

proc esc {s} { string map {& &amp; < &lt; > &gt; \" &quot;} $s }

proc tools {} {
    set out "# The tools\n\nThis page has the header of each tool of the skill, as the tool has it, with each option.\n\nRun a tool with a tclsh of Tcl 8.6 or later, or with the program `hangar-floor` (`hangar-floor tick`, `hangar-floor data`).\n"
    foreach name {tick counts estimates tokens milestones data serve gate.template} {
        set body {}
        foreach line [lrange [split [fm::read skills/hangar-floor/assets/$name.tcl] \n] 1 end] {
            if {![string match "#*" $line]} break
            lappend body [regsub {^# ?} $line ""]
        }
        append out "\n## assets/$name.tcl\n\n```\n[string trim [join $body \n] \n]\n```\n"
    }
    append out "\nNext: \[the data format\](data-shapes.html).\n"
    return $out
}

proc pages {list} {
    set html [ztcl::markdown html [tools] -ids 1]
    set page [dict create src "" page tools.html group Reference label "The tools" body $html \
        description "The header of each tool of the Hangar Floor skill, with each option."]
    set out {}
    foreach p $list {
        if {[dict get $p page] eq "data-shapes.html"} { lappend out $page }
        lappend out $p
    }
    return $out
}

# A link to the folder of the tools goes to the page of the tools, as in
# tools/build-site.tcl of hangar-floor.
proc link {page href} {
    expr {[regexp {(^|/)skills/hangar-floor/assets/?$} $href] ? "tools.html" : ""}
}
