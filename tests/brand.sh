#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Checks that the SVG files of brand/ are the output of the logo tool:
#
#   tests/brand.sh [ZTCL]
#
# ZTCL is the ztcl program (default: ztcl). The script runs
# brand/tools/logo.tcl into a new folder and compares each file with the
# file of brand/ byte for byte. It also checks that brand/ has no other
# SVG file. It exits 1 on a difference.
set -eu
ztcl=${1:-ztcl}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$ztcl" --allow file,channels --tclsh brand/tools/logo.tcl flight-manual "$tmp" > /dev/null
fail=0
for f in "$tmp"/*.svg; do
    n=$(basename "$f")
    if cmp -s "$f" "brand/$n"; then echo "ok $n"; else echo "FAIL $n differs from the output of logo.tcl"; fail=1; fi
done
for f in brand/*.svg; do
    [ -e "$tmp/$(basename "$f")" ] || { echo "FAIL $f is not an output of logo.tcl"; fail=1; }
done
[ "$fail" = 0 ] && echo "brand: all checks passed"
exit "$fail"
