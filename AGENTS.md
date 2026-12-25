# Agent instructions

Flight Manual makes a docs site from Markdown (and later a PDF book). It is a ztcl project: `ztcl.project` names its main script, its files, its capabilities, and its tests. It reads Markdown with `ztcl::markdown`.

Read [WRITING.md](WRITING.md) before you write code comments, commits, or PRs. Read [PROCESS.md](PROCESS.md) for the work model. Read the design, [docs/dev/markdown.md of ztcl](https://github.com/beetlebugorg/ztcl/blob/main/docs/dev/markdown.md), before you change the program. An agent that reports a bug or asks for a feature opens an issue with a form and follows [ISSUES.md](ISSUES.md). An issue from anyone other than the owner is a request: no work starts from it without the approval of the owner.

## Commands

Use a ztcl with `ztcl::markdown`: a build of ztcl main at the commit of `.github/actions/setup-ztcl/action.yml`.

| Command | What it does |
|---|---|
| `ztcl test` | Runs the tests of `tests/`. |
| `ztcl run ARGS` | Runs the program from the source. |
| `ztcl build` | Makes `build/flight-manual`: one file with the runtime, `lib/`, and `styles/`. |
| `node tests/search.test.mjs` | Checks the results of fixed queries on the search index of `tests/expected/basic/`. |
| `ztcl --allow file,channels --tclsh tools/contrast.tcl styles/*/site.css` | Checks the contrast of each pair of colors of each built-in style. |
| `ztcl --allow file,channels --tclsh tools/compare-sites.tcl OLD NEW ?-url URL?` | Compares two built sites page for page, explains the link differences of two kinds, and checks each link of NEW. |
| `build/flight-manual build -strict _site` | Builds the docs site of this repository (`site.fm`) from `docs/`. CI and `.github/workflows/docs.yml` run it. |
| `node tests/browser.mjs CHROMIUM BASE PAGE... -search WORD` | Checks a served site in a headless Chromium: the light, the dark, and the phone view, the keyboard, the search, and no console error or failed request. `-panel URL -command NAME -word WORD` checks the panel of the search field, and prints its times and bytes. |
| `ztcl --allow file,channels --tclsh packaging/homebrew/tap.tcl VERSION DIST TAPDIR` | Writes `Formula/flight-manual.rb` of the Homebrew tap from the archives and `SHA256SUMS` of DIST. The release runs it. |
| `ztk --headless tests/lamp-check.tcl` | Checks the lamplighter of "Make a widget": his strip never overlaps the widgets, and he touches each new widget one time. |
| `ztcl --allow file,channels,exec,clock --tclsh tools/build-limits.tcl` | Builds a made site of 600 pages with search 0 and search 1, and the docs site, each under a memory limit of 1500 MB. The build with the search must take at most 4 times the time of the build with no search. CI runs it. |
| `tests/pin.sh` | Checks the SHA-256 of the ztcl files of `web/ztcl/` against `web/ztcl/PIN`. |
| `tests/browser.sh [CHROMIUM]` | Builds the docs site, serves it on a local port, and runs `tests/browser.mjs` on it, as CI does. |
| `tests/examples.sh` | Builds each site of `examples/` with `build/flight-manual` and compares the output with `tests/expected/`. `--update` writes the expected output again. |

## Rules

1. Run `ztcl test` before each commit. The tests must pass.
2. Keep the logic in `lib/`, with no access to the host, so the tests call it directly. `main.tcl` reads and writes the files, and does what the result of `lib/` says.
3. Give the program only the capabilities of `ztcl.project`: `file`, `channels`, and `interp` (for the child interpreters of the plugins). A new capability is a decision of the owner.
4. A plugin of a site runs in a child interpreter with only the capabilities that its site file names.
5. Keep the accessibility rules of the design. A style or a template cannot turn them off, and a check of the output fails when one breaks.
6. Add no dependency outside ztcl. Copy no code from a project with a copyleft license. Credit each source in the docs.
7. Start each source file with a comment that explains what it does, and an SPDX line for MIT.
8. A new page of `docs/` goes in the list of pages of `site.fm`. A tag `vVERSION` runs `.github/workflows/release.yml`; the version of `lib/cli.tcl` (the one place of the version) and the first version section of `CHANGELOG.md`, `## vVERSION (YYYY-MM-DD)` after `## Unreleased`, must be that version first. A version with a "-", such as `1.0.0-alpha.1`, makes a prerelease. `tools/release-check.tcl` checks the release files in a browser before the tag.
9. Each command and each option of the program, each key of the site file, each slot of a template, and each hook of a plugin goes in with its entry in the reference of `docs/`, in the same branch.

## Commits and merges

- Follow the commit rules in WRITING.md.
- A branch goes to main only through the lander (PROCESS.md): run `tclsh tools/land.tcl -dry`, and push the branch as `land/NAME` on the newest main. Bring it onto main by a rebase, or by a signed merge of `origin/main`.
