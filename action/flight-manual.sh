#!/usr/bin/env bash
# The steps of the GitHub Action of Flight Manual (action.yml at the top of
# the repository). The script is for the shell because it runs before the
# runner has a Tcl interpreter: the program that it installs is the first
# Tcl on the runner.
#
#   resolve  Finds the version and the target, and writes the outputs
#            version, target, dir, and repo.
#   install  Puts the program in dir: from the cache of the runner, from the
#            archive of the input archive, or from the release. It checks
#            each archive against SHA256SUMS, adds the program to the PATH,
#            and writes the outputs program and version.
#   build    Runs flight-manual check (with CHECK=true) and flight-manual
#            build for the site file SITE/site.fm into OUT, and writes the
#            output out.
#
# SPDX-License-Identifier: MIT
set -euo pipefail

fail() {
    echo "::error::$*" >&2
    exit 1
}

out() {
    echo "$1=$2" >> "$GITHUB_OUTPUT"
}

# The SHA-256 tool of Linux, or of macOS.
sha256() {
    if command -v sha256sum > /dev/null; then
        sha256sum "$@"
    else
        shasum -a 256 "$@"
    fi
}

# The name of the release target of this runner.
target() {
    local os arch
    case "${RUNNER_OS:-$(uname -s)}" in
        Linux) os=linux ;;
        macOS | Darwin) os=macos ;;
        *) fail "Flight Manual has no release for ${RUNNER_OS:-$(uname -s)}: use Linux or macOS" ;;
    esac
    case "${RUNNER_ARCH:-$(uname -m)}" in
        X64 | x86_64) arch=x86_64 ;;
        ARM64 | arm64 | aarch64) arch=aarch64 ;;
        *) fail "Flight Manual has no release for the CPU ${RUNNER_ARCH:-$(uname -m)}" ;;
    esac
    echo "$arch-$os"
}

# The tag of the newest release that is not a draft, prereleases included.
latest() {
    local tag
    tag=$(gh api "repos/$REPO/releases?per_page=10" --jq '[.[] | select(.draft | not)][0].tag_name // empty') ||
        fail "cannot read the releases of $REPO"
    [ -n "$tag" ] || fail "$REPO has no release"
    echo "${tag#v}"
}

# 0 when the release vVERSION has the file SHA256SUMS.
released() {
    curl -fsIL --retry 3 -o /dev/null "https://github.com/$REPO/releases/download/v$1/SHA256SUMS"
}

# Checks the archive $1 against the file SHA256SUMS $2.
verify() {
    local name line
    name=$(basename "$1")
    line=$(grep -E "^[0-9a-f]{64}  $name\$" "$2") || fail "SHA256SUMS has no line for $name"
    (cd "$(dirname "$1")" && echo "$line" | sha256 -c -) || fail "the SHA-256 of $name is not the SHA-256 of SHA256SUMS"
}

resolve() {
    REPO=${REPO:-beetlebugorg/flight-manual}
    local target version
    target=$(target)
    if [ -n "$INPUT_ARCHIVE" ]; then
        version=archive
    elif [ -n "$INPUT_VERSION" ] && [ "$INPUT_VERSION" != latest ]; then
        version=${INPUT_VERSION#v}
    elif [ "$INPUT_VERSION" = latest ]; then
        version=$(latest)
    else
        # The version of the program at the ref of the action. A tag of a
        # release, and a major tag such as v1, point to a commit with the
        # version of that release.
        version=$(sed -n 's/^ *variable version \(.*\)$/\1/p' "$GITHUB_ACTION_PATH/lib/cli.tcl")
        if [ -z "$version" ] || ! released "$version"; then
            version=$(latest)
        fi
    fi
    out version "$version"
    out target "$target"
    out repo "$REPO"
    out dir "${RUNNER_TOOL_CACHE:-$RUNNER_TEMP}/flight-manual/$version/$target"
    echo "Flight Manual $version for $target"
}

install() {
    local tmp archive name
    if [ -n "$INPUT_ARCHIVE" ]; then
        DIR="$RUNNER_TEMP/flight-manual-archive"
        rm -rf "$DIR"
    fi
    if [ ! -x "$DIR/flight-manual" ]; then
        mkdir -p "$DIR"
        if [ -n "$INPUT_ARCHIVE" ]; then
            [ -f "$INPUT_ARCHIVE" ] || fail "no archive $INPUT_ARCHIVE"
            archive=$INPUT_ARCHIVE
            if [ -f "$(dirname "$archive")/SHA256SUMS" ]; then
                verify "$archive" "$(dirname "$archive")/SHA256SUMS"
            fi
        else
            tmp=$(mktemp -d "$RUNNER_TEMP/flight-manual.XXXXXX")
            name="flight-manual-$VERSION-$TARGET.tar.gz"
            curl -fsSL --retry 3 -o "$tmp/SHA256SUMS" "https://github.com/$REPO/releases/download/v$VERSION/SHA256SUMS" ||
                fail "cannot download SHA256SUMS of the release v$VERSION"
            curl -fsSL --retry 3 -o "$tmp/$name" "https://github.com/$REPO/releases/download/v$VERSION/$name" ||
                fail "cannot download $name of the release v$VERSION"
            verify "$tmp/$name" "$tmp/SHA256SUMS"
            archive="$tmp/$name"
        fi
        tar -xzf "$archive" -C "$DIR" --strip-components 1
        [ -n "${tmp:-}" ] && rm -rf "$tmp"
        [ -x "$DIR/flight-manual" ] || fail "the archive has no program flight-manual"
    fi
    echo "$DIR" >> "$GITHUB_PATH"
    local v
    v=$("$DIR/flight-manual" version) || fail "the program does not run: $DIR/flight-manual version"
    out program "$DIR/flight-manual"
    out version "${v#flight-manual }"
    echo "$v in $DIR"
}

build() {
    local args=() strict=() abs
    # The options of ARGS are the words of ARGS. The empty arrays have the
    # form ${a[@]+"${a[@]}"} for the bash 3.2 of macOS.
    read -r -a args <<< "$ARGS"
    [ -f "$SITE/site.fm" ] || fail "no site file $SITE/site.fm"
    if [ "$CHECK" = true ]; then
        case " $ARGS " in *" -strict "*) strict=(-strict) ;; esac
        "$PROGRAM" check -site "$SITE/site.fm" ${strict[@]+"${strict[@]}"}
    fi
    if [ "${GITHUB_ACTIONS:-}" = true ]; then
        report_build ${args[@]+"${args[@]}"}
    else
        "$PROGRAM" build -site "$SITE/site.fm" ${args[@]+"${args[@]}"} "$OUT"
    fi
    abs=$(cd "$OUT" && pwd)
    out out "$abs"
}

# The build in GitHub Actions. Each line of the program goes to the log
# as it comes. A warning "FILE:LINE: TEXT" also becomes an annotation of
# that line of the file. At the end, one line gives the pages, the PDFs,
# the files, the size, the warnings, and the time, and the summary of the
# job gets the same numbers in a table, with the warnings under it.
report_build() {
    local start end secs warns="$RUNNER_TEMP/flight-manual-warnings.txt" line w file ln text
    local pages=0 pdfs files bytes size count
    : > "$warns"
    start=$(date +%s)
    "$PROGRAM" build -site "$SITE/site.fm" "$@" "$OUT" 2>&1 | while IFS= read -r line; do
        case "$line" in
            "flight-manual: warning: "*)
                w=${line#flight-manual: warning: }
                printf '%s\n' "$w" >> "$warns"
                file=${w%%:*}
                ln=${w#*:}; ln=${ln%%:*}
                text=${w#*:*: }
                case "$ln" in
                    '' | *[!0-9]*) printf '::warning title=Flight Manual::%s\n' "$w" ;;
                    *) printf '::warning file=%s,line=%s,title=Flight Manual::%s\n' "$file" "$ln" "$text" ;;
                esac
                ;;
            *) printf '%s\n' "$line" ;;
        esac
        case "$line" in
            "built "*" pages"*) pages=${line#built }; pages=${pages%% *}; printf '%s' "$pages" > "$RUNNER_TEMP/flight-manual-pages.txt" ;;
        esac
    done
    end=$(date +%s)
    secs=$((end - start))
    [ -f "$RUNNER_TEMP/flight-manual-pages.txt" ] && pages=$(cat "$RUNNER_TEMP/flight-manual-pages.txt")
    files=$(find "$OUT" -type f | wc -l | tr -d ' ')
    pdfs=$(find "$OUT" -type f -name '*.pdf' | wc -l | tr -d ' ')
    bytes=$(du -sk "$OUT" | cut -f1)
    size=$(awk -v k="$bytes" 'BEGIN { printf "%.1f MB", k / 1024 }')
    count=$(wc -l < "$warns" | tr -d ' ')
    local wn="$count warnings"
    [ "$count" = 1 ] && wn="1 warning"
    echo "Flight Manual $VERSION: $pages pages, $pdfs PDFs, $files files, $size, $wn, in $secs s"
    if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
        {
            echo "### Flight Manual $VERSION"
            echo
            echo "| Pages | PDFs | Files | Size | Warnings | Time |"
            echo "|---:|---:|---:|---:|---:|---:|"
            echo "| $pages | $pdfs | $files | $size | $count | $secs s |"
            if [ "$count" != 0 ]; then
                echo
                sed 's/^/- /' "$warns"
            fi
        } >> "$GITHUB_STEP_SUMMARY"
    fi
}

case "${1:-}" in
    resolve | install | build) "$1" ;;
    *) fail "usage: flight-manual.sh resolve|install|build" ;;
esac
