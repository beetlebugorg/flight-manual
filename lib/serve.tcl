# SPDX-License-Identifier: MIT
#
# The logic of `flight-manual serve`, with no access to the host. The
# server keeps the result of the last good build in memory and answers
# each request from it: main.tcl does the socket and the file reads.
#
# - route: the answer for the path of a request. The keys of the files
#   of the build are the only paths that it gives, so a request cannot
#   reach a file outside the site.
# - reload: the script that `serve` adds to each HTML page. It asks for
#   /__fm/version each second, and loads the page again when the number
#   changes. A built site for deploy never has it.
# - fault: the HTML of a build error, on top of the page.
# - changes: the paths of two lists of modification times that differ.

namespace eval fm::serve {
    variable types {
        html {text/html; charset=utf-8} css {text/css; charset=utf-8}
        js {text/javascript; charset=utf-8} mjs {text/javascript; charset=utf-8}
        json {application/json} txt {text/plain; charset=utf-8} xml {application/xml} tcl {text/plain; charset=utf-8}
        svg image/svg+xml png image/png jpg image/jpeg jpeg image/jpeg gif image/gif
        webp image/webp ico image/x-icon woff2 font/woff2 woff font/woff ttf font/ttf
        wasm application/wasm pdf application/pdf
    }
}

# The content type of the file NAME, from its extension.
proc fm::serve::type {name} {
    variable types
    set ext [string tolower [string range [file extension $name] 1 end]]
    if {[dict exists $types $ext]} { return [dict get $types $ext] }
    return application/octet-stream
}

# The answer for the request path PATH (with no query), from the files
# of a build: WRITE is a dict of output names and their text, COPY a dict
# of output names and their source files, and BINARY a dict of output
# names and their bytes. Gives a list: the kind (text, file, bytes,
# redirect, or missing), the output name or the new path, and the content
# type.
proc fm::serve::route {write copy path {binary {}}} {
    set p [string trimleft $path /]
    # The percent escapes of a path, such as %20.
    set bytes ""
    while {[regexp -indices {%([0-9A-Fa-f]{2})} $p m h]} {
        append bytes [string range $p 0 [expr {[lindex $m 0] - 1}]] [format %c 0x[string range $p {*}$h]]
        set p [string range $p [expr {[lindex $m 1] + 1}] end]
    }
    set p [encoding convertfrom utf-8 [encoding convertto iso8859-1 $bytes$p]]
    set name [expr {$p eq "" || [string index $p end] eq "/" ? "${p}index.html" : $p}]
    foreach {kind d} [list text $write file $copy bytes $binary] {
        if {[dict exists $d $name]} { return [list $kind $name [type $name]] }
    }
    if {[dict exists $write $p/index.html] || [dict exists $copy $p/index.html]} {
        return [list redirect /$p/ ""]
    }
    return [list missing $name ""]
}

# The script of the reload. VERSION is the number of the build of the
# page.
proc fm::serve::reload {version} {
    return "<script>(()=>{const v=$version;setInterval(async()=>{try{const r=await fetch(\"/__fm/version\",{cache:\"no-store\"});if(+(await r.text())!==v)location.reload()}catch(e){}},1000)})()</script>"
}

# The HTML of a build error ERROR, as a box on top of the page.
proc fm::serve::fault {error} {
    set text [string map {& &amp; < &lt; > &gt;} $error]
    return "<div role=\"alert\" style=\"position:fixed;inset:auto 12px 12px 12px;z-index:2147483647;max-height:50vh;overflow:auto;background:#fff1f0;color:#5c0011;border:2px solid #a8071a;padding:12px 16px;font:14px/1.5 ui-monospace,monospace;white-space:pre-wrap\"><b>The last build failed. This is the last good build.</b>\n$text</div>"
}

# A page with the reload script and, after a failed build, the error.
proc fm::serve::page {html version error} {
    set add [reload $version]
    if {$error ne ""} { append add [fault $error] }
    set i [string last </body> $html]
    if {$i < 0} { return $html$add }
    return "[string range $html 0 [expr {$i - 1}]]$add[string range $html $i end]"
}

# The page of a missing path.
proc fm::serve::missing {name version error} {
    set n [string map {& &amp; < &lt; > &gt;} $name]
    page "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>Not found</title></head><body><h1>Not found</h1><p>The site has no file <code>$n</code>.</p></body></html>" $version $error
}

# The paths of OLD and NEW, two dicts of paths and their modification
# times (or "" for a missing file), that differ: a changed time, a new
# path, or a path that is gone.
proc fm::serve::changes {old new} {
    set out {}
    dict for {p t} $new {
        if {![dict exists $old $p] || [dict get $old $p] ne $t} { lappend out $p }
    }
    dict for {p t} $old {
        if {![dict exists $new $p]} { lappend out $p }
    }
    return $out
}
