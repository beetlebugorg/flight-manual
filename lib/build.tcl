# SPDX-License-Identifier: MIT
#
# The build of a site, with no access to the host. `site` reads the files
# through the command prefix IO, which main.tcl gives and a test fakes:
#
#   {*}$io read PATH     the text of a file
#   {*}$io files DIR     each file below the folder DIR, sorted
#   {*}$io kind PATH     file, dir, or "" when the path does not exist
#
# A path is relative to the source folder of the site: the folder of the
# site file, or the folder of the option -root. A path that starts with
# "site:" is relative to the folder of the site file, and a path that
# starts with "fm:" is a file of Flight Manual, such as
# fm:styles/modern/page.html.
#
# The build reads the site file, the list of pages, the style, and each
# page. It renders each page with ztcl::markdown: a hook of the links
# gives each link to a page or a file of the site its relative URL, and
# a hook of the headings keeps the anchors, the title, and the table of
# contents of the page, and a hook of the code blocks gives the highlight
# of lib/highlight.tcl.
# The plugins of the site (lib/plugin.tcl) can change the list of pages,
# the Markdown and the HTML of a page, its code blocks and links, and add
# files. After the last page, the build checks the anchor of each link to
# a page, and writes sitemap.xml, and llms.txt and llms-full.txt when the
# site file has a summary. The
# result is a dict: `write` is a list of output paths and their text,
# `copy` is a list of source paths and their output paths, and `pages`
# is the list of pages. A fault of a page does not stop the build of the
# other pages: the build gives each fault in one error at the end.

package require ztcl::markdown
package require ztcl::crypto

namespace eval fm::build {
    # The built-in styles, in the folder styles/ of Flight Manual.
    variable styles {modern manual swiss book beetlebug}
    # The keys of the site file that the command line replaces, such as
    # the style of -style.
    variable force {}
    # The state of one build.
    variable st
    # The PDFs of the run: a hash of the inputs of each, and its result.
    variable pdfcache {}
    # The times of build -time. With timing 1, lap adds the microseconds
    # since the last lap to a phase of times, and each page adds its own
    # time to pagetimes. `clock` is the command that gives the time in
    # microseconds.
    variable timing 0
    variable clock {clock microseconds}
    variable times {}
    variable pagetimes {}
    variable lapt 0
    variable pt0 0
}

# Ends the part of the phase PHASE of the build, with timing 1.
proc fm::build::lap {phase} {
    variable timing
    if {!$timing} { return }
    variable times
    variable lapt
    variable clock
    set now [{*}$clock]
    dict incr times $phase [expr {$now - $lapt}]
    set lapt $now
}

# Starts the time of a page, with timing 1.
proc fm::build::pagestart {} {
    variable timing
    if {!$timing} { return }
    variable clock
    variable pt0 [{*}$clock]
}

# Adds the time since pagestart to the page PAGE, with timing 1.
proc fm::build::pagetime {page} {
    variable timing
    if {!$timing} { return }
    variable pagetimes
    variable pt0
    variable clock
    dict incr pagetimes $page [expr {[{*}$clock] - $pt0}]
}

# The report of build -time: the seconds of each phase, of all the
# build, and of the N slowest pages. ALL is the microseconds of the build.
proc fm::build::timereport {all {n 10}} {
    variable times
    variable pagetimes
    set lines [list "time of each phase:"]
    foreach phase {site plugins read markdown checks pdf templates search meaning other write} {
        if {![dict exists $times $phase]} { continue }
        lappend lines [format "  %-10s %7.2f s" $phase [expr {[dict get $times $phase] / 1e6}]]
    }
    lappend lines [format "  %-10s %7.2f s" all [expr {$all / 1e6}]]
    set slow [lrange [lsort -stride 2 -index 1 -integer -decreasing $pagetimes] 0 [expr {2 * $n - 1}]]
    if {[llength $slow]} {
        lappend lines "the [expr {[llength $slow] / 2}] slowest pages (read, Markdown, checks, template):"
        foreach {page us} $slow {
            lappend lines [format "  %7.3f s  /%s" [expr {$us / 1e6}] $page]
        }
    }
    return [join $lines \n]
}

proc fm::build::esc {text} {
    string map {& &amp; < &lt; > &gt; \" &quot;} $text
}

proc fm::build::fault {msg} {
    variable st
    dict lappend st errors $msg
}

# A fault of a check of lib/checks.tcl: a warning, or an error with
# -strict.
proc fm::build::warn {msg} {
    variable st
    dict lappend st warnings $msg
}

# The list of pages of the site.
proc fm::build::pages {site io} {
    set value [dict get $site pages]
    set docs [fm::url::norm [dict get $site docs]]
    if {[string trim $value] eq ""} {
        if {[{*}$io kind $docs] ne "dir"} {
            return -code error -errorcode {FM SITE} "site.fm: the folder of pages \"$docs\" does not exist"
        }
        set text ""
        foreach f [{*}$io files $docs] {
            if {[string match *.md $f]} { append text [list $f] \n }
        }
        return [fm::sitefile::pagelist $text $docs "the folder $docs"]
    }
    if {[fm::sitefile::pagesfile $value]} {
        if {[{*}$io kind site:$value] ne "file"} {
            return -code error -errorcode {FM SITE} "site.fm: the file of pages \"$value\" does not exist"
        }
        return [fm::sitefile::pagelist [{*}$io read site:$value] $docs $value]
    }
    return [fm::sitefile::pagelist $value $docs "site.fm: pages"]
}

# The folder of the style: a built-in style, or a folder. A relative
# path is relative to the folder of the site file, and can go out of it
# with "..", so a style can live in its own repository. An absolute path
# stays as it is.
proc fm::build::styledir {site io} {
    variable styles
    set name [dict get $site style]
    if {$name in $styles} { return fm:styles/$name }
    if {[string match /* $name]} {
        set dir site:/[fm::url::norm $name]
    } else {
        set dir site:[fm::url::norm $name]
    }
    if {[{*}$io kind $dir] ne "dir"} {
        return -code error -errorcode {FM SITE} "site.fm: the style \"$name\" is not a built-in style ([join $styles {, }]) or a folder"
    }
    return $dir
}

# The text of a template of the style, or of the built-in style modern.
proc fm::build::template {dir name io} {
    if {[{*}$io kind $dir/$name] eq "file"} {
        return [list [regsub {^site:} $dir/$name ""] [{*}$io read $dir/$name]]
    }
    if {[{*}$io kind fm:styles/modern/$name] eq "file"} {
        return [list fm:styles/modern/$name [{*}$io read fm:styles/modern/$name]]
    }
    return [list "" ""]
}

# The hook of the links: the URL to write for HREF on the current page.
proc fm::build::link {href} {
    variable st
    set src [dict get $st src]
    set page [dict get $st page]
    set url [dict get $st site url]
    if {[fm::plugin::has link]} {
        set r [fm::plugin::call link [dict get $st cur] $href]
        if {$r ne ""} { return $r }
    }
    if {[string match $url* $href]} {
        # A link to a URL of the site, as a README has it.
        set rest [string range $href [string length $url] end]
        set frag ""
        regexp {^([^#]*)#(.*)$} $rest -> rest frag
        set tail [expr {$frag eq "" ? "" : "#$frag"}]
        if {[dict exists $st paths $rest]} {
            if {$frag ne ""} { dict lappend st anchors [list $src $rest $frag $href] }
            return [fm::url::rel $page $rest]$tail
        }
        if {[dict exists $st outputs [fm::url::outfile $rest]]} {
            return [fm::url::rel $page $rest]$tail
        }
        fault "$src: link to a missing page of the site: $href"
        return $href
    }
    if {[fm::url::external $href] || [string match /* $href]} {
        return $href
    }
    if {[string match #* $href]} {
        dict lappend st anchors [list $src $page [string range $href 1 end] $href]
        return $href
    }
    set path $href
    set frag ""
    regexp {^([^#]*)#(.*)$} $href -> path frag
    regsub {\?.*$} $path "" path
    set tail [expr {$frag eq "" ? "" : "#$frag"}]
    set target [fm::url::join [fm::url::dir $src] $path]
    if {[dict exists $st srcs $target]} {
        set other [dict get $st srcs $target]
        if {$frag ne ""} { dict lappend st anchors [list $src $other $frag $href] }
        return [fm::url::rel $page $other]$tail
    }
    if {[dict exists $st copies $target]} {
        return [fm::url::rel $page [dict get $st copies $target]]$tail
    }
    set repo [dict get $st site repo]
    if {$repo ne "" && ![string match ..* $target]} {
        # A file of the source tree that is not part of the site: its page
        # in the repository.
        set kind [{*}[dict get $st io] kind $target]
        if {$kind ne ""} {
            set way [expr {$kind eq "dir" ? "tree" : "blob"}]
            return "[string trimright $repo /]/$way/[dict get $st site branch]/$target$tail"
        }
    }
    fault "$src: link to a file that is not a page or a file of the site: $href"
    return $href
}

# The hook of the code blocks: a plugin, then the highlight.
proc fm::build::fence {info text} {
    variable st
    if {[fm::plugin::has fence]} {
        set r [fm::plugin::call fence [dict get $st cur] $info $text]
        if {$r ne ""} { return $r }
    }
    return [fm::highlight::fence $info $text]
}

# The hook of the headings: keeps the anchor, the first heading, and
# the headings of level 2 and 3 for the table of contents.
proc fm::build::heading {level text id} {
    variable st
    dict set st ids $id 1
    dict lappend st levels [list $level $text]
    if {![dict exists $st title]} { dict set st title $text }
    if {$level == 2 || $level == 3} { dict lappend st toc [list $level $text $id] }
    return $id
}

# The text of the first paragraph of BODY, as the meta description.
proc fm::build::summary {body} {
    # No capture group: see fm::search::code.
    if {![regexp -indices {<p>.*?</p>} $body m]} { return "" }
    set text [string range $body [expr {[lindex $m 0] + 3}] [expr {[lindex $m 1] - 4}]]
    set text [string trim [regsub -all {\s+} [regsub -all {<[^>]*>} $text ""] " "]]
    if {[string length $text] > 160} {
        set cut [string last " " $text 157]
        if {$cut < 80} { set cut 157 }
        set text "[string range $text 0 [expr {$cut - 1}]]..."
    }
    return $text
}

# The menu of the page PAGE. A group is a <details> element, open on
# the page of one of its pages. A group "GROUP/PART" is a part of GROUP,
# with a small heading in the group. With PARTS "details", a part is a
# <details class="sub"> of its own after the group, open on the page of
# one of its pages. A page with the key within shows only on the pages
# below that path. OWN is the group of a page that is not in the menu
# and has the key open: the menu opens that group.
proc fm::build::nav {list page {parts labels} {own ""}} {
    set out ""
    set group ""
    set part ""
    set open 0
    set active ""
    set activeGroup ""
    foreach p $list {
        if {![dict exists $p url] && [dict get $p page] eq $page} {
            set active [lindex [split [dict get $p group] /] 0]
            set activeGroup [dict get $p group]
        }
    }
    # A page that is not in the menu opens the group OWN.
    if {$activeGroup eq "" && $own ne ""} {
        set active [lindex [split $own /] 0]
        set activeGroup $own
    }
    # The end of the list of the group and of the part that are open.
    set close [expr {$parts eq "details" ? "</ul>\n</details>\n" : ""}]
    set list [lmap p $list {
        if {[dict exists $p within] && ![string match [dict get $p within]* $page]} { continue }
        set p
    }]
    foreach p $list {
        set g [dict get $p group]
        set i [string first / $g]
        if {$i < 0} {
            set head $g
            set sub ""
        } else {
            set head [string range $g 0 [expr {$i - 1}]]
            set sub [string range $g [expr {$i + 1}] end]
        }
        if {!$open || $head ne $group} {
            if {$open} { append out [expr {$group eq "" || ($part ne "" && $parts eq "details") ? "</ul>\n" : "</ul>\n</details>\n"}] }
            if {$open && $part ne "" && $parts eq "details"} { append out "</details>\n" }
            set group $head
            set part ""
            if {$head ne ""} {
                # With parts as details, a group is open only for a page
                # of the group that is in no part.
                set state [expr {($parts eq "details" ? $activeGroup eq $head : $head eq $active) ? " open" : ""}]
                append out "<details$state><summary>[esc $head]</summary>\n"
            }
            append out "<ul>\n"
            set open 1
        }
        if {$sub ne $part} {
            if {$parts eq "details"} {
                # Each part is a closed group of its own after the group,
                # open for a page of the part.
                append out [expr {$part eq "" ? "</ul>\n</details>\n" : $close}]
                set state [expr {$activeGroup eq "$head/$sub" ? " open" : ""}]
                append out "<details class=\"sub\"$state><summary>[esc $sub]</summary>\n<ul>\n"
            } else {
                append out "</ul>\n<p class=\"part\">[esc $sub]</p>\n<ul>\n"
            }
            set part $sub
        }
        if {[dict exists $p url]} {
            append out "<li><a href=\"[esc [dict get $p url]]\">[esc [dict get $p label]]</a></li>\n"
            continue
        }
        set current [expr {[dict get $p page] eq $page ? { aria-current="page"} : ""}]
        # A page of a numbered group has its number before the label.
        set num [expr {[dict exists $p number] ? "<span class=\"num\">[dict get $p number]</span> " : ""}]
        append out "<li><a href=\"[fm::url::rel $page [dict get $p page]]\"$current>$num[esc [dict get $p label]]</a></li>\n"
    }
    if {$open} { append out [expr {$group eq "" ? "</ul>\n" : "</ul>\n</details>\n"}] }
    return [string map {"<ul>\n</ul>\n" ""} $out]
}

# The word of a link of the pager to the page P: "Go to N" for a page
# of a numbered group, or WORD.
proc fm::build::goto {p word} {
    if {[dict exists $p number]} { return "Go to [dict get $p number]" }
    return $word
}

# The table of contents of a page: its headings of level 2, each with
# its headings of level 3. A page with less than two headings has none.
proc fm::build::toc {heads} {
    if {[llength $heads] < 2} { return "" }
    set out "<nav class=\"toc\" aria-label=\"On this page\">\n<p class=\"toc-title\">On this page</p>\n<ul>\n"
    set inner 0
    set first 1
    foreach h $heads {
        lassign $h level text id
        set item "<a href=\"#[esc $id]\">[esc $text]</a>"
        if {$level == 3 && !$first} {
            if {!$inner} { append out "\n<ul>\n" ; set inner 1 }
            append out "<li>$item</li>\n"
            continue
        }
        if {$inner} { append out "</ul>\n" ; set inner 0 }
        if {!$first} { append out "</li>\n" }
        append out "<li>$item"
        set first 0
    }
    if {$inner} { append out "</ul>\n" }
    append out "</li>\n</ul>\n</nav>\n"
    return $out
}

# The links to the previous and the next page of the list. A link to a
# page of a numbered group says "Go to N" in place of "Previous" or
# "Next".
proc fm::build::pager {list i} {
    set out ""
    set page [dict get [lindex $list $i] page]
    if {$i > 0} {
        set p [lindex $list [expr {$i - 1}]]
        append out "<a class=\"prev\" rel=\"prev\" href=\"[fm::url::rel $page [dict get $p page]]\"><span>[goto $p Previous]</span> [esc [dict get $p label]]</a>\n"
    }
    if {$i + 1 < [llength $list]} {
        set p [lindex $list [expr {$i + 1}]]
        append out "<a class=\"next\" rel=\"next\" href=\"[fm::url::rel $page [dict get $p page]]\"><span>[goto $p Next]</span> [esc [dict get $p label]]</a>\n"
    }
    if {$out eq ""} { return "" }
    return "<nav class=\"pager\" aria-label=\"Previous and next page\">\n$out</nav>\n"
}

# The admonitions of GitHub: a quote that starts with [!NOTE], [!TIP],
# [!IMPORTANT], [!WARNING], or [!CAUTION] gets the class "alert KIND" and
# a title. Its end is the end of the quote, so it needs no change.
proc fm::build::alerts {body} {
    set titles {NOTE Note TIP Tip IMPORTANT Important WARNING Warning CAUTION Caution}
    set out ""
    while {[regexp -indices {<blockquote>\n<p>\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\](?:\n|(</p>\n))} $body all kind only]} {
        lassign $all s e
        set k [string range $body {*}$kind]
        set title "<p class=\"alert-title\">[dict get $titles $k]</p>\n"
        set rest [expr {[lindex $only 0] >= 0 ? "" : "<p>"}]
        append out [string range $body 0 [expr {$s - 1}]]
        append out "<blockquote class=\"alert [string tolower $k]\">\n$title$rest"
        set body [string range $body [expr {$e + 1}] end]
    }
    return $out$body
}

# The HTML changes of a page after the render: the head cells of a table
# get scope="col", a table goes in a box that can scroll on a narrow
# screen, and the admonitions get their class.
proc fm::build::finish {body} {
    set body [string map {
        <th> {<th scope="col">}
        {<th align=} {<th scope="col" align=}
        <table> {<div class="table"><table>}
        </table> </table></div>
    } $body]
    return [alerts [anchors $body]]
}

# The link of each heading h2 to h4 with an id: a link to its own
# anchor, at the end of the text. The style sheet web/anchor.css shows it
# on the hover and on the focus.
proc fm::build::anchors {body} {
    set out ""
    while {[regexp -indices {<(h[234]) id="([^"]*?)">(.*?)</h[234]>} $body all tag id inner]} {
        lassign $all s e
        set t [string range $body {*}$tag]
        set i [string range $body {*}$id]
        set label [string trim [regsub -all {\s+} [regsub -all {<[^>]*>} [string range $body {*}$inner] ""] " "]]
        append out [string range $body 0 [lindex $inner 1]]
        append out "<a class=\"anchor\" href=\"#$i\" aria-label=\"Link to the section [string map {\" &quot;} $label]\">#</a></$t>"
        set body [string range $body [expr {$e + 1}] end]
    }
    return $out$body
}

# The form of the search in the header of each page, for the slot
# {{search}}. It sends the query to the search page. With the panel, the
# form has the key hint, and a button after it opens the field on a
# narrow screen. ALSO is the attribute data-also of the other sites of
# the search (`alsoattr`).
proc fm::build::searchform {root {panel 0} {also ""}} {
    if {$panel} {
        return "<form class=\"search fm-search\" role=\"search\"$also action=\"${root}search/\" method=\"get\"><label class=\"visually-hidden\" for=\"site-q\">Search the pages</label><input id=\"site-q\" type=\"search\" name=\"q\" placeholder=\"Search\" autocomplete=\"off\" spellcheck=\"false\"><kbd class=\"fm-hint\" aria-hidden=\"true\">/</kbd></form><button class=\"fm-find\" type=\"button\" aria-label=\"Search\"><svg width=\"20\" height=\"20\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" aria-hidden=\"true\"><circle cx=\"11\" cy=\"11\" r=\"7\"/><path d=\"m20 20-4-4\"/></svg></button>"
    }
    return "<form class=\"search\" role=\"search\" action=\"${root}search/\" method=\"get\"><label class=\"visually-hidden\" for=\"site-q\">Search the pages</label><input id=\"site-q\" type=\"search\" name=\"q\" placeholder=\"Search\"></form>"
}

# The attribute data-also of the search of the site: the names and the
# URLs of the key search_also, as words with a space between them, for
# web/panel.js and web/panel.tcl. Gives "" with no other site.
proc fm::build::alsoattr {site} {
    if {![dict exists $site search_also] || ![llength [dict get $site search_also]]} { return "" }
    return " data-also=\"[esc [join [dict get $site search_also] " "]]\""
}

# The lines of the <head> of a page for the panel of the search field:
# the folder of the WebAssembly build, the extensions of the site, the
# style sheet, and the loader that runs web/panel.tcl on the first use.
# ROOT is the path to the top of the site. With no panel, it gives "".
proc fm::build::panelhead {site root} {
    variable st
    if {![dict get $site panel]} { return "" }
    set head ""
    set wasm [dict get $site wasm]
    set ztk [dict get $site ztk]
    if {$ztk ne ""} { append head "<meta name=\"fm-ztk\" content=\"[esc $root[string trimright $ztk /]/]\">\n" }
    if {$wasm ne ""} { append head "<meta name=\"fm-wasm\" content=\"[esc $root[string trimright $wasm /]/]\">\n" }
    set sext [dict get $st sext]
    if {[llength [dict get $sext tcl]] || [llength [dict get $sext data]]} {
        set tl [lmap f [dict get $sext tcl] { fm::search::str $f }]
        set dl [lmap pr [dict get $sext data] { string cat "\[" [fm::search::str [lindex $pr 0]] , [fm::search::str [lindex $pr 1]] "\]" }]
        append head "<meta name=\"fm-search-ext\" content=\"[esc "{\"tcl\":\[[join $tl ,]\],\"data\":\[[join $dl ,]\]}"]\">\n"
    }
    append head "<link rel=\"stylesheet\" href=\"${root}assets/panel.css\">\n"
    append head "<script type=\"module\" src=\"${root}assets/panel.js\"></script>\n"
    return $head
}

# The link of the slot {{repo}} of the site, for a page that a plugin
# writes: the command fm::repolink of a plugin.
proc fm::build::siterepo {} {
    variable st
    repolink [dict get $st site repo]
}

# The search field of a page that a plugin writes with the hook files,
# so that each page of the site has the field of the docs pages. ROOT is
# the path from the page to the top of the site, such as "../" or
# "/ztcl/". It gives a dict: form, the field for the header, and head,
# the lines for the <head> (the preloads and the loader of the panel).
# A site with no search gives two empty strings.
proc fm::build::searchparts {root} {
    variable st
    set site [dict get $st site]
    if {![dict get $site search]} { return {form "" head ""} }
    set head ""
    if {[dict get $site panel]} {
        foreach f [panelmodule $site] { append head [fm::build::preloadlink $root$f 1] }
        append head [fm::build::preloadlink ${root}search.json 1]
    }
    append head [fm::build::panelhead $site $root]
    dict create form [fm::build::searchform $root [dict get $site panel] [fm::build::alsoattr $site]] head $head
}

# The preload links of a page, for the site key preload and, with a
# panel, for the files that the loader of the panel fetches: ztcl.mjs,
# ztcl-host.wasm, and search.json. ROOT is the path to the top of the
# site. Each link has the fetch mode of the file that its user opens, so
# the browser makes one request for it: a font and a fetch use CORS with
# the credentials of the same origin ("crossorigin"), a module uses
# modulepreload. The files of the panel have a low priority: they must
# not delay the first paint, and the panel starts on the first use.
proc fm::build::preloads {site root} {
    set links {}
    foreach f [dict get $site preload] {
        lappend links [preloadlink $root$f 0]
    }
    if {[dict get $site panel]} {
        foreach f [panelmodule $site] { lappend links [preloadlink $root$f 1] }
        lappend links [preloadlink ${root}search.json 1]
    }
    return [join $links ""]
}

# The files of the module of the panel, from the top of the site: with
# the key ztk, ztk.js, ztk.wasm, and the regular font of ztk in its
# folder; else ztcl.mjs and ztcl-host.wasm of the key wasm, or of assets/.
proc fm::build::panelmodule {site} {
    set z [dict get $site ztk]
    if {$z ne ""} {
        set d [string trimright $z /]/
        return [list ${d}ztk.js ${d}ztk.wasm ${d}fonts/InterVariable.ttf]
    }
    set w [dict get $site wasm]
    set dir [expr {$w eq "" ? "assets/" : "[string trimright $w /]/"}]
    list ${dir}ztcl.mjs ${dir}ztcl-host.wasm
}

# One preload link for the file HREF. The type comes from the extension.
proc fm::build::preloadlink {href low} {
    set h [esc $href]
    set pri [expr {$low ? " fetchpriority=\"low\"" : ""}]
    switch -- [string tolower [file extension $href]] {
        .woff2 { return "<link rel=\"preload\" href=\"$h\" as=\"font\" type=\"font/woff2\" crossorigin>\n" }
        .woff  { return "<link rel=\"preload\" href=\"$h\" as=\"font\" type=\"font/woff\" crossorigin>\n" }
        .ttf   { return "<link rel=\"preload\" href=\"$h\" as=\"font\" type=\"font/ttf\" crossorigin>\n" }
        .wasm  { return "<link rel=\"preload\" href=\"$h\" as=\"fetch\" type=\"application/wasm\" crossorigin$pri>\n" }
        .mjs - .js { return "<link rel=\"modulepreload\" href=\"$h\"$pri>\n" }
        .css   { return "<link rel=\"preload\" href=\"$h\" as=\"style\">\n" }
        default { return "<link rel=\"preload\" href=\"$h\" as=\"fetch\" crossorigin$pri>\n" }
    }
}

# The files of the panel of the search field: a dict of the source and
# the output. The key ztcl of the site file names a folder of the source
# with a newer ztcl-host.wasm and ztcl.mjs. With the key wasm or ztk, the
# site serves the module itself, and the build copies no ztcl file.
proc fm::build::panelfiles {site} {
    set out [dict create fm:web/panel.js assets/panel.js fm:web/panel.tcl assets/panel.tcl \
        fm:web/find.tcl assets/find.tcl fm:web/panel.css assets/panel.css]
    if {[dict get $site wasm] ne "" || [dict get $site ztk] ne ""} { return $out }
    set z [dict get $site ztcl]
    set z [expr {$z eq "" ? "fm:web/ztcl" : [string trimright $z /]}]
    return [dict merge $out [dict create $z/ztcl.mjs assets/ztcl.mjs $z/ztcl-host.wasm assets/ztcl-host.wasm]]
}

# True when the site ranks by meaning: with the search, the panel in Tcl
# (panel 1), and no "meaning 0".
proc fm::build::meaningon {site} {
    expr {[dict get $site search] && [dict get $site panel] eq "1" && [dict get $site meaning] ne "0"}
}

# The model of the ranking by meaning (lib/meaning.tcl). The
# corpus is the HTML of each page of DONE and each Markdown, Tcl, and
# text file of the folders of the key sources. Gives the text of
# meaning.json and a line for the log of the build.
#
# The cost of a build is small and has a limit:
#
# 1. The key of a model is the SHA-256 of its inputs: the code of
#    lib/meaning.tcl, the options, the index, and the corpus. The file
#    .fm-cache/meaning-KEY.json of the source folder keeps the model, so
#    a build with the same inputs does not train again.
# 2. The file .fm-cache/meaninglast-1.txt keeps the last trained model,
#    the SHA-256 and the size of each file of its corpus, and the path of
#    each entry of its index. When at most `reuse` percent of the bytes
#    of the corpus are new (default 10), the build uses that model again:
#    `fm::meaning::remap` gives its entries the numbers of the new index,
#    and a page that is not in it has no entry.
# 3. Else the build trains, in a new interpreter, with a time limit of
#    `limit` seconds (default 300). After the limit, the build uses the
#    last model, or a model with no token.
#
# A thread of ztcl has a heap of 256 MiB at most, and the training needs
# about 1 GB, so it cannot run in a thread.
proc fm::build::meaning {site done index io} {
    set opts [dict get $site meaning]
    if {$opts eq "1"} { set opts {} }
    set o [dict merge $::fm::meaning::defaults $opts]
    set docs {}
    set pages {}
    foreach p $done {
        lappend docs html [dict get $p body]
        dict set pages [dict get $p page] [dict get $p body]
    }
    if {[dict exists $opts sources]} {
        foreach dir [dict get $opts sources] {
            set dir [fm::url::norm $dir]
            switch -- [{*}$io kind $dir] {
                file { set files [list $dir] }
                dir { set files [{*}$io files $dir] }
                default { fault "site.fm: the source \"$dir\" of meaning does not exist"; continue }
            }
            foreach f $files {
                if {[file extension $f] in {.md .tcl .txt}} { lappend docs text [{*}$io read $f] }
            }
        }
    }
    set k [key [list [fm::meaning::code] $opts $index $docs]]
    set name .fm-cache/meaning-$k.json
    if {![catch {{*}$io cacheget $name} json] && $json ne ""} {
        return [list $json "meaning: the model of the cache"]
    }
    # The last model, and the part of the corpus that is new.
    set sums {}
    set total 0
    foreach {kind text} $docs {
        set n [string length $text]
        dict set sums [key $text] $n
        incr total $n
    }
    set last ""
    if {[catch {{*}$io cacheget .fm-cache/meaninglast-1.txt} last] || [catch {llength $last} n] || $n != 3} {
        set last ""
    }
    package require ztcl::json
    set d [ztcl::json parse $index]
    if {$last ne ""} {
        lassign $last old paths ljson
        set new 0
        dict for {h n} $sums { if {![dict exists $old $h]} { incr new $n } }
        set pct [expr {$total ? 100.0 * $new / $total : 0.0}]
        if {$pct <= [dict get $o reuse]} {
            set json [fm::meaning::remap $ljson $paths $d [dict get $o weight]]
            catch {{*}$io cacheput $name $json}
            return [list $json [format "meaning: the last model, with %.1f%% of the text new" $pct]]
        }
    }
    # The clock is for the log only.
    if {[catch {clock milliseconds} t0]} { set t0 "" }
    if {[catch {fm::meaning::isolated $index $docs $pages $opts [dict get $o limit]} res ropts]} {
        # The error keeps the trace of the training, with the command that
        # failed in the new interpreter.
        if {$res ne "time limit exceeded"} { return -options $ropts $res }
        set secs [dict get $o limit]
        if {$last ne ""} {
            set json [fm::meaning::remap $ljson $paths $d [dict get $o weight]]
            return [list $json "meaning: the training passed the limit of $secs s; the last model"]
        }
        set json [fm::meaning::empty [dict get $o weight]]
        return [list $json "meaning: the training passed the limit of $secs s; a model with no token"]
    }
    lassign $res json stats
    set ms [expr {$t0 eq "" || [catch {clock milliseconds} t1] ? 0 : $t1 - $t0}]
    set paths [lmap e [dict get $d entries] { lindex $e 1 }]
    catch {{*}$io cacheput $name $json}
    catch {{*}$io cacheput .fm-cache/meaninglast-1.txt [list $sums $paths $json]}
    return [list $json [format "meaning: trained in %.1f s" [expr {$ms / 1000.0}]]]
}

# The content of the search page. web/search.js fills the list; with the
# panel, web/panel.tcl fills the list #fm-list and the pane #fm-pane. The
# page has the place of each part before the script runs, so the first
# paint does not move: the status line, the line "Did you mean", the
# answer card of a question, the strip of an extension, and the columns
# of the list and the pane. ALSO is the attribute data-also of #fm-page
# (`alsoattr`).
proc fm::build::searchpage {page {panel 0} {also ""}} {
    set root [fm::url::rel $page ""]
    set form "<h1 id=\"search\">Search</h1>
<form class=\"search-page\" role=\"search\" action=\"./\" method=\"get\">
<label for=\"search-q\">Words to find</label>
<input id=\"search-q\" type=\"search\" name=\"q\" placeholder=\"Search the pages\" autocomplete=\"off\" spellcheck=\"false\">
<button type=\"submit\">Search</button>
</form>
"
    if {!$panel} {
        return "$form<p id=\"search-status\" role=\"status\"></p>
<ol id=\"search-results\" data-index=\"${root}search.json\" data-root=\"$root\"></ol>
<noscript><p>The search needs JavaScript. The menu has each page.</p></noscript>
"
    }
    return "$form<div class=\"fm-page-bar\"><p id=\"search-status\" role=\"status\"></p><p class=\"fm-page-keys\" aria-hidden=\"true\"><kbd>↑↓</kbd> move <kbd>→</kbd> preview <kbd>Enter</kbd> open <kbd>Esc</kbd> clear</p></div>
<div id=\"fm-page\" class=\"fm-page\"$also>
<p id=\"fm-did\" class=\"fm-did fm-hidden\"></p>
<section id=\"fm-answer\" class=\"fm-answer fm-hidden\" aria-label=\"Answer\"></section>
<div id=\"fm-strip\" class=\"fm-strip fm-hidden\"></div>
<p id=\"fm-none\" class=\"fm-none fm-hidden\"></p>
<div class=\"fm-cols\"><div id=\"fm-list\" role=\"listbox\" aria-label=\"Search results\"></div><div id=\"fm-pane\" class=\"fm-pane fm-hidden\" role=\"region\" aria-label=\"Preview\"></div></div>
</div>
<noscript><p>The search needs JavaScript. The menu has each page.</p></noscript>
"
}

# The link of the icon FILE of the output. The kind and the size come
# from the name: favicon-32.png is 32 by 32, apple-touch-icon.png is for
# the home screen of a phone, and an .ico file has the size 32 by 32 so
# that a browser takes the SVG file before it.
proc fm::build::iconlink {root file} {
    set name [lindex [split $file /] end]
    set href [esc $root$file]
    if {[string match apple-touch-icon*.png $name]} { return "<link rel=\"apple-touch-icon\" href=\"$href\">\n" }
    switch -glob -- $name {
        *.svg { return "<link rel=\"icon\" type=\"image/svg+xml\" href=\"$href\">\n" }
        *.ico { return "<link rel=\"icon\" sizes=\"32x32\" href=\"$href\">\n" }
    }
    if {[regexp {(\d+)\.png$} $name -> n]} { return "<link rel=\"icon\" type=\"image/png\" sizes=\"${n}x$n\" href=\"$href\">\n" }
    return "<link rel=\"icon\" type=\"image/png\" href=\"$href\">\n"
}

# The link of the slot {{repo}}: the GitHub mark as a link to REPO, when
# REPO is a repository on github.com, or "". The mark is the one of
# GitHub (Octicons, MIT), with no change: GitHub permits it only as a
# link to GitHub.
# The parts of the choice of a code language, for the key
# code_languages: a list of the head, the menu of the slot
# {{code-lang}}, and the attribute of <html>. Each is "" with no key.
#
# The head has a script that reads the choice of the reader from
# localStorage (the key fm-code-lang) and sets data-code-lang of <html>
# before the first paint, a style that hides each element of the body
# with another data-code-lang, and assets/code-lang.js
# (web/code-lang.js). The attribute of <html> is the default, the first
# language, so a page with no script shows the default. The menu is
# hidden until the script shows it. The choice is a code language, not
# the spoken language of the page: it never sets lang or hreflang.
proc fm::build::codelang {site root} {
    set langs [dict get $site code_languages]
    if {![llength $langs]} { return {"" "" ""} }
    set ids [dict keys $langs]
    set first [lindex $ids 0]
    set head "<script>try{var c=localStorage.getItem(\"fm-code-lang\");if(c&&[str " [join $ids " "] "].indexOf(\" \"+c+\" \")>=0)document.documentElement.dataset.codeLang=c}catch(e){}</script>\n"
    set hide {}
    foreach id $ids {
        lappend hide "html\[data-code-lang=\"$id\"\] body \[data-code-lang\]:not(\[data-code-lang=\"$id\"\])"
    }
    append head "<style>[join $hide ,\n]{display:none!important}\n.fm-code-lang\[hidden\]{display:none}</style>\n"
    set json "{[join [lmap {id name} $langs { string cat [str $id] : [str $name] }] ,]}"
    append head "<script src=\"${root}assets/code-lang.js\" data-langs=\"[esc $json]\" defer></script>\n"
    set opts ""
    foreach {id name} $langs { append opts "<option value=\"[esc $id]\">[esc $name]</option>" }
    set icon {<svg class="fm-code-lang-icon" width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5.5 4 1.5 8l4 4M10.5 4l4 4-4 4"/></svg>}
    set menu "<label class=\"fm-code-lang\" hidden>$icon<span class=\"fm-code-lang-name\">Code:</span><select class=\"fm-code-lang-select\" aria-label=\"Code language\">$opts</select></label>"
    return [list $head $menu " data-code-lang=\"[esc $first]\""]
}

# A JSON string.
proc fm::build::str {text} {
    return "\"[string map {\\ \\\\ \" \\\" \n \\n \t \\t} $text]\""
}

proc fm::build::repolink {repo} {
    if {![regexp {^https://github\.com/[^/?#]+/[^/?#]+/?$} $repo]} { return "" }
    return "<a class=\"repo\" href=\"[esc [string trimright $repo /]]\" aria-label=\"GitHub\" title=\"The source on GitHub\"><svg width=\"20\" height=\"20\" viewBox=\"0 0 16 16\" fill=\"currentColor\" aria-hidden=\"true\"><path d=\"M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z\"/></svg></a>"
}

# The redirect pages of the key redirects: a list of the output file of
# each old path and its HTML. The page sends the reader to the URL of the
# new page with a refresh, has it as its canonical URL, and has a link to
# it. An old path that is the path of a page or another file of the
# output, or a target that is not a page file or a URL, is a fault. The
# pages are not in the search, the sitemap, or llms.txt.
proc fm::build::redirects {site where} {
    variable st
    set url [dict get $site url]
    set lang [esc [dict get $site lang]]
    set out {}
    foreach {old new} [dict get $site redirects] {
        set file [fm::url::outfile $old]
        if {[dict exists $st outputs $file]} {
            set what [dict get $st outputs $file]
            fault "$where: the old path $old of redirects goes to $file, a file of the site too ([expr {$what eq "redirect" ? "another redirect" : $what}])"
            continue
        }
        if {[fm::url::external $new]} {
            set to $new
        } elseif {[dict exists $st srcs $new]} {
            set to $url[dict get $st srcs $new]
        } else {
            fault "$where: the target $new of the old path $old of redirects is not a page file of the site or a URL"
            continue
        }
        dict set st outputs $file redirect
        set to [esc $to]
        lappend out $file "<!doctype html>\n<html lang=\"$lang\"><head><meta charset=\"utf-8\">\n<title>The page moved</title>\n<meta http-equiv=\"refresh\" content=\"0; url=$to\">\n<link rel=\"canonical\" href=\"$to\">\n<meta name=\"robots\" content=\"noindex\">\n</head><body>\n<p>The page moved to <a href=\"$to\">$to</a>.</p>\n</body></html>\n"
    }
    return $out
}

# The links of the key links: a list of the text, the kind (page or
# url), and the page path or the URL of each. A page file that is not a
# page of the site is a fault.
proc fm::build::sitelinks {site where {key links}} {
    variable st
    set out {}
    foreach {text to} [dict get $site $key] {
        if {[fm::url::external $to]} {
            lappend out $text url $to
        } elseif {[dict exists $st srcs $to]} {
            lappend out $text page [dict get $st srcs $to]
        } else {
            fault "$where: the target $to of $key is not a page file of the site or a URL"
        }
    }
    return $out
}

# The slot {{license}}: " · " and the key license, or "". A key of
# groups of three, a label, a name, and a URL or "", is a license for
# each group, such as the code and the docs: the label, then the name as
# a link to the URL.
proc fm::build::licensehtml {license} {
    if {$license eq ""} { return "" }
    if {[licenseparts $license]} {
        set html ""
        foreach {label name url} $license {
            set n [esc $name]
            if {$url ne ""} { set n "<a href=\"[esc $url]\">$n</a>" }
            append html " · [esc $label] $n"
        }
        return $html
    }
    return " · [esc $license]"
}

# 1 when the key license is groups of three, a label, a name, and a URL
# or "", else 0: a name such as {CC BY 4.0} is one license.
proc fm::build::licenseparts {license} {
    if {[catch {llength $license} n] || $n < 3 || $n % 3} { return 0 }
    foreach {label name url} $license {
        if {$url ne "" && ![regexp {^https?://\S+$} $url]} { return 0 }
    }
    return 1
}

# The slot {{links}} of the page P at PAGE: a link for each pair of the
# key links, in order. The link to the page itself has
# aria-current="page". The page not found (key root) gets URLs from the
# root of the site.
proc fm::build::linkshtml {p page root {key links}} {
    variable st
    set html ""
    if {![dict exists $st $key]} { return "" }
    foreach {text kind to} [dict get $st $key] {
        set cur ""
        if {$kind eq "url"} {
            set href $to
        } else {
            set href [expr {[dict exists $p root] ? "$root$to" : [fm::url::rel $page $to]}]
            if {$to eq $page} { set cur { aria-current="page"} }
        }
        append html "<a href=\"[esc $href]\"$cur>[esc $text]</a>"
    }
    return $html
}

# The HTML of the page P: the head that Flight Manual writes, then the
# templates of the style. TPL has the templates and the style sheets.
# The result is "" after a fault of a template.
proc fm::build::document {site tpl p nav pager script} {
    variable st
    set page [dict get $p page]
    set root [fm::url::rel $page ""]
    if {$root eq "./"} { set root "" }
    # The page not found has the key root: the URL of the site.
    if {[dict exists $p root]} { set root [dict get $p root] }
    set lang [esc [dict get $site lang]]
    set url [dict get $site url]
    set stitle [dict get $site title]
    set title [dict get $p title]
    set full [expr {$title eq $stitle ? [esc $title] : "[esc $title] · [esc $stitle]"}]
    set search [expr {[dict get $site search] ? [searchform $root [dict get $site panel] [alsoattr $site]] : ""}]
    set logo [dict get $tpl logo]
    if {$logo ne ""} { set logo "<img class=\"mark\" src=\"$root$logo\" alt=\"\">" }
    set bookpdf ""
    if {[dict exists [dict get $site lines] pdf]} {
        set bookpdf "<a class=\"book-pdf\" href=\"[esc $root[dict get [fm::pdf::options $site] file]]\">All the docs as one PDF</a>"
    }
    set glyph [dict get $site glyph]
    if {$glyph ne ""} { set glyph "<span class=\"bb-glyph\" aria-hidden=\"true\">[esc $glyph]</span>" }
    set siblings ""
    foreach {text to} [dict get $site siblings] {
        append siblings "<a class=\"bb-sib\" href=\"[esc $to]\">[esc $text]</a>"
    }
    set slots [dict create \
        links [linkshtml $p $page $root] license [licensehtml [dict get $site license]] glyph $glyph siblings $siblings \
        footer [linkshtml $p $page $root footer] \
        repo [repolink [dict get $site repo]] bookpdf $bookpdf site [esc $stitle] title [esc $title] root $root lang $lang \
        url [esc $url$page] nav $nav content [dict get $p body] \
        toc [dict get $p toc] pager $pager search $search logo $logo]
    lassign [codelang $site $root] chead cmenu chtml
    dict set slots code-lang $cmenu
    set head "<!doctype html>\n<html lang=\"$lang\"$chtml><head><meta charset=\"utf-8\">\n"
    append head "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\n"
    append head "<title>$full</title>\n"
    append head "<meta name=\"description\" content=\"[dict get $p description]\">\n"
    append head "<link rel=\"canonical\" href=\"[esc $url$page]\">\n"
    if {[llength [dict get $site icons]]} {
        foreach i [dict get $tpl icon] { append head [iconlink $root $i] }
    } elseif {[dict get $tpl icon] ne ""} {
        append head "<link rel=\"icon\" href=\"$root[dict get $tpl icon]\">\n"
    }
    foreach c [dict get $tpl css] { append head "<link rel=\"stylesheet\" href=\"$root$c\">\n" }
    # The card of a link in a chat or a social site, with the key image.
    set image [dict get $site image]
    if {$image ne ""} {
        if {![regexp {^https?://} $image]} { set image $url[fm::url::norm $image] }
        append head "<meta property=\"og:type\" content=\"website\">\n"
        append head "<meta property=\"og:site_name\" content=\"[esc $stitle]\">\n"
        append head "<meta property=\"og:title\" content=\"$full\">\n"
        append head "<meta property=\"og:description\" content=\"[dict get $p description]\">\n"
        append head "<meta property=\"og:url\" content=\"[esc $url$page]\">\n"
        append head "<meta property=\"og:image\" content=\"[esc $image]\">\n"
        lassign [dict get $site imagesize] iw ih
        if {$iw ne ""} {
            append head "<meta property=\"og:image:width\" content=\"$iw\">\n"
            append head "<meta property=\"og:image:height\" content=\"$ih\">\n"
        }
        if {[dict get $site imagealt] ne ""} {
            append head "<meta property=\"og:image:alt\" content=\"[esc [dict get $site imagealt]]\">\n"
        }
        append head "<meta name=\"twitter:card\" content=\"summary_large_image\">\n"
    }
    append head $chead
    append head [preloads $site $root]
    append head [panelhead $site $root]
    append head $script
    if {[catch {
        append head [fm::template::fill [dict get $tpl head] $slots [dict get $tpl hwhere]]
        set bclass [expr {[dict exists $p class] && [dict get $p class] ne "" ? " class=\"[esc [dict get $p class]]\"" : ""}]
        set html "$head</head>\n<body$bclass>\n[fm::template::fill [dict get $tpl page] $slots [dict get $tpl pwhere]]\n</body></html>\n"
    } msg]} {
        fault $msg
        return ""
    }
    return $html
}

# The page 404.html at the top of the output, for a URL with no file. A
# server shows it at any path, so each link and asset of it has an
# absolute URL from the key url. The text is the Markdown file of the
# key notfound, or a heading "Page not found" and a link to the start
# page. The page is not in the menu, the search, or the sitemap.
proc fm::build::notfound {site tpl menu io} {
    variable st
    set url [dict get $site url]
    set file [dict get $site notfound]
    set desc "No page of [esc [dict get $site title]] has this address."
    set p [dict create page 404.html src $file group "" label "" title "Page not found" description $desc toc "" root $url]
    dict set st page 404.html
    dict set st src [expr {$file eq "" ? "404.html" : $file}]
    dict set st cur $p
    dict set st ids {}
    dict set st toc {}
    dict set st levels {}
    dict unset st title
    if {$file eq ""} {
        dict set p body "<h1>Page not found</h1>\n<p>$desc Go to the <a href=\"[esc $url]\">start page</a>.</p>\n"
    } else {
        if {[{*}$io kind $file] ne "file"} {
            fault "site.fm: the file $file of notfound does not exist"
            return ""
        }
        if {[catch {
            set gfm [expr {[dict get $site html] eq "keep" ? {table tasklist strike autolink} : 1}]
            set body [ztcl::markdown html [{*}$io read $file] -ids 1 -html [dict get $site html] -gfm $gfm \
                -link fm::build::link -heading fm::build::heading -fence fm::build::fence]
            dict set p body [finish $body]
        } msg]} {
            fault "$file: $msg"
            return ""
        }
        if {[dict exists $st title]} { dict set p title [dict get $st title] }
    }
    set html [document $site $tpl $p [nav $menu 404.html [dict get $site parts]] "" "<meta name=\"robots\" content=\"noindex\">\n"]
    if {$html ne "" && [catch {fm::plugin::call page $p $html} html]} {
        fault $html
        return ""
    }
    # The page has no address of its own, so it has no canonical link.
    regsub {<link rel="canonical" href="[^"]*">\n} $html "" html
    return [absolute $html $url]
}

# HTML with each relative URL of an href or a src made absolute: the
# URL url and the path from the top of the site. The page is at the top
# of the site, so "./" is the start page.
proc fm::build::absolute {html url} {
    set out ""
    set at 0
    foreach {all v} [regexp -all -inline -indices {\s(?:href|src)="([^"]*)"} $html] {
        lassign $v a b
        set value [string range $html $a $b]
        if {[regexp {^(?:[a-zA-Z][a-zA-Z0-9+.-]*:|/|#)} $value]} { continue }
        if {[string match ./* $value]} { set value [string range $value 2 end] }
        append out [string range $html $at [expr {$a - 1}]] $url$value
        set at [expr {$b + 1}]
    }
    append out [string range $html $at end]
    return $out
}

# The jobs of the PDFs of the pages of MENU, with the settings O of
# fm::pdf::options: the book and one PDF for each page with Markdown (see
# setpdfs). Gives the jobs, the PDF of each page path, and the fonts.
proc fm::build::pdfprep {o menu io} {
    variable st
    variable fonts
    # The fonts of the look of the PDF (pdflook), or the fonts of Flight
    # Manual. Each set is read one time in a run.
    if {![dict exists $o fontfiles]} { set o [pdflook $o "" $io] }
    set files [dict get $o fontfiles]
    if {![info exists fonts] || ![dict exists $fonts $files]} {
        set f {}
        dict for {face file} $files {
            if {[{*}$io kind $file] ne "file"} {
                fault "the font [regsub {^(site|fm):} $file {}] of the PDF is missing"
                return [list {} {} {}]
            }
            dict set f $face [{*}$io bytes $file]
        }
        dict set fonts $files $f
    }
    set fontbytes [dict get $fonts $files]
    set pages {}
    set files {}
    set book [dict get $o file]
    # A page of skip is not in the book and has no PDF of its own: a
    # landing page of raw HTML, for example, has nothing that a book can set.
    set skip [dict get $o skip]
    foreach s $skip {
        if {[lsearch -exact [lmap p $menu {dict get $p src}] $s] < 0} { fault "the page $s of the skip of pdf is not in the list of pages" }
    }
    foreach p $menu {
        if {![dict exists $p md] || [dict get $p md] eq ""} { continue }
        set src [dict get $p src]
        if {$src in $skip} { continue }
        set images {}
        foreach {- path} [regexp -all -inline {!\[[^\]]*\]\(([^)\s]+)\)} [dict get $p md]] {
            if {[fm::url::external $path]} { continue }
            set f [fm::url::norm [fm::url::join [fm::url::dir $src] $path]]
            # The book cannot read WebP. A JPEG or a PNG with the same name
            # beside it is the picture of the book.
            if {[string match -nocase *.webp $f]} {
                foreach ext {.jpg .jpeg .png} {
                    set other [file rootname $f]$ext
                    if {[{*}$io kind $other] eq "file"} { set f $other; break }
                }
            }
            # The book draws only a plain SVG. One with a picture or a style
            # sheet inside comes out as black boxes, so the JPEG or the PNG
            # beside it is the picture of the book.
            if {[string match -nocase *.svg $f] && [{*}$io kind $f] eq "file" && [regexp {<(image|style)[\s>]} [{*}$io read $f]]} {
                set svg $f
                foreach ext {.png .jpg .jpeg} {
                    set other [file rootname $f]$ext
                    if {[{*}$io kind $other] eq "file"} { set f $other; break }
                }
                if {$f eq $svg} { warn "$src: the book cannot draw $path, as it has a picture or a style sheet inside: put [file tail [file rootname $path]].png beside it" }
            }
            if {[{*}$io kind $f] eq "file"} { dict set images $path [{*}$io bytes $f] }
        }
        dict set p images $images
        lappend pages $p
        if {[dict get $o pages]} { dict set files [dict get $p page] [fm::pdf::pagefile [dict get $p page] $book] }
    }
    foreach name [concat $book [dict values $files]] {
        if {[dict exists $st outputs $name]} {
            fault "two files go to $name: the PDF and [dict get $st outputs $name]"
        }
        dict set st outputs $name pdf
    }
    # The PDF of one page has no other page: a link to another page goes
    # to that page of the site (fm::pdf::weblinks). In the book, a link to
    # a page of skip does.
    set web {}
    set out {}
    foreach p $menu {
        dict set web [dict get $p src] [dict get $p page]
        if {[dict get $p src] in $skip} { dict set out [dict get $p src] [dict get $p page] }
    }
    set base [expr {[dict exists $st site url] ? [dict get $st site url] : ""}]
    set in $pages
    if {[dict size $out]} { set in [lmap p $pages { dict set p web [dict create base $base pages $out]; set p }] }
    set jobs [list [list $book book $in "the PDF $book"]]
    foreach p $pages {
        if {![dict exists $files [dict get $p page]]} { continue }
        dict set p web [dict create base $base pages $web]
        lappend jobs [list [dict get $files [dict get $p page]] page $p "the PDF of [dict get $p src]"]
    }
    return [list $jobs $files $fontbytes]
}

# The look of the PDF of the style folder STYLE: the settings O of
# fm::pdf::options with the keys look (the keys of the page style of
# ztcl::typeset) and fontfiles (each face and the path of its font). The
# file pdf.style of the style folder gives them. With no such file, the
# PDF has the look of fm::pdf::faces and fm::pdf::style.
proc fm::build::pdflook {o style io} {
    set files {}
    dict for {face file} $::fm::pdf::faces { dict set files $face fm:fonts/$file }
    dict set o look {}
    dict set o fontfiles $files
    # The cover of the book: a picture beside the site file.
    if {[dict exists $o cover] && [dict get $o cover] ne ""} {
        set cover site:[fm::url::norm [dict get $o cover]]
        if {[{*}$io kind $cover] eq "file"} {
            dict set o coverbytes [{*}$io bytes $cover]
        } else {
            fault "the cover [dict get $o cover] of pdf is missing"
        }
    }
    if {$style eq ""} { return $o }
    set path $style/pdf.style
    if {[{*}$io kind $path] ne "file"} { return $o }
    set where [regsub {^(site|fm):} $path {}]
    set d [fm::pdf::lookfile [{*}$io read $path] $where]
    if {[dict exists $d base]} {
        set base fm:styles/[dict get $d base]
        if {[{*}$io kind $base/pdf.style] ne "file"} {
            return -code error -errorcode {FM SITE} "$where: base [dict get $d base] is not a built-in style with a pdf.style"
        }
        set o [pdflook $o $base $io]
        set files [dict get $o fontfiles]
    }
    if {[dict exists $d fonts]} {
        dict for {face file} [dict get $d fonts] {
            dict set files $face [expr {[string match fm:* $file] ? $file : "$style/[fm::url::norm $file]"}]
        }
    }
    dict set o fontfiles $files
    if {[dict exists $d style]} { dict set o look [dict merge [dict get $o look] [dict get $d style]] }
    return $o
}

# The files of the RESULTS of setpdfs (a name and its bytes), and the
# faults and the warnings: a list of fault or warn and the text.
proc fm::build::pdffiles {results} {
    set out {}
    set notes {}
    foreach {name res} $results {
        lassign $res ok bytes msgs
        if {!$ok} {
            lappend notes fault $bytes
            continue
        }
        foreach m $msgs { lappend notes warn $m }
        foreach m [fm::checks::pdf $bytes] { lappend notes fault "$name: $m" }
        lappend out $name $bytes
    }
    return [list $out $notes]
}

# The PDFs of MENU, set now: the files to write (a name and its bytes)
# and the PDF of each page path.
proc fm::build::pdfs {o menu io} {
    lassign [pdfprep $o $menu $io] jobs files fonts
    if {$jobs eq ""} { return [list {} {}] }
    lassign [pdffiles [setpdfs $o $jobs $fonts]] out notes
    foreach {how text} $notes { $how $text }
    return [list $out $files]
}

# The hex SHA-256 of the text DATA.
proc fm::build::key {data} {
    binary encode hex [ztcl::crypto hash sha256 [encoding convertto utf-8 $data]]
}

# The result of each job of JOBS, in the order of JOBS. A job is a list:
# the name of its file, its kind (book or page), its input (the pages of
# the book, or one page), and the label of its error. The result is the
# name and a list: 1, the bytes, and the messages, or 0 and the error.
# The cache keeps the result of each job by a hash of its inputs, for the
# run of the program: a rebuild of serve or of build -watch sets only the
# PDFs whose inputs changed. The cache keeps only the jobs of the last
# build.
proc fm::build::setpdfs {o jobs fonts} {
    variable pdfcache
    set fkey [key $fonts]
    set keys {}
    set work {}
    foreach j $jobs {
        lassign $j name kind in label
        set k [key [list $kind $o $in $fkey]]
        lappend keys $k
        if {![dict exists $pdfcache $k]} { dict set work $k [list $kind $in $label] }
    }
    set pdfcache [dict merge $pdfcache [runpdfs $o $work $fonts]]
    set keep {}
    foreach k $keys { dict set keep $k [dict get $pdfcache $k] }
    set pdfcache $keep
    set out {}
    foreach j $jobs k $keys { lappend out [lindex $j 0] [dict get $pdfcache $k] }
    return $out
}

# The results of the jobs of WORK (a key, and the kind, the input, and the
# label of the job), by key. With more than one job and a pool of threads,
# the jobs run at the same time; else one after the other.
proc fm::build::runpdfs {o work fonts} {
    set out {}
    set pool [expr {[dict size $work] > 1 ? [pool $fonts] : ""}]
    if {$pool ne ""} {
        set ids {}
        dict for {k w} $work {
            lassign $w kind in label
            dict set ids [tpool::post $pool [list fm::pdf::run $kind $o $in $label]] $k
        }
        set left [dict keys $ids]
        while {[llength $left]} {
            foreach id [tpool::wait $pool $left left] {
                dict set out [dict get $ids $id] [tpool::get $pool $id]
            }
        }
        return $out
    }
    dict for {k w} $work {
        lassign $w kind in label
        dict set out $k [fm::pdf::run $kind $o $in $label $fonts]
    }
    return $out
}

# The pool of threads for the PDFs, made one time for the run: each worker
# loads lib/pdf.tcl (pdflib, set by main.tcl) and the fonts one time. It
# is "" with no capability thread or no pdflib, as in the tests.
proc fm::build::pool {fonts} {
    variable pool
    variable poolkey
    variable pdflib
    # A new set of fonts (a change of the style in serve) needs new workers.
    set k [key $fonts]
    if {[info exists pool] && $poolkey eq $k} { return $pool }
    if {[info exists pool] && $pool ne ""} { tpool::release $pool }
    set poolkey $k
    set pool ""
    if {[info commands ::tpool::create] eq "" || ![info exists pdflib]} { return "" }
    set init [list apply {{lib fonts} {
        source $lib
        set ::fm::pdf::fonts $fonts
    }} $pdflib $fonts]
    set pool [tpool::create -minworkers 0 -maxworkers 4 -idletime 2 -initcmd $init]
    return $pool
}

# BODY with the link to the PDF of the page at the right end of the line
# of its first heading: a small document icon and the word PDF. The start
# page has a second link to the book (the footer of a style has it on each
# page: see the slot bookpdf).
proc fm::build::pdfhead {body page file book} {
    set root [fm::url::rel $page ""]
    if {$root eq "./"} { set root "" }
    set icon {<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">}
    set doc "<path d=\"M14 2.5H7a1.5 1.5 0 0 0-1.5 1.5v16A1.5 1.5 0 0 0 7 21.5h10a1.5 1.5 0 0 0 1.5-1.5V7Z\"/><path d=\"M14 2.5V7h4.5\"/><path d=\"M8.5 11h7M8.5 14h7M8.5 17h4\"/></svg>"
    set links "<a class=\"page-pdf\" href=\"[esc [fm::url::rel $page $file]]\" title=\"This page as PDF\" aria-label=\"This page as PDF\">$icon$doc<span>PDF</span></a>"
    if {$page eq ""} {
        append links "<a class=\"page-pdf page-pdf-book\" href=\"[esc $root$book]\" title=\"All the docs as one PDF\" aria-label=\"All the docs as one PDF\">$icon$doc<span>All docs PDF</span></a>"
    }
    if {[regexp -indices {^\s*?<h1[^>]*?>.*?</h1>} $body m]} {
        set h1 [string range $body [lindex $m 0] [lindex $m 1]]
        return "<div class=\"page-head\">[string trim $h1]<span class=\"page-pdfs\">$links</span></div>[string range $body [expr {[lindex $m 1] + 1}] end]"
    }
    return "<div class=\"page-head page-head-bare\"><span class=\"page-pdfs\">$links</span></div>$body"
}

# sitemap.xml: the URL of each page.
proc fm::build::sitemap {url pages} {
    set out "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n"
    foreach p $pages { append out "<url><loc>[esc $url[dict get $p page]]</loc></url>\n" }
    return "$out</urlset>\n"
}

# llms.txt and llms-full.txt (https://llmstxt.org): the title and the
# summary of the site, then a link to each page of the menu in its group.
# llms-full.txt has the Markdown of each page after the summary.
proc fm::build::llms {site menu} {
    set url [dict get $site url]
    set intro "# [dict get $site title]\n\n> [dict get $site summary]\n\n"
    set short $intro
    set full $intro
    set group ""
    foreach p $menu {
        set g [lindex [split [dict get $p group] /] 0]
        if {$g ne $group || $short eq $intro} {
            if {$g ne ""} { append short "\n## $g\n\n" }
            set group $g
        }
        append short "- \[[dict get $p label]\]($url[dict get $p page])\n"
        if {[dict get $p md] ne ""} {
            append full "\n\n<!-- $url[dict get $p page] -->\n\n[dict get $p md]"
        }
    }
    return [list $short $full]
}

# Builds the site of the site file TEXT. WHERE is its name in messages.
# The records of the command reference of the site key `reference`
# (lib/reference.tcl): each file .tcl of its folder whose name does not
# start with "_", such as _settings.tcl.
proc fm::build::references {site io} {
    set value [dict get $site reference]
    if {![llength $value]} { return {} }
    set dir [fm::url::norm [lindex $value 0]]
    set prefix reference/
    if {[llength $value] > 1} { set prefix [string trimright [lindex $value 1] /]/ }
    if {[{*}$io kind $dir] ne "dir"} {
        fault "site.fm: the folder of the reference \"$dir\" does not exist"
        return {}
    }
    set out {}
    foreach f [{*}$io files $dir] {
        set name [lindex [split $f /] end]
        if {![string match *.tcl $name] || [string match _* $name]} { continue }
        if {[catch {fm::reference::records [{*}$io read $f] $f $prefix} recs]} {
            fault $recs
            continue
        }
        lappend out {*}$recs
    }
    return $out
}

proc fm::build::site {text io {where site.fm} {strict 0} {pdf 1}} {
    variable st
    variable force
    variable timing
    if {$timing} {
        variable clock
        variable times {}
        variable pagetimes {}
        variable lapt [{*}$clock]
    }
    set site [dict merge [fm::sitefile::parse $text $where] $force]
    set url [dict get $site url]
    set list [pages $site $io]
    # The menu items of other sites go only in the menu, each after the
    # page before it in the list.
    set urls {}
    set prev ""
    set list [lmap p $list {
        if {[dict exists $p url]} {
            lappend urls [dict merge $p [list after $prev]]
            continue
        }
        set prev [dict get $p src]
        set p
    }]
    set style [styledir $site $io]
    set st [dict create sext {script "" tcl {} data {} copy {}} site $site io $io errors {} warnings {} srcs {} paths {} copies {} outputs {} anchors {} ids {} cur {}]
    # A name "fm:PATH" is a plugin of Flight Manual, such as
    # fm:web/text2ui/plugin.tcl.
    set names [lmap n [dict get $site plugins] {
        expr {[string match fm:* $n] ? "fm:[fm::url::norm [string range $n 3 end]]" : "site:[fm::url::norm $n]"}
    }]
    foreach n $names {
        if {[{*}$io kind $n] ne "file"} {
            return -code error -errorcode {FM SITE} "$where: the plugin [regsub {^site:} $n ""] does not exist"
        }
    }
    lap site
    fm::plugin::load $names $io [dict get $site allow]
    # The extensions of the panel of the search (the hook searchext).
    set sext [dict create script "" tcl {} data {} copy {}]
    if {[dict get $site panel] && [fm::plugin::has searchext]} {
        if {[catch {fm::plugin::call searchext} sext]} {
            return -code error -errorcode {FM SITE} $sext
        }
    }
    if {[dict get $sext script] ne ""} { dict set sext tcl [linsert [dict get $sext tcl] 0 assets/search-ext.tcl] }
    # The ranking by meaning (lib/meaning.tcl) is an extension too.
    if {[meaningon $site]} {
        dict lappend sext tcl assets/meaning.tcl
        dict lappend sext data {meaning.json fm::meaning::load}
        dict lappend sext copy fm:web/meaning.tcl assets/meaning.tcl
    }
    dict set st sext $sext
    set list [lmap p [fm::plugin::call pages $list] {
        dict merge {src "" page "" group "" label ""} $p
    }]
    lap plugins
    if {![llength $list]} {
        return -code error -errorcode {FM SITE} "$where: the site has no pages"
    }
    foreach p $list {
        set page [dict get $p page]
        set out [fm::url::outfile $page]
        if {[dict exists $st outputs $out]} {
            fault "$where: two pages go to $out"
        }
        if {[dict get $p src] ne ""} { dict set st srcs [dict get $p src] $page }
        dict set st paths $page [dict get $p src]
        dict set st outputs $out [dict get $p src]
    }
    dict set st links [sitelinks $site $where]
    if {[llength [dict get $site footer]]} {
        dict set st footer [sitelinks $site $where footer]
    } else {
        dict set st footer [dict get $st links]
    }

    # The files of the output that are copies: the files of the style
    # other than its templates go to assets/, then each pair of assets.
    set copy {}
    set css {}
    set styled {}
    set icons {}
    set sfiles [{*}$io files $style]
    foreach f $sfiles {
        set name [string range $f [string length $style/] end]
        if {[string match *.html $name]} { continue }
        # The look of the PDF and its fonts are for the PDF only.
        if {$name eq "pdf.style" || [string match pdf/* $name]} { continue }
        # The icons of the site replace the icons of the style.
        if {$name in {favicon.svg favicon.png favicon.ico} && [llength [dict get $site icons]]} { continue }
        # A style sheet at the top of the style gets the rules of the
        # heading anchors at its end: no other request for each page.
        lappend copy $f assets/$name
        if {[string match *.css $name] && [string first / $name] < 0} { lappend styled $f assets/$name }
        if {[string match *.css $name]} {
            if {[string first / $name] < 0} { lappend css assets/$name }
            foreach m [fm::checks::contrast [{*}$io read $f] [regsub {^site:} $f ""]] { warn $m }
        }
        if {$name in {favicon.svg favicon.png favicon.ico}} { dict set icons $name assets/$name }
    }
    if {![llength $styled]} { set css [linsert $css 0 assets/anchor.css] }
    # The logo and the icons of the site go to assets/, and replace the
    # icon of the style.
    set logo ""
    foreach f [concat [dict get $site logo] [dict get $site icons]] {
        set f [fm::url::norm $f]
        if {[{*}$io kind $f] ne "file"} { fault "$where: the file \"$f\" of the site does not exist"; continue }
        set out assets/[lindex [split $f /] end]
        if {$out ni $copy} { lappend copy $f $out }
        if {$f eq [fm::url::norm [dict get $site logo]]} { set logo $out }
    }
    if {[llength [dict get $site icons]]} {
        set icons [dict create]
        foreach f [dict get $site icons] { dict set icons $f assets/[lindex [split $f /] end] }
    }
    foreach {src dest} [dict get $site assets] {
        set src [fm::url::norm $src]
        set dest [fm::url::norm $dest]
        switch -- [{*}$io kind $src] {
            file { lappend copy $src [fm::url::join $dest [lindex [split $src /] end]] }
            dir {
                foreach f [{*}$io files $src] {
                    lappend copy $f [fm::url::join $dest [string range $f [string length $src/] end]]
                }
            }
            default { fault "$where: the asset \"$src\" does not exist" }
        }
    }
    foreach {src out} $copy {
        if {[dict exists $st outputs $out]} {
            fault "$where: two files go to $out: [dict get $st outputs $out] and $src"
        }
        dict set st outputs $out $src
        dict set st copies $src $out
    }

    # The files of the build and of the plugins, so a link to one of them
    # works.
    foreach name {sitemap.xml llms.txt llms-full.txt search.json search.txt meaning.json} {
        if {$name in {llms.txt llms-full.txt} && [dict get $site summary] eq ""} { continue }
        if {$name in {search.json search.txt} && ![dict get $site search]} { continue }
        if {$name eq "meaning.json" && ![meaningon $site]} { continue }
        if {[dict exists $st outputs $name]} { fault "$where: two files go to $name: the build and [dict get $st outputs $name]" }
        dict set st outputs $name build
    }
    set redirects [redirects $site $where]
    set more {}
    lap site
    if {[catch {fm::plugin::call files} files]} {
        fault $files
        set files {}
    }
    foreach {name text} $files {
        set name [fm::url::norm $name]
        if {[dict exists $st outputs $name]} {
            fault "a plugin and [dict get $st outputs $name] both write $name"
        }
        dict set st outputs $name plugin
        lappend more $name $text
    }
    lap plugins

    lassign [template $style page.html $io] pwhere ptext
    lassign [template $style head.html $io] hwhere htext
    foreach e [fm::template::check $ptext $pwhere] { fault $e }

    set anchors [dict create]
    set write {}
    set log {}
    set stitle [dict get $site title]
    lap site
    foreach p $list {
        pagestart
        set src [dict get $p src]
        set page [dict get $p page]
        dict set st src [expr {$src eq "" ? $page : $src}]
        dict set st page $page
        dict set st cur $p
        dict set st ids {}
        dict set st toc {}
        dict set st levels {}
        dict unset st title
        if {[dict exists $p body]} {
            # A page of a plugin, with its HTML.
            set body [dict get $p body]
            foreach {- id} [regexp -all -inline {\sid="([^"]*)"} $body] { dict set st ids $id 1 }
            if {![dict exists $p title] && [regexp {<h1[^>]*?>(.*?)</h1>} $body -> h1]} {
                dict set p title [string map {&lt; < &gt; > &quot; \" &amp; &} [regsub -all {<[^>]*>} $h1 ""]]
            }
            if {[dict exists $p title]} { dict set st title [dict get $p title] }
            dict set p md ""
            foreach m [fm::checks::headings [fm::checks::levels $body]] { warn "$page: [lindex $m 1]" }
            foreach m [fm::checks::imgs $body] { warn "$page: a picture with no alt attribute: $m" }
        } else {
            if {[{*}$io kind $src] ne "file"} {
                fault "$where: the page $src does not exist"
                continue
            }
            if {[catch {
                set md [{*}$io read $src]
                lap read
                set md [fm::plugin::call source $p $md]
                # With html keep, the tag filter of GFM is off too, so that an
                # <iframe> or a <script> of the page stays.
                set gfm [expr {[dict get $site html] eq "keep" ? {table tasklist strike autolink} : 1}]
                set body [ztcl::markdown html $md -ids 1 -html [dict get $site html] -gfm $gfm \
                    -link fm::build::link -heading fm::build::heading \
                    -fence fm::build::fence]
                set body [fm::plugin::call html $p [finish $body]]
            } body]} {
                fault "$src: $body"
                continue
            }
            lap markdown
            dict set p md $md
            foreach m [fm::checks::headings [dict get $st levels] [fm::checks::headingLines $md]] {
                lassign $m line msg
                warn "$src:[expr {$line eq "" ? "" : "$line:"}] $msg"
            }
            foreach m [fm::checks::titles $md] {
                lassign $m line msg
                warn "$src:$line: $msg"
            }
            if {[string first {alt=""} $body] >= 0} {
                foreach m [fm::checks::alts $md] {
                    lassign $m line url
                    warn "$src:$line: a picture with no alternative text: $url"
                }
            }
            foreach {- id} [regexp -all -inline {\sid="([^"]*)"} $body] { dict set st ids $id 1 }
        }
        dict set anchors $page [dict get $st ids]
        set title [expr {[dict exists $st title] ? [dict get $st title] : $stitle}]
        if {[dict get $p label] eq ""} { dict set p label $title }
        # The summary is HTML text, so it has its escapes.
        if {[dict exists $p description]} {
            set desc [esc [dict get $p description]]
        } else {
            set desc [summary $body]
        }
        if {$desc eq ""} { set desc [esc [dict get $site description]] }
        dict set p title $title
        dict set p description $desc
        dict set p body $body
        dict set p toc [toc [dict get $st toc]]
        lappend done $p
        lap checks
        pagetime [dict get $p page]
    }
    if {![info exists done]} { set done {} }

    # Each link to an anchor of a page.
    foreach a [dict get $st anchors] {
        lassign $a src other frag href
        if {![dict exists $anchors $other]} { continue }
        if {![dict exists $anchors $other $frag]} {
            fault "$src: link to a missing anchor: $href"
        }
    }

    if {[dict get $site search]} {
        if {[dict exists $st paths search/]} {
            fault "$where: the page path search/ is the page of the search: give the page another path"
        }
        set pf [expr {[dict get $site panel] ? [concat [dict values [panelfiles $site]] assets/search-ext.tcl] : ""}]
        foreach f [lsort -unique [concat assets/search.js $pf]] {
            if {[dict exists $st outputs $f]} { fault "$where: two files go to $f: the search and [dict get $st outputs $f]" }
        }
    }
    if {[llength [dict get $site icons]]} {
        set icon [dict values $icons]
    } else {
        set icon [expr {[dict size $icons] ? [lindex [dict values $icons] 0] : ""}]
    }
    set tpl [dict create page $ptext pwhere $pwhere head $htext hwhere $hwhere css $css icon $icon logo $logo]
    set menu {}
    # The menu of the pages, with the menu items of other sites.
    set navmenu {}
    foreach u $urls {
        if {[dict get $u after] eq ""} { lappend navmenu $u }
    }
    foreach p $done {
        if {![dict exists $p menu] || [dict get $p menu]} {
            lappend menu $p
            lappend navmenu $p
        }
        if {[dict get $p src] eq ""} { continue }
        foreach u $urls {
            if {[dict get $u after] eq [dict get $p src]} { lappend navmenu $u }
        }
    }
    lap checks
    # The PDF output: the book of the menu and a PDF of each page of it.
    set pdfs [dict exists [dict get $site lines] pdf]
    set binary {}
    set pdfjobs {}
    if {$pdfs} {
        set o [pdflook [fm::pdf::options $site] $style $io]
        # With PDF 1, the PDFs are set now. With PDF defer (serve and
        # build -watch), the pages get their links, and the result has the
        # jobs of the PDFs (pdfjobs) for setpdfs in the background.
        if {$pdf eq "defer"} {
            lassign [pdfprep $o $menu $io] jobs pdfpages fonts
            if {$jobs ne ""} { set pdfjobs [list $o $jobs $fonts] }
        } else {
            lassign [pdfs $o $menu $io] binary pdfpages
        }
    }
    if {$pdfs} { lap pdf }
    foreach p $done {
        pagestart
        if {$pdfs && [dict exists $pdfpages [dict get $p page]]} {
            dict set p body [pdfhead [dict get $p body] [dict get $p page] [dict get $pdfpages [dict get $p page]] [dict get $o file]]
        }
        set i [lsearch -exact [lmap m $menu { dict get $m page }] [dict get $p page]]
        set pager [expr {$i < 0 ? "" : [pager $menu $i]}]
        dict set st cur [dict remove $p body toc md]
        if {[catch {fm::plugin::call head [dict get $st cur]} extra]} {
            fault $extra
            set extra ""
        }
        if {[dict exists $p head]} { append extra [dict get $p head] }
        set menuhtml [nav $navmenu [dict get $p page] [dict get $site parts] [expr {[dict exists $p open] && [dict get $p open] ? [dict get $p group] : ""}]]
        if {[catch {fm::plugin::call nav [dict get $st cur] $menuhtml} menuhtml]} {
            fault $menuhtml
            set menuhtml ""
        }
        set html [document $site $tpl $p $menuhtml $pager $extra]
        if {$html eq ""} { break }
        if {[catch {fm::plugin::call page [dict get $st cur] $html} html]} {
            fault $html
            break
        }
        lappend write [fm::url::outfile [dict get $p page]] $html
        lap templates
        pagetime [dict get $p page]
    }
    if {[dict get $site search] && [llength $done]} {
        set p [dict create page search/ title Search description "Search the pages of [esc $stitle]." toc ""]
        dict set p body [searchpage search/ [dict get $site panel] [alsoattr $site]]
        if {[dict get $site panel]} { dict set p class fm-searchpage }
        # With the panel, web/panel.tcl fills the search page too.
        set script [expr {[dict get $site panel] eq "1" ? "" : "<script type=\"module\" src=\"../assets/search.js\"></script>\n"}]
        set html [document $site $tpl $p [nav $navmenu search/ [dict get $site parts]] "" $script]
        # The search page goes through the hook page of the plugin too, so
        # a plugin that fills the header of each page fills it here.
        if {$html ne "" && [catch {fm::plugin::call page $p $html} html]} {
            fault $html
            set html ""
        }
        if {$html ne ""} { lappend write search/index.html $html }
        lap templates
        set hook [expr {[fm::plugin::has search] ? {fm::plugin::call search} : ""}]
        if {[catch {fm::search::index $done [dict get $site groups] [references $site $io] [dict get $site kinds] [dict get $site synonyms] $hook [dict get $site panel] [dict get $site code_languages]} index]} {
            fault $index
            set index ""
        }
        lappend write search.json $index search.txt [fm::search::plain $done]
        if {[dict get $site panel]} { lappend write {*}[fm::search::panes $done] }
        lap search
        if {$index ne "" && [meaningon $site]} {
            lassign [meaning $site $done $index $io] mjson line
            lappend write meaning.json $mjson
            lappend log $line
            lap meaning
        }
        if {[dict get $site panel]} {
            set sext [dict get $st sext]
            if {[dict get $sext script] ne ""} { lappend write assets/search-ext.tcl [dict get $sext script] }
            foreach {src out} [dict get $sext copy] {
                if {[{*}$io kind $src] ne "file"} { fault "$where: the file $src of searchext does not exist" }
                lappend copy $src $out
            }
            dict for {src out} [panelfiles $site] {
                if {[{*}$io kind $src] ne "file"} { fault "$where: the file $src of the panel does not exist" }
                lappend copy $src $out
            }
        } else {
            lappend copy fm:web/search.js assets/search.js
        }
    }
    if {[llength [dict get $site code_languages]]} { lappend copy fm:web/code-lang.js assets/code-lang.js }
    set all $done
    if {[dict get $site search]} { lappend all [dict create page search/] }
    # A page that a plugin writes with the hook files, such as a landing
    # page: an index.html with a <title> that is not a redirect.
    foreach {name text} $more {
        if {[regexp {(^|/)index\.html$} $name] && [string match *<title>* $text]
            && ![string match {*http-equiv="refresh"*} $text]} {
            lappend all [dict create page [string range $name 0 end-10]]
        }
    }
    if {[llength $done]} {
        set nf [notfound $site $tpl $navmenu $io]
        if {$nf ne ""} {
            if {[dict exists $st outputs 404.html] || [dict exists $more 404.html]} {
                fault "$where: two files go to 404.html: the page not found and a page or a file of the site"
            } else {
                lappend write 404.html $nf
            }
        }
    }
    lappend write sitemap.xml [sitemap $url $all]
    if {[dict get $site summary] ne ""} {
        lassign [llms $site $menu] short full
        lappend write llms.txt $short llms-full.txt $full
    }
    set anchor [{*}$io read fm:web/anchor.css]
    foreach {f out} $styled {
        set i [lsearch -exact $copy $f]
        set copy [lreplace $copy $i [expr {$i + 1}]]
        # The generic rules go first, so that the rules of the style win
        # over them (#207).
        lappend write $out "$anchor\n[{*}$io read $f]"
    }
    # A style with no style sheet at its top has the rules in a file of its own.
    if {![llength $styled]} { lappend write assets/anchor.css $anchor }
    lappend write {*}$redirects {*}$more

    lap other
    set warnings [lsort -unique [dict get $st warnings]]
    set errors [dict get $st errors]
    if {$strict} { lappend errors {*}$warnings }
    if {[llength $errors]} {
        return -code error -errorcode {FM BUILD} [join [lsort -unique $errors] \n]
    }
    set pages {}
    foreach p $done { lappend pages [dict remove $p body toc md] }
    if {[dict get $site search]} { lappend pages [dict create page search/ title Search] }
    return [dict create write $write binary $binary copy $copy pages $pages warnings $warnings pdfjobs $pdfjobs log $log]
}
