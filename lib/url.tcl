# SPDX-License-Identifier: MIT
#
# Paths and URLs of a site, with no access to the host. A page has a page
# path: "" for the start page, a folder such as "install/", or a file
# such as "about.html". The page "install/" is the file
# install/index.html of the output. `rel` gives the relative link from
# one page to a page or a file of the output, so the site works in each
# folder of a server and from the disk.

namespace eval fm::url {}

# Normalizes a path with "/" as separator: it drops "." and the empty
# parts, and a ".." removes the part before it. A ".." at the start stays.
# The result has no "/" at the start or the end, and "." is "".
proc fm::url::norm {path} {
    set out {}
    foreach part [split $path /] {
        switch -- $part {
            "" - . {}
            .. {
                if {[llength $out] && [lindex $out end] ne ".."} {
                    set out [lrange $out 0 end-1]
                } else {
                    lappend out ..
                }
            }
            default { lappend out $part }
        }
    }
    return [::join $out /]
}

# The folder of a path, "" at the top.
proc fm::url::dir {path} {
    set i [string last / $path]
    if {$i < 0} { return "" }
    return [string range $path 0 [expr {$i - 1}]]
}

# Joins a folder and a relative path, and normalizes the result.
proc fm::url::join {dir path} {
    if {$dir eq ""} { return [norm $path] }
    return [norm $dir/$path]
}

# The file of the output for a page path.
proc fm::url::outfile {page} {
    if {$page eq ""} { return index.html }
    if {[string index $page end] eq "/"} { return ${page}index.html }
    return $page
}

# True for a link with a scheme, such as https: or mailto:, or a link
# that starts with "//".
proc fm::url::external {href} {
    expr {[regexp {^[A-Za-z][A-Za-z0-9+.-]*:} $href] || [string match //* $href]}
}

# The relative link from the page FROM to TARGET: a page path or a file
# of the output. A link to a folder ends with "/", and a link to the
# folder of the page itself is "./".
proc fm::url::rel {from target} {
    set base [split [dir [outfile $from]] /]
    if {$base eq "{}"} { set base {} }
    set folder [expr {$target eq "" || [string index $target end] eq "/"}]
    set to [split [norm $target] /]
    if {$to eq "{}"} { set to {} }
    set n 0
    while {$n < [llength $base] && $n < [llength $to] && [lindex $base $n] eq [lindex $to $n]} {
        incr n
    }
    set parts [lrepeat [expr {[llength $base] - $n}] ..]
    lappend parts {*}[lrange $to $n end]
    set path [::join $parts /]
    if {$folder} {
        if {$path eq ""} { return ./ }
        return $path/
    }
    return $path
}
