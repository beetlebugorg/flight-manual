# The hooks of this plugin:
# - source: the text {{version}} in the Markdown is the version.
# - fence: a code block with the language "tree" is a list of paths,
#   one on each line. The plugin shows it as a nested list.
# - link: a link "issue:N" goes to the issue N of the repository.
# - html: each page from a Markdown file ends with a link to edit it.
# - head: each page gets a meta line with the version.
# - files: the output gets the file version.txt.
set version 2.4.0

proc source {page text} {
    return [string map [list "{{version}}" $::version] $text]
}

proc link {page href} {
    if {[regexp {^issue:(\d+)$} $href -> n]} {
        return https://github.com/example/plugin/issues/$n
    }
    return ""
}

proc head {page} {
    return "<meta name=\"generator-version\" content=\"$::version\">\n"
}

proc files {} {
    return [list version.txt "$::version\n"]
}
proc esc {s} { string map {& &amp; < &lt; > &gt; \" &quot;} $s }

proc fence {page info text} {
    if {[lindex $info 0] ne "tree"} { return "" }
    set out "<ul class=\"tree\">\n"
    foreach line [split [string trimright $text \n] \n] {
        set depth [expr {([string length $line] - [string length [string trimleft $line]]) / 2}]
        append out "<li style=\"margin-left: ${depth}em\"><code>[esc [string trim $line]]</code></li>\n"
    }
    return "$out</ul>\n"
}

proc html {page body} {
    set src [dict get $page src]
    if {$src eq ""} { return $body }
    return "$body<p class=\"edit\"><a href=\"https://github.com/example/plugin/edit/main/$src\">Edit this page</a></p>\n"
}
