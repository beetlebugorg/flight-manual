# SPDX-License-Identifier: MIT
#
# The command line of flight-manual, with no access to the host. `parse`
# reads the words and gives a dict that says what to do: `do` is the
# command, or `help`, `version`, or `error` with `text`. For `build`,
# `site` is the site file and `out` the output folder. main.tcl does
# what the dict says. For `build`, `root` is the source folder or "",
# `strict` is 1 with -strict, and `watch` is 1 with -watch. For `serve`,
# `port` is the port and `watch` is 0 with -no-watch. `check` has the
# keys `site`, `root`, and `strict`. Each of the three has `style`: the
# style of -style, or "" for the key style of the site file.

namespace eval fm::cli {
    namespace export parse usage
    # The version of the program: the one place of the version. A tag
    # vVERSION runs .github/workflows/release.yml.
    variable version 1.0.0-alpha.7
}

proc fm::cli::usage {} {
    return "usage: flight-manual COMMAND ?arguments?

  build ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict? ?-watch? OUT
                              Build the site of FILE (default: site.fm) into the
                              folder OUT. The pages and the assets are in DIR
                              (default: the folder of FILE). -style replaces the
                              key style of FILE. With -strict, each warning of a
                              check is an error. With -watch, build again after
                              each change of a source file.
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

proc fm::cli::parse {argv} {
    variable version
    set cmd [lindex $argv 0]
    set rest [lrange $argv 1 end]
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
            set opts [dict create -site site.fm -root "" -style "" -strict 0 -watch 0]
            while {[string match -* [lindex $rest 0]]} {
                set opt [lindex $rest 0]
                if {$opt in {-strict -watch}} {
                    dict set opts $opt 1
                    set rest [lrange $rest 1 end]
                    continue
                }
                if {![dict exists $opts $opt]} { return [dict create do error text "build: unknown option \"$opt\": must be -root, -site, -strict, -style, or -watch"] }
                if {[llength $rest] < 2} { return [dict create do error text "build: $opt needs a value"] }
                dict set opts $opt [lindex $rest 1]
                set rest [lrange $rest 2 end]
            }
            if {[llength $rest] != 1} { return [dict create do error text "usage: flight-manual build ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict? ?-watch? OUT"] }
            return [dict create do build site [dict get $opts -site] root [dict get $opts -root] style [dict get $opts -style] strict [dict get $opts -strict] watch [dict get $opts -watch] out [lindex $rest 0]]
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
                    return [dict create do error text "usage: flight-manual serve ?-site FILE? ?-root DIR? ?-style STYLE? ?-port N? ?-no-watch?"]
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
                if {![dict exists $opts $opt]} { return [dict create do error text "usage: flight-manual check ?-site FILE? ?-root DIR? ?-style STYLE? ?-strict?"] }
                if {[llength $rest] < 2} { return [dict create do error text "check: $opt needs a value"] }
                dict set opts $opt [lindex $rest 1]
                set rest [lrange $rest 2 end]
            }
            return [dict create do check site [dict get $opts -site] root [dict get $opts -root] style [dict get $opts -style] strict [dict get $opts -strict]]
        }
        search {
            set use "search ?-meaning|-keyword|-complete? ?-k N? ?-weight W? OUT QUERY"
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
                    default { return [dict create do error text "usage: flight-manual $use"] }
                }
            }
            if {[llength $rest] != 2} { return [dict create do error text "usage: flight-manual $use"] }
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
            return [dict create do error text "unknown command \"$cmd\": run flight-manual help"]
        }
    }
}
