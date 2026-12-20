# SPDX-License-Identifier: MIT
#
# The command line of flight-manual, with no access to the host. `parse`
# reads the words and gives a dict that says what to do: `do` is the
# command, or `help`, `version`, or `error` with `text`. An error of an
# unknown flag has `usage` too: the usage to print after it. For `build`,
# `site` is the site file and `out` the output folder. main.tcl does
# what the dict says. For `build`, `root` is the source folder or "",
# `strict` is 1 with -strict, `watch` is 1 with -watch, and `time` is 1
# with -time. For `serve`,
# `port` is the port and `watch` is 0 with -no-watch. `check` has the
# keys `site`, `root`, and `strict`. Each of the three has `style`: the
# style of -style, or "" for the key style of the site file.

namespace eval fm::cli {
    namespace export parse usage
    # The version of the program: the one place of the version. A tag
    # vVERSION runs .github/workflows/release.yml.
    variable version 1.0.0-alpha.11
}

proc fm::cli::usage {} {
    return "usage: flight-manual COMMAND ?arguments?

  build ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict? ?-watch? ?-time? OUT
                              Build the site of FILE (default: site.fm) into the
                              folder OUT. The pages and the assets are in DIR
                              (default: the folder of FILE). -style replaces the
                              key style of FILE. With -strict, each warning of a
                              check is an error. With -watch, build again after
                              each change of a source file. With -time, print
                              the time of each phase and the 10 slowest pages.
  serve ?-site FILE? ?-root DIR? ?-style STYLE? ?-port N? ?-no-watch?
                              Build the site in memory and serve it on
                              127.0.0.1, port N (default: 8000; 0 for a free
                              port). Build again and load the page in the
                              browser again after each change, except with
                              -no-watch.
  check ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict?
                              Run the checks of build with no output folder,
                              and print each warning with its file and line.
                              With -strict, a warning gives the exit code 1.
  search ?-meaning|-keyword|-complete? ?-k N? ?-weight W? OUT QUERY
                              Search the built site in the folder OUT as the
                              search panel does, and print the best N results
                              (default: 10) as JSON. With -meaning, only the
                              model of meaning.json searches; with -keyword,
                              only the engine. -weight W sets the weight of
                              the model. With -complete, print the best N
                              completions of the query, one on each line.
                              A query can have filters, as in the panel:
                              command:lsort, opt:-u, in:reference.
  version                     Print the version.
  help                        Print this text."
}

# The usage line of the command CMD, from the text of `usage`, such as
# "usage: flight-manual check ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict?".
proc fm::cli::synopsis {cmd} {
    foreach line [split [usage] \n] {
        if {[string match "  $cmd *" $line]} {
            return "usage: flight-manual [regsub {\s{2,}.*$} [string trim $line] ""]"
        }
    }
    return [lindex [split [usage] \n] 0]
}

# The help of `flight-manual CMD --help`: the usage line of CMD, and the
# text of `usage` about it.
proc fm::cli::helpOf {cmd} {
    set out [synopsis $cmd]
    set text {}
    set in 0
    foreach line [split [usage] \n] {
        if {[string match "  $cmd *" $line]} {
            set in 1
        } elseif {$in && [regexp {^ {30}\S} $line]} {
            lappend text [string trim $line]
        } elseif {$in} {
            break
        }
    }
    if {![llength $text]} { return $out }
    # The text again in lines of 72 characters at most.
    append out \n
    set line ""
    foreach w [regexp -all -inline {\S+} [join $text " "]] {
        if {$line ne "" && [string length "$line $w"] > 72} {
            append out \n $line
            set line $w
        } else {
            set line [expr {$line eq "" ? $w : "$line $w"}]
        }
    }
    append out \n $line
    return $out
}

# The error of the unknown flag FLAG of the command CMD, with the usage
# of CMD after it.
proc fm::cli::unknown {cmd flag} {
    return [dict create do error text "$cmd: unknown flag $flag" usage [synopsis $cmd]]
}

proc fm::cli::parse {argv} {
    variable version
    set cmd [lindex $argv 0]
    set rest [lrange $argv 1 end]
    # `CMD --help` and `CMD -h` give the help of the command.
    if {$cmd in {build serve check search} && [lindex $rest 0] in {-h --help}} {
        return [dict create do help text [helpOf $cmd]]
    }
    switch -- $cmd {
        help - -h - --help {
            if {[llength $rest]} { return [dict create do error text "help takes no arguments"] }
            return [dict create do help text [usage]]
        }
        version - --version {
            if {[llength $rest]} { return [dict create do error text "version takes no arguments"] }
            return [dict create do version text "flight-manual $version"]
        }
        build {
            set opts [dict create -site site.fm -root "" -style "" -strict 0 -watch 0 -time 0]
            while {[string match -* [lindex $rest 0]]} {
                set opt [lindex $rest 0]
                if {$opt in {-strict -watch -time}} {
                    dict set opts $opt 1
                    set rest [lrange $rest 1 end]
                    continue
                }
                if {![dict exists $opts $opt]} { return [unknown build $opt] }
                if {[llength $rest] < 2} { return [dict create do error text "build: $opt needs a value"] }
                dict set opts $opt [lindex $rest 1]
                set rest [lrange $rest 2 end]
            }
            if {[llength $rest] != 1} { return [dict create do error text [synopsis build]] }
            return [dict create do build site [dict get $opts -site] root [dict get $opts -root] style [dict get $opts -style] strict [dict get $opts -strict] watch [dict get $opts -watch] time [dict get $opts -time] out [lindex $rest 0]]
        }
        serve {
            set opts [dict create -site site.fm -root "" -style "" -port 8000 -watch 1]
            while {[llength $rest]} {
                set opt [lindex $rest 0]
                if {$opt eq "-no-watch"} {
                    dict set opts -watch 0
                    set rest [lrange $rest 1 end]
                    continue
                }
                if {$opt eq "-watch" || ![dict exists $opts $opt]} {
                    if {[string match -* $opt]} { return [unknown serve $opt] }
                    return [dict create do error text [synopsis serve]]
                }
                if {[llength $rest] < 2} { return [dict create do error text "serve: $opt needs a value"] }
                dict set opts $opt [lindex $rest 1]
                set rest [lrange $rest 2 end]
            }
            set port [dict get $opts -port]
            if {![string is digit -strict $port] || $port > 65535} { return [dict create do error text "serve: the port must be a number from 0 to 65535"] }
            return [dict create do serve site [dict get $opts -site] root [dict get $opts -root] style [dict get $opts -style] port [expr {$port + 0}] watch [dict get $opts -watch]]
        }
        check {
            set opts [dict create -site site.fm -root "" -style "" -strict 0]
            while {[llength $rest]} {
                set opt [lindex $rest 0]
                if {$opt eq "-strict"} {
                    dict set opts -strict 1
                    set rest [lrange $rest 1 end]
                    continue
                }
                if {![dict exists $opts $opt]} {
                    if {[string match -* $opt]} { return [unknown check $opt] }
                    return [dict create do error text [synopsis check]]
                }
                if {[llength $rest] < 2} { return [dict create do error text "check: $opt needs a value"] }
                dict set opts $opt [lindex $rest 1]
                set rest [lrange $rest 2 end]
            }
            return [dict create do check site [dict get $opts -site] root [dict get $opts -root] style [dict get $opts -style] strict [dict get $opts -strict]]
        }
        search {
            set opts [dict create mode both k 10 weight ""]
            while {[llength $rest] > 2} {
                set opt [lindex $rest 0]
                switch -- $opt {
                    -meaning { dict set opts mode meaning; set rest [lrange $rest 1 end] }
                    -keyword { dict set opts mode keyword; set rest [lrange $rest 1 end] }
                    -complete { dict set opts mode complete; set rest [lrange $rest 1 end] }
                    -k - -weight {
                        dict set opts [string range $opt 1 end] [lindex $rest 1]
                        set rest [lrange $rest 2 end]
                    }
                    default {
                        if {[string match -* $opt]} { return [unknown search $opt] }
                        return [dict create do error text [synopsis search]]
                    }
                }
            }
            if {[llength $rest] != 2} { return [dict create do error text [synopsis search]] }
            if {![string is integer -strict [dict get $opts k]] || [dict get $opts k] < 1} {
                return [dict create do error text "search: -k needs an integer of 1 or more"]
            }
            set w [dict get $opts weight]
            if {$w ne "" && !([string is double -strict $w] && $w >= 0 && $w <= 1)} {
                return [dict create do error text "search: -weight needs a number from 0 to 1"]
            }
            return [dict create do search mode [dict get $opts mode] k [dict get $opts k] weight $w \
                out [lindex $rest 0] query [lindex $rest 1]]
        }
        "" {
            return [dict create do error text "no command: run flight-manual help"]
        }
        default {
            if {[string match -* $cmd]} { return [dict create do error text "unknown flag $cmd" usage [usage]] }
            return [dict create do error text "unknown command \"$cmd\": run flight-manual help"]
        }
    }
}
