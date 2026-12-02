#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Builds each site of examples/ with -strict and compares its output with
# the files of tests/expected/NAME/. Run it from the top of the repository:
#
#   tests/examples.sh [PROGRAM]           compare (PROGRAM: build/flight-manual)
#   tests/examples.sh --update [PROGRAM]  write the expected output again
set -eu
update=0
if [ "${1:-}" = "--update" ]; then update=1; shift; fi
prog=${1:-build/flight-manual}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
for site in examples/*/site.fm; do
    name=$(basename "$(dirname "$site")")
    out="$tmp/$name"
    "$prog" build -strict -site "$site" "$out" > /dev/null
    if [ "$update" = 1 ]; then
        rm -rf "tests/expected/$name"
        mkdir -p tests/expected
        cp -r "$out" "tests/expected/$name"
        echo "updated tests/expected/$name"
    elif diff -r "tests/expected/$name" "$out"; then
        echo "ok $name"
    else
        echo "FAIL $name: the output differs from tests/expected/$name"
        fail=1
    fi
done
exit $fail
