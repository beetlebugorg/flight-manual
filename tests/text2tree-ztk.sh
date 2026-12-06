#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Runs the code of 1,000 windows of the stream of the generator of text
# to UI (tools/text2ui/tree/gen.tcl) in ztk --headless, and fails when
# one gives an error. Usage: tests/text2tree-ztk.sh [ZTK] [ZTCL]
set -e
cd "$(dirname "$0")/.."
ZTK=${1:-ztk}
ZTCL=${2:-ztcl}
exec "$ZTCL" --allow file,channels,clock,exec --tclsh tools/text2ui/tree/t2t.tcl ztk-check -n 1000 -ztk "$ZTK"
