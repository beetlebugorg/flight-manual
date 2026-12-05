# SPDX-License-Identifier: MIT
#
# The start of the program flight-manual. It has no logic: lib/cli.tcl
# reads the command line, lib/build.tcl makes the site, and this script
# reads and writes the files that the result names. For serve, it runs
# the server on 127.0.0.1 with the answers of lib/serve.tcl, and for
# -watch it builds again when a file that the last build read changes.

set here [file dirname [info script]]
foreach f {cli url sitefile template highlight reference search plugin contrast checks pdf build serve} {
    source [file join $here lib $f.tcl]
}

# The file access of lib/build.tcl (see the comment at its top). A path
# is relative to the source folder (base), a path "site:REST" to the
# folder of the site file, and a path "fm:REST" is the file REST of
# Flight Manual.
namespace eval fm::host {
    variable base .
    variable sitedir .
    variable here
    # The files and the folders that the last build read: a dict of host
    # paths and "file" or "dir", for -watch.
    variable deps {}
}
set fm::host::here $here

proc fm::host::path {p} {
    variable base
    variable here
    variable sitedir
    if {[string match fm:* $p]} { return [file join $here [string range $p 3 end]] }
    if {[string match site:* $p]} { return [file join $sitedir [string range $p 5 end]] }
    return [file join $base $p]
}

# Notes the host path FULL of a build, for -watch.
proc fm::host::dep {full kind} {
    variable deps
    dict set deps $full $kind
}

proc fm::host::read {p} {
    dep [path $p] file
    set f [open [path $p] r]
    fconfigure $f -encoding utf-8
    set text [::read $f]
    close $f
    return $text
}

proc fm::host::bytes {p} {
    dep [path $p] file
    set f [open [path $p] rb]
    set data [::read $f]
    close $f
    return $data
}

proc fm::host::kind {p} {
    set full [path $p]
    dep $full file
    if {[file isfile $full]} { return file }
    if {[file isdirectory $full]} { return dir }
    return ""
}

proc fm::host::files {dir} {
    set out {}
    set full [path $dir]
    dep $full dir
    if {![file isdirectory $full]} { return {} }
    foreach name [lsort [glob -nocomplain -tails -directory $full *]] {
        if {[file isdirectory [file join $full $name]]} {
            lappend out {*}[files $dir/$name]
        } else {
            lappend out $dir/$name
        }
    }
    return $out
}

# Copies a file as bytes. A copy with `file copy` from the files of the
# program (//zipfs:/app) fails in ztcl 1.0.0-beta.7 (ztcl issue 1235),
# so this reads the bytes and writes them.
proc fm::host::copy {from to} {
    set f [open $from rb]
    set data [::read $f]
    close $f
    set f [open $to wb]
    puts -nonewline $f $data
    close $f
}

# A path of a plugin: a path in the source folder with no "..", and no
# "fm:" or "site:" at its start.
proc fm::host::plugpath {p} {
    set n [fm::url::norm $p]
    if {[string match ..* $n] || [string match /* $p] || [regexp {^[a-z]+:} $p]} {
        return -code error "a plugin reads only the files of the source folder: $p"
    }
    return $n
}

# A plugin: a safe child interpreter. With the capability file of the
# key allow, it has fm::read, fm::files, and fm::kind, for the files of
# the source folder.
proc fm::host::plugin {name text allow} {
    set c [interp create -safe]
    $c eval {namespace eval fm {}}
    if {"file" in $allow} {
        interp alias $c fm::read {} fm::host::plugread
        interp alias $c fm::files {} fm::host::plugfiles
        interp alias $c fm::kind {} fm::host::plugkind
    }
    if {[catch {$c eval $text} msg]} {
        return -code error -errorcode {FM PLUGIN} "[string range $name 5 end]: $msg"
    }
    return [list interp eval $c]
}
proc fm::host::plugread {p} { read [plugpath $p] }
proc fm::host::plugfiles {p} { files [plugpath $p] }
proc fm::host::plugkind {p} { kind [plugpath $p] }

proc fm::host::io {op args} {
    tailcall $op {*}$args
}

# Builds the site of the site file SITE in memory, and gives the result
# of fm::build::site.
# PDF 0 makes the links to the PDFs but not the PDFs: serve shows no PDF.
proc fm::host::make {site root strict {pdf 1}} {
    variable base
    variable sitedir
    variable deps
    set deps {}
    set sitedir [file dirname $site]
    set base [expr {$root eq "" ? $sitedir : $root}]
    dep $site file
    set f [open $site r]
    fconfigure $f -encoding utf-8
    set text [::read $f]
    close $f
    set r [fm::build::site $text fm::host::io [file tail $site] $strict $pdf]
    foreach {src name} [dict get $r copy] { dep [path $src] file }
    return $r
}

# The line of a result R that took MS milliseconds.
proc fm::host::summary {r where {ms ""}} {
    set n [llength [dict get $r warnings]]
    set w [expr {$n == 1 ? "1 warning" : "$n warnings"}]
    set t [expr {$ms eq "" ? "" : " in $ms ms"}]
    return "built [llength [dict get $r pages]] pages$where$t[expr {$n ? ", with $w" : ""}]"
}

proc fm::host::build {site out root strict} {
    set r [make $site $root $strict]
    write $r $out
    return [summary $r " into $out"]
}

# Writes the files of the result R into the folder OUT.
proc fm::host::write {r out} {
    foreach w [dict get $r warnings] { puts stderr "flight-manual: warning: $w" }
    foreach {name html} [dict get $r write] {
        set dest [file join $out $name]
        file mkdir [file dirname $dest]
        set f [open $dest w]
        fconfigure $f -encoding utf-8 -translation lf
        puts -nonewline $f $html
        close $f
    }
    foreach {name bytes} [dict get $r binary] {
        set dest [file join $out $name]
        file mkdir [file dirname $dest]
        set f [open $dest wb]
        puts -nonewline $f $bytes
        close $f
    }
    foreach {src name} [dict get $r copy] {
        set dest [file join $out $name]
        file mkdir [file dirname $dest]
        copy [path $src] $dest
    }
}

# The state of each file that the last build read: its time and size,
# the names of a folder, or "" for a missing file.
proc fm::host::stamps {} {
    variable deps
    set out {}
    dict for {full kind} $deps {
        if {$kind eq "dir"} {
            dict set out $full [lsort [glob -nocomplain -tails -directory $full *]]
        } elseif {[file isfile $full]} {
            dict set out $full "[file mtime $full] [file size $full]"
        } else {
            dict set out $full ""
        }
    }
    return $out
}

# The loop of -watch: each 300 ms, it compares the files that the last
# build read with their state at that build, and calls DONE with the
# result of a new build, or with an error. The last good result stays.
namespace eval fm::host::watch {
    variable args {}
    variable stamps {}
}
proc fm::host::watch::start {site root strict done {pdf 1}} {
    variable args [list $site $root $strict $done $pdf]
    variable stamps [fm::host::stamps]
    after 300 fm::host::watch::poll
}
proc fm::host::watch::poll {} {
    variable args
    variable stamps
    lassign $args site root strict done pdf
    set now [fm::host::stamps]
    set changed [fm::serve::changes $stamps $now]
    if {[llength $changed]} {
        set t [clock milliseconds]
        set ok [expr {![catch {fm::host::make $site $root $strict $pdf} r opts]}]
        set ms [expr {[clock milliseconds] - $t}]
        # The files of this build, also after a fault.
        set stamps [fm::host::stamps]
        if {$ok} {
            {*}$done ok $r $ms
        } elseif {[lindex [dict get $opts -errorcode] 0] eq "FM"} {
            {*}$done fault $r $ms
        } else {
            {*}$done fault "$r\n[dict get $opts -errorinfo]" $ms
        }
    }
    after 300 fm::host::watch::poll
}

# The server of serve: the files of the last good build, the number of
# the build, and the error of the last build.
namespace eval fm::host::server {
    variable write {}
    variable copy {}
    variable version 0
    variable error ""
    variable watch 1
    variable buf
}
proc fm::host::server::keep {r} {
    variable write
    variable copy
    set write [dict get $r write]
    set copy {}
    foreach {src name} [dict get $r copy] { dict set copy $name [fm::host::path $src] }
}
proc fm::host::server::done {how r ms} {
    variable version
    variable error
    incr version
    if {$how eq "ok"} {
        keep $r
        set error ""
        foreach w [dict get $r warnings] { puts stderr "flight-manual: warning: $w" }
        puts [fm::host::summary $r "" $ms]
    } else {
        set error $r
        foreach line [split $r \n] { puts stderr "flight-manual: $line" }
        puts "the build failed in $ms ms: the server keeps the last good build"
    }
    flush stdout
}
proc fm::host::server::accept {ch addr port} {
    variable buf
    fconfigure $ch -blocking 0 -translation binary -encoding iso8859-1
    set buf($ch) ""
    fileevent $ch readable [list fm::host::server::readable $ch]
}
proc fm::host::server::readable {ch} {
    variable buf
    if {[catch {::read $ch} data] || ([eof $ch] && $data eq "")} {
        catch {close $ch}
        unset -nocomplain buf($ch)
        return
    }
    append buf($ch) $data
    if {[string first "\r\n\r\n" $buf($ch)] < 0} {
        if {[string length $buf($ch)] > 65536} { catch {close $ch}; unset buf($ch) }
        return
    }
    set line [lindex [split $buf($ch) \n] 0]
    unset buf($ch)
    fileevent $ch readable {}
    catch {answer $ch [string trim $line]}
    catch {close $ch}
}
proc fm::host::server::answer {ch line} {
    variable write
    variable copy
    variable version
    variable error
    variable watch
    lassign [split $line " "] method target
    if {$method ni {GET HEAD}} {
        reply $ch "405 Method Not Allowed" "text/plain; charset=utf-8" "GET and HEAD only\n" $method
        return
    }
    set path [lindex [split $target ?#] 0]
    if {$path eq "/__fm/version"} {
        reply $ch "200 OK" "text/plain; charset=utf-8" $version $method
        return
    }
    lassign [fm::serve::route $write $copy $path] kind name type
    switch -- $kind {
        text {
            set body [dict get $write $name]
            if {[string match text/html* $type] && $watch} { set body [fm::serve::page $body $version $error] }
            reply $ch "200 OK" $type [encoding convertto utf-8 $body] $method
        }
        file {
            set f [open [dict get $copy $name] rb]
            set body [::read $f]
            close $f
            reply $ch "200 OK" $type $body $method
        }
        redirect {
            reply $ch "301 Moved Permanently" "text/plain; charset=utf-8" "$name\n" $method [list Location $name]
        }
        default {
            set html [fm::serve::missing $name $version [expr {$watch ? $error : ""}]]
            reply $ch "404 Not Found" "text/html; charset=utf-8" [encoding convertto utf-8 $html] $method
        }
    }
}
proc fm::host::server::reply {ch status type body method {extra {}}} {
    set head "HTTP/1.1 $status\r\nContent-Type: $type\r\nContent-Length: [string length $body]\r\nCache-Control: no-store\r\nConnection: close\r\n"
    foreach {k v} $extra { append head "$k: $v\r\n" }
    fconfigure $ch -blocking 1
    puts -nonewline $ch "$head\r\n"
    if {$method ne "HEAD"} { puts -nonewline $ch $body }
    flush $ch
}

set r [fm::cli::parse $argv]
switch -- [dict get $r do] {
    help - version {
        puts [dict get $r text]
    }
    build {
        set site [dict get $r site]
        if {![file isfile $site]} {
            puts stderr "flight-manual: no site file $site"
            exit 2
        }
        set out [dict get $r out]
        set ok [expr {![catch {fm::host::build $site $out [dict get $r root] [dict get $r strict]} msg opts]}]
        if {!$ok} {
            if {[lindex [dict get $opts -errorcode] 0] ne "FM"} {
                return -options $opts $msg
            }
            foreach line [split $msg \n] { puts stderr "flight-manual: $line" }
            if {![dict get $r watch]} { exit 1 }
        } else {
            puts $msg
        }
        if {[dict get $r watch]} {
            puts "watching the files of the site: stop with Ctrl-C"
            flush stdout
            # A change sets the pages again but not the PDFs, which take
            # seconds: the PDFs stay those of the first build.
            fm::host::watch::start $site [dict get $r root] [dict get $r strict] [list apply {{out how r ms} {
                if {$how eq "ok"} {
                    fm::host::write $r $out
                    puts [fm::host::summary $r " into $out" $ms]
                } else {
                    foreach line [split $r \n] { puts stderr "flight-manual: $line" }
                    puts "the build failed in $ms ms: $out keeps the last good build"
                }
                flush stdout
            }} $out] 0
            vwait forever
        }
    }
    serve {
        set site [dict get $r site]
        if {![file isfile $site]} {
            puts stderr "flight-manual: no site file $site"
            exit 2
        }
        set fm::host::server::watch [dict get $r watch]
        set t [clock milliseconds]
        if {[catch {fm::host::make $site [dict get $r root] 0 0} res opts]} {
            if {[lindex [dict get $opts -errorcode] 0] ne "FM"} {
                return -options $opts $res
            }
            foreach line [split $res \n] { puts stderr "flight-manual: $line" }
            exit 1
        }
        fm::host::server::done ok $res [expr {[clock milliseconds] - $t}]
        if {[catch {socket -server fm::host::server::accept -myaddr 127.0.0.1 [dict get $r port]} s]} {
            puts stderr "flight-manual: serve: $s"
            exit 1
        }
        puts "serving http://127.0.0.1:[lindex [fconfigure $s -sockname] 2]/ : stop with Ctrl-C"
        flush stdout
        if {[dict get $r watch]} {
            fm::host::watch::start $site [dict get $r root] 0 fm::host::server::done 0
        }
        vwait forever
    }
    check {
        set site [dict get $r site]
        if {![file isfile $site]} {
            puts stderr "flight-manual: no site file $site"
            exit 2
        }
        if {[catch {fm::host::make $site [dict get $r root] [dict get $r strict]} res opts]} {
            if {[lindex [dict get $opts -errorcode] 0] ne "FM"} {
                return -options $opts $res
            }
            foreach line [split $res \n] { puts stderr "flight-manual: $line" }
            exit 1
        }
        foreach w [dict get $res warnings] { puts stderr "flight-manual: warning: $w" }
        set n [llength [dict get $res warnings]]
        puts "checked [llength [dict get $res pages]] pages: [expr {$n == 1 ? "1 warning" : "$n warnings"}]"
    }
    error {
        puts stderr "flight-manual: [dict get $r text]"
        exit 2
    }
}
