# SPDX-License-Identifier: MIT
#
# The plugins of a site, with no access to the host. A plugin is a Tcl
# file of the site. `load` asks the file access of the build for a new
# plugin context:
#
#   {*}$io plugin NAME TEXT ALLOW
#
# gives a command prefix that runs a script in the context of the plugin.
# The script is always a list: a command and its words. main.tcl makes a
# safe child interpreter for it, with the aliases of the capabilities in
# ALLOW, runs TEXT in it, and calls the command through an alias. A test
# gives a namespace.
#
# A plugin defines a proc for each hook that it uses. `call` runs the
# hook of each plugin, in the order of the key plugins:
#
#   pages LIST          the list of pages; gives the list (each plugin
#                       gets the list of the plugin before it)
#   source PAGE TEXT    the Markdown of a page; gives the Markdown
#   fence PAGE INFO TEXT  a fenced code block; gives its HTML, or "" for
#                       the next plugin and then the build
#   link PAGE HREF      a link; gives the URL to write, or "" for the
#                       next plugin and then the build
#   html PAGE BODY      the HTML of a page; gives the HTML
#   nav PAGE NAV        the HTML of the menu of a page; gives the HTML
#   head PAGE           more lines for the <head> of a page
#   page PAGE HTML      the whole HTML of a page, after the templates;
#                       gives the HTML
#   files               more files of the output: a list of paths and
#                       their text
#   search INDEX        the entries of the search index (lib/search.tcl):
#                       a dict with the keys entries, kinds, and synonyms;
#                       gives the dict
#   searchext           the extensions of the panel of the search: a dict
#                       with the keys script (Tcl that runs in the browser
#                       after web/find.tcl and web/panel.tcl), tcl (the
#                       served paths of more Tcl files to run), data
#                       (pairs of a served file and a proc that gets its
#                       text before the first query), and copy (pairs of
#                       a source, such as site:x.tcl or fm:web/x.tcl, and
#                       its output). The hooks of the query, the ranking,
#                       and the preview of each kind of result are in
#                       these scripts.
#
# PAGE is the dict of the page: src, page, group, and label. An error of
# a hook is an error of the build that names the plugin.

namespace eval fm::plugin {
    # Each plugin: its name, its command prefix, and its hooks.
    variable all {}
    variable hooks {pages source fence link html nav head page files search searchext}
}

proc fm::plugin::load {names io allow} {
    variable all
    variable hooks
    set all {}
    foreach name $names {
        set ev [{*}$io plugin $name [{*}$io read $name] $allow]
        set have {}
        foreach h $hooks {
            if {[{*}$ev [list info procs $h]] ne ""} { lappend have $h }
        }
        lappend all [list $name $ev $have]
    }
}

# True when one plugin has the hook.
proc fm::plugin::has {hook} {
    variable all
    foreach p $all {
        if {$hook in [lindex $p 2]} { return 1 }
    }
    return 0
}

proc fm::plugin::run {p hook args} {
    lassign $p name ev
    if {[catch {{*}$ev [list $hook {*}$args]} r]} {
        return -code error -errorcode {FM PLUGIN} "[regsub {^site:} $name ""]: $hook: $r"
    }
    return $r
}

proc fm::plugin::call {hook args} {
    variable all
    switch -- $hook {
        pages - search {
            set value [lindex $args 0]
            foreach p $all { if {$hook in [lindex $p 2]} { set value [run $p $hook $value] } }
            return $value
        }
        searchext {
            # The dicts of the plugins in one: the scripts one after the
            # other, and the lists one after the other.
            set out [dict create script "" tcl {} data {} copy {}]
            foreach p $all {
                if {$hook ni [lindex $p 2]} { continue }
                set r [run $p $hook]
                dict for {k v} $r {
                    switch -- $k {
                        script { dict append out script "# [regsub {^site:} [lindex $p 0] ""]\n$v\n" }
                        tcl - data - copy { dict lappend out $k {*}$v }
                        default { return -code error -errorcode {FM PLUGIN} "[regsub {^site:} [lindex $p 0] ""]: searchext: unknown key \"$k\": must be script, tcl, data, or copy" }
                    }
                }
            }
            return $out
        }
        source - html - nav - page {
            lassign $args page value
            foreach p $all { if {$hook in [lindex $p 2]} { set value [run $p $hook $page $value] } }
            return $value
        }
        fence - link {
            foreach p $all {
                if {$hook ni [lindex $p 2]} { continue }
                set r [run $p $hook {*}$args]
                if {$r ne ""} { return $r }
            }
            return ""
        }
        head - files {
            set out {}
            foreach p $all {
                if {$hook ni [lindex $p 2]} { continue }
                set r [run $p $hook {*}$args]
                if {$hook eq "head"} { append out $r } else { lappend out {*}$r }
            }
            return $out
        }
    }
}
