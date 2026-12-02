#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Writes the JSON files of the command reference of a ztcl checkout for
# the plugin ztcl.tcl: zig-out/fm/pages.json and zig-out/fm/legacy.json
# from tools/refdoc.tcl, which runs on the runner of zig-out/bin. Build
# the runner with `zig build` in the checkout first.
#
#   sites/ztcl/prepare.sh ZTCL
set -eu
ztcl=${1:?usage: sites/ztcl/prepare.sh ZTCL}
cd "$ztcl"
mkdir -p zig-out/fm
for kind in pages legacy; do
    zig-out/bin/ztcl --allow interp,file,channels,exec --tclsh tools/refdoc.tcl "$kind" "zig-out/fm/$kind.json"
done
echo "wrote $ztcl/zig-out/fm/pages.json and legacy.json"
