# SPDX-License-Identifier: MIT
#
# The compare of a repository with the shared file set of
# templates/repo/ (issue 63), on dicts of paths and their text, with no
# access to the host. tools/repo-check.tcl reads the files and runs it.

namespace eval fm::repocheck {
    variable placeholders {NAME REPO LICENSE}
    # The headings of a changelog.
    variable version {^## v\d+\.\d+\.\d+(?:-[0-9A-Za-z.]+)? \(\d{4}-\d\d-\d\d\)$}
}

# The lines of TEXT, with no carriage return and no space at the end.
proc fm::repocheck::lines {text} {
    lmap line [split [string map {\r ""} $text] \n] { string trimright $line }
}

# The shared parts of TEXT: a list of the parts, each a pair of the line
# number of its first line and the list of its lines. A marker is a line
# with only a comment: "<!-- shared: start -->" in Markdown, "# shared:
# start" in YAML, and the same with "end". A start with no end gives a
# part to the end of the text.
proc fm::repocheck::parts {text} {
    set out {}
    set in 0
    set n 0
    foreach line [lines $text] {
        incr n
        if {[marker $line] eq "start"} {
            set in 1
            set first [expr {$n + 1}]
            set body {}
        } elseif {[marker $line] eq "end"} {
            if {$in} { lappend out [list $first $body] }
            set in 0
        } elseif {$in} {
            lappend body $line
        }
    }
    if {$in} { lappend out [list $first $body] }
    return $out
}

# "start" or "end" for a marker line, or "".
proc fm::repocheck::marker {line} {
    if {[regexp {^\s*(?:<!--\s*shared: (start|end)\s*-->|#\s*shared: (start|end))\s*$} $line -> a b]} {
        return $a$b
    }
    return ""
}

# Whether the line GOT is the template line WANT. A placeholder of WANT
# with a value in the dict of VALUESVAR must be that value. A
# placeholder with no value matches any text, and the match sets it.
proc fm::repocheck::same {want got valuesVar} {
    variable placeholders
    upvar 1 $valuesVar values
    set re ^
    set groups {}
    set rest $want
    while {[regexp -indices {\{([A-Z]+)\}} $rest m k]} {
        lassign $m a b
        set key [string range $rest {*}$k]
        append re [quote [string range $rest 0 [expr {$a - 1}]]]
        if {$key ni $placeholders} {
            append re [quote [string range $rest $a $b]]
        } elseif {[dict exists $values $key]} {
            append re [quote [dict get $values $key]]
        } elseif {[set i [lsearch -exact $groups $key]] >= 0} {
            append re \\[expr {$i + 1}]
        } else {
            lappend groups $key
            append re {(.+?)}
        }
        set rest [string range $rest [expr {$b + 1}] end]
    }
    append re [quote $rest] {$}
    set m [regexp -inline -- $re $got]
    if {![llength $m]} { return 0 }
    foreach key $groups v [lrange $m 1 end] { dict set values $key $v }
    return 1
}

# The line LINE with the value of each placeholder that has one.
proc fm::repocheck::fill {line values} {
    set map {}
    dict for {k v} $values { lappend map "{$k}" $v }
    string map $map $line
}

proc fm::repocheck::quote {s} {
    regsub -all {[][{}()*+?.\\^$|]} $s {\\&}
}

# The problems of the shared parts of one file: PATH is its path, WANT
# the text of the template, and GOT the text of the repository.
proc fm::repocheck::compare {path want got valuesVar} {
    upvar 1 $valuesVar values
    set out {}
    set wparts [parts $want]
    set gparts [parts $got]
    if {[llength $wparts] != [llength $gparts]} {
        return [list "$path: has [llength $gparts] shared parts, and the template has [llength $wparts]"]
    }
    foreach wp $wparts gp $gparts {
        lassign $wp - wlines
        lassign $gp first glines
        set n $first
        foreach w $wlines g $glines {
            if {$w eq "" && $g eq "" && $n >= $first + [llength $glines]} { break }
            if {$n >= $first + [llength $glines]} {
                lappend out "$path:$n: the shared part ends here, and the template has \"$w\""
                break
            }
            if {$n - $first >= [llength $wlines]} {
                lappend out "$path:$n: the shared part has a line that the template does not have: \"$g\""
                break
            }
            if {![same $w $g values]} {
                lappend out "$path:$n: the shared text differs from the template, which has \"[fill $w $values]\""
                break
            }
            incr n
        }
    }
    return $out
}

# The problems of the headings of a changelog.
proc fm::repocheck::changelog {text} {
    variable version
    set out {}
    set n 0
    set heads {}
    set fence 0
    foreach line [lines $text] {
        incr n
        if {[string match "```*" $line]} { set fence [expr {!$fence}] }
        if {$fence || $line eq ""} { continue }
        if {![llength $heads] && $line ne "# Changelog"} {
            lappend out "CHANGELOG.md:$n: the first line is \"$line\", and must be \"# Changelog\""
        }
        if {[string match "## *" $line]} { lappend heads [list $n $line] }
        if {![llength $heads]} { lappend heads [list $n $line] }
    }
    set heads [lrange $heads 1 end]
    foreach h $heads i [lsearch -all $heads *] {
        lassign $h n line
        if {$i == 0} {
            if {$line ne "## Unreleased"} {
                lappend out "CHANGELOG.md:$n: the first section is \"$line\", and must be \"## Unreleased\""
            }
        } elseif {![regexp $version $line]} {
            lappend out "CHANGELOG.md:$n: the heading \"$line\" must have the form \"## vX.Y.Z (YYYY-MM-DD)\""
        }
    }
    if {![llength $heads]} { lappend out "CHANGELOG.md: has no section \"## Unreleased\"" }
    return $out
}

# The settings of settings.md: a dict of each key of `gh repo view
# --json` and the value that it must have. A row of the table gives a
# key in the form `key: value`. The keys description and homepageUrl
# have the value "form": a rule of their form.
proc fm::repocheck::wanted {text} {
    set out {}
    foreach line [lines $text] {
        if {[regexp {\|\s*`([a-zA-Z]+): ([a-z]+)`\s*\|\s*$} $line -> key value]} {
            dict set out $key $value
        } elseif {[regexp {\|\s*`(description|homepageUrl)`\s*\|\s*$} $line -> key]} {
            dict set out $key form
        }
    }
    return $out
}

# The problems of the settings GOT, a dict of `gh repo view --json`,
# against the dict WANT of `wanted`.
proc fm::repocheck::settings {want got} {
    set out {}
    dict for {key value} $want {
        if {![dict exists $got $key]} {
            lappend out "settings: gh gave no $key"
            continue
        }
        set v [dict get $got $key]
        if {$key eq "description"} {
            if {![regexp {^[^:]{1,40}: \S} $v]} {
                lappend out "settings: the description \"$v\" must start with \"NAME: \""
            }
        } elseif {$key eq "homepageUrl"} {
            if {![string match https://* $v]} {
                lappend out "settings: the homepage \"$v\" must start with https://"
            }
        } elseif {$v ne $value} {
            lappend out "settings: $key is $v, and must be $value"
        }
    }
    return $out
}

# The problems of the repository REPO against the template TEMPLATE: two
# dicts of each path and its text. A path of TEMPLATE that REPO does not
# have is a missing file.
proc fm::repocheck::check {template repo} {
    set out {}
    set values {}
    foreach path [lsort [dict keys $template]] {
        if {$path eq "settings.md"} { continue }
        if {![dict exists $repo $path]} {
            lappend out "$path: the file is missing"
            continue
        }
        lappend out {*}[compare $path [dict get $template $path] [dict get $repo $path] values]
    }
    if {[dict exists $repo CHANGELOG.md]} {
        lappend out {*}[changelog [dict get $repo CHANGELOG.md]]
    }
    return $out
}
