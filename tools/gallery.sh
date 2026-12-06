#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Builds the sample site of examples/styles once for each built-in
# style, into OUT/NAME/. The page "The style gallery" of the docs site
# (docs/guides/gallery.md) shows these sites in a frame:
#
#   tools/gallery.sh [PROGRAM] [OUT]
#
# PROGRAM is build/flight-manual, and OUT is _site/gallery by default.
# The list of styles is the variable styles of lib/build.tcl.
set -eu
prog=${1:-build/flight-manual}
out=${2:-_site/gallery}
styles=$(sed -n 's/^ *variable styles {\(.*\)}$/\1/p' lib/build.tcl)
for s in $styles; do
    "$prog" build -strict -site examples/styles/site.fm -style "$s" "$out/$s" > /dev/null
done
echo "gallery: $styles"
