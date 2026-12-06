# SPDX-License-Identifier: MIT
#
# The highlight of code blocks, with no access to the host. Each language
# has a list of token classes and their regular expressions. `html` joins
# the expressions of a language in one expression with a group for each
# class, finds each match in one scan (regexp -all), and puts each match
# in a <span class="tok-CLASS">. The text between the matches stays plain.
# A language that is not in the table gives "", and the build then writes
# the block with no highlight.
#
# The classes: c (a comment), s (a string), k (a keyword), n (a number or
# a literal), v (a variable, or a builtin of Zig), and p (the key of a
# JSON object).

namespace eval fm::highlight {
    variable names {
        tcl tcl
        sh sh bash sh shell sh console sh zsh sh
        zig zig
        json json
    }
    variable rules {
        tcl {
            c {(?:^[ \t]*|;[ \t]*)#[^\n]*}
            s {"(?:[^"\\]|\\.)*"}
            v {\$(?:\{[^\}\n]*\}|(?:::)?[A-Za-z0-9_]+(?:::[A-Za-z0-9_]+)*)}
            k {\m(?:after|append|apply|array|break|catch|continue|coroutine|dict|else|elseif|error|eval|expr|for|foreach|format|global|if|incr|info|lappend|lassign|lindex|list|llength|lmap|lrange|lsort|namespace|package|proc|puts|regexp|regsub|rename|return|set|source|split|string|subst|switch|tailcall|then|throw|try|unset|uplevel|upvar|variable|while|yield)\M}
            n {\m-?\d+(?:\.\d+)?\M}
        }
        sh {
            c {(?:^|[ \t])#[^\n]*}
            s {"(?:[^"\\]|\\.)*"|'[^']*'}
            v {\$(?:\{[^\}\n]*\}|[A-Za-z_][A-Za-z0-9_]*|[0-9@#?*$!-])}
            k {\m(?:case|do|done|elif|else|esac|export|fi|for|function|if|in|local|return|then|until|while)\M}
        }
        zig {
            c {//[^\n]*}
            s {"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)+'}
            v {@[A-Za-z_][A-Za-z0-9_]*}
            k {\m(?:and|anytype|break|catch|comptime|const|continue|defer|else|enum|errdefer|error|export|extern|fn|for|if|inline|or|orelse|packed|pub|return|struct|switch|test|try|union|unreachable|var|while)\M}
            n {\m(?:0x[0-9A-Fa-f_]+|\d[\d_]*(?:\.\d+)?|true|false|null|undefined)\M}
        }
        json {
            p {"(?:[^"\\]|\\.)*"(?=\s*:)}
            s {"(?:[^"\\]|\\.)*"}
            n {-?\m\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\M|\m(?:true|false|null)\M}
        }
    }
    # The joined expression and the classes of each language.
    variable cache {}
}

proc fm::highlight::esc {text} {
    string map {& &amp; < &lt; > &gt;} $text
}

# The language of an info string, or "".
proc fm::highlight::lang {info} {
    variable names
    set word [string tolower [lindex [split [string trim $info] " \t"] 0]]
    if {[dict exists $names $word]} { return [dict get $names $word] }
    return ""
}

# The HTML of the code TEXT in the language LANG: spans for the tokens,
# with no <pre>.
proc fm::highlight::spans {lang text} {
    variable rules
    variable cache
    if {![dict exists $cache $lang]} {
        set parts {}
        set classes {}
        foreach {class re} [dict get $rules $lang] {
            lappend parts "($re)"
            lappend classes $class
        }
        dict set cache $lang [list "(?n)[join $parts |]" $classes]
    }
    lassign [dict get $cache $lang] re classes
    set n [expr {[llength $classes] + 1}]
    set out ""
    set at 0
    set matches [regexp -all -inline -indices $re $text]
    for {set i 0} {$i < [llength $matches]} {incr i $n} {
        lassign [lindex $matches $i] s e
        if {$e < $s} { continue }
        set class ""
        for {set g 1} {$g < $n} {incr g} {
            if {[lindex $matches [expr {$i + $g}] 0] >= 0} {
                set class [lindex $classes [expr {$g - 1}]]
                break
            }
        }
        append out [esc [string range $text $at [expr {$s - 1}]]]
        append out "<span class=\"tok-$class\">[esc [string range $text $s $e]]</span>"
        set at [expr {$e + 1}]
    }
    append out [esc [string range $text $at end]]
    return $out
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
    set body [expr {$lang eq "" ? [esc $text] : [spans $lang $text]}]
    set class [expr {$word eq "" || [string match *= $word] || [string match title=* $word] ? "" : " class=\"language-[esc $word]\""}]
    append out "<pre><code$class>$body</code></pre>\n"
    return $out
}
