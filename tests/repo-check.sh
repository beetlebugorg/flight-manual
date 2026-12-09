#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Runs tools/repo-check.tcl on a copy of templates/repo/: the copy has
# no problem. Then it changes one shared line, removes one file, and
# adds a bad heading to the changelog: the check prints three lines and
# exits 1. Run it from the top of the repository, with ztcl on the PATH:
#
#   tests/repo-check.sh
set -u
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
check() { ztcl --allow file,channels,exec,package --tclsh tools/repo-check.tcl "$@"; }
fail=0
cp -r templates/repo "$tmp/r"
if check "$tmp/r" > "$tmp/out"; then
    echo "ok a copy of the template"
else
    echo "FAIL a copy of the template:"
    cat "$tmp/out"
    fail=1
fi
sed 's/Give each discussion one topic./Give each discussion two topics./' "$tmp/r/DISCUSSIONS.md" > "$tmp/d"
mv "$tmp/d" "$tmp/r/DISCUSSIONS.md"
rm "$tmp/r/SECURITY.md"
printf '\n## 1.0 (today)\n' >> "$tmp/r/CHANGELOG.md"
check "$tmp/r" > "$tmp/out"
code=$?
lines=$(wc -l < "$tmp/out" | tr -d ' ')
if [ "$code" = 1 ] && [ "$lines" = 3 ]; then
    echo "ok three problems give three lines and the exit code 1"
else
    echo "FAIL three problems: exit $code, $lines lines; want exit 1, 3 lines:"
    cat "$tmp/out"
    fail=1
fi
exit $fail
