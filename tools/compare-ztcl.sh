#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Builds the ztcl docs site two times, with tools/build-docs.py of ztcl and
# with Flight Manual, prints the time and the peak memory of each build,
# and compares the two sites with tools/compare-sites.tcl.
#
#   tools/compare-ztcl.sh ZTCL PYTHON OUT
#
# ZTCL is a checkout of ztcl with its runner in zig-out/bin (`zig build`)
# and the files zig-out/lib/*.wasm of the playground (`zig build wasm
# wasm-threads wasm-shell wasm-host`, or empty files for a compare).
# PYTHON is a Python with markdown-it-py (tools/docs-requirements.txt of
# ztcl). The two sites go to OUT/py and OUT/fm. Flight Manual is
# build/flight-manual (`ztcl build`).
set -eu
ztcl=${1:?usage: tools/compare-ztcl.sh ZTCL PYTHON OUT}
python=${2:?usage: tools/compare-ztcl.sh ZTCL PYTHON OUT}
out=${3:?usage: tools/compare-ztcl.sh ZTCL PYTHON OUT}
here=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$out"
out=$(cd "$out" && pwd)
rm -rf "$out/py" "$out/fm"

# Runs a command and prints its time and the peak memory of its largest
# process.
measure() {
    name=$1
    shift
    python3 -I -c '
import resource, subprocess, sys, time
t = time.monotonic()
r = subprocess.run(sys.argv[2:], stdout=subprocess.DEVNULL)
mb = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss / 1024
print(f"{sys.argv[1]}: {time.monotonic() - t:.2f} s, peak memory {mb:.0f} MB")
sys.exit(r.returncode)' "$name" "$@"
}

(cd "$ztcl" && measure "build-docs.py (with refdoc.tcl)" "$python" tools/build-docs.py "$out/py")
measure "prepare.sh (refdoc.tcl)" "$here/sites/ztcl/prepare.sh" "$ztcl"
measure "flight-manual build" "$here/build/flight-manual" build -site "$here/sites/ztcl/site.fm" -root "$ztcl" "$out/fm"
ztcl --allow file,channels --tclsh "$here/tools/compare-sites.tcl" "$out/py" "$out/fm" -url https://beetlebug.org/ztcl/
