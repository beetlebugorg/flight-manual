# SPDX-License-Identifier: MIT
#
# The plugin "Make a widget" (docs/dev/text-to-ui.md). A site turns it on
# with the key plugins of its site file:
#
#   plugins {fm:web/text2ui/plugin.tcl}
#
# It needs "panel 1". The hook searchext copies the parser of
# lib/text2ui/ and web/text2ui/make.tcl into assets/t2u/, and the panel
# runs them after its own files. A site with the file text2ui-model.b64
# next to its site file or at the top of its source folder (the base64
# of a model of "text2ui.tcl train", made with "text2ui.tcl export")
# and the capability file gets the search decoder
# in a build of ztcl with ztcl::tensor; else the panel uses the rules.
# The fence make-widget puts the same box on a page. The hook head adds web/text2ui/live.js and make.css. live.js draws the
# code with the WebAssembly build of ztk of the site: play/ztk.js and
# play/ztk.wasm, or the folder of <meta name="t2u-ztk">. A site with no
# ztk build puts the URL of such a folder in the file text2ui-ztk.txt
# next to its site file, and the hook head writes the meta tag.

proc searchext {} {
    set tcl {}
    set copy {}
    foreach f {options lex rules model search prior scope calib hybrid} {
        lappend tcl assets/t2u/$f.tcl
        lappend copy fm:lib/text2ui/$f.tcl assets/t2u/$f.tcl
    }
    lappend tcl assets/t2u/make.tcl
    lappend copy fm:web/text2ui/make.tcl assets/t2u/make.tcl \
        fm:web/text2ui/live.js assets/t2u/live.js fm:web/text2ui/lamp.tcl assets/t2u/lamp.tcl fm:web/text2ui/make.css assets/t2u/make.css
    set data {}
    # The model: text2ui-model.b64 next to the site file, or at the top
    # of the source folder.
    if {[llength [info commands fm::kind]]} {
        foreach f {site:text2ui-model.b64 text2ui-model.b64} {
            if {[fm::kind $f] eq "file"} {
                lappend copy $f assets/t2u/model.b64
                lappend data {assets/t2u/model.b64 t2u::web::model}
                break
            }
        }
    }
    dict create tcl $tcl data $data copy $copy
}

# The fence make-widget: a box with a field and the pane of the request.
# The text of the fence is the first request.
proc fence {page info text} {
    if {[lindex $info 0] ne "make-widget"} {return ""}
    set q [string map {& &amp; < &lt; > &gt; \" &quot;} [string trim $text]]
    return "<div class=\"t2u-page\" data-fm-start>\n<label>Make a widget <input class=\"t2u-q\" type=\"text\" value=\"$q\" placeholder=\"a blue button that says Action\" autocomplete=\"off\" spellcheck=\"false\"></label>\n<div class=\"t2u-out\" aria-live=\"polite\"></div>\n</div>"
}

# The path from PAGE to the top of the site.
proc up {page} {
    set p [dict get $page page]
    set n [llength [lsearch -all -inline -not -exact [split [string trimright $p /] /] ""]]
    if {![string match */ $p] && $p ne ""} { incr n -1 }
    string repeat ../ $n
}

proc head {page} {
    set r [up $page]
    set meta ""
    if {[llength [info commands fm::kind]] && [fm::kind site:text2ui-ztk.txt] eq "file"} {
        set u [string map {& &amp; < &lt; > &gt; \" &quot;} [string trim [fm::read site:text2ui-ztk.txt]]]
        set meta "<meta name=\"t2u-ztk\" content=\"$u\">\n"
    }
    return "$meta<link rel=\"stylesheet\" href=\"${r}assets/t2u/make.css\">\n<script type=\"module\" src=\"${r}assets/t2u/live.js\"></script>"
}
