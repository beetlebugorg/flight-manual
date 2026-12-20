# SPDX-License-Identifier: MIT
#
# The plugin of the test site tests/codelang: two pages of functions,
# open/ and close/. Each page has an <h1> for each code language
# (data-code-lang) and a group of tabs, Zig first, with a Synopsis in
# each tab.

proc fnpage {n} {
    set b "<h1 data-code-lang=\"zig\">Map.$n</h1><h1 data-code-lang=\"c\">geo_$n</h1>\n<p>The function $n.</p>\n"
    append b "<div class=\"tabs\"><input type=\"radio\" name=\"t-$n\" id=\"t-$n-zig\" checked><label for=\"t-$n-zig\">Zig</label><div class=\"tab\">\n"
    append b "<h2 id=\"zig-synopsis\">Synopsis</h2>\n<pre><code>pub fn ${n}(m: *Map) void</code></pre>\n</div>"
    append b "<input type=\"radio\" name=\"t-$n\" id=\"t-$n-c\"><label for=\"t-$n-c\">C</label><div class=\"tab\">\n"
    append b "<h2 id=\"synopsis\">Synopsis</h2>\n<pre><code>void geo_${n}(geo_map *m);</code></pre>\n</div></div>\n"
    dict create src "" page $n/ group "" label geo_$n title geo_$n description "The function $n." body $b
}

proc pages {list} { concat $list [list [fnpage open] [fnpage close]] }
