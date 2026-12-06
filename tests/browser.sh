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
# CHROMIUM is google-chrome or chromium on the PATH by default, and
# PROGRAM is build/flight-manual.
set -eu
browser=${1:-$(command -v google-chrome || command -v chromium || true)}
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
printf 'panel 1\ngroups {Functions}\n' >> "$tmp/api/site.fm"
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
