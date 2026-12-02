# The pages of the functions of data/api.json. Each function gets a
# page in the group Functions, with its summary, a table of its
# arguments, and an example. The site file gives this plugin
# `allow file`, so it can read the data file with fm::read.
package require ztcl::json

proc esc {s} { string map {& &amp; < &lt; > &gt; \" &quot;} $s }

proc pages {list} {
    set data [ztcl::json parse [fm::read data/api.json]]
    foreach f [dict get $data functions] {
        set name [dict get $f name]
        set rows ""
        foreach a [dict get $f args] {
            append rows "<tr><td><code>[esc [dict get $a name]]</code></td><td>[esc [dict get $a type]]</td><td>[esc [dict get $a text]]</td></tr>\n"
        }
        set body "<h1 id=\"$name\">$name</h1>
<p>[esc [dict get $f summary]]</p>
<h2 id=\"arguments\">Arguments</h2>
<div class=\"table\"><table>
<thead><tr><th scope=\"col\">Name</th><th scope=\"col\">Type</th><th scope=\"col\">Value</th></tr></thead>
<tbody>
$rows</tbody>
</table></div>
<p>It returns a [esc [dict get $f returns]].</p>
<h2 id=\"example\">Example</h2>
<pre><code>[esc [dict get $f example]]</code></pre>
"
        # kind and usage: a command of the panel of the search field.
        set usage "$name\([join [lmap a [dict get $f args] { dict get $a name }] {, }]\)"
        lappend list [dict create src "" page functions/$name/ group Functions \
            label $name body $body description [dict get $f summary] \
            kind Functions usage $usage]
    }
    return $list
}
