#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Builds the docs site of this repository with -strict, serves it on a
# local port, and checks it in a headless Chromium with tests/browser.mjs.
# It also checks the panel of the search field on the example api, and
# the place of the panel in the window (tests/panel-place.tcl).
# CI runs it, and a gate can run the same command:
#
#   tests/browser.sh [CHROMIUM] [PROGRAM]
#
# CHROMIUM is the variable CHROMIUM, else google-chrome or chromium on the
# PATH, and PROGRAM is build/flight-manual. The lander runs it with no
# argument, so CHROMIUM names the browser of a Mac there.
set -eu
browser=${1:-${CHROMIUM:-$(command -v google-chrome || command -v chromium || true)}}
prog=${2:-build/flight-manual}
if [ -z "$browser" ]; then
    echo "tests/browser.sh: no Chromium: give its path" >&2
    exit 2
fi
tmp=$(mktemp -d)
"$prog" build -strict "$tmp/site" > /dev/null
# The example api with the panel of the search field: its pages of
# functions are commands. It goes below the docs site, at geo/.
cp -r examples/api "$tmp/api"
printf 'panel 1\ngroups {Functions}\nrepo https://github.com/example/geo\nlinks {Overview docs/index.md Example https://example.com/}\n' >> "$tmp/api/site.fm"
"$prog" build -strict -site "$tmp/api/site.fm" "$tmp/site/geo" > /dev/null
# The sample site of the style gallery in each built-in style, at
# gallery/NAME/ (tools/gallery.sh), and the example api with the panel in
# each built-in style other than the style of the docs site, at
# panel/NAME/.
tools/gallery.sh "$prog" "$tmp/site/gallery" > /dev/null
styles=$(sed -n 's/^ *variable styles {\(.*\)}$/\1/p' lib/build.tcl)
own=$(sed -n 's/^style  *//p' site.fm)
for s in $styles; do
    [ "$s" = "$own" ] && continue
    "$prog" build -strict -site "$tmp/api/site.fm" -style "$s" "$tmp/site/panel/$s" > /dev/null
done
# A second site in the header of the site kit, with a short brand and
# six links, for the check of the place of the search field (-bar).
cp -r style "$tmp/kit2"
sed -i.bak -e 's|<span class="bb-glyph" aria-hidden="true">fm</span><span class="bb-logo-name">Flight Manual</span>|<span class="bb-glyph" aria-hidden="true">tk</span><span class="bb-logo-name">ztk</span>|' \
    -e 's|<nav class="bb-links" aria-label="Site">.*</nav>|<nav class="bb-links" aria-label="Site"><a href="{{root}}">Widgets</a><a href="{{root}}">Games</a><a href="{{root}}">Playground</a><a href="{{root}}">Reference</a><a class="bb-keep" href="{{root}}" aria-current="page">Docs</a></nav>|' "$tmp/kit2/page.html"
cp styles/manual/site.css "$tmp/kit2/site/manual.css"
sed -i.bak -e '/assets\/manual\/fonts/d' -e 's|assets/manual/site.css|assets/site/manual.css|' "$tmp/kit2/head.html"
"$prog" build -strict -site "$tmp/api/site.fm" -style "$tmp/kit2" "$tmp/site/kit2" > /dev/null
# The test site of the choice of a code language (code_languages), at
# codelang/.
"$prog" build -strict -site tests/codelang/site.fm "$tmp/site/codelang" > /dev/null
port=${PORT:-18800}
python3 -m http.server -d "$tmp/site" -b 127.0.0.1 "$port" > /dev/null 2>&1 &
server=$!
trap 'kill "$server"; rm -rf "$tmp"' EXIT
sleep 1
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" \
    "" install/ first-site/ examples/ reference/site-file/ reference/templates/ search/ -pdf -search site \
    -panel "http://127.0.0.1:$port/geo/" -command distance -word point
# The keys of a page: a request typed in the box "Make a widget" and in
# the search field keeps the focus and each key.
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" -typing guides/make-widget/
# The theme button of the style beetlebug: the choice stays after a load,
# and the docs site on the same origin, with the same key, has it too.
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" -theme gallery/beetlebug/ -theme-other install/
# The choice of a code language: the default, a switch, the memory
# from page to page, and the page with no script.
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/codelang/" "" open/ -search open -codelang open/ -codelang-next close/
# The links of the key links of the style beetlebug at 1280 and 360 px.
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" -links gallery/beetlebug/guide/count/
# The project menu of the site kit in a small window: the style beetlebug
# of the docs site, and the copy style/kit/ in kit2/.
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" -menu install/ -menu kit2/
bar=""
for s in kit2 geo $(for s in $styles; do [ "$s" = "$own" ] || echo "panel/$s"; done) $(for s in $styles; do echo "gallery/$s"; done); do
    bar="$bar -bar http://127.0.0.1:$port/$s/"
done
node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" -bar "http://127.0.0.1:$port/install/" $bar -barword point
for s in $styles; do
    node tests/browser.mjs "$browser" "http://127.0.0.1:$port/gallery/$s/" "" guide/count/ reference/commands/ -search words
done
# The place of the panel with the field at the left, the center, and the
# right of the top bar (tests/panel-place.tcl).
# A ztcl with no package ztcl::browser skips it, with a line that says so.
if echo 'package require ztcl::browser' | ztcl --allow file,channels,socket,package,clock,event,exec --tclsh /dev/stdin > /dev/null 2>&1; then
    ztcl --allow file,channels,socket,package,clock,event,exec --tclsh tests/panel-place.tcl "$browser" "http://127.0.0.1:$port/install/" ins
    for s in $styles; do
        [ "$s" = "$own" ] && continue
        ztcl --allow file,channels,socket,package,clock,event,exec --tclsh tests/panel-place.tcl "$browser" "http://127.0.0.1:$port/panel/$s/" point
    done
else
    echo "browser.sh: skip tests/panel-place.tcl: this ztcl has no package ztcl::browser"
fi
