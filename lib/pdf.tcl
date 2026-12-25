# SPDX-License-Identifier: MIT
#
# The PDF output of a site, with ztcl::typeset and ztcl::pdf, with no
# access to the host: the build gives the Markdown of the pages, the
# bytes of their pictures, and the bytes of the fonts.
#
# `book` sets the pages of the menu as one book. Each group of the menu
# is a part, and each page is a chapter, in the order of the menu, so
# the contents of the book are those of the menu. The book starts with
# the front matter (a half title, the title page, and a copyright page
# with the license line) and the contents, with roman folios, and each
# part and chapter opens on a right-hand page. `page` sets one page as a
# PDF of its own. Both give the bytes of the PDF and the messages of the
# layout.
#
# The look comes from the style of the site: the file pdf.style of the
# style folder (lookfile) gives the fonts and the keys of the page style
# of ztcl::typeset, such as the sizes, the colors, and the form of the
# headings, the tables, and the folios. With no pdf.style, the fonts are
# IBM Plex (Serif for the text, Sans for the headings, Mono for the
# code), in fonts/ of Flight Manual, with the license OFL.

package require ztcl::pdf
package require ztcl::typeset
# A worker thread of the build sources only this file (fm::build::pool):
# it needs the paths of fm::url for the links of a page (weblinks).
if {[info commands ::fm::url::norm] eq ""} {
    source [file join [file dirname [info script]] url.tcl]
}

namespace eval fm::pdf {
    # The face of the typesetter and the file of fonts/ for it.
    variable faces {
        serif      IBMPlexSerif-Regular.ttf
        italic     IBMPlexSerif-Italic.ttf
        bold       IBMPlexSerif-SemiBold.ttf
        bolditalic IBMPlexSerif-SemiBoldItalic.ttf
        sans       IBMPlexSans-Regular.ttf
        sansbold   IBMPlexSans-SemiBold.ttf
        mono       IBMPlexMono-Regular.ttf
        monobold   IBMPlexMono-SemiBold.ttf
    }
}

# The settings of the PDF of SITE: the value of its key pdf, with the
# default of each key.
proc fm::pdf::options {site} {
    set title [dict get $site title]
    set o [dict merge [dict create title $title subtitle "" author "" publisher "" edition "" license "" size 6x9 file "" pages 1 skip {} cover ""] [dict get $site pdf]]
    if {[dict get $o file] eq ""} {
        set slug [string trim [regsub -all {[^a-z0-9]+} [string tolower [dict get $o title]] -] -]
        dict set o file [expr {$slug eq "" ? "book.pdf" : "$slug.pdf"}]
    }
    return $o
}

# The page style of the typesetter for the settings O: a trade page of
# its size in inches, with an inner margin wider than the outer one.
proc fm::pdf::style {o {book 1}} {
    lassign [split [dict get $o size] x] w h
    set pw [expr {round($w * 72)}]
    set ph [expr {round($h * 72)}]
    set s [dict create page_w $pw page_h $ph inner [expr {round($pw * 0.14)}] outer [expr {round($pw * 0.11)}]]
    if {$book} { dict set s toc 2; dict set s recto 1 }
    if {[dict exists $o look]} {
        # The margins of the look are parts of the page width.
        set look [dict get $o look]
        foreach k {inner outer} {
            if {[dict exists $look $k] && [dict get $look $k] < 1} {
                dict set look $k [expr {round($pw * [dict get $look $k])}]
            }
        }
        set s [dict merge $s $look]
    }
    return $s
}

# The dict of the text of a file pdf.style at WHERE: the lines that
# start with # are comments, and the rest is a Tcl dict with the keys
# base (a built-in style whose look comes first), fonts (each face and
# the path of its font, relative to the style folder, or fm:fonts/FILE),
# and style (the keys of the page style of ztcl::typeset).
proc fm::pdf::lookfile {text where} {
    set body [join [lmap l [split $text \n] { expr {[string match "#*" [string trimleft $l]] ? "" : $l} }] \n]
    if {[catch {dict size $body}]} {
        return -code error -errorcode {FM SITE} "$where: the file is not a dict of keys and values"
    }
    dict for {k v} $body {
        if {$k ni {base fonts style}} {
            return -code error -errorcode {FM SITE} "$where: unknown key \"$k\": the keys are base, fonts, and style"
        }
        if {$k ne "base" && [catch {dict size $v}]} {
            return -code error -errorcode {FM SITE} "$where: the value of $k is not a dict"
        }
    }
    if {[dict exists $body fonts]} {
        dict for {face file} [dict get $body fonts] {
            if {$face ni {serif italic bold bolditalic sans sansbold mono monobold}} {
                return -code error -errorcode {FM SITE} "$where: unknown face \"$face\""
            }
        }
    }
    return [dict merge {} $body]
}

# The path of the PDF of a page: in the folder of the page, with the
# last name of its path, or the name of the book for the start page.
proc fm::pdf::pagefile {page book} {
    set page [string trim $page /]
    if {$page eq ""} { return [file rootname $book]-start.pdf }
    set last [lindex [split $page /] end]
    return $page/$last.pdf
}

# The Markdown of a page for the typesetter. A heading anchor {#id} of
# the site stays, and a line of raw HTML goes away: the book has no web
# parts.
proc fm::pdf::source {md} {
    set out {}
    set fence ""
    foreach line [split $md \n] {
        if {$fence ne ""} {
            if {[string match "$fence*" [string trimleft $line]]} { set fence "" }
            lappend out $line
            continue
        }
        if {[regexp {^\s*(```+|~~~+)(.*)$} $line -> f info]} {
            set fence $f
            if {[regexp {\mtitle=(?:"([^"]*)"|'([^']*)'|(\S+))} $info -> a b c]} {
                set t [string trim $a$b$c]
                set cap [expr {[lsearch -exact -nocase {Shell Output Folder} $t] >= 0 ? $t : "File: $t"}]
                lappend out "" "**[string totitle $cap 0 0]**" ""
            }
            lappend out $line
            continue
        }
        if {[regexp {^\s*<(/?)(div|details|summary|iframe|script|style|figure|figcaption|br|hr|img|video|audio|picture|source|span|p|section|aside|nav)\y[^>]*>\s*$} $line]} { continue }
        lappend out $line
    }
    return [join $out \n]
}

# A new document with the fonts FONTS (face and bytes), and the dict of
# faces for the typesetter.
proc fm::pdf::start {title fonts} {
    set doc [ztcl::pdf create]
    ztcl::pdf info $doc Title $title
    set faces {}
    dict for {face bytes} $fonts {
        dict set faces $face [ztcl::pdf font $doc $bytes]
    }
    return [list $doc $faces]
}

# The messages of the counts ST of a layout, for the warnings of the build.
proc fm::pdf::messages {name st} {
    set out {}
    foreach key {overfull code_wide short_pages} {
        if {[dict exists $st $key] && [dict get $st $key] > 0} {
            lappend out "$name: the PDF has [dict get $st $key] [string map {_ " "} $key]"
        }
    }
    foreach m [dict get $st messages] { lappend out "$name: $m" }
    return $out
}

# The book of the pages PAGES: dicts with src, group, md, and images (the
# path of each picture and its bytes). O: the settings of `options`.
# Gives the bytes and the messages.
proc fm::pdf::book {o pages fonts} {
    lassign [start [dict get $o title] $fonts] doc faces
    set chapters {}
    set group ""
    set n 0
    foreach p $pages {
        if {[dict get $p md] eq ""} { continue }
        set g [lindex [split [dict get $p group] /] 0]
        if {$g ne $group && $g ne ""} {
            lappend chapters [list $g 0 $g {} part]
        }
        set group $g
        set md [source [dict get $p md]]
        if {[dict exists $p web]} { set md [weblinks $md [dict get $p src] [dict get $p page] [dict get $p web]] }
        lappend chapters [list [dict get $p src] [incr n] $md [dict get $p images]]
    }
    # The cover is the first page, and fills it. In a book with right and
    # left pages (recto 1) a blank page follows, as the inside of a cover,
    # so that each right page stays right.
    set s [style $o]
    set cover [dict exists $o coverbytes]
    set sides [expr {[dict exists $s recto] && [dict get $s recto]}]
    if {$cover} {
        set w [dict get $s page_w]
        set h [dict get $s page_h]
        set img [lindex [ztcl::pdf image $doc [dict get $o coverbytes]] 0]
        ztcl::pdf place $doc [ztcl::pdf page $doc $w $h] $img 0 0 $w $h
        if {$sides} { ztcl::pdf page $doc $w $h }
    }
    set front [dict create title [dict get $o title]]
    foreach k {subtitle author publisher edition} {
        if {[dict get $o $k] ne ""} { dict set front $k [dict get $o $k] }
    }
    if {[dict get $o license] ne ""} { dict set front notice [dict get $o license] }
    # A book for the screen (recto 0) with a cover has no half title and no
    # title page: they say what the cover says, with a blank page after
    # each. A license keeps them, as its line is on the copyright page.
    set more [expr {$cover && !$sides && [dict get $o license] eq "" ? {} : [list -front $front]}]
    set st [ztcl::typeset book $doc $chapters -fonts $faces -style $s {*}$more]
    set bytes [ztcl::pdf bytes $doc]
    ztcl::pdf delete $doc
    return [list $bytes [messages [dict get $o file] $st]]
}

# Sets one PDF of KIND (book or page) from IN, and gives 1, the bytes,
# and the messages, or 0 and the error after LABEL. With no FONTS, it uses
# the fonts that a worker thread of the build loaded (fonts).
proc fm::pdf::run {kind o in label {fonts ""}} {
    if {$fonts eq ""} { set fonts $::fm::pdf::fonts }
    if {[catch {$kind $o $in $fonts} r opts]} {
        # A ztcl from before the keys of the look of a page (ztcl#1832,
        # ztcl#1834) does not know a key of pdf.style.
        if {[lrange [dict get $opts -errorcode] 0 3] eq {TCL LOOKUP INDEX {style key}}} {
            append r ": this ztcl is older than the look of the PDF of the style needs; update ztcl"
        }
        return [list 0 "$label: $r"]
    }
    return [list 1 {*}$r]
}

# The Markdown MD of the page SRC (page path PAGE) for a PDF of the page
# alone: each link to another page of the site goes to that page on the
# site, as the address of WEB (base, the URL of the site, and pages, the
# page path of each source). With no base, the link is relative to the
# page, as on the site. A link to the page itself keeps its fragment. In
# the book, the pages of WEB are only the pages that are not in the book.
proc fm::pdf::weblinks {md src page web} {
    set pages [dict get $web pages]
    set base [dict get $web base]
    if {$base ne "" && [string index $base end] ne "/"} { append base / }
    set out ""
    set at 0
    foreach {all target} [regexp -all -inline -indices {\]\(([^)\s]+)} $md] {
        lassign $target a b
        set href [string range $md $a $b]
        if {[fm::url::external $href] || [string index $href 0] eq "#"} { continue }
        set hash [string first # $href]
        set path [expr {$hash < 0 ? $href : [string range $href 0 $hash-1]}]
        set frag [expr {$hash < 0 ? "" : [string range $href $hash end]}]
        set f [fm::url::norm [fm::url::join [fm::url::dir $src] $path]]
        if {![dict exists $pages $f]} { continue }
        if {$f eq $src} {
            set new [expr {$frag eq "" ? $href : $frag}]
        } else {
            set to [dict get $pages $f]
            set new [expr {$base ne "" ? "$base$to$frag" : "[fm::url::rel $page $to]$frag"}]
        }
        append out [string range $md $at $a-1] $new
        set at [expr {$b + 1}]
    }
    append out [string range $md $at end]
}

# The PDF of one page P, as `book` gives it.
proc fm::pdf::page {o p fonts} {
    lassign [start [dict get $p title] $fonts] doc faces
    set name [dict get $p src]
    set md [source [dict get $p md]]
    if {[dict exists $p web]} { set md [weblinks $md $name [dict get $p page] [dict get $p web]] }
    set st [ztcl::typeset book $doc [list [list $name 0 $md [dict get $p images]]] -fonts $faces -style [style $o 0]]
    set bytes [ztcl::pdf bytes $doc]
    ztcl::pdf delete $doc
    return [list $bytes [messages $name $st]]
}
