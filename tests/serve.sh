#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Checks `flight-manual serve` and `build -watch` on a copy of the docs of
# this repository, with curl on 127.0.0.1:
#
#   tests/serve.sh [PROGRAM]
#
# PROGRAM is build/flight-manual. The script checks that:
#
# - serve gives each page with the reload script, a folder with no "/"
#   as a redirect, a missing path as 404, and /__fm/version;
# - a change of a page gives the new page in less than one second;
# - a broken page keeps the server alive with the last good build, and
#   the page shows the error;
# - the port is free again after the end of the server;
# - build -watch writes the new page after a change, and keeps a file
#   whose bytes stay the same.
set -eu
prog=$(cd "$(dirname "${1:-build/flight-manual}")" && pwd)/$(basename "${1:-build/flight-manual}")
tmp=$(mktemp -d)
pids=""
trap 'for p in $pids; do kill "$p" 2>/dev/null || true; done; rm -rf "$tmp"' EXIT
fail() { echo "FAIL $*"; exit 1; }
ok() { echo "ok $*"; }
tar --exclude=./build --exclude=./.git -cf - . | (cd "$tmp" && tar -xf -)
cd "$tmp"

# The time in milliseconds. The date of macOS has no %N and prints "N",
# so perl gives it there.
case $(date +%N) in
    *[!0-9]*) ms() { perl -MTime::HiRes=time -e 'printf "%d\n", time * 1000'; } ;;
    *) ms() { date +%s%3N; } ;;
esac
# Waits for the output file $1 to have the text $2, at most $3 ms.
wait_for() {
    start=$(ms)
    while ! grep -q "$2" "$1" 2>/dev/null; do
        [ $(( $(ms) - start )) -gt "$3" ] && return 1
        sleep 0.05
    done
    return 0
}

"$prog" serve -port 0 > serve.log 2> serve.err &
server=$!
pids="$server"
wait_for serve.log "^serving http" 30000 || fail "serve did not start: $(cat serve.log serve.err)"
url=$(sed -n 's/^serving \(http[^ ]*\) .*/\1/p' serve.log)
port=$(echo "$url" | sed 's/.*:\([0-9]*\)\/$/\1/')
ok "serve started at $url"

curl -s "${url}install/" > page.html
grep -q "/__fm/version" page.html || fail "the page has no reload script"
grep -q "/__fm/version" docs/install.md && fail "the source has the script"
ok "a page has the reload script"
[ "$(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' "${url}install")" = "301 ${url}install/" ] || fail "no redirect for install"
[ "$(curl -s -o /dev/null -w '%{http_code}' "${url}nope/")" = "404" ] || fail "no 404"
[ "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' "${url}../site.fm")" = "404" ] || fail "a path outside the site"
v1=$(curl -s "${url}__fm/version")
ok "redirect, 404, and version $v1"

# A change of a page.
start=$(ms)
printf '\nA new line of the test.\n' >> docs/install.md
until curl -s "${url}install/" | grep -q "A new line of the test"; do
    [ $(( $(ms) - start )) -gt 5000 ] && fail "the change did not show in 5 s"
    sleep 0.05
done
took=$(( $(ms) - start ))
[ "$took" -lt 1000 ] || fail "the change took $took ms"
v2=$(curl -s "${url}__fm/version")
[ "$v2" -gt "$v1" ] || fail "the version did not change"
ok "a change shows in $took ms"

# A broken page: a link to a missing page.
printf '\n[gone](gone.md)\n' >> docs/install.md
wait_for serve.log "the build failed" 5000 || fail "no failed build"
curl -s "${url}install/" > page.html
grep -q "A new line of the test" page.html || fail "the last good build is gone"
grep -q 'role="alert"' page.html || fail "the page does not show the error"
grep -q "gone.md" page.html || fail "the error has no text"
ok "a broken page keeps the last good build and shows the error"
sed -i.bak '/gone.md/d' docs/install.md
until ! curl -s "${url}install/" | grep -q 'role="alert"'; do
    [ $(( $(ms) - start )) -gt 15000 ] && fail "the fix did not show"
    sleep 0.05
done
ok "the fix shows"

kill "$server"
wait "$server" 2>/dev/null || true
pids=""
curl -s -o /dev/null "$url" && fail "the server still answers"
"$prog" serve -port "$port" -no-watch > again.log 2>&1 &
pids=$!
wait_for again.log "^serving http" 30000 || fail "the port is not free: $(cat again.log)"
curl -s "${url}install/" | grep -q "/__fm/version" && fail "-no-watch adds the reload script"
kill "$pids"
pids=""
ok "the port is free again, and -no-watch has no reload script"

# build -watch.
"$prog" build -watch out > watch.log 2>&1 &
pids=$!
wait_for watch.log "^watching" 30000 || fail "build -watch did not start: $(cat watch.log)"
# A page that the change leaves the same keeps its old time.
touch -t 200001010000 out/reference/commands/index.html
printf '\nThe line of the watch.\n' >> docs/install.md
wait_for out/install/index.html "The line of the watch" 5000 || fail "build -watch did not write the change"
grep -q "/__fm/version" out/install/index.html && fail "build -watch writes the reload script"
[ -n "$(find out/reference/commands/index.html -newermt 2000-01-02)" ] && fail "build -watch wrote a page with the same bytes"
ok "build -watch writes the change, and keeps a page with the same bytes"
echo "serve: all checks passed"
