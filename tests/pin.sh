#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Checks the SHA-256 of each ztcl file of web/ztcl/ against web/ztcl/PIN,
# and that the folder has no other file:
#
#   tests/pin.sh
#
# It exits 1 on a difference.
set -eu
cd "$(dirname "$0")/../web/ztcl"
fail=0
grep '^sha256 ' PIN | while read -r _ sum name; do
    got=$(sha256sum "$name" | cut -d' ' -f1)
    if [ "$got" = "$sum" ]; then echo "ok $name"; else echo "FAIL $name has the SHA-256 $got: PIN says $sum"; exit 1; fi
done || fail=1
for f in *; do
    [ "$f" = PIN ] && continue
    grep -q "^sha256 .* $f\$" PIN || { echo "FAIL web/ztcl/$f is not in PIN"; fail=1; }
done
[ "$fail" = 0 ] && echo "pin: all checks passed"
exit "$fail"
