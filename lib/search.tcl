# SPDX-License-Identifier: MIT
#
# The search index of a site, with no access to the host. `index` reads
# the HTML of each page and gives the text of search.json:
#
#   v       2, the format of the index
#   pages   a list of [page path, title, description, group] for each
#           page, and a fifth item, the usage line, for a command
#   groups  the names of the groups of the results, in their order: the
#           groups of the site file first, then the other groups in the
#           order of the menu
#   heads   a list of [page number, anchor, text] for each heading of
#           level 2 and 3. With the key code_languages, a heading in the
#           part of one code language has a fourth item, the name of the
#           language, and each <h1> with data-code-lang whose text is not
#           the title of the page is a heading with the anchor ""
#   words   a map of each word to the pages that have it: the page
#           numbers in order, each as the step from the number before it
#           in base 36, joined with ",", then ";" and the count of the
#           word on each page, one base-36 digit for each page (at most
#           35)
#   kinds   the kinds of the entries, in the order of the results
#   entries a list of [kind number, page path, anchor, title, line] for
#           each entry: a command, an option, a subcommand, a guide
#           page, or a heading. The anchor is "" for the top of a page.
#   common  the words that more than half of the pages have, when the
#           site has 20 pages or more. They are not in `words`, and a
#           query does not use them.
#   lens    the count of the words of each page (format 3)
#   panes   1 when the site has the files pane/N.txt (`panes`)
#   stems   a map of a stem to the words of the index with that stem
#           and another form, such as "sort" to "sorted sorting sorts"
#   synonyms a map of a word to other words that a query of it also
#           finds: the key `synonyms` of the site file and the hook
#           `search` of a plugin
#   lang    the programming language of the data of the entries, such
#           as "Tcl", when the hook `search` gives it with the key `lang`
#
# The eighth item of an entry, when it has one, is the name of its code
# language (codemarks): the results show it as a mark.
#
# The sixth item of an entry, when it has one, is its data: a text that
# the site gives with the page key `data` or with the hook `search`, for
# a hook of the panel (web/find.tcl). The seventh item, when it has one,
# is the data in other programming languages: an object of each name of
# a language, such as "C", and its data, from the key `langs` of an
# entry of the hook `search`. The panel shows the data of the language
# of the page (data-lang of <body>). search.txt has the plain text of
# each page on one line, in the order of `pages`, for the snippets of
# the panel.
#
# A word is a run of letters, digits, and "_", in lower case, of 2 to 32
# characters. The page script web/search.js reads the index and finds
# the pages that have each word of a query, and the panel of the search
# field (web/panel.tcl) does the same in Tcl, with the groups.
#
# The group of a page is its key `kind`, or else the group of the menu
# before its "/". A page in no group of the menu is in the group "Pages".
# A page with the key `usage` is a command: its title is the name of the
# command, and the usage line shows in a result.
#
# The kinds of the entries are command, option, subcommand, guide (a
# page that is not a command), heading (each heading of level 2 and 3),
# and text (a page found by the words of its text, in `words`). The key
# `kinds` of the site file gives their order, and a name in it that is
# not one of these adds a kind. The page key `entry` gives the kind of
# the entry of a page. The records of a command reference
# (lib/reference.tcl) add an entry for each command, option, and
# subcommand, with the anchor of each option. A record whose page is a
# page of the site gives that page the kind command and its synopsis.

namespace eval fm::search {
    variable kinds {command option subcommand guide heading text}
}

# The kinds in their order: the names of ORDER first, then the other
# kinds of the default order.
proc fm::search::kinds {order} {
    variable kinds
    set out {}
    foreach k [concat $order $kinds] {
        if {$k ni $out} { lappend out $k }
    }
    return $out
}

# An entry of the index, as a dict for the hook `search`.
proc fm::search::entry {kinds kind page anchor title line {data ""}} {
    dict create kind $kind page $page anchor $anchor title [text $title] \
        line [string trim [regsub -all {\s+} [text $line] " "]] data $data
}

# The JSON of the entry E.
proc fm::search::ejson {kinds e} {
    set k [lsearch -exact $kinds [dict get $e kind]]
    set data [expr {[dict exists $e data] && [dict get $e data] ne "" ? ",[str [dict get $e data]]" : ""}]
    set mark [expr {[dict exists $e mark] ? [dict get $e mark] : ""}]
    if {([dict exists $e langs] && [dict size [dict get $e langs]]) || $mark ne ""} {
        if {$data eq ""} { set data {,""} }
        set ls {}
        if {[dict exists $e langs]} {
            dict for {l x} [dict get $e langs] { lappend ls "[str $l]:[str $x]" }
        }
        append data ",{[join $ls ,]}"
    }
    if {$mark ne ""} { append data ",[str $mark]" }
    return "\[$k,[str [dict get $e page]],[str [dict get $e anchor]],[str [dict get $e title]],[str [dict get $e line]]$data\]"
}

# The stem of a word: a short form for the English endings, so that
# "sorting", "sorted", and "sorts" are "sort". web/find.tcl has the same
# rules, and a test checks that they agree.
proc fm::search::stem {w} {
    set n [string length $w]
    if {$n <= 3} { return $w }
    if {[regexp {^(.+[^aeiou])ies$} $w -> b]} { return ${b}y }
    if {$n > 5 && [regexp {^(.+?)(ing|ed)$} $w -> b]} {
        if {[regexp {^(.*)([bdgklmnprt])\2$} $b -> c d]} { return $c$d }
        return $b
    }
    if {[regexp {^(.+(?:ss|sh|ch|x|z))es$} $w -> b]} { return $b }
    if {[regexp {^(.+[^su])s$} $w -> b]} { return $b }
    return $w
}

# The plain text of the page bodies for search.txt: one line for each
# page, at most 20,000 characters.
proc fm::search::plain {pages} {
    set out {}
    foreach p $pages {
        # A paragraph, an item, a row, a heading, and a code block end
        # with U+2029, and the cells of a row have " — " between them.
        set b [regsub -all {</t[dh]>\s*<t[dh][^>]*>} [dict get $p body] " — "]
        set b [regsub -all {</(p|li|tr|h[1-6]|pre|dd|dt|caption)>|<br\s*/?>} $b "&\u2029"]
        set t [string trim [regsub -all {[ \t\n\r]+} [text $b] " "]]
        set t [regsub -all {\s*\u2029[\s\u2029]*} $t "\u2029"]
        lappend out [string range $t 0 19999]
    }
    return "[join $out \n]\n"
}

# A JSON string.
# The first code block of the HTML of a section: at most 4 lines and 160
# characters, for the preview of the panel.
proc fm::search::code {html} {
    # The match has no capture group, and string first gives the end of
    # the open tag. In ztcl, a capture group over a long match makes each
    # later regexp of the interpreter slow (ztcl#1859).
    if {![regexp -indices {<pre[^>]*>.*?</pre>} $html m]} { return "" }
    set inner [string range $html [expr {[string first > $html [lindex $m 0]] + 1}] [expr {[lindex $m 1] - 6}]]
    set t [string trimright [string map {&lt; < &gt; > &amp; & &quot; \" &#39; '} [regsub -all {<[^>]*>} $inner ""]]]
    set t [join [lrange [split $t \n] 0 3] \n]
    if {[string length $t] > 160} { set t [string range $t 0 159]… }
    return $t
}

proc fm::search::str {text} {
    set text [string map {\\ \\\\ \" \\\" \n \\n \r \\r \t \\t} $text]
    regsub -all {[\x00-\x1f]} $text {} text
    return "\"$text\""
}

# The plain text of HTML: no tags, and the entities of ztcl::markdown as
# their characters.
proc fm::search::text {html} {
    regsub -all {<a class="anchor"[^>]*>#</a>} $html "" html
    regsub -all {<[^>]*>} [fm::highlight::uncolor $html] " " text
    return [string map {&lt; < &gt; > &quot; \" &#39; ' &amp; &} $text]
}

# The words of a text, each one time.
proc fm::search::words {text} {
    set out [dict create]
    foreach w [regexp -all -inline {\w{2,32}} [string tolower $text]] {
        dict set out $w 1
    }
    return [dict keys $out]
}

proc fm::search::b36 {n} {
    set digits 0123456789abcdefghijklmnopqrstuvwxyz
    if {$n == 0} { return 0 }
    set out ""
    while {$n > 0} {
        set out [string index $digits [expr {$n % 36}]]$out
        set n [expr {$n / 36}]
    }
    return $out
}

# The group of the page P in the results.
proc fm::search::group {p} {
    if {[dict exists $p kind] && [dict get $p kind] ne ""} { return [dict get $p kind] }
    if {[dict exists $p group]} {
        set g [lindex [split [dict get $p group] /] 0]
        if {$g ne ""} { return $g }
    }
    return Pages
}

# PAGES is a list of dicts with the keys page, title, description, and
# body (the HTML of the page), and the optional keys group, kind, usage,
# entry, and data. ORDER is the list of the first groups. REFS is a list
# of the records of lib/reference.tcl, and KORDER the order of the kinds.
# SYNONYMS is a dict of a word and its other words. HOOK is a command
# prefix, or "": it gets a dict with the keys entries (a list of dicts
# with the keys kind, page, anchor, title, line, and data), kinds, and
# synonyms, and gives the dict, such as with more entries.
# The code languages of the parts of the HTML of a page, for the key
# code_languages: LANGS is its list of ids and names. A part is in a
# language when an element around it has data-code-lang with the id of
# the language, or when it is in a tab (a <div> with the class tab)
# right after a <label> whose text is the id or the name of the
# language. Gives a dict with:
#
#   heads   the start of each <h2> and <h3> in a language, and its name
#   titles  a list of the text and the name of the language of each
#           <h1> with data-code-lang
proc fm::search::codemarks {body langs} {
    set out [dict create heads {} titles {}]
    if {![llength $langs]} { return $out }
    set byname [dict create]
    dict for {id name} $langs {
        dict set byname [string tolower $id] $name
        dict set byname [string tolower $name] $name
    }
    # The end of each label, and its text.
    set labels [dict create]
    foreach {all inner} [regexp -all -inline -indices {<label\y[^>]*>([^<]*)</label>} $body] {
        dict set labels [lindex $all 1] [string tolower [string trim [text [string range $body {*}$inner]]]]
    }
    set void {area base br col embed hr img input link meta source track wbr}
    set stack {}
    set prev -1
    foreach {all close tag attrs} [regexp -all -inline -indices {<(/?)([a-zA-Z][a-zA-Z0-9]*)\y([^>]*)>} $body] {
        set t [string tolower [string range $body {*}$tag]]
        if {[string range $body {*}$close] eq "/"} {
            set i [lsearch -exact -index 0 [lreverse $stack] $t]
            if {$i >= 0} { set stack [lrange $stack 0 end-[expr {$i + 1}]] }
            set prev [lindex $all 1]
            continue
        }
        set a [string range $body {*}$attrs]
        set lang [expr {[llength $stack] ? [lindex $stack end 1] : ""}]
        if {[regexp {\sdata-code-lang="([^"]*)"} $a -> id] && [dict exists $langs $id]} {
            set lang [dict get $langs $id]
        } elseif {$t eq "div" && [regexp {\sclass="([^"]*)"} $a -> cls] && "tab" in [split $cls]} {
            # The label right before the tab.
            set gap [string range $body [expr {$prev + 1}] [expr {[lindex $all 0] - 1}]]
            if {[dict exists $labels $prev] && [string trim $gap] eq ""
                && [dict exists $byname [dict get $labels $prev]]} {
                set lang [dict get $byname [dict get $labels $prev]]
            }
        }
        if {$lang ne "" && $t in {h2 h3}} { dict set out heads [lindex $all 0] $lang }
        if {$t eq "h1" && [regexp {\sdata-code-lang="([^"]*)"} $a -> id] && [dict exists $langs $id]} {
            set end [string first </h1> $body [lindex $all 1]]
            if {$end > 0} {
                set h [string trim [regsub -all {\s+} [text [string range $body [expr {[lindex $all 1] + 1}] [expr {$end - 1}]]] " "]]
                dict lappend out titles [list $h $lang]
            }
        }
        if {$t ni $void && ![string match */ $a]} { lappend stack [list $t $lang] }
        set prev [lindex $all 1]
    }
    return $out
}

proc fm::search::index {pages {order {}} {refs {}} {korder {}} {synonyms {}} {hook ""} {panes 0} {codelangs {}}} {
    set kinds [kinds $korder]
    set byref [dict create]
    foreach r $refs { dict set byref [dict get $r page] $r }
    set entries {}
    set groups [dict create]
    foreach g $order { dict set groups $g 1 }
    foreach p $pages { dict set groups [group $p] 1 }
    set gnames [dict keys $groups]
    set plist {}
    set heads {}
    set post [dict create]
    set lens {}
    set i 0
    foreach p $pages {
        set body [dict get $p body]
        set g [lsearch -exact $gnames [group $p]]
        set usage [expr {[dict exists $p usage] && [dict get $p usage] ne "" ? ",[str [dict get $p usage]]" : ""}]
        lappend plist "\[[str [dict get $p page]],[str [text [dict get $p title]]],[str [text [dict get $p description]]],$g$usage\]"
        set path [dict get $p page]
        if {[dict exists $p entry] && [dict get $p entry] ne ""} {
            set kind [dict get $p entry]
            if {$kind ni $kinds} { lappend kinds $kind }
        } elseif {$usage ne "" || [dict exists $byref $path]} {
            set kind command
        } else {
            set kind guide
        }
        set line [expr {$usage ne "" ? [dict get $p usage] : [dict get $p description]}]
        if {[dict exists $byref $path]} {
            set r [dict get $byref $path]
            set line [expr {[dict get $r synopsis] ne "" ? [dict get $r synopsis] : [dict get $r summary]}]
        }
        set hs [regexp -all -inline -indices {<h[23] id="([^"]*?)">(.*?)</h[23]>} $body]
        set data [expr {[dict exists $p data] ? [dict get $p data] : ""}]
        if {$data eq "" && $kind eq "guide"} {
            set data [code [string range $body 0 [expr {[llength $hs] ? [lindex $hs 0 0] - 1 : "end"}]]]
        }
        set cm [codemarks $body $codelangs]
        set pe [entry $kinds $kind $path "" [dict get $p title] $line $data]
        set ptitle [text [dict get $p title]]
        set alts {}
        foreach tl [dict get $cm titles] {
            lassign $tl ht hl
            if {$ht eq $ptitle} {
                dict set pe mark $hl
            } else {
                lappend alts $tl
            }
        }
        lappend entries $pe
        # Each other title of a code language: an entry of the same kind,
        # with the name of its language.
        foreach tl $alts {
            lassign $tl ht hl
            set e [entry $kinds $kind $path "" $ht $line $data]
            dict set e mark $hl
            lappend entries $e
            lappend heads "\[$i,\"\",[str $ht],[str $hl]\]"
        }
        for {set h 0} {$h < [llength $hs]} {incr h 3} {
            lassign [lrange $hs $h [expr {$h + 2}]] whole idr innerr
            set id [string range $body {*}$idr]
            set htext [string trim [regsub -all {\s+} [text [string range $body {*}$innerr]] " "]]
            set next [expr {$h + 3 < [llength $hs] ? [lindex $hs [expr {$h + 3}] 0] - 1 : "end"}]
            set hl [expr {[dict exists $cm heads [lindex $whole 0]] ? [dict get $cm heads [lindex $whole 0]] : ""}]
            lappend heads "\[$i,[str [text $id]],[str $htext][expr {$hl ne "" ? ",[str $hl]" : ""}]\]"
            set e [entry $kinds heading $path [text $id] $htext [dict get $p title] \
                [code [string range $body [lindex $whole 1] $next]]]
            if {$hl ne ""} { dict set e mark $hl }
            lappend entries $e
        }
        set all [regexp -all -inline {\w{2,32}} [string tolower "[dict get $p title] [text $body]"]]
        set count [dict create]
        foreach w $all { dict incr count $w }
        dict for {w c} $count { dict lappend post $w [list $i $c] }
        lappend lens [llength $all]
        incr i
    }
    set common {}
    set out {}
    foreach w [lsort [dict keys $post]] {
        set list [dict get $post $w]
        if {$i >= 20 && [llength $list] * 2 > $i} {
            lappend common [str $w]
            continue
        }
        set last 0
        set steps {}
        set tfs ""
        foreach pc $list {
            lassign $pc n c
            lappend steps [b36 [expr {$n - $last}]]
            append tfs [b36 [expr {min($c, 35)}]]
            set last $n
        }
        lappend out "[str $w]:[str [join $steps ,]\;$tfs]"
    }
    # The records of the reference: a command with no page of the site,
    # and each option and subcommand.
    set have [lmap p $pages { dict get $p page }]
    foreach r $refs {
        set rp [dict get $r page]
        if {$rp ni $have} {
            lappend entries [entry $kinds command $rp "" [dict get $r name] [expr {[dict get $r synopsis] ne "" ? [dict get $r synopsis] : [dict get $r summary]}]]
        }
        foreach o [dict get $r options] {
            lappend entries [entry $kinds option $rp [dict get $o anchor] "[dict get $r name] [dict get $o name]" [dict get $o summary]]
        }
        foreach s [dict get $r subcommands] {
            lappend entries [entry $kinds subcommand [dict get $s page] "" [dict get $s name] [expr {[dict get $s synopsis] ne "" ? [dict get $s synopsis] : [dict get $s summary]}]]
            if {[dict exists $s options]} {
                foreach o [dict get $s options] {
                    lappend entries [entry $kinds option [dict get $s page] [dict get $o anchor] "[dict get $s name] [dict get $o name]" [dict get $o summary]]
                }
            }
        }
    }
    # The hook of the plugins: more entries, kinds, synonyms, and the
    # language of the data.
    set lang ""
    if {$hook ne ""} {
        set d [{*}$hook [dict create entries $entries kinds $kinds synonyms $synonyms]]
        if {[dict exists $d lang]} { set lang [dict get $d lang] }
        set entries [dict get $d entries]
        set kinds [dict get $d kinds]
        set synonyms [dict get $d synonyms]
        foreach e $entries {
            if {[dict get $e kind] ni $kinds} { lappend kinds [dict get $e kind] }
        }
    }
    # The stems of the words that have more than one form.
    set forms [dict create]
    foreach w [concat [dict keys $post] [lmap c $common { string trim $c \" }]] {
        set st [stem $w]
        if {$st ne $w} { dict lappend forms $st $w }
    }
    set sl {}
    dict for {st ws} $forms { lappend sl "[str $st]:\[[join [lmap w [lsort -unique $ws] { str $w }] ,]\]" }
    set yl {}
    dict for {w others} $synonyms {
        set w [string tolower $w]
        lappend yl "[str $w]:\[[join [lmap o $others { str [string tolower $o] }] ,]\]"
    }
    set el [lmap e $entries { ejson $kinds $e }]
    set gl [lmap g $gnames { str $g }]
    set kl [lmap k $kinds { str $k }]
    return "{\"v\":3,[expr {$panes ? "\"panes\":1," : ""}][expr {$lang ne "" ? "\"lang\":[str $lang]," : ""}]\n\"kinds\":\[[join $kl ,]\],\n\"entries\":\[[join $el ,\n]\],\n\"groups\":\[[join $gl ,]\],\n\"pages\":\[[join $plist ,\n]\],\n\"heads\":\[[join $heads ,\n]\],\n\"common\":\[[join $common ,]\],\n\"words\":{[join $out ,\n]},\n\"lens\":\[[join $lens ,]\],\n\"stems\":{[join $sl ,\n]},\n\"synonyms\":{[join $yl ,\n]}}\n"
}

# The panes of the panel: a small part of each page, as the page shows
# it, for the pane of a result. `panes` gives a list of a file name and
# its text for each page: pane/N.txt for the page number N, a dict of an
# anchor and the HTML of its part. The anchor "" is the top of the page:
# the text before the first heading, and the sections usage, synopsis,
# options, arguments, subcommands, and examples, when the page has them.
# Each other anchor is its section. Each part ends at the end of an
# element, at about CAP characters; a long table or list keeps its first
# rows. The HTML has no script, no style, no event attribute, no id, and
# no data attribute. A link to the site starts with "@ROOT@", which the
# panel replaces with the root of the site.
proc fm::search::panes {pages {cap 2400}} {
    set out {}
    set i 0
    foreach p $pages {
        set path [dict get $p page]
        set body [clean [dict get $p body] $path]
        # Each heading with an id: the place of the heading, its level,
        # and its id. The heading ends at the next "</hN>".
        set hs {}
        foreach {open levr idr} [regexp -all -inline -indices {<h([1-6])\M[^>]*?\sid="([^"]*)"[^>]*>} $body] {
            set close [string first </h[string range $body {*}$levr]> $body [lindex $open 1]]
            if {$close < 0} { continue }
            lappend hs [list [lindex $open 0] [expr {$close + 4}]] $levr $idr
        }
        set d [dict create]
        set first [expr {[llength $hs] ? [lindex $hs 0 0] : [string length $body]}]
        set top [cut [string range $body 0 [expr {$first - 1}]] $cap]
        # The end of each section: the next heading of the same level or
        # a higher one, from a pass from the last heading to the first.
        set ends {}
        set next [lrepeat 7 [string length $body]]
        for {set h [expr {[llength $hs] - 3}]} {$h >= 0} {incr h -3} {
            set level [string range $body {*}[lindex $hs [expr {$h + 1}]]]
            set end [string length $body]
            for {set l 1} {$l <= $level} {incr l} { set end [expr {min($end, [lindex $next $l])}] }
            set ends [linsert $ends 0 $end]
            lset next $level [lindex $hs $h 0]
        }
        for {set h 0} {$h < [llength $hs]} {incr h 3} {
            lassign [lrange $hs $h [expr {$h + 2}]] whole levr idr
            set id [string range $body {*}$idr]
            set end [lindex $ends [expr {$h / 3}]]
            set sec [string range $body [expr {[lindex $whole 1] + 1}] [expr {$end - 1}]]
            dict set d $id [cut $sec $cap]
            if {[regexp {^(usage|synopsis|options|arguments|subcommands|examples)$} [string tolower $id]]} {
                append top "<p class=\"fm-h\">[esc [string trim [regsub -all {\s+} [text [string range $body {*}$whole]] " "]]]</p>"
                append top [cut $sec $cap]
            }
        }
        # A page with a short top and no such section shows its first
        # section too.
        if {[string length $top] < 300 && [llength $hs]} {
            set id [string range $body {*}[lindex $hs 2]]
            append top [dict get $d $id]
        }
        dict set d "" $top
        set d [dict map {k v} $d { regsub -all {\sid="[^"]*"} $v "" }]
        lappend out pane/$i.txt $d
        incr i
    }
    return $out
}

proc fm::search::esc {text} { string map {& &amp; < &lt; > &gt;} $text }

# The URL U of the page PATH (in the folder DIR of the site) from the
# root of the site: "@ROOT@" and the path. An external URL stays as it is.
proc fm::search::rootUrl {u path dir} {
    if {[fm::url::external $u]} { return $u }
    if {[string index $u 0] eq "#"} { return @ROOT@$path$u }
    regexp {^([^?#]*)(.*)$} $u -> file rest
    set to [fm::url::join $dir $file]
    if {[string index $file end] eq "/" || $file eq ""} { append to / }
    if {$to eq "/"} { set to "" }
    return @ROOT@$to$rest
}

# HTML of the page PATH with no script, no style, no form, no event
# attribute, no data attribute, no role, and no tabindex, and with each
# link to the site from the root: "@ROOT@" and the path from the root.
proc fm::search::clean {html path} {
    foreach tag {script style iframe object embed form template button nav h1} {
        if {[string first <$tag $html] >= 0} { regsub -all -nocase "<$tag\\M.*?</$tag>" $html "" html }
    }
    # The head of a page: its title and the links to its PDF files. Each
    # quantifier is lazy: a greedy one first makes the whole match greedy,
    # to the last </div> of the page.
    regsub -all {<div class="page-head.*?">.*?</div>} $html "" html
    regsub -all -nocase {<(input|link|meta)\M[^>]*>} $html "" html
    regsub -all -nocase {\s(on[a-z]+|data-[a-z0-9-]+|role|tabindex|aria-label|style)="[^"]*"} $html "" html
    set dir [fm::url::dir [fm::url::outfile $path]]
    set out ""
    set at 0
    # The value of srcset is a list of candidates "URL ?DESCRIPTOR?",
    # separated by commas, such as the dark picture of a <source>.
    foreach {all attr url} [regexp -all -inline -indices {\s(href|src|srcset)="([^"]*)"} $html] {
        set u [string range $html {*}$url]
        append out [string range $html $at [expr {[lindex $url 0] - 1}]]
        if {[string range $html {*}$attr] eq "srcset"} {
            set parts {}
            foreach c [split $u ,] {
                set c [string trim $c]
                set sp [string first " " $c]
                set cu [expr {$sp < 0 ? $c : [string range $c 0 $sp-1]}]
                set desc [expr {$sp < 0 ? "" : [string range $c $sp end]}]
                lappend parts [rootUrl $cu $path $dir]$desc
            }
            append out [join $parts ", "]
        } else {
            append out [rootUrl $u $path $dir]
        }
        set at [expr {[lindex $url 1] + 1}]
    }
    append out [string range $html $at end]
    return $out
}

# The top elements of HTML, and the text between them: a list of
# strings. A void element, such as <br> or <img>, is an element by
# itself.
proc fm::search::blocks {html} {
    set void {area base br col embed hr img input link meta source track wbr}
    set out {}
    set depth 0
    set from 0
    foreach {all close name} [regexp -all -inline -indices {<(/?)([A-Za-z][A-Za-z0-9]*)\M[^>]*>} $html] {
        lassign $all a b
        set tag [string tolower [string range $html {*}$name]]
        if {[lindex $close 1] >= [lindex $close 0]} {
            incr depth -1
            if {$depth == 0} {
                lappend out [string range $html $from $b]
                set from [expr {$b + 1}]
            }
            if {$depth < 0} { set depth 0 }
            continue
        }
        if {$depth == 0} {
            set t [string range $html $from [expr {$a - 1}]]
            if {[string trim $t] ne ""} { lappend out $t }
            set from $a
        }
        if {$tag in $void || [string index [string range $html $a $b] end-1] eq "/"} {
            if {$depth == 0} {
                lappend out [string range $html $a $b]
                set from [expr {$b + 1}]
            }
            continue
        }
        incr depth
    }
    set t [string range $html $from end]
    if {[string trim $t] ne ""} { lappend out $t }
    return $out
}

# The first elements of HTML up to about CAP characters, each one whole.
# The element that goes past CAP is in the part when it is a table, a
# list, or a code block: with its first rows, items, or lines.
proc fm::search::cut {html cap} {
    set out ""
    foreach b [blocks $html] {
        if {[string length $out] + [string length $b] <= $cap} {
            append out $b
            continue
        }
        set room [expr {$cap - [string length $out]}]
        if {$room > $cap / 3 || $out eq ""} { append out [shorten $b [expr {max($room, $cap / 2)}]] }
        break
    }
    return $out
}

# The element B in about ROOM characters: the first rows of a table, the
# first items of a list, or the first lines of a code block; else "".
proc fm::search::shorten {b room} {
    set tb [string first <tbody $b]
    set te [string last </tbody> $b]
    if {$tb >= 0 && $te > $tb} {
        set hb [string first > $b $tb]
        set head [string range $b 0 $hb]
        set rows [string range $b [expr {$hb + 1}] [expr {$te - 1}]]
        set tail [string range $b $te end]
        set out $head
        foreach tr [regexp -all -inline {<tr[^>]*>.*?</tr>} $rows] {
            if {[string length $out] + [string length $tr] > $room && $out ne $head} { break }
            append out $tr
        }
        return $out$tail
    }
    if {[regexp -nocase {^<(ul|ol|dl)\M[^>]*>} $b open tag] && [string match -nocase *</$tag> $b]} {
        set close </$tag>
        set inner [string range $b [string length $open] end-[string length $close]]
        set out $open
        foreach li [blocks $inner] {
            if {[string length $out] + [string length $li] > $room && $out ne $open} { break }
            append out $li
        }
        return $out$close
    }
    if {[regexp -nocase {^<pre[^>]*>(<code[^>]*>)?} $b open] && [string match -nocase *</pre> $b]} {
        set close [expr {[string match -nocase *</code></pre> $b] ? "</code></pre>" : "</pre>"}]
        set inner [string range $b [string length $open] end-[string length $close]]
        set lines [split $inner \n]
        set keep {}
        set n [string length $open]
        foreach l $lines {
            if {$n + [string length $l] > $room && [llength $keep]} { break }
            lappend keep $l
            incr n [expr {[string length $l] + 1}]
        }
        # A span of the highlighter can start in a kept line and end
        # later: close each open span.
        set text [join $keep \n]
        set opens [expr {[regexp -all {<span\M} $text] - [regexp -all {</span>} $text]}]
        return $open$text[string repeat </span> [expr {max(0, $opens)}]]$close
    }
    if {[regexp -nocase {^<div\M[^>]*>} $b open] && [string match -nocase *</div> $b]
        && [llength [blocks [set inner [string range $b [string length $open] end-6]]]] == 1} {
        set close </div>
        set s [shorten $inner $room]
        return [expr {$s eq "" ? "" : "$open$s$close"}]
    }
    return ""
}
