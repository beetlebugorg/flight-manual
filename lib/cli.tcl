# SPDX-License-Identifier: MIT
#
# The command line of flight-manual, with no access to the host. `parse`
# reads the words and gives a dict that says what to do: `do` is the
# command, or `help`, `version`, or `error` with `text`. main.tcl does
# what the dict says.

namespace eval fm::cli {
    namespace export parse usage
    variable version 0.1.0
}

proc fm::cli::usage {} {
    return "usage: flight-manual COMMAND ?arguments?

  build ?-site FILE? OUT      Build the site of FILE (default: site.fm) into the
                              folder OUT. Not ready yet.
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
        build - check - pdf - serve {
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
