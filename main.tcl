# SPDX-License-Identifier: MIT
#
# The start of the program flight-manual. It has no logic: lib/cli.tcl
# reads the command line, lib/build.tcl makes the site, and this script
# reads and writes the files that the result names. For serve, it runs
# the server on 127.0.0.1 with the answers of lib/serve.tcl, and for
# -watch it builds again when a file that the last build read changes.

set here [file dirname [info script]]
foreach f {cli url sitefile template highlight reference search meaning plugin contrast checks pdf build serve} {
    source [file join $here lib $f.tcl]
}
# Each worker thread of the PDFs loads this file (lib/build.tcl).
set fm::build::pdflib [file join $here lib pdf.tcl]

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
    # The child interpreters of the plugins of the last build.
    variable plugs {}
}
namespace eval fm::host::plugcmd {}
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

# The text of the file of the full path P, with no record of a dep.
proc fm::host::slurp {p} {
    set f [open $p r]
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
    put $to $data
}

# Writes the BYTES into the file DEST, and makes its folder. A file that
# has these bytes stays as it is: on Windows a write costs about ten
# times a read, and a build into the folder of the last build changes
# few files. DIRS is a dict of the folders made, so each is made once.
proc fm::host::put {dest bytes {dirs ""}} {
    if {$dirs ne ""} { upvar 1 $dirs made }
    if {[file isfile $dest] && [file size $dest] == [string length $bytes]} {
        set f [open $dest rb]
        set old [::read $f]
        close $f
        if {$old eq $bytes} { return 0 }
    }
    set dir [file dirname $dest]
    if {![info exists made] || ![dict exists $made $dir]} {
        file mkdir $dir
        dict set made $dir 1
    }
    set f [open $dest wb]
    puts -nonewline $f $bytes
    close $f
    return 1
}

# A path of a plugin: a path in the source folder, or "site:PATH" in the
# folder of the site file, with no ".." and no other prefix.
proc fm::host::plugpath {p} {
    set site [string match site:* $p]
    if {$site} { set p [string range $p 5 end] }
    set n [fm::url::norm $p]
    if {[string match ..* $n] || [string match /* $p] || [regexp {^[a-z]+:} $p]} {
        return -code error "a plugin reads only the files of the source folder and of the folder of the site file: $p"
    }
    return [expr {$site ? "site:$n" : $n}]
}

# A plugin: a safe child interpreter. With the capability file of the
# key allow, it has fm::read, fm::files, and fm::kind, for the files of
# the source folder. Each plugin has fm::searchparts and fm::repolink.
proc fm::host::plugin {name text allow} {
    variable plugs
    set c [interp create -safe]
    lappend plugs $c
    $c eval {namespace eval fm {}}
    interp alias $c fm::searchparts {} fm::build::searchparts
    interp alias $c fm::repolink {} fm::build::siterepo
    if {"file" in $allow} {
        interp alias $c fm::read {} fm::host::plugread
        interp alias $c fm::files {} fm::host::plugfiles
        interp alias $c fm::kind {} fm::host::plugkind
    }
    if {[catch {$c eval $text} msg]} {
        return -code error -errorcode {FM PLUGIN} "[string range $name 5 end]: $msg"
    }
    return [list fm::host::plugeval $c]
}

# Runs the SCRIPT of lib/plugin.tcl in the plugin C. The script is a list:
# a command and its words. An alias to the command runs it with the words
# as they are: `interp eval` of the list makes it a text that the child
# reads again, and in ztcl that costs about 3 µs for each KB of the words,
# such as the HTML of a page.
proc fm::host::plugeval {c script} {
    set cmd [lindex $script 0]
    set a ::fm::host::plugcmd::${c}__$cmd
    if {[info commands $a] eq ""} { interp alias {} $a $c $cmd }
    tailcall $a {*}[lrange $script 1 end]
}
proc fm::host::plugread {p} { read [plugpath $p] }
proc fm::host::plugfiles {p} { files [plugpath $p] }
proc fm::host::plugkind {p} { kind [plugpath $p] }

# The cache of the build (.fm-cache/ of the source folder): the text of
# the file NAME, or "" when it is not there.
proc fm::host::cacheget {name} {
    set full [path $name]
    if {![file isfile $full]} { return "" }
    set f [open $full r]
    fconfigure $f -encoding utf-8
    set text [::read $f]
    close $f
    return $text
}

# Writes the file NAME of the cache, and removes the other files of the
# cache with the same kind (the name before the first "-").
proc fm::host::cacheput {name text} {
    set full [path $name]
    file mkdir [file dirname $full]
    set kind [lindex [split [file tail $name] -] 0]
    foreach old [glob -nocomplain -directory [file dirname $full] $kind-*] {
        if {$old ne $full} { file delete $old }
    }
    set f [open $full w]
    fconfigure $f -encoding utf-8 -translation lf
    puts -nonewline $f $text
    close $f
}

proc fm::host::io {op args} {
    tailcall $op {*}$args
}

# Builds the site of the site file SITE in memory, and gives the result
# of fm::build::site.
# PDF is 1 to set the PDFs now, or defer to give their jobs in the result
# (pdfjobs), for fm::host::pdfs::start.
proc fm::host::make {site root strict {pdf 1}} {
    variable base
    variable sitedir
    variable deps
    variable plugs
    set deps {}
    # The plugins of the last build go: this build loads them again.
    foreach c $plugs { interp delete $c }
    set plugs {}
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
    fm::build::lap write
    return [join [concat [dict get $r log] [list [summary $r " into $out"]]] \n]
}

# Writes the files of the result R into the folder OUT.
proc fm::host::write {r out} {
    foreach w [dict get $r warnings] { puts stderr "flight-manual: warning: $w" }
    set dirs {}
    foreach {name html} [dict get $r write] {
        put [file join $out $name] [encoding convertto utf-8 $html] dirs
    }
    foreach {name bytes} [dict get $r binary] {
        put [file join $out $name] $bytes dirs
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

# The thread that sets the PDFs of serve and build -watch after their
# pages, with the cache of the run (fm::build::setpdfs). The result of a
# build that a newer build follows is dropped.
namespace eval fm::host::pdfs {
    variable tid ""
    # 1 when the thread has the fonts.
    variable sent 0
    variable seq 0
    variable done ""
}
# Sets the PDFs of JOBS (the pdfjobs of a result) in the background, and
# then calls DONE with the files (a name and its bytes), the notes of
# fm::build::pdffiles, and the milliseconds.
proc fm::host::pdfs::start {jobs done} {
    variable seq
    variable wait
    # A newer build drops this one, also before it starts. The PDFs start
    # 1.5 s after the last build, so a quick run of edits does not wait
    # for them: the pages come first.
    set n [incr seq]
    if {[info exists wait]} { after cancel $wait }
    if {$jobs eq ""} { return }
    set wait [after 1500 [list fm::host::pdfs::run $n $jobs $done]]
}
proc fm::host::pdfs::run {n jobs done} {
    variable tid
    variable seq
    variable sent
    if {$n != $seq} { return }
    if {$tid eq ""} {
        set tid [thread::create]
        thread::send $tid [list apply {{here} {
            foreach f {cli url sitefile template highlight reference search meaning plugin contrast checks pdf build serve} {
                source [file join $here lib $f.tcl]
            }
            set fm::build::pdflib [file join $here lib pdf.tcl]
        }} $::here]
    }
    set fm::host::pdfs::done $done
    lassign $jobs o list fonts
    # The fonts go to the thread one time: they do not change in a run.
    if {!$sent} {
        thread::send $tid [list set ::fm::build::hostfonts $fonts]
        set sent 1
    }
    thread::send -async $tid [list apply {{main n o list} {
        set t [clock milliseconds]
        set r [fm::build::pdffiles [fm::build::setpdfs $o $list $::fm::build::hostfonts]]
        thread::send -async $main [list fm::host::pdfs::got $n $r [expr {[clock milliseconds] - $t}]]
    }} [thread::id] $n $o $list]
}
proc fm::host::pdfs::got {n results ms} {
    variable seq
    variable done
    if {$n != $seq} { return }
    lassign $results files notes
    {*}$done $files $notes $ms
}
# The warnings of NOTES, with each fault as a warning: the pages are out.
proc fm::host::pdfs::warnings {notes} {
    set out {}
    foreach {how text} $notes { lappend out $text }
    return $out
}

# The server of serve: the files of the last good build, the number of
# the build, and the error of the last build.
namespace eval fm::host::server {
    variable write {}
    variable copy {}
    # The PDFs of the last build, from fm::host::pdfs: a name and its bytes.
    variable binary {}
    # 1 from a build until its PDFs are set: a request of a PDF then gets
    # 503, not the PDF of the last build.
    variable pending 0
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
        variable binary
        variable pending
        set jobs [dict get $r pdfjobs]
        # A build with no PDFs removes the PDFs of the last build.
        if {$jobs eq ""} { set binary {} }
        set pending [expr {$jobs ne ""}]
        fm::host::pdfs::start $jobs [list apply {{files notes ms} {
            set fm::host::server::binary $files
            set fm::host::server::pending 0
            foreach w [fm::host::pdfs::warnings $notes] { puts stderr "flight-manual: warning: $w" }
            puts "set [expr {[llength $files] / 2}] PDFs in $ms ms"
            flush stdout
        }}]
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
    variable binary
    lassign [fm::serve::route $write $copy $path $binary] kind name type
    switch -- $kind {
        text {
            set body [dict get $write $name]
            if {[string match text/html* $type] && $watch} { set body [fm::serve::page $body $version $error] }
            reply $ch "200 OK" $type [encoding convertto utf-8 $body] $method
        }
        bytes {
            variable pending
            if {$pending} {
                reply $ch "503 Service Unavailable" "text/plain; charset=utf-8" "the PDF is being made again\n" $method {Retry-After 2}
                return
            }
            reply $ch "200 OK" $type [dict get $binary $name] $method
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
if {[dict exists $r style] && [dict get $r style] ne ""} {
    set fm::build::force [dict create style [dict get $r style]]
}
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
        # -time reads the clock: ztcl gives it with --allow clock.
        set fm::build::timing [dict get $r time]
        if {$fm::build::timing && [catch {clock microseconds} t0]} {
            puts stderr "flight-manual: build -time needs the clock: run ztcl with --allow clock"
            exit 2
        }
        set ok [expr {![catch {fm::host::build $site $out [dict get $r root] [dict get $r strict]} msg opts]}]
        if {!$ok} {
            if {[lindex [dict get $opts -errorcode] 0] ne "FM"} {
                return -options $opts $msg
            }
            foreach line [split $msg \n] { puts stderr "flight-manual: $line" }
            if {![dict get $r watch]} { exit 1 }
        } else {
            puts $msg
            if {[dict get $r time]} { puts [fm::build::timereport [expr {[clock microseconds] - $t0}]] }
        }
        if {[dict get $r watch]} {
            puts "watching the files of the site: stop with Ctrl-C"
            flush stdout
            # A change writes the pages at once, and the PDFs that changed
            # follow from the thread of fm::host::pdfs.
            fm::host::watch::start $site [dict get $r root] [dict get $r strict] [list apply {{out how r ms} {
                if {$how eq "ok"} {
                    fm::host::write $r $out
                    foreach line [dict get $r log] { puts $line }
                    puts [fm::host::summary $r " into $out" $ms]
                    if {$fm::build::timing} { puts [fm::build::timereport [expr {$ms * 1000}]] }
                    fm::host::pdfs::start [dict get $r pdfjobs] [list apply {{out files notes ms} {
                        fm::host::write [dict create write {} copy {} binary $files warnings [fm::host::pdfs::warnings $notes]] $out
                        puts "set [expr {[llength $files] / 2}] PDFs into $out in $ms ms"
                        flush stdout
                    }} $out]
                } else {
                    foreach line [split $r \n] { puts stderr "flight-manual: $line" }
                    puts "the build failed in $ms ms: $out keeps the last good build"
                }
                flush stdout
            }} $out] defer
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
        if {[catch {fm::host::make $site [dict get $r root] 0 defer} res opts]} {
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
            fm::host::watch::start $site [dict get $r root] 0 fm::host::server::done defer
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
    search {
        # The engine and the model of the panel (web/), in a new
        # interpreter, on the files of the built site.
        set out [dict get $r out]
        set mode [dict get $r mode]
        set need [list search.json]
        if {$mode ni {keyword complete}} { lappend need meaning.json }
        foreach f $need {
            if {![file isfile [file join $out $f]]} {
                puts stderr "flight-manual: no $f in $out"
                exit 2
            }
        }
        set i [interp create]
        $i eval {package require ztcl::json}
        foreach f {find meaning} { $i eval [fm::host::slurp [file join $here web $f.tcl]] }
        $i eval [list fm::find::load [fm::host::slurp [file join $out search.json]]]
        if {[file isfile [file join $out search.txt]]} {
            $i eval [list fm::find::text [fm::host::slurp [file join $out search.txt]]]
        }
        if {$mode ni {keyword complete}} {
            $i eval [list fm::meaning::load [fm::host::slurp [file join $out meaning.json]]]
            if {[dict get $r weight] ne ""} { $i eval [list fm::meaning::weight [dict get $r weight]] }
        }
        if {$mode eq "complete"} {
            foreach c [$i eval [list fm::find::complete [dict get $r query] [dict get $r k]]] { puts $c }
        } elseif {$mode eq "meaning"} {
            puts [$i eval [list fm::meaning::search [dict get $r query] -k [dict get $r k]]]
        } else {
            puts [$i eval [list fm::meaning::json [dict get $r query] [dict get $r k]]]
        }
    }
    error {
        puts stderr "flight-manual: [dict get $r text]"
        # An unknown flag: the usage follows.
        if {[dict exists $r usage]} { puts stderr [dict get $r usage] }
        exit 2
    }
}
