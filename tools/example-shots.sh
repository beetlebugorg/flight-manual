#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Makes the pictures of the examples for the docs: it builds each site of
# examples/, serves it on a local port, and takes a picture of its start
# page in the light view at 1200 by 900 with tests/browser.mjs. The
# pictures go to docs/images/examples/NAME.png.
#
#   tools/example-shots.sh CHROMIUM [PROGRAM]
#
# Run it after a change of an example or of the style modern.
set -eu
browser=${1:?usage: tools/example-shots.sh CHROMIUM [PROGRAM]}
prog=${2:-build/flight-manual}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p docs/images/examples
port=18790
for site in examples/*/site.fm; do
    name=$(basename "$(dirname "$site")")
    "$prog" build -strict -site "$site" "$tmp/$name" > /dev/null
    python3 -m http.server -d "$tmp/$name" -b 127.0.0.1 "$port" > /dev/null 2>&1 &
    server=$!
    sleep 1
    node tests/browser.mjs "$browser" "http://127.0.0.1:$port/" "" -shots "$tmp/shots-$name" > /dev/null || {
        kill "$server"
        echo "FAIL $name: tests/browser.mjs found a fault"
        exit 1
    }
    kill "$server"
    cp "$tmp/shots-$name/index-light.png" "docs/images/examples/$name.png"
    echo "docs/images/examples/$name.png"
    port=$((port + 1))
done
