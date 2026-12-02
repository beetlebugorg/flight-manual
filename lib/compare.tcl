# SPDX-License-Identifier: MIT
#
# The parts of a page that tools/compare-sites.tcl compares, with no
# access to the host: the headings of the <main> element, the links of
# the page, and the targets of its relative links. A text is compared
# with no tags, with its entities as characters, and with each run of
# spaces as one space.

namespace eval fm::compare {}

proc fm::compare::plain {html} {
    set text [regsub -all {<[^>]*>} $html ""]
    set text [string map {&lt; < &gt; > &quot; \" &#39; ' &#x27; ' &amp; &} $text]
    string trim [regsub -all {\s+} $text " "]
}

# The text of the <main> element, or "" when the page has none.
proc fm::compare::main {html} {
    set s [string first <main $html]
    set e [string last </main> $html]
    if {$s < 0 || $e < $s} { return "" }
    string range $html $s [expr {$e + 6}]
}

# The headings of the <main> element: the level, the id, and the text.
proc fm::compare::headings {html} {
    set out {}
    # The first quantifier is not greedy, so the whole expression is not
    # greedy in Tcl, and a heading ends at its first end tag.
    foreach {- level attrs inner} [regexp -all -inline {<h([1-6])([^>]*?)>(.*?)</h[1-6]>} [main $html]] {
        set id ""
        regexp {\sid="([^"]*)"} $attrs -> id
        lappend out [list $level $id [plain $inner]]
    }
    return $out
}

# The href of each <a> of the page, in order.
proc fm::compare::links {html} {
    set out {}
    foreach {- href} [regexp -all -inline {<a\s[^>]*?href="([^"]*)"} $html] {
        lappend out [string map {&amp; &} $href]
    }
    return $out
}

# The relative links of the page to check: each href of <a> and <link>,
# and each src, with no scheme and no "//" at the start.
proc fm::compare::targets {html} {
    set out {}
    foreach {- url} [regexp -all -inline {\s(?:href|src)="([^"]*)"} $html] {
        set url [string map {&amp; &} $url]
        if {$url eq "" || [regexp {^[a-zA-Z][a-zA-Z0-9+.-]*:} $url] || [string match //* $url]} { continue }
        lappend out $url
    }
    return $out
}

# The file of the output and the anchor of a relative link URL on the
# page FILE: a list of the path and the anchor. A folder is its
# index.html.
proc fm::compare::resolve {file url} {
    set frag ""
    set path $url
    regexp {^([^#]*)#(.*)$} $url -> path frag
    regsub {\?.*$} $path "" path
    if {$path eq ""} { return [list $file $frag] }
    if {[string match /* $path]} { return [list "" $frag] }
    set target [fm::url::join [fm::url::dir $file] $path]
    if {$path eq "." || $path eq "./" || [string index $path end] eq "/" || $path eq ".."} {
        set target [expr {$target eq "" ? "index.html" : "$target/index.html"}]
    }
    list $target $frag
}

# The differences of two lists as a list of lines: each item of A that
# is not in B gives "- ITEM", and each item of B that is not in A gives
# "+ ITEM". Each copy of an item counts.
proc fm::compare::diff {a b} {
    set count [dict create]
    foreach x $a { dict incr count $x }
    foreach x $b { dict incr count $x -1 }
    set out {}
    dict for {x n} $count {
        if {$n > 0} { for {set i 0} {$i < $n} {incr i} { lappend out "- $x" } }
        if {$n < 0} { for {set i 0} {$i < -$n} {incr i} { lappend out "+ $x" } }
    }
    return $out
}

# The path of a link from the page FILE, as a path from the top of the
# site with no "index.html" at its end, for the compare of a full URL of
# the site and a relative link. A link with a scheme that is not below
# URL gives "".
proc fm::compare::sitepath {file href url} {
    set frag ""
    regexp {^([^#]*)(#.*)?$} $href -> href frag
    if {$url ne "" && [string first $url $href] == 0} {
        set path [string range $href [string length $url] end]
    } elseif {[regexp {^[a-zA-Z][a-zA-Z0-9+.-]*:} $href] || [string match /* $href]} {
        return ""
    } else {
        set path [fm::url::join [fm::url::dir $file] $href]
        if {[string index $href end] eq "/" && $path ne ""} { append path / }
    }
    regsub {(^|/)index\.html$} $path {\1} path
    return $path$frag
}

# Sorts the link differences of the page FILE (the lines of `diff`) into
# the kinds that Flight Manual makes on purpose, and the rest:
#
#   relative  a link in OLD ("- HREF") and a link in NEW ("+ HREF") to the
#             same file in another form: a full URL of the site (URL is
#             the key url of the site) or index.html in OLD, and a
#             relative link such as ./ in NEW.
#   autolink  a link in NEW to a URL that is text on the page of OLD: a
#             bare URL that the autolinks of GFM make a link. A bare URL
#             of the site is a relative link in NEW.
#   skip      the skip link of NEW to the main part ("+ #content").
#
# It gives a dict with the keys relative, autolink, skip, and other, each
# a list of lines.
proc fm::compare::explain {file lines url oldhtml} {
    set minus {}
    set plus {}
    foreach l $lines {
        if {[string match "- *" $l]} { lappend minus [string range $l 2 end] } else { lappend plus [string range $l 2 end] }
    }
    set out [dict create relative {} autolink {} skip {} other {}]
    set i [lsearch -exact $plus #content]
    if {$i >= 0} {
        dict lappend out skip "+ #content"
        set plus [lreplace $plus $i $i]
    }
    foreach m $minus {
        set want [sitepath $file $m $url]
        set hit -1
        if {($url ne "" && [string first $url $m] == 0) || ![regexp {^([a-zA-Z][a-zA-Z0-9+.-]*:|/|#)} $m]} {
            set i 0
            foreach p $plus {
                if {![string match *:* [lindex [split $p #] 0]] && [sitepath $file $p $url] eq $want} { set hit $i; break }
                incr i
            }
        }
        if {$hit >= 0} {
            dict lappend out relative "- $m" "+ [lindex $plus $hit]"
            set plus [lreplace $plus $hit $hit]
        } else {
            dict lappend out other "- $m"
        }
    }
    set text [plain $oldhtml]
    foreach p $plus {
        # A bare URL of the site is a relative link in NEW: compare its
        # full URL with the text.
        set full $p
        if {$url ne "" && ![regexp {^[a-zA-Z][a-zA-Z0-9+.-]*:} $p]} { set full $url[sitepath $file $p $url] }
        set bare [regsub {^https?://} $full ""]
        if {[regexp {^https?://} $full] && ([string first $full $text] >= 0 || [string first $bare $text] >= 0)} {
            dict lappend out autolink "+ $p"
        } else {
            dict lappend out other "+ $p"
        }
    }
    return $out
}
