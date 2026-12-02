# SPDX-License-Identifier: MIT
#
# The command line of flight-manual, with no access to the host. `parse`
# reads the words and gives a dict that says what to do: `do` is the
# command, or `help`, `version`, or `error` with `text`. For `build`,
# `site` is the site file and `out` the output folder. main.tcl does
# what the dict says. For `build`, `root` is the source folder or "".

namespace eval fm::cli {
    namespace export parse usage
    variable version 0.1.0
}

proc fm::cli::usage {} {
    return "usage: flight-manual COMMAND ?arguments?

  build ?-site FILE? ?-root DIR? OUT
                              Build the site of FILE (default: site.fm) into the
                              folder OUT. The pages and the assets are in DIR
                              (default: the folder of FILE).
  check OUT                   Check the accessibility of the built site OUT.
                              Not ready yet.
  pdf ?-site FILE? ?-pages LIST? OUT.pdf
                              Make the PDF book of the site. Not ready yet.
  serve OUT ?-port N?         Serve the built site on 127.0.0.1. Not ready yet.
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
            set opts [dict create -site site.fm -root ""]
            while {[string match -* [lindex $rest 0]]} {
                set opt [lindex $rest 0]
                if {![dict exists $opts $opt]} { return [dict create do error text "build: unknown option \"$opt\": must be -root or -site"] }
                if {[llength $rest] < 2} { return [dict create do error text "build: $opt needs a value"] }
                dict set opts $opt [lindex $rest 1]
                set rest [lrange $rest 2 end]
            }
            if {[llength $rest] != 1} { return [dict create do error text "usage: flight-manual build ?-site FILE? ?-root DIR? OUT"] }
            return [dict create do build site [dict get $opts -site] root [dict get $opts -root] out [lindex $rest 0]]
        }
        check - pdf - serve {
            return [dict create do error text "$cmd is not ready yet: see the CHANGELOG"]
        }
        "" {
            return [dict create do error text "no command: run flight-manual help"]
        }
        default {
            return [dict create do error text "unknown command \"$cmd\": run flight-manual help"]
        }
    }
}
