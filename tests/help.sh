#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Checks the help form of the program, as ztcl has it: `--help`, `-h`,
# and `COMMAND --help` print the usage to standard output and exit 0,
# with the first line `usage: flight-manual ...`. An unknown flag prints
# `flight-manual: unknown flag FLAG` and the usage to standard error,
# and exits 2. Run it from the top of the repository:
#
#   tests/help.sh [PROGRAM]               (PROGRAM: build/flight-manual)
set -u
prog=${1:-build/flight-manual}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
# expect WANT-CODE WANT-FIRST-LINE STREAM ARGS...: STREAM is out or err.
expect() {
    code=$1 first=$2 stream=$3
    shift 3
    "$prog" "$@" > "$tmp/out" 2> "$tmp/err"
    got=$?
    line=$(head -n 1 "$tmp/$stream" | tr -d '\r')
    if [ "$got" = "$code" ] && [ "$line" = "$first" ]; then
        echo "ok $*"
    else
        echo "FAIL $*: exit $got, first line \"$line\"; want exit $code, \"$first\""
        fail=1
    fi
}
expect 0 "usage: flight-manual COMMAND ?arguments?" out --help
expect 0 "usage: flight-manual COMMAND ?arguments?" out -h
expect 0 "usage: flight-manual COMMAND ?arguments?" out help
for cmd in build serve check search; do
    use=$("$prog" "$cmd" --help | head -n 1 | tr -d '\r')
    case "$use" in "usage: flight-manual $cmd "*) ;; *) use="usage: flight-manual $cmd ..." ;; esac
    expect 0 "$use" out "$cmd" --help
    expect 0 "$use" out "$cmd" -h
done
expect 2 "flight-manual: unknown flag --nosuchflag" err --nosuchflag
# The usage follows the error.
if [ "$(sed -n 2p "$tmp/err" | tr -d '\r')" = "usage: flight-manual COMMAND ?arguments?" ]; then
    echo "ok the usage after the error"
else
    echo "FAIL the second line of the error is not the usage"
    fail=1
fi
expect 2 "flight-manual: build: unknown flag --nosuchflag" err build --nosuchflag out
# No usage text has [...]: an optional part is ?...?.
if "$prog" --help | grep -q '\[\|\]'; then
    echo "FAIL the help text has [...]"
    fail=1
else
    echo "ok no [...] in the help text"
fi
exit $fail
