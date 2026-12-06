#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Writes the files that the plugin ztk.tcl reads, into zig-out/fm/ of a
# checkout of ztk, with the ztk program of zig-out/bin (run `zig build`
# in ztk first):
#
#   sites/ztk/prepare.sh ZTK
#
# - pages.json: the pages of the widget reference (tools/refdoc.tcl pages);
# - looks/: the pictures of the widget reference, light and dark, at a
#   scale of 2 (tools/refdoc.tcl looks and tools/ref-looks.tcl);
# - looks.txt: the list of these pictures, for the contact sheets;
# - samples/: the sample of each widget in each look of ztk, light and
#   dark (tools/samples.tcl), for the contact sheets;
# - sizes.txt: the width and the height of each PNG file of
#   docs/site/shots/ and of looks/, a line "PATH W H". Flight Manual reads
#   text files, so the plugin gets the sizes from this file.
#
# These steps run ztk with exec and draw windows, so they stay out of
# Flight Manual: the plugin only reads their files.
set -eu
ztk=${1:?usage: sites/ztk/prepare.sh ZTK}
cd "$ztk"
out=zig-out/fm
# A ztk with tools/site-prepare.tcl writes each file of zig-out/fm itself:
# the steps below, the pictures that the build makes (shots/), and the
# contact sheets (sheets/).
if [ -f tools/site-prepare.tcl ]; then
    exec zig-out/bin/ztk --headless --allow interp,exec,file,channels,event,package tools/site-prepare.tcl "$out"
fi
rm -rf "$out"
mkdir -p "$out/looks" "$out/shots" "$out/sheets" "$out/why"
exe=zig-out/bin/ztk
"$exe" --headless --allow interp,exec tools/refdoc.tcl pages "$out/pages.json"
"$exe" --headless --allow interp,exec tools/refdoc.tcl looks "$out/looks.txt"
"$exe" --headless --scale 2 --allow file,channels tools/ref-looks.tcl "$out/looks.txt" "$out/looks" light
"$exe" --headless --scale 2 --dark --allow file,channels tools/ref-looks.tcl "$out/looks.txt" "$out/looks" dark
# The samples of docs/samples/ in each look, light and dark, with the
# check that each widget has a sample (tools/samples.tcl).
if [ -f tools/samples.tcl ]; then
    "$exe" --headless --allow exec,file,channels,event,interp tools/samples.tcl "$out/samples"
else
    mkdir -p "$out/samples"
fi
for f in docs/site/shots/*.png $(find "$out/looks" "$out/samples" -name "*.png" | sort); do
    set -- $(od -An -tu1 -j16 -N8 "$f")
    echo "$f $(( ($1 << 24) | ($2 << 16) | ($3 << 8) | $4 )) $(( ($5 << 24) | ($6 << 16) | ($7 << 8) | $8 ))"
done > "$out/sizes.txt"
echo "wrote $ztk/$out/pages.json, looks/, and sizes.txt"
