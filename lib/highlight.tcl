# SPDX-License-Identifier: MIT
#
# The highlight of code blocks, with no access to the host. The scanner is
# ztcl::highlight: it gives ranges with a class. `spans` puts the ranges
# that a style colors in a <span class="tok-CLASS">, and the other text
# stays plain. A language that ztcl::highlight does not know gives "", and
# the build then writes the block with no highlight.
#
# The classes: c (a comment), s (a string), k (a keyword), n (a number or
# a literal), v (a variable or a builtin), p (the key of a JSON object),
# f (a function), t (a type), a (an added line of a diff), and d (a
# removed line of a diff), and q (the prompt of a session).

package require ztcl::highlight

namespace eval fm::highlight {
    # Names of a language that are not the extension of a file.
    variable names {
        shell sh console sh python python javascript javascript
        typescript typescript rust rust golang go
    }
    # The class of a page for each class of ztcl::highlight. A class that
    # is not here, such as an operator, gets no color.
    variable classes {
        keyword k string s comment c number n variable v type t function f
        heading k link s
    }
}

proc fm::highlight::esc {text} {
    string map {& &amp; < &lt; > &gt;} $text
}

# The HTML with no color spans, for the text of a search index. A span has
# only text in it, and it can start or end in the middle of a word.
proc fm::highlight::uncolor {html} {
    regsub -all {<span class="tok-[a-z]">([^<]*)</span>} $html {\1}
}

# The language of an info string, or "".
proc fm::highlight::lang {info} {
    variable names
    set word [string tolower [lindex [split [string trim $info] " \t"] 0]]
    if {[dict exists $names $word]} { return [dict get $names $word] }
    if {![regexp {^[a-z0-9+]+$} $word]} { return "" }
    set lang [ztcl::highlight language x.$word]
    return [expr {$lang eq "text" ? "" : $lang}]
}

# The ranges of TEXT that get a color: a flat list START END CLASS, with a
# class of the page. Two ranges of one class with nothing between are one.
proc fm::highlight::ranges {lang text} {
    variable classes
    set out {}
    foreach {s e class} [ztcl::highlight $lang $text] {
        set word [string range $text $s $e-1]
        if {$class eq "builtin"} {
            # A command of Tcl or of the shell, a name such as @import of
            # Zig, or a literal such as true.
            set c [expr {$lang in {tcl sh} ? "k" : [string index $word 0] eq "@" ? "v" : "n"}]
        } elseif {$lang eq "json" && $class eq "variable"} {
            set c p
        } elseif {$lang eq "json" && $word eq "-"} {
            set c n
        } elseif {$lang eq "diff" && $class in {string keyword}} {
            set c [expr {$class eq "string" ? "a" : "d"}]
        } elseif {[dict exists $classes $class]} {
            set c [dict get $classes $class]
        } else {
            continue
        }
        if {[llength $out] && [lindex $out end] eq $c && [lindex $out end-1] == $s} {
            lset out end-1 $e
        } else {
            lappend out $s $e $c
        }
    }
    return $out
}

# The HTML of the code TEXT in the language LANG: spans for the tokens,
# with no <pre>.
proc fm::highlight::spans {lang text} {
    set out ""
    set at 0
    foreach {s e c} [ranges $lang $text] {
        append out [esc [string range $text $at $s-1]]
        append out "<span class=\"tok-$c\">[esc [string range $text $s $e-1]]</span>"
        set at $e
    }
    append out [esc [string range $text $at end]]
    return $out
}

# The language of the commands of a session, or "" when TEXT is no session.
# The first line of a session starts with a prompt: "% " for Tcl, and "$ "
# for the shell. Only a block of Tcl or of the shell can be one.
proc fm::highlight::session {lang text} {
    if {$lang ni {tcl sh}} { return "" }
    switch -- [string range [string trimleft $text \n] 0 1] {
        "% " { return tcl }
        "\$ " { return sh }
    }
    return ""
}

# The HTML of a session: the commands after the prompt get the colors of
# LANG, a prompt has the class q, and the results stay plain. A Tcl command goes on
# until it is complete, and a command of the shell while a line ends in a
# backslash.
proc fm::highlight::sessionspans {lang text} {
    set prompt [expr {$lang eq "tcl" ? "% " : "\$ "}]
    set lines [split $text \n]
    set n [llength $lines]
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        set line [lindex $lines $i]
        if {[string range $line 0 1] ne $prompt} {
            lappend out [esc $line]
            continue
        }
        set first [string range $line 2 end]
        set command $first
        # A command that never ends is one line: the rest is its result.
        # The limit keeps the time of a long block linear.
        for {set j $i} {[open? $lang $command]} {} {
            incr j
            if {$j >= $n || $j - $i > 200 || [string range [lindex $lines $j] 0 1] eq $prompt} {
                set j $i
                set command $first
                break
            }
            append command \n [lindex $lines $j]
        }
        lappend out "<span class=\"tok-q\">[string index $prompt 0]</span> [spans $lang $command]"
        set i $j
    }
    return [join $out \n]
}

# 1 when the command of a session goes on in the next line.
proc fm::highlight::open? {lang command} {
    if {$lang eq "tcl"} { return [expr {![info complete $command\n]}] }
    regexp {\\*$} $command slashes
    return [expr {[string length $slashes] % 2}]
}

# The title of an info string, from title="TEXT" (or title='TEXT', or title=WORD), or "".
proc fm::highlight::title {info} {
    if {[regexp {\mtitle=(?:"([^"]*)"|'([^']*)'|(\S+))} $info -> a b c]} { return [string trim $a$b$c] }
    return ""
}

# The caption of a block with the title TITLE: a kind (Shell, Output,
# Folder) as it is, any other title as the name of a file.
proc fm::highlight::caption {title} {
    if {$title eq ""} { return "" }
    foreach k {Shell Output Folder} {
        if {[string equal -nocase $title $k]} { return $k }
    }
    return "File: $title"
}

# The hook of the code blocks: the HTML of a block with a known language
# or a title, or "" for the default HTML of ztcl::markdown. A title adds
# a caption paragraph before the <pre>.
proc fm::highlight::fence {info text} {
    set lang [lang $info]
    set cap [caption [title $info]]
    if {$lang eq "" && $cap eq ""} { return "" }
    set word [lindex [split [string trim $info] " \t"] 0]
    set out ""
    if {$cap ne ""} { append out "<p class=\"code-label\">[esc $cap]</p>\n" }
    if {$lang eq ""} {
        set body [esc $text]
    } elseif {[set in [session $lang $text]] ne ""} {
        set body [sessionspans $in $text]
    } else {
        set body [spans $lang $text]
    }
    set class [expr {$word eq "" || [string match *= $word] || [string match title=* $word] ? "" : " class=\"language-[esc $word]\""}]
    append out "<pre><code$class>$body</code></pre>\n"
    return $out
}
